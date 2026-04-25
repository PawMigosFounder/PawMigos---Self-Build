/**
 * Shape returned by GET /health.
 *
 * Mirrors `HealthStatus` on the Flutter client
 * (`mobile/lib/data/api/health_api.dart`). Any field renames here require a
 * matching client change — guarded by the api-contract-reviewer agent.
 *
 * Note: /health intentionally does NOT use the standard response envelope.
 * Health endpoints are consumed by load balancers, probes, and uptime
 * monitors that expect a flat shape, so we keep it bare.
 */
export class HealthResponseDto {
  /** 'ok' when the service is healthy; any other value signals degraded. */
  status!: string;

  /** Semantic app version sourced from APP_VERSION env. */
  version!: string;

  /** ISO-8601 UTC timestamp of the response. */
  timestamp!: string;
}
