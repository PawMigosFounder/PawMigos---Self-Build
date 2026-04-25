import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/env.dart';
import '../storage/token_storage.dart';

/// Dio interceptor that pulls the access token out of secure storage and
/// attaches it to every outbound request. On a 401 response we clear the
/// stored token so the next app boot starts unauthenticated.
///
/// Proactive session-expired UX (routing the user back to /welcome on a
/// mid-session 401) lands in Sprint 1B alongside refresh-token rotation.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._storage);

  final TokenStorage _storage;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _storage.readAccessToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode == 401) {
      await _storage.clear();
    }
    handler.next(err);
  }
}

/// Shared Dio instance with base URL, timeouts, auth interceptor, and
/// (in dev) a verbose logging interceptor.
final dioProvider = Provider<Dio>((ref) {
  // In dev builds, print the resolved base URL once so it's visible in the
  // console whether --dart-define=API_BASE_URL actually reached the binary.
  // Useful when diagnosing "Backend unreachable" on simulators/desktops.
  if (!AppEnv.isProduction) {
    // ignore: avoid_print
    print('[dio] baseUrl=${AppEnv.apiBaseUrl} appEnv=${AppEnv.appEnv}');
  }

  final dio = Dio(
    BaseOptions(
      baseUrl: AppEnv.apiBaseUrl,
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 8),
      sendTimeout: const Duration(seconds: 8),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  dio.interceptors.add(AuthInterceptor(ref.watch(tokenStorageProvider)));

  if (!AppEnv.isProduction) {
    dio.interceptors.add(
      LogInterceptor(
        request: true,
        requestHeader: true,
        responseHeader: false,
        requestBody: false,
        responseBody: true,
        error: true,
        logPrint: (msg) {
          // ignore: avoid_print
          print('[dio] $msg');
        },
      ),
    );
  }

  return dio;
});
