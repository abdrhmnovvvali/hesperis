import { NestFactory } from '@nestjs/core';
import { ConfigService } from '@nestjs/config';
import type { NestExpressApplication } from '@nestjs/platform-express';
import { AppModule } from './app.module.js';
import { configureApp } from './app.setup.js';
import { NodeEnv, type Env } from './config/env.validation.js';

async function bootstrap() {
  const app = await NestFactory.create<NestExpressApplication>(AppModule);
  // Behind nginx on the same host: take the client IP from X-Forwarded-For
  // (rate limits per client), but only when the proxy is local.
  app.set('trust proxy', 'loopback');
  const config = app.get(ConfigService<Env, true>);
  configureApp(app, {
    docs: config.get('NODE_ENV', { infer: true }) !== NodeEnv.Production,
  });
  await app.listen(
    config.get('PORT', { infer: true }),
    config.get('HOST', { infer: true }),
  );
}
await bootstrap();
