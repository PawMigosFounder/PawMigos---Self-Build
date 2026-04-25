import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import 'router.dart';

/// Root widget. Thin on purpose — all plumbing hangs off providers.
class PawMigosApp extends ConsumerWidget {
  const PawMigosApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'PawMigos',
      theme: AppTheme.light(),
      routerConfig: router,
    );
  }
}
