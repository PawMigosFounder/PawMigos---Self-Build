import { ConfigService } from '@nestjs/config';
import { Test, TestingModule } from '@nestjs/testing';

import { HealthController } from './health.controller';
import { HealthService } from './health.service';

describe('HealthController', () => {
  let controller: HealthController;

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      controllers: [HealthController],
      providers: [
        HealthService,
        {
          provide: ConfigService,
          useValue: {
            get: (_key: string, fallback: string) => fallback,
          },
        },
      ],
    }).compile();

    controller = module.get<HealthController>(HealthController);
  });

  it('returns status ok with a version and timestamp', () => {
    const result = controller.check();
    expect(result.status).toBe('ok');
    expect(typeof result.version).toBe('string');
    expect(result.version.length).toBeGreaterThan(0);
    // ISO-8601 timestamp parseable back to a valid date.
    expect(Number.isNaN(Date.parse(result.timestamp))).toBe(false);
  });
});
