import { Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';

import { HealthResponseDto } from './dto/health-response.dto';

@Injectable()
export class HealthService {
  constructor(private readonly config: ConfigService) {}

  /**
   * Sprint-0 shape: reports liveness only. In Sprint-1+ we extend this to
   * probe Postgres and Redis and surface per-dependency status — at which
   * point `status` can transition to 'degraded'.
   */
  check(): HealthResponseDto {
    return {
      status: 'ok',
      version: this.config.get<string>('APP_VERSION', '0.1.0'),
      timestamp: new Date().toISOString(),
    };
  }
}
