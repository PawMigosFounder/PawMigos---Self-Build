import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/env.dart';
import '../../data/api/health_api.dart';
import '../../design_system/tokens/colors.dart';
import '../../design_system/tokens/radii.dart';
import '../../design_system/tokens/spacing.dart';
import '../../design_system/tokens/typography.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final health = ref.watch(healthStatusProvider);

    return Scaffold(
      backgroundColor: AppColors.appBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              Center(
                child: Image.asset(
                  'assets/images/pawmigos_logo.png',
                  width: 280,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              const Text(
                'Care worth wagging about',
                style: AppText.displayLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'Trusted pet care for pet parents and service providers.',
                style: AppText.bodyLarge,
              ),
              const SizedBox(height: AppSpacing.lg),
              _BackendStatusBanner(
                health: health,
                onRetry: () => ref.refresh(healthStatusProvider),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.brandOrange,
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(vertical: AppSpacing.md + 2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadii.xl),
                    ),
                  ),
                  onPressed: () => context.go('/role'),
                  child: const Text(
                    'Get Started',
                    style: AppText.labelLarge,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sprint-0 plumbing smoke test.
/// Renders the result of GET /health so we can visually confirm the
/// Flutter → backend loop is wired correctly. Removed or refactored once
/// real auth/home replaces the Welcome screen's primary role.
class _BackendStatusBanner extends StatelessWidget {
  const _BackendStatusBanner({required this.health, required this.onRetry});

  final AsyncValue<HealthStatus> health;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return health.when(
      loading: () => _pill(
        color: AppColors.textMuted.withOpacity(0.15),
        textColor: AppColors.textMuted,
        icon: const SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        label: 'Checking backend…',
      ),
      error: (err, _) => _pill(
        color: AppColors.danger.withOpacity(0.1),
        textColor: AppColors.danger,
        icon: const Icon(Icons.error_outline, size: 16, color: AppColors.danger),
        label: AppEnv.isProduction
            ? 'Backend unreachable'
            : 'Backend unreachable — ${_describeError(err)}',
        trailing: TextButton(
          onPressed: onRetry,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.danger,
            padding: EdgeInsets.zero,
            minimumSize: const Size(48, 32),
          ),
          child: const Text('Retry'),
        ),
      ),
      data: (status) => _pill(
        color: status.isHealthy
            ? AppColors.success.withOpacity(0.1)
            : AppColors.warning.withOpacity(0.1),
        textColor:
            status.isHealthy ? AppColors.success : AppColors.warning,
        icon: Icon(
          status.isHealthy ? Icons.check_circle_outline : Icons.warning_amber,
          size: 16,
          color: status.isHealthy ? AppColors.success : AppColors.warning,
        ),
        label: 'Backend ${status.status} · v${status.version}',
      ),
    );
  }

  /// Best-effort short description of whatever Dio threw, used in dev builds
  /// so the developer can tell at a glance whether it's a sandbox/entitlement
  /// issue, a wrong baseUrl, a timeout, or a backend error.
  String _describeError(Object err) {
    if (err is DioException) {
      final base = err.requestOptions.baseUrl;
      final path = err.requestOptions.path;
      final url = '$base$path';
      switch (err.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return 'timeout on $url';
        case DioExceptionType.connectionError:
          final msg = err.error?.toString() ?? err.message ?? 'connection error';
          return '$msg ($url)';
        case DioExceptionType.badResponse:
          return 'HTTP ${err.response?.statusCode} on $url';
        case DioExceptionType.cancel:
          return 'cancelled';
        case DioExceptionType.badCertificate:
          return 'bad certificate on $url';
        case DioExceptionType.unknown:
          return '${err.error ?? err.message} ($url)';
      }
    }
    return err.toString();
  }

  Widget _pill({
    required Color color,
    required Color textColor,
    required Widget icon,
    required String label,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Row(
        children: [
          icon,
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              label,
              style: AppText.bodyMedium.copyWith(color: textColor),
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }
}
