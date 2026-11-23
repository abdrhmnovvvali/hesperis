import { createHash } from 'node:crypto';
import type { ConfigService } from '@nestjs/config';
import {
  createLocalJWKSet,
  exportJWK,
  generateKeyPair,
  SignJWT,
  type JWTVerifyGetKey,
} from 'jose';
import type { Env } from '../../config/env.validation.js';
import { AuthProvider } from '../../generated/prisma/enums.js';
import { IdTokenVerifier } from './id-token.verifier.js';

const APPLE_AUD = 'com.app.hesperis';
const GOOGLE_AUD = 'ios-client.apps.googleusercontent.com';

let privateKey: CryptoKey;
let jwks: JWTVerifyGetKey;
let otherKey: CryptoKey;

class LocalVerifier extends IdTokenVerifier {
  protected override keys(): JWTVerifyGetKey {
    return jwks;
  }
}

const config = (env: Partial<Env>) =>
  ({ get: (key: keyof Env) => env[key] }) as unknown as ConfigService<
    Env,
    true
  >;

const verifier = (google = GOOGLE_AUD) =>
  new LocalVerifier(
    config({ APPLE_CLIENT_IDS: APPLE_AUD, GOOGLE_CLIENT_IDS: google }),
  );

const token = (
  claims: Record<string, unknown>,
  opts: { iss?: string; aud?: string; key?: CryptoKey; exp?: string } = {},
) =>
  new SignJWT(claims)
    .setProtectedHeader({ alg: 'RS256', kid: 'k1' })
    .setIssuer(opts.iss ?? 'https://appleid.apple.com')
    .setAudience(opts.aud ?? APPLE_AUD)
    .setSubject('001234.abcd')
    .setIssuedAt()
    .setExpirationTime(opts.exp ?? '10m')
    .sign(opts.key ?? privateKey);

const sha = (s: string) => createHash('sha256').update(s).digest('hex');

beforeAll(async () => {
  const pair = await generateKeyPair('RS256');
  privateKey = pair.privateKey;
  otherKey = (await generateKeyPair('RS256')).privateKey;
  const jwk = { ...(await exportJWK(pair.publicKey)), kid: 'k1', alg: 'RS256' };
  jwks = createLocalJWKSet({ keys: [jwk] });
});

describe('IdTokenVerifier', () => {
  it('accepts an Apple token whose nonce is the SHA-256 of the raw nonce', async () => {
    const jwt = await token({
      nonce: sha('raw-nonce'),
      email: 'a@privaterelay.appleid.com',
      email_verified: 'true',
    });
    await expect(
      verifier().verify(AuthProvider.apple, jwt, 'raw-nonce'),
    ).resolves.toEqual({
      provider: 'apple',
      subject: '001234.abcd',
      email: 'a@privaterelay.appleid.com',
    });
  });

  it('requires and checks the Apple nonce', async () => {
    const jwt = await token({ nonce: sha('raw-nonce') });
    await expect(verifier().verify(AuthProvider.apple, jwt)).rejects.toThrow(
      'Nonce required',
    );
    await expect(
      verifier().verify(AuthProvider.apple, jwt, 'other'),
    ).rejects.toThrow('Nonce mismatch');
  });

  it('rejects wrong audience, issuer, signature and expired tokens', async () => {
    const v = verifier();
    const bad = [
      await token({ nonce: sha('n') }, { aud: 'com.someone.else' }),
      await token({ nonce: sha('n') }, { iss: 'https://evil.example' }),
      await token({ nonce: sha('n') }, { key: otherKey }),
      await token({ nonce: sha('n') }, { exp: '-10m' }),
    ];
    for (const jwt of bad) {
      await expect(v.verify(AuthProvider.apple, jwt, 'n')).rejects.toThrow(
        'Invalid identity token',
      );
    }
  });

  it('accepts Google tokens without a nonce and drops unverified emails', async () => {
    const jwt = await token(
      { email: 'x@gmail.com', email_verified: false },
      { iss: 'https://accounts.google.com', aud: GOOGLE_AUD },
    );
    await expect(verifier().verify(AuthProvider.google, jwt)).resolves.toEqual({
      provider: 'google',
      subject: '001234.abcd',
      email: undefined,
    });
  });

  it('ignores the nonce Google adds on its own when the app sent none', async () => {
    const jwt = await token(
      { nonce: 'sdk-generated' },
      { iss: 'https://accounts.google.com', aud: GOOGLE_AUD },
    );
    await expect(
      verifier().verify(AuthProvider.google, jwt),
    ).resolves.toMatchObject({
      provider: 'google',
    });
    await expect(
      verifier().verify(AuthProvider.google, jwt, 'other'),
    ).rejects.toThrow('Nonce mismatch');
  });

  it('reports Google as unavailable until client ids are configured', async () => {
    const jwt = await token(
      {},
      { iss: 'https://accounts.google.com', aud: GOOGLE_AUD },
    );
    const v = verifier('');
    expect(v.isEnabled(AuthProvider.google)).toBe(false);
    await expect(v.verify(AuthProvider.google, jwt)).rejects.toThrow(
      'not configured',
    );
  });
});
