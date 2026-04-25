import { ConfigService } from '@nestjs/config';
import { TypeOrmModuleOptions } from '@nestjs/typeorm';

import { OtpAttempt } from '../../modules/auth/entities/otp-attempt.entity';
import { User } from '../../modules/users/entities/user.entity';

/**
 * Sprint-1A: `synchronize: true` so schema auto-tracks entities in dev.
 * Sprint-1B will cut over to typeorm migrations (`synchronize: false`) once
 * the schema is stable enough that the database-schema-architect agent
 * governs changes.
 */
export function typeOrmConfigFactory(
  config: ConfigService,
): TypeOrmModuleOptions {
  const url = config.get<string>('DATABASE_URL');
  const nodeEnv = config.get<string>('NODE_ENV', 'development');

  if (!url) {
    throw new Error(
      'DATABASE_URL is not set. Copy backend/.env.example to backend/.env and fill it in.',
    );
  }

  return {
    type: 'postgres',
    url,
    entities: [User, OtpAttempt],
    synchronize: nodeEnv !== 'production',
    logging: nodeEnv === 'development' ? ['error', 'warn'] : ['error'],
    autoLoadEntities: false,
  };
}
