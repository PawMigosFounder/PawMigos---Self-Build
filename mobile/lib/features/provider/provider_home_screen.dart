import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design_system/tokens/colors.dart';
import '../../design_system/tokens/radii.dart';
import '../../design_system/tokens/spacing.dart';
import '../../design_system/tokens/typography.dart';
import '../auth/auth_controller.dart';

/// Sprint-0 stub. Preserves the provider dashboard cards from the pre-restructure
/// demo so the UI doesn't visibly regress while plumbing is rewired.
/// Real provider dashboard (KYC, services, bookings) ships in Sprint 3+.
///
/// Sprint 1A added: logout action in the AppBar. See `ParentHomeScreen` for the
/// reasoning — logout flips auth state and the router redirect does the rest.
class ProviderHomeScreen extends ConsumerWidget {
  const ProviderHomeScreen({super.key});

  static const _items = <String>[
    'My Boarding Service',
    'My Walking Service',
    'My Grooming Service',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.brandOrange,
        foregroundColor: Colors.white,
        title: const Text('Provider Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Log out',
            onPressed: () =>
                ref.read(authControllerProvider.notifier).logout(),
          ),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: _items.length,
        itemBuilder: (_, index) {
          return Card(
            color: AppColors.surface,
            elevation: 0,
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.lg),
            ),
            child: ListTile(
              title: Text(_items[index], style: AppText.titleMedium),
              subtitle: Text('Tap to manage', style: AppText.bodyMedium),
              trailing: const Icon(Icons.chevron_right),
            ),
          );
        },
      ),
    );
  }
}
