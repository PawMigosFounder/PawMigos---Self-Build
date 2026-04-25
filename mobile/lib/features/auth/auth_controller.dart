import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api/auth_api.dart';
import '../../data/storage/token_storage.dart';

/// Authentication state held by [AuthController].
///
/// Dart 3 sealed hierarchy so the router `redirect` can exhaustive-switch
/// without falling back to string comparisons.
sealed class AuthState {
  const AuthState();
}

/// Bootstrap in progress: the app has just launched and we don't yet know
/// whether there's a valid token in secure storage. The splash screen sits
/// on top of this state.
class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

class AuthAuthenticated extends AuthState {
  final AuthUser user;
  const AuthAuthenticated(this.user);
}

class AuthController extends StateNotifier<AuthState> {
  AuthController({
    required AuthApi authApi,
    required TokenStorage storage,
  })  : _authApi = authApi,
        _storage = storage,
        super(const AuthInitial()) {
    // Intentional fire-and-forget: the UI watches `state` and reacts when
    // bootstrap resolves.
    // ignore: discarded_futures
    _bootstrap();
  }

  final AuthApi _authApi;
  final TokenStorage _storage;

  /// On app boot, try to turn a persisted token into an authenticated user
  /// by calling GET /auth/me. Any failure → unauthenticated and the stored
  /// token is dropped.
  Future<void> _bootstrap() async {
    final token = await _storage.readAccessToken();
    if (token == null || token.isEmpty) {
      state = const AuthUnauthenticated();
      return;
    }
    try {
      final user = await _authApi.me();
      state = AuthAuthenticated(user);
    } catch (_) {
      await _storage.clear();
      state = const AuthUnauthenticated();
    }
  }

  /// Exposed as a no-arg method so the login screen can kick off the OTP
  /// flow without knowing anything about the underlying API shape.
  Future<SendOtpResult> sendOtp(String phone) {
    return _authApi.sendOtp(phone);
  }

  /// On success, persists the token and transitions to authenticated. On
  /// failure, rethrows so the OTP screen can render a per-error-code
  /// message (INVALID_OTP, EXPIRED_OTP, TOO_MANY_ATTEMPTS, …).
  Future<AuthUser> verifyOtp({
    required String phone,
    required String code,
    required UserRole role,
  }) async {
    final res = await _authApi.verifyOtp(
      phone: phone,
      code: code,
      role: role,
    );
    await _storage.writeAccessToken(res.accessToken);
    state = AuthAuthenticated(res.user);
    return res.user;
  }

  /// Client-side: always clears the local token and flips state even if the
  /// server call fails — we never want a user stuck "logged out locally,
  /// logged in remotely" after a network blip. Server-side invalidation
  /// lands in Sprint 1B.
  Future<void> logout() async {
    try {
      await _authApi.logout();
    } catch (_) {
      // swallow — local clear is the source of truth until Sprint 1B
    }
    await _storage.clear();
    state = const AuthUnauthenticated();
  }
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  return AuthController(
    authApi: ref.watch(authApiProvider),
    storage: ref.watch(tokenStorageProvider),
  );
});
