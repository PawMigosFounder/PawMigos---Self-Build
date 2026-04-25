// Widget tests for PhoneScreen: validator and input formatter behavior.
// Covers 7 regression cases from qa-debugger work on Indian mobile number validation.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pawmigos_flutter_clean/data/api/auth_api.dart';
import 'package:pawmigos_flutter_clean/features/auth/phone_screen.dart';

/// flutter_secure_storage talks to a platform channel that has no native
/// implementation in the Flutter test harness. Without a stub, any
/// `TokenStorage` call raises MissingPluginException, which surfaces as an
/// unhandled async error when `AuthController` bootstraps.
///
/// Stubbing every call to return `null` models an empty keychain — exactly
/// what a first-launch smoke test should see — so bootstrap flows straight
/// into `AuthUnauthenticated` without any network I/O.
const _secureStorageChannel =
    MethodChannel('plugins.it_nomads.com/flutter_secure_storage');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_secureStorageChannel, (_) async => null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_secureStorageChannel, null);
  });

  group('PhoneScreen — validator', () {
    testWidgets(
      'case 1: entering 10 valid digits does NOT show error',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: PhoneScreen(role: UserRole.parent),
            ),
          ),
        );

        await tester.enterText(find.byType(TextFormField), '9876543210');
        await tester.pump();

        expect(find.text('Enter 10 digits'), findsNothing);
        expect(find.text('Indian mobiles start with 6, 7, 8, or 9'),
            findsNothing);
      },
    );

    testWidgets(
      'case 2: entering fewer than 10 digits shows "Enter 10 digits" error',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: PhoneScreen(role: UserRole.parent),
            ),
          ),
        );

        await tester.enterText(find.byType(TextFormField), '12345');
        await tester.pump();

        expect(find.text('Enter 10 digits'), findsOneWidget);
      },
    );

    testWidgets(
      'case 3: error clears when field becomes valid (autovalidate on keystroke)',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: PhoneScreen(role: UserRole.parent),
            ),
          ),
        );

        // Start with invalid input to trigger the error.
        await tester.enterText(find.byType(TextFormField), '12345');
        await tester.pump();
        expect(find.text('Enter 10 digits'), findsOneWidget);

        // Now enter valid digits. The autovalidateMode.onUserInteraction
        // should re-run the validator and clear the error.
        await tester.enterText(find.byType(TextFormField), '9876543210');
        await tester.pump();
        expect(find.text('Enter 10 digits'), findsNothing);
      },
    );

    testWidgets(
      'case 7: entering leading 5 shows "Indian mobiles start with 6, 7, 8, or 9"',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: PhoneScreen(role: UserRole.parent),
            ),
          ),
        );

        await tester.enterText(find.byType(TextFormField), '5876543210');
        await tester.pump();

        expect(
          find.text('Indian mobiles start with 6, 7, 8, or 9'),
          findsOneWidget,
        );
      },
    );
  });

  group('PhoneScreen — formatter', () {
    testWidgets(
      'case 4: pasting "+91 9876543210" (with plus and space) normalizes to "9876543210"',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: PhoneScreen(role: UserRole.parent),
            ),
          ),
        );

        // enterText simulates paste or programmatic set, which runs the
        // formatter chain. The formatter should strip non-digits, peel the
        // leading "91", and cap at 10 digits.
        await tester.enterText(find.byType(TextFormField), '+91 9876543210');
        await tester.pump();

        final formField =
            tester.widget<TextFormField>(find.byType(TextFormField));
        expect(formField.controller!.text, '9876543210');
      },
    );

    testWidgets(
      'case 5: pasting "919876543210" (12 digits, no plus) normalizes to "9876543210"',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: PhoneScreen(role: UserRole.parent),
            ),
          ),
        );

        await tester.enterText(find.byType(TextFormField), '919876543210');
        await tester.pump();

        final formField =
            tester.widget<TextFormField>(find.byType(TextFormField));
        expect(formField.controller!.text, '9876543210');
      },
    );

    testWidgets(
      'case 6: pasting "09876543210" (11 digits, leading zero) normalizes to "9876543210"',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: PhoneScreen(role: UserRole.parent),
            ),
          ),
        );

        await tester.enterText(find.byType(TextFormField), '09876543210');
        await tester.pump();

        final formField =
            tester.widget<TextFormField>(find.byType(TextFormField));
        expect(formField.controller!.text, '9876543210');
      },
    );
  });
}
