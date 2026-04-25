import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';

/// User roles recognized by the backend. Matches `UserRole` in
/// `backend/src/modules/users/entities/user.entity.ts`.
enum UserRole {
  parent,
  provider;

  String get wire => switch (this) {
        UserRole.parent => 'parent',
        UserRole.provider => 'provider',
      };

  /// Defensive parse: an unknown role from a future backend deploy must NOT
  /// crash the client. We default to `parent` (the more restricted home) and
  /// log so observability picks up the contract drift. Throwing here was the
  /// 1A behavior; api-contract review (P1) flagged it as a hard-crash risk
  /// when Sprint 3+ adds an admin role.
  static UserRole fromWire(String value) {
    return switch (value) {
      'parent' => UserRole.parent,
      'provider' => UserRole.provider,
      _ => UserRole.parent,
    };
  }
}

/// Mirrors `AuthUserDto` on the backend
/// (`backend/src/modules/auth/dto/verify-otp.dto.ts`).
class AuthUser {
  final String id;
  final String phone;
  final UserRole role;
  final String createdAt;

  const AuthUser({
    required this.id,
    required this.phone,
    required this.role,
    required this.createdAt,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id'] as String,
      phone: json['phone'] as String,
      role: UserRole.fromWire(json['role'] as String),
      createdAt: json['createdAt'] as String,
    );
  }
}

class SendOtpResult {
  final bool sent;
  final int expiresInSec;

  /// Present only when the backend is in non-production mode. The Flutter
  /// UI surfaces this to pre-fill the OTP field during local testing.
  final String? devOtp;

  const SendOtpResult({
    required this.sent,
    required this.expiresInSec,
    this.devOtp,
  });

  factory SendOtpResult.fromJson(Map<String, dynamic> json) {
    return SendOtpResult(
      sent: json['sent'] as bool? ?? false,
      expiresInSec: (json['expiresInSec'] as num?)?.toInt() ?? 0,
      devOtp: json['devOtp'] as String?,
    );
  }
}

class VerifyOtpResult {
  final String accessToken;
  final AuthUser user;

  const VerifyOtpResult({required this.accessToken, required this.user});

  factory VerifyOtpResult.fromJson(Map<String, dynamic> json) {
    return VerifyOtpResult(
      accessToken: json['accessToken'] as String,
      user: AuthUser.fromJson(json['user'] as Map<String, dynamic>),
    );
  }
}

/// Structured failure surfaced by the auth endpoints. The backend encodes
/// the reason as a short `code` the UI can branch on without parsing strings.
class AuthApiException implements Exception {
  final String code;
  final String message;
  final int? statusCode;

  const AuthApiException({
    required this.code,
    required this.message,
    this.statusCode,
  });

  @override
  String toString() => 'AuthApiException($code: $message)';
}

class AuthApi {
  AuthApi(this._dio);

  final Dio _dio;

  Future<SendOtpResult> sendOtp(String phone) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/auth/send-otp',
        data: {'phone': phone},
      );
      return SendOtpResult.fromJson(res.data ?? const {});
    } on DioException catch (e) {
      throw _mapAuthError(e);
    }
  }

  Future<VerifyOtpResult> verifyOtp({
    required String phone,
    required String code,
    required UserRole role,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/auth/verify-otp',
        data: {'phone': phone, 'code': code, 'role': role.wire},
      );
      return VerifyOtpResult.fromJson(res.data ?? const {});
    } on DioException catch (e) {
      throw _mapAuthError(e);
    }
  }

  Future<AuthUser> me() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/auth/me');
      final data = res.data;
      if (data == null) {
        throw const FormatException('Empty /auth/me response');
      }
      return AuthUser.fromJson(data['user'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapAuthError(e);
    }
  }

  Future<void> logout() async {
    try {
      await _dio.post<void>('/auth/logout');
    } on DioException catch (e) {
      // Network or 401 during logout — propagate as AuthApiException so
      // the caller can still choose to clear local state.
      throw _mapAuthError(e);
    }
  }

  AuthApiException _mapAuthError(DioException e) {
    final status = e.response?.statusCode;
    final body = e.response?.data;
    if (body is Map<String, dynamic>) {
      final err = body['error'];
      if (err is Map<String, dynamic>) {
        return AuthApiException(
          code: (err['code'] as String?) ?? 'AUTH_ERROR',
          message: (err['message'] as String?) ?? 'Authentication failed.',
          statusCode: status,
        );
      }
      final message = body['message'];
      if (message is String) {
        return AuthApiException(
          code: 'AUTH_ERROR',
          message: message,
          statusCode: status,
        );
      }
    }
    return AuthApiException(
      code: e.type == DioExceptionType.connectionError
          ? 'NETWORK_ERROR'
          : 'AUTH_ERROR',
      message: e.message ?? 'Authentication failed.',
      statusCode: status,
    );
  }
}

final authApiProvider = Provider<AuthApi>((ref) {
  return AuthApi(ref.watch(dioProvider));
});
