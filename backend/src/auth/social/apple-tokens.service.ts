import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { importPKCS8, SignJWT } from 'jose';
import type { Env } from '../../config/env.validation.js';

const APPLE = 'https://appleid.apple.com';

/**
 * Apple's server-to-server token API. Apps offering Sign in with Apple must
 * revoke the user's Apple tokens when the account is deleted, which needs a
 * refresh token obtained from the one-time authorization code at sign-in.
 * Everything here is best effort and a no-op until the key is configured.
 */
@Injectable()
export class AppleTokenService {
  private readonly logger = new Logger(AppleTokenService.name);
  private readonly teamId?: string;
  private readonly keyId?: string;
  private readonly privateKey?: string;
  private readonly clientId: string;

  constructor(config: ConfigService<Env, true>) {
    this.teamId = config.get('APPLE_TEAM_ID', { infer: true }) || undefined;
    this.keyId = config.get('APPLE_KEY_ID', { infer: true }) || undefined;
    this.privateKey =
      config.get('APPLE_PRIVATE_KEY', { infer: true })?.replace(/\\n/g, '\n') ||
      undefined;
    this.clientId = config
      .get('APPLE_CLIENT_IDS', { infer: true })
      .split(',')[0]
      .trim();
  }

  get enabled(): boolean {
    return !!(this.teamId && this.keyId && this.privateKey);
  }

  /** Exchanges the app's authorization code for a refresh token. */
  async exchangeCode(code: string): Promise<string | null> {
    if (!this.enabled) return null;
    try {
      const res = await this.post('/auth/token', {
        grant_type: 'authorization_code',
        code,
      });
      const body = (await res.json()) as {
        refresh_token?: string;
        error?: string;
      };
      if (!res.ok || !body.refresh_token) {
        this.logger.warn(
          `Apple code exchange failed: ${body.error ?? res.status}`,
        );
        return null;
      }
      return body.refresh_token;
    } catch (err) {
      this.logger.warn(`Apple code exchange failed: ${String(err)}`);
      return null;
    }
  }

  async revoke(refreshToken: string): Promise<void> {
    if (!this.enabled) return;
    try {
      const res = await this.post('/auth/revoke', {
        token: refreshToken,
        token_type_hint: 'refresh_token',
      });
      if (!res.ok) this.logger.warn(`Apple token revoke failed: ${res.status}`);
    } catch (err) {
      this.logger.warn(`Apple token revoke failed: ${String(err)}`);
    }
  }

  private async post(
    path: string,
    params: Record<string, string>,
  ): Promise<Response> {
    return fetch(`${APPLE}${path}`, {
      method: 'POST',
      headers: { 'content-type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({
        client_id: this.clientId,
        client_secret: await this.clientSecret(),
        ...params,
      }),
      signal: AbortSignal.timeout(10_000),
    });
  }

  /** ES256 JWT signed with the Sign in with Apple key (valid 5 minutes). */
  private async clientSecret(): Promise<string> {
    const key = await importPKCS8(this.privateKey!, 'ES256');
    return new SignJWT({})
      .setProtectedHeader({ alg: 'ES256', kid: this.keyId! })
      .setIssuer(this.teamId!)
      .setSubject(this.clientId)
      .setAudience(APPLE)
      .setIssuedAt()
      .setExpirationTime('5m')
      .sign(key);
  }
}
