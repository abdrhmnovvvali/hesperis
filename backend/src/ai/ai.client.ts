import Anthropic from '@anthropic-ai/sdk';
import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import type { Env } from '../config/env.validation.js';
import { AiBusyError, isBackground, isTransient } from './ai-jobs.js';

export interface JsonRequest {
  system: string;
  prompt: string;
  /** JSON Schema of the answer (objects, arrays, strings, numbers). */
  schema: Record<string, unknown>;
}

/** Passes over the model list for a person waiting; the pause between. */
const ROUNDS = 2;
const RETRY_PAUSE_MS = 2_000;
/** Background calls: one at a time, at most 20 a minute. */
const BACKGROUND_GAP_MS = 3_000;
/** After a rate limit (429), background work waits this long. */
const RATE_LIMIT_PAUSE_MS = 60_000;
const TIMEOUT_MS = 45_000;
const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

/**
 * Claude (Anthropic API) JSON generation with structured outputs. Models
 * are tried in order: a busy (429 / 529) or slow model hands the request
 * to the next one. Returns the parsed JSON, or null when the answer is not
 * JSON (e.g. a refusal or a cut-off answer).
 */
@Injectable()
export class AiClient {
  private readonly logger = new Logger(AiClient.name);
  private readonly client: Anthropic | null;
  private readonly models: string[];

  constructor(config: ConfigService<Env, true>) {
    const apiKey = config.get('ANTHROPIC_API_KEY', { infer: true }) ?? '';
    // Our own loop retries and falls back; the SDK makes one extra try.
    this.client = apiKey
      ? new Anthropic({ apiKey, maxRetries: 1, timeout: TIMEOUT_MS })
      : null;
    this.models = [
      config.get('AI_MODEL', { infer: true }),
      config.get('AI_FALLBACK_MODEL', { infer: true }),
    ].filter((m, i, all): m is string => !!m && all.indexOf(m) === i);
  }

  get enabled(): boolean {
    return this.client !== null;
  }

  /**
   * Background calls (see `inBackground`) are queued and paced, and pause
   * after a rate limit, so people in the app always get the quota first.
   */
  async json(request: JsonRequest): Promise<unknown> {
    if (!this.client) throw new Error('ANTHROPIC_API_KEY is not set');
    const background = isBackground();
    if (background) {
      const turn = this.backgroundQueue.then(() => this.backgroundSlot());
      this.backgroundQueue = turn.catch(() => undefined);
      await turn;
    }
    let lastError: unknown;
    // Demand spikes pass quickly: after every model was busy, one more round
    // (only for a person waiting; background work simply comes back later).
    for (let round = 0; round < (background ? 1 : ROUNDS); round++) {
      if (round) await sleep(RETRY_PAUSE_MS);
      for (const model of this.models) {
        try {
          return await this.request(this.client, model, request);
        } catch (err) {
          if (err instanceof AiBusyError && err.status === 429)
            this.rateLimitedAt = Date.now();
          if (!isTransient(err)) throw err;
          this.logger.warn(
            `${model} unavailable (${(err as Error).message}), trying the next model`,
          );
          lastError = err;
        }
      }
    }
    throw lastError;
  }

  private backgroundQueue: Promise<unknown> = Promise.resolve();
  private lastBackgroundAt = 0;
  private rateLimitedAt = 0;

  /** Waits for the background pace and any rate-limit pause. */
  private async backgroundSlot(): Promise<void> {
    for (;;) {
      const now = Date.now();
      const wait = Math.max(
        this.lastBackgroundAt + BACKGROUND_GAP_MS - now,
        this.rateLimitedAt + RATE_LIMIT_PAUSE_MS - now,
      );
      if (wait <= 0) break;
      await sleep(wait);
    }
    this.lastBackgroundAt = Date.now();
  }

  private async request(
    client: Anthropic,
    model: string,
    r: JsonRequest,
  ): Promise<unknown> {
    let response: Anthropic.Message;
    try {
      response = await client.messages.create({
        model,
        max_tokens: 8_000,
        system: r.system,
        messages: [{ role: 'user', content: r.prompt }],
        // Writing short readings needs little deliberation: keep it fast.
        output_config: {
          effort: 'low',
          format: { type: 'json_schema', schema: strictSchema(r.schema) },
        },
      });
    } catch (err) {
      if (err instanceof Anthropic.RateLimitError) throw new AiBusyError(429);
      if (err instanceof Anthropic.InternalServerError)
        throw new AiBusyError(err.status);
      if (err instanceof Anthropic.APIConnectionTimeoutError)
        throw new AiBusyError('timeout');
      if (err instanceof Anthropic.APIError)
        throw new Error(`Claude ${String(err.status)} ${err.message}`);
      throw err;
    }
    if (response.stop_reason !== 'end_turn') {
      this.logger.warn(`${model} stopped: ${String(response.stop_reason)}`);
      return null;
    }
    const raw = response.content
      .map((b) => (b.type === 'text' ? b.text : ''))
      .join('');
    try {
      return JSON.parse(raw) as unknown;
    } catch {
      return null;
    }
  }
}

/**
 * Structured outputs need every object closed (`additionalProperties:
 * false`) with all its properties required; optional answers are asked
 * for as empty strings in the prompts.
 */
export function strictSchema(schema: unknown): Record<string, unknown> {
  if (!schema || typeof schema !== 'object') return schema as never;
  const s = { ...(schema as Record<string, unknown>) };
  if (s.type === 'object' && s.properties) {
    const props = s.properties as Record<string, unknown>;
    s.properties = Object.fromEntries(
      Object.entries(props).map(([k, v]) => [k, strictSchema(v)]),
    );
    s.required = Object.keys(props);
    s.additionalProperties = false;
  }
  if (s.type === 'array' && s.items) s.items = strictSchema(s.items);
  return s;
}
