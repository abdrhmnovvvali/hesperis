import { AsyncLocalStorage } from 'node:async_hooks';

/**
 * Background AI work (writing horoscopes ahead, warming natal readings)
 * runs inside [inBackground]; the Gemini client paces it so it never uses
 * up the rate limit a person waiting in the app needs.
 */
const background = new AsyncLocalStorage<true>();

export const inBackground = <T>(fn: () => Promise<T>): Promise<T> =>
  background.run(true, fn);

export const isBackground = (): boolean => background.getStore() === true;

/** The model is busy, rate-limited or slow: worth trying again later. */
export class AiBusyError extends Error {
  constructor(readonly status: number | 'timeout') {
    super(
      status === 'timeout'
        ? 'Gemini timed out'
        : `Gemini busy (${String(status)})`,
    );
  }
}

export const isTransient = (err: unknown): boolean =>
  err instanceof AiBusyError ||
  (err instanceof Error &&
    (err.name === 'TimeoutError' || err.name === 'AbortError'));

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

/**
 * Retries [fn] while the AI is busy, with growing pauses, until
 * [deadlineMs] has passed; other errors (e.g. a rejected answer) and the
 * last busy error are thrown.
 */
export async function retryWhileBusy<T>(
  fn: () => Promise<T>,
  deadlineMs: number,
  pauses = [2_000, 4_000, 8_000, 12_000],
): Promise<T> {
  const deadline = Date.now() + deadlineMs;
  for (let attempt = 0; ; attempt++) {
    try {
      return await fn();
    } catch (err) {
      const pause = pauses[Math.min(attempt, pauses.length - 1)];
      if (!isTransient(err) || Date.now() + pause >= deadline) throw err;
      await sleep(pause);
    }
  }
}

/** Thrown by [waitAtMost] when the work is still running. */
export class StillWritingError extends Error {
  constructor() {
    super('Still being written');
  }
}

/**
 * Waits for [work] at most [ms]; then throws [StillWritingError] while the
 * work carries on, so a request never hangs past the app's timeout.
 */
export function waitAtMost<T>(work: Promise<T>, ms: number): Promise<T> {
  let timer: NodeJS.Timeout | undefined;
  const timeout = new Promise<never>((_, reject) => {
    timer = setTimeout(() => reject(new StillWritingError()), ms);
    timer.unref();
  });
  return Promise.race([work, timeout]).finally(() => clearTimeout(timer));
}
