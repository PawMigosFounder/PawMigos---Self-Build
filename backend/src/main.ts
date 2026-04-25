import { NestFactory } from '@nestjs/core';
import { Logger, ValidationPipe } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';

import { AppModule } from './app.module';

async function bootstrap(): Promise<void> {
  const app = await NestFactory.create(AppModule, {
    logger: ['log', 'error', 'warn', 'debug', 'verbose'],
  });

  const config = app.get(ConfigService);
  const port = config.get<number>('APP_PORT', 3000);

  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      forbidNonWhitelisted: true,
      transform: true,
    }),
  );

  // CORS policy.
  //
  // The mobile Flutter client does not need CORS — native HTTP clients ignore
  // the browser same-origin model — so production is locked down to a small
  // allowlist (admin web console domain, when it ships). In development we
  // reflect the request origin so a dev hitting the API from a browser-based
  // tool (Swagger UI, Postman web, etc.) still works without surprises.
  //
  // Sprint-1A security review (P0): permissive `origin: true` + credentials
  // exposed `/auth/send-otp` and `/auth/verify-otp` to credentialed CSRF from
  // any origin. Replaced with an env-driven allowlist.
  const nodeEnv = config.get<string>('NODE_ENV', 'development');
  const corsOriginsRaw = config.get<string>('CORS_ALLOWED_ORIGINS', '');
  const corsAllowlist = corsOriginsRaw
    .split(',')
    .map((s) => s.trim())
    .filter((s) => s.length > 0);

  if (nodeEnv === 'production') {
    app.enableCors({
      origin: corsAllowlist.length > 0 ? corsAllowlist : false,
      credentials: true,
    });
  } else {
    // Dev: reflect the caller's origin so localhost ports don't have to be
    // pre-listed, but keep `credentials: false` so a stray browser tab can't
    // ride a cookie/token from the same origin.
    app.enableCors({ origin: true, credentials: false });
  }

  await app.listen(port);
  Logger.log(`PawMigos API listening on :${port}`, 'Bootstrap');
}

void bootstrap();
