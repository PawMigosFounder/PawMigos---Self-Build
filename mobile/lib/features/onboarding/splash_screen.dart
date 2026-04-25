import 'package:flutter/material.dart';

import '../../design_system/tokens/colors.dart';

/// Passive splash. The router's `redirect` keeps us here until
/// `AuthController` finishes its bootstrap (a round-trip to `/auth/me` when
/// a token is present) and then routes to either the authenticated home or
/// to `/welcome`.
///
/// No timer here on purpose: the old fixed 2-second delay raced with auth
/// bootstrap on cold start and occasionally shipped users to `/welcome`
/// before their session was restored.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.brandOrange,
      body: Center(
        child: Image.asset(
          'assets/images/pawmigos_splash_logo.png',
          width: 300,
        ),
      ),
    );
  }
}
