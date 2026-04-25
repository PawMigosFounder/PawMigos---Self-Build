import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design_system/tokens/colors.dart';
import '../../design_system/tokens/radii.dart';
import '../../design_system/tokens/spacing.dart';
import '../../design_system/tokens/typography.dart';
import '../auth/auth_controller.dart';

/// Sprint-0 stub. Preserves the hardcoded service list from the pre-restructure
/// demo so the UI doesn't visibly regress while plumbing is rewired.
/// Real parent home (search, location, categories) ships in Sprint 2+.
///
/// Sprint 1A added: logout action in the AppBar. The router redirect in
/// `app/router.dart` watches `authControllerProvider`, so once the controller
/// flips to `AuthUnauthenticated` we're bounced back to `/welcome` without any
/// imperative navigation here.
class ParentHomeScreen extends ConsumerWidget {
  const ParentHomeScreen({super.key});

  static const _services = <String>[
    'Pet Boarding',
    'Dog Walking',
    'Grooming',
    'Training',
    'Vet Consultation',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.brandOrange,
        foregroundColor: Colors.white,
        title: Image.asset(
          'assets/images/pawmigos_logo.png',
          height: 32,
        ),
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
        itemCount: _services.length,
        itemBuilder: (_, index) {
          return Card(
            color: AppColors.surface,
            elevation: 0,
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.lg),
            ),
            child: ListTile(
              title: Text(_services[index], style: AppText.titleMedium),
              subtitle: Text('Tap to continue', style: AppText.bodyMedium),
              trailing: const Icon(Icons.chevron_right),
            ),
          );
        },
      ),
    );
  }
}
