import { createHash, randomBytes } from 'node:crypto';

/** 384-bit opaque refresh token, URL-safe. */
export const newRefreshToken = (): string =>
  randomBytes(48).toString('base64url');

/** Only this hash is stored, so a database leak can't be replayed. */
export const hashToken = (token: string): string =>
  createHash('sha256').update(token).digest('hex');
