import { Injectable, Logger } from '@nestjs/common';
import { createPublicKey, type KeyObject, verify } from 'node:crypto';

const KEYS_URL = 'https://www.gstatic.com/admob/reward/verifier-keys.json';
const KEYS_TTL_MS = 24 * 60 * 60 * 1000;

export interface AdMobReward {
  transactionId: string;
  /** `user_id` set by the app (our user id). */
  userId: string;
  /** `custom_data` set by the app (the tarot reading id). */
  customData: string;
  adUnit: string;
}

/**
 * Verifies AdMob rewarded-ad server-side verification (SSV) callbacks:
 * the query string up to `&signature=` is signed (ECDSA / SHA-256) with
 * one of Google's published keys, chosen by `key_id`.
 *
 * Google signs the *decoded* query (Tink's RewardedAdsVerifier checks
 * `URI.getQuery()`), so `custom_data=i%3A…` is signed as `i:…`. Checking
 * only the raw text rejected every callback whose values needed encoding.
 */
@Injectable()
export class AdMobVerifier {
  private readonly logger = new Logger(AdMobVerifier.name);
  private keys = new Map<string, KeyObject>();
  private fetchedAt = 0;

  /** [rawQuery]: the query string exactly as received (without "?"). */
  async verify(rawQuery: string): Promise<AdMobReward | null> {
    const at = rawQuery.indexOf('&signature=');
    if (at < 0) return null;
    const message = rawQuery.slice(0, at);
    const params = new URLSearchParams(rawQuery);
    const signature = params.get('signature');
    const keyId = params.get('key_id');
    const transactionId = params.get('transaction_id');
    if (!signature || !keyId || !transactionId) return null;

    const key = await this.key(keyId);
    if (!key) return null;
    const sig = Buffer.from(signature, 'base64url');
    const signed = (text: string) =>
      verify('sha256', Buffer.from(text), key, sig);
    const decoded = safeDecode(message);
    const ok =
      (decoded !== null && signed(decoded)) ||
      (decoded !== message && signed(message));
    if (!ok) return null;
    return {
      transactionId,
      userId: params.get('user_id') ?? '',
      customData: params.get('custom_data') ?? '',
      adUnit: params.get('ad_unit') ?? '',
    };
  }

  private async key(keyId: string): Promise<KeyObject | undefined> {
    if (!this.keys.has(keyId) || Date.now() - this.fetchedAt > KEYS_TTL_MS) {
      await this.refresh();
    }
    return this.keys.get(keyId);
  }

  private async refresh(): Promise<void> {
    try {
      const res = await fetch(KEYS_URL, {
        signal: AbortSignal.timeout(10_000),
      });
      const body = (await res.json()) as {
        keys: { keyId: number | string; pem: string }[];
      };
      this.keys = new Map(
        body.keys.map((k) => [String(k.keyId), createPublicKey(k.pem)]),
      );
      this.fetchedAt = Date.now();
    } catch (err) {
      this.logger.warn(`AdMob verifier keys unavailable: ${String(err)}`);
    }
  }

  /** Tests: use these keys instead of Google's. */
  setKeysForTesting(keys: Map<string, KeyObject>): void {
    this.keys = keys;
    this.fetchedAt = Date.now();
  }
}

/** `decodeURIComponent` without throwing on a malformed escape. */
function safeDecode(text: string): string | null {
  try {
    return decodeURIComponent(text);
  } catch {
    return null;
  }
}
