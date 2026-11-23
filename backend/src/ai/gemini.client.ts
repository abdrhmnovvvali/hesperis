import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import type { Env } from '../config/env.validation.js';

const API = 'https://generativelanguage.googleapis.com/v1beta/models';

class BusyError extends Error {
  constructor(status: number) {
    super(`Gemini busy (${status})`);
  }
}

export interface JsonRequest {
  system: string;
  prompt: string;
  /** Gemini `responseSchema` (OpenAPI subset). */
  schema: Record<string, unknown>;
  temperature?: number;
}

/** Passes over the model list; the pause between them. */
const ROUNDS = 2;
const RETRY_PAUSE_MS = 2_000;
const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

/**
 * Gemini (Google AI Studio) JSON generation. Models are tried in order:
 * a busy (429 / 503) or slow model hands the request to the next one.
 * Returns the parsed JSON, or null when the model answered something else.
 */
@Injectable()
export class GeminiClient {
  private readonly logger = new Logger(GeminiClient.name);
  private readonly apiKey: string;
  private readonly models: string[];

  constructor(config: ConfigService<Env, true>) {
    this.apiKey = config.get('GEMINI_API_KEY', { infer: true }) ?? '';
    this.models = [
      config.get('GEMINI_MODEL', { infer: true }),
      config.get('GEMINI_FALLBACK_MODEL', { infer: true }),
    ].filter((m, i, all): m is string => !!m && all.indexOf(m) === i);
  }

  get enabled(): boolean {
    return !!this.apiKey;
  }

  async json(request: JsonRequest): Promise<unknown> {
    if (!this.enabled) throw new Error('GEMINI_API_KEY is not set');
    let lastError: unknown;
    // Demand spikes pass quickly: after every model was busy, one more round.
    for (let round = 0; round < ROUNDS; round++) {
      if (round) await sleep(RETRY_PAUSE_MS);
      for (const model of this.models) {
        try {
          return await this.request(model, request);
        } catch (err) {
          const transient =
            err instanceof BusyError ||
            (err instanceof Error &&
              (err.name === 'TimeoutError' || err.name === 'AbortError'));
          if (!transient) throw err;
          this.logger.warn(
            `${model} unavailable (${(err as Error).message}), trying the next model`,
          );
          lastError = err;
        }
      }
    }
    throw lastError;
  }

  private async request(model: string, r: JsonRequest): Promise<unknown> {
    const res = await fetch(`${API}/${model}:generateContent`, {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        'x-goog-api-key': this.apiKey,
      },
      body: JSON.stringify({
        systemInstruction: { parts: [{ text: r.system }] },
        contents: [{ role: 'user', parts: [{ text: r.prompt }] }],
        generationConfig: {
          temperature: r.temperature ?? 0.6,
          responseMimeType: 'application/json',
          responseSchema: r.schema,
        },
      }),
      signal: AbortSignal.timeout(25_000),
    });
    const body = (await res.json()) as {
      candidates?: { content?: { parts?: { text?: string }[] } }[];
      error?: { status?: string };
    };
    if (res.status === 429 || res.status === 503)
      throw new BusyError(res.status);
    if (!res.ok)
      throw new Error(
        `Gemini ${res.status} ${body.error?.status ?? ''}`.trim(),
      );
    const raw =
      body.candidates?.[0]?.content?.parts?.map((p) => p.text ?? '').join('') ??
      '';
    try {
      return JSON.parse(raw) as unknown;
    } catch {
      return null;
    }
  }
}
