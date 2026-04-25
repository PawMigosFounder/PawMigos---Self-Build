// Smoke test for PawMigosApp. Verifies the app boots and the splash screen renders.
// Feature-level widget tests are added per feature by test-engineer.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pawmigos_flutter_clean/app/app.dart';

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

  testWidgets('App boots and renders without error', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: PawMigosApp(),
      ),
    );

    // A Scaffold is present on the initial splash route.
    expect(find.byType(Scaffold), findsOneWidget);

    // The splash logo image is mounted.
    expect(find.byType(Image), findsWidgets);
  });
}
