import { plainToInstance, Type } from 'class-transformer';
import {
  IsEnum,
  IsInt,
  IsOptional,
  IsString,
  Max,
  Min,
  MinLength,
  validateSync,
} from 'class-validator';

export enum NodeEnv {
  Development = 'development',
  Test = 'test',
  Production = 'production',
}

/** Every variable the API reads. Startup fails fast if one is wrong. */
export class Env {
  @IsEnum(NodeEnv)
  NODE_ENV: NodeEnv = NodeEnv.Development;

  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(65535)
  PORT = 3000;

  /** Interface to listen on: 127.0.0.1 behind a reverse proxy. */
  @IsString()
  HOST = '0.0.0.0';

  @IsString()
  DATABASE_URL: string;

  @IsString()
  @MinLength(32)
  JWT_ACCESS_SECRET: string;

  /** Seconds. */
  @Type(() => Number)
  @IsInt()
  @Min(60)
  JWT_ACCESS_TTL = 900;

  @Type(() => Number)
  @IsInt()
  @Min(1)
  REFRESH_TTL_DAYS = 60;

  /** Comma-separated audiences accepted in Apple identity tokens (bundle id). */
  @IsString()
  APPLE_CLIENT_IDS = 'com.app.hesperis';

  /**
   * Comma-separated Google OAuth client ids accepted as token audience
   * (iOS client + web/server client). Empty → Google sign-in is off.
   */
  @IsOptional()
  @IsString()
  GOOGLE_CLIENT_IDS?: string;

  /**
   * Sign in with Apple key (Apple Developer → Keys). Needed to revoke Apple
   * tokens when an account is deleted; sign-in itself works without it.
   */
  @IsOptional()
  @IsString()
  APPLE_TEAM_ID?: string;

  @IsOptional()
  @IsString()
  APPLE_KEY_ID?: string;

  /** Contents of the .p8 file; "\n" escapes are accepted. */
  @IsOptional()
  @IsString()
  APPLE_PRIVATE_KEY?: string;

  /**
   * Firebase service account for push: a file path or the JSON itself.
   * Missing file → push notifications are off.
   */
  @IsString()
  FIREBASE_SERVICE_ACCOUNT = 'firebase-service-account.json';

  /** Google AI Studio key. Set → horoscopes are written by Gemini. */
  @IsOptional()
  @IsString()
  GEMINI_API_KEY?: string;

  @IsString()
  GEMINI_MODEL = 'gemini-3.5-flash-lite';

  /** Used when the main model is busy or slow. Empty → no fallback. */
  @IsOptional()
  @IsString()
  GEMINI_FALLBACK_MODEL?: string = 'gemini-3.5-flash';

  /**
   * Development only: accept rewarded-ad views reported by the app (test ad
   * units never call AdMob's server-side verification). Ignored in
   * production.
   */
  @IsOptional()
  @IsString()
  ADS_TRUST_CLIENT?: string;
}

export function validateEnv(config: Record<string, unknown>): Env {
  const env = plainToInstance(Env, config, { enableImplicitConversion: true });
  const errors = validateSync(env, { skipMissingProperties: false });
  if (errors.length > 0) {
    const details = errors
      .map(
        (e) =>
          `${e.property}: ${Object.values(e.constraints ?? {}).join(', ')}`,
      )
      .join('\n');
    throw new Error(`Invalid environment:\n${details}`);
  }
  return env;
}
