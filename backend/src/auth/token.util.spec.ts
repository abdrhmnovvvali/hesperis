import { hashToken, newRefreshToken } from './token.util.js';

describe('refresh tokens', () => {
  it('are long, URL-safe and unique', () => {
    const a = newRefreshToken();
    expect(a).toMatch(/^[A-Za-z0-9_-]{64}$/);
    expect(newRefreshToken()).not.toBe(a);
  });

  it('hash deterministically and never equal the raw token', () => {
    const t = newRefreshToken();
    expect(hashToken(t)).toBe(hashToken(t));
    expect(hashToken(t)).not.toBe(t);
    expect(hashToken(t)).toHaveLength(64);
  });
});
