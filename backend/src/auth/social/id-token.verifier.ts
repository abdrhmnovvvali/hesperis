import {
  Injectable,
  Logger,
  ServiceUnavailableException,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { createHash, timingSafeEqual } from 'node:crypto';
import { createRemoteJWKSet, jwtVerify, type JWTVerifyGetKey } from 'jose';
import type { Env } from '../../config/env.validation.js';
import { AuthProvider } from '../../generated/prisma/enums.js';

export interface VerifiedIdentity {
  provider: AuthProvider;
  /** Stable provider user id (`sub`). */
  subject: string;
  email?: string;
}

const ISSUERS: Record<AuthProvider, string[]> = {
  apple: ['https://appleid.apple.com'],
  google: ['https://accounts.google.com', 'accounts.google.com'],
};

const JWKS_URLS: Record<AuthProvider, string> = {
  apple: 'https://appleid.apple.com/auth/keys',
  google: 'https://www.googleapis.com/oauth2/v3/certs',
};

const list = (value?: string): string[] =>
  (value ?? '')
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean);

const sha256Hex = (value: string): string =>
  createHash('sha256').update(value).digest('hex');

const sameString = (a: string, b: string): boolean => {
  const x = Buffer.from(a);
  const y = Buffer.from(b);
  return x.length === y.length && timingSafeEqual(x, y);
};

/**
 * Verifies Apple / Google identity tokens (OIDC JWTs) against the
 * providers' published keys: signature, issuer, audience (our client ids),
 * expiry and, when the app used one, the nonce.
 */
@Injectable()
export class IdTokenVerifier {
  private readonly audiences: Record<AuthProvider, string[]>;
  private readonly logger = new Logger(IdTokenVerifier.name);
  private readonly keySets = new Map<AuthProvider, JWTVerifyGetKey>();

  constructor(config: ConfigService<Env, true>) {
    this.audiences = {
      apple: list(config.get('APPLE_CLIENT_IDS', { infer: true })),
      google: list(config.get('GOOGLE_CLIENT_IDS', { infer: true })),
    };
  }

  isEnabled(provider: AuthProvider): boolean {
    return this.audiences[provider].length > 0;
  }

  /**
   * @param nonce The raw nonce the app generated. Apple tokens carry its
   *   SHA-256 (the app hashes it before the request); Google tokens carry it
   *   as is. Required for Apple.
   */
  async verify(
    provider: AuthProvider,
    idToken: string,
    nonce?: string,
  ): Promise<VerifiedIdentity> {
    if (!this.isEnabled(provider)) {
      throw new ServiceUnavailableException(
        `${provider} sign-in is not configured`,
      );
    }
    let payload: Record<string, unknown>;
    try {
      ({ payload } = await jwtVerify(idToken, this.keys(provider), {
        issuer: ISSUERS[provider],
        audience: this.audiences[provider],
        algorithms: ['RS256'],
        clockTolerance: 60,
      }));
    } catch (err) {
      this.logger.warn(`Rejected ${provider} identity token: ${String(err)}`);
      throw new UnauthorizedException('Invalid identity token');
    }

    const subject = payload.sub;
    if (typeof subject !== 'string' || !subject) {
      throw new UnauthorizedException('Invalid identity token');
    }
    this.checkNonce(provider, payload.nonce, nonce);

    const email = typeof payload.email === 'string' ? payload.email : undefined;
    // Apple sends booleans as strings ("true").
    const verified =
      payload.email_verified === true || payload.email_verified === 'true';
    return { provider, subject, email: email && verified ? email : undefined };
  }

  private checkNonce(
    provider: AuthProvider,
    claim: unknown,
    nonce?: string,
  ): void {
    if (provider === AuthProvider.apple && !nonce) {
      throw new UnauthorizedException('Nonce required');
    }
    // Google's iOS SDK puts its own nonce in the token when the app passes
    // none, so a Google nonce is only checked when the app sent one.
    if (
      nonce === undefined &&
      (claim === undefined || provider === AuthProvider.google)
    ) {
      return;
    }
    if (typeof claim !== 'string' || nonce === undefined) {
      throw new UnauthorizedException('Nonce mismatch');
    }
    const expected = provider === AuthProvider.apple ? sha256Hex(nonce) : nonce;
    if (!sameString(claim, expected))
      throw new UnauthorizedException('Nonce mismatch');
  }

  /** Key resolver per provider; overridden in tests with local keys. */
  protected keys(provider: AuthProvider): JWTVerifyGetKey {
    let set = this.keySets.get(provider);
    if (!set) {
      set = createRemoteJWKSet(new URL(JWKS_URLS[provider]), {
        cacheMaxAge: 6 * 60 * 60 * 1000,
      });
      this.keySets.set(provider, set);
    }
    return set;
  }
}
