import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';

/// Shape returned by backend GET /health.
/// Mirrors `HealthResponseDto` on the server.
class HealthStatus {
  final String status;
  final String version;
  final String timestamp;

  const HealthStatus({
    required this.status,
    required this.version,
    required this.timestamp,
  });

  factory HealthStatus.fromJson(Map<String, dynamic> json) {
    return HealthStatus(
      status: json['status'] as String? ?? 'unknown',
      version: json['version'] as String? ?? 'unknown',
      timestamp: json['timestamp'] as String? ?? '',
    );
  }

  bool get isHealthy => status == 'ok';
}

class HealthApi {
  HealthApi(this._dio);

  final Dio _dio;

  Future<HealthStatus> fetch() async {
    final res = await _dio.get<Map<String, dynamic>>('/health');
    final data = res.data;
    if (data == null) {
      throw const FormatException('Empty health response');
    }
    return HealthStatus.fromJson(data);
  }
}

final healthApiProvider = Provider<HealthApi>((ref) {
  return HealthApi(ref.watch(dioProvider));
});

/// Async Riverpod provider surfaced to the UI.
/// The Welcome screen consumes this and renders the backend status banner.
final healthStatusProvider = FutureProvider<HealthStatus>((ref) async {
  return ref.watch(healthApiProvider).fetch();
});
