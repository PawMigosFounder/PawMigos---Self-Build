import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/api/auth_api.dart';
import '../features/auth/auth_controller.dart';
import '../features/auth/otp_screen.dart';
import '../features/auth/phone_screen.dart';
import '../features/onboarding/role_selection_screen.dart';
import '../features/onboarding/splash_screen.dart';
import '../features/onboarding/welcome_screen.dart';
import '../features/parent/parent_home_screen.dart';
import '../features/provider/provider_home_screen.dart';

const _preAuthRoutes = <String>{
  '/',
  '/welcome',
  '/role',
  '/phone',
  '/otp',
};

const _protectedRoutes = <String>{
  '/parent',
  '/provider',
};

/// Bridges a Riverpod `StateNotifierProvider` into something `GoRouter` can
/// subscribe to via `refreshListenable`. Calling `notifyListeners` on each
/// auth state change forces the router to re-evaluate its redirect.
class _GoRouterRefreshNotifier extends ChangeNotifier {
  _GoRouterRefreshNotifier(Ref ref) {
    _sub = ref.listen<AuthState>(
      authControllerProvider,
      (_, __) => notifyListeners(),
      fireImmediately: false,
    );
  }

  late final ProviderSubscription<AuthState> _sub;

  @override
  void dispose() {
    _sub.close();
    super.dispose();
  }
}

/// App router. Auth-aware: redirects enforce that unauthenticated users
/// cannot reach `/parent` or `/provider`, and authenticated users are
/// bounced out of the onboarding funnel back to their role's home.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _GoRouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      switch (auth) {
        case AuthInitial():
          // While bootstrap is in flight, pin to splash.
          return location == '/' ? null : '/';

        case AuthAuthenticated(:final user):
          final home = user.role == UserRole.parent ? '/parent' : '/provider';
          if (_preAuthRoutes.contains(location)) return home;
          return null;

        case AuthUnauthenticated():
          if (location == '/') return '/welcome';
          if (_protectedRoutes.contains(location)) return '/welcome';
          return null;
      }
    },
    routes: [
      GoRoute(
        path: '/',
        name: 'splash',
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: '/welcome',
        name: 'welcome',
        builder: (_, __) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/role',
        name: 'role',
        builder: (_, __) => const RoleSelectionScreen(),
      ),
      GoRoute(
        path: '/phone',
        name: 'phone',
        builder: (_, s) {
          final role = _parseRole(s.uri.queryParameters['role']);
          return PhoneScreen(role: role);
        },
      ),
      GoRoute(
        path: '/otp',
        name: 'otp',
        builder: (_, s) {
          final qp = s.uri.queryParameters;
          return OtpScreen(
            phone: qp['phone'] ?? '',
            role: _parseRole(qp['role']),
            devOtp: qp['devOtp'],
          );
        },
      ),
      GoRoute(
        path: '/parent',
        name: 'parent-home',
        builder: (_, __) => const ParentHomeScreen(),
      ),
      GoRoute(
        path: '/provider',
        name: 'provider-home',
        builder: (_, __) => const ProviderHomeScreen(),
      ),
    ],
  );
});

UserRole _parseRole(String? raw) {
  return raw == 'provider' ? UserRole.provider : UserRole.parent;
}
