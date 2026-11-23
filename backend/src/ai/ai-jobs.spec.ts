import {
  AiBusyError,
  inBackground,
  isBackground,
  retryWhileBusy,
  StillWritingError,
  waitAtMost,
} from './ai-jobs.js';

describe('AI job helpers', () => {
  it('retries while the AI is busy, then succeeds', async () => {
    let calls = 0;
    const result = await retryWhileBusy(
      () => {
        calls++;
        return calls < 3
          ? Promise.reject(new AiBusyError(429))
          : Promise.resolve('ok');
      },
      5_000,
      [1, 1],
    );
    expect(result).toBe('ok');
    expect(calls).toBe(3);
  });

  it('does not retry a rejected answer, and gives up at the deadline', async () => {
    let calls = 0;
    await expect(
      retryWhileBusy(() => {
        calls++;
        return Promise.reject(new Error('AI insight rejected'));
      }, 5_000),
    ).rejects.toThrow('rejected');
    expect(calls).toBe(1);

    await expect(
      retryWhileBusy(() => Promise.reject(new AiBusyError(503)), 50, [100]),
    ).rejects.toBeInstanceOf(AiBusyError);
  });

  it('answers "still writing" instead of hanging', async () => {
    const slow = new Promise((r) => setTimeout(() => r('late'), 200));
    await expect(waitAtMost(slow, 10)).rejects.toBeInstanceOf(
      StillWritingError,
    );
    await expect(slow).resolves.toBe('late');
    await expect(waitAtMost(Promise.resolve(1), 10)).resolves.toBe(1);
  });

  it('marks background work, including across awaits', async () => {
    expect(isBackground()).toBe(false);
    const seen = await inBackground(async () => {
      await new Promise((r) => setTimeout(r, 1));
      return isBackground();
    });
    expect(seen).toBe(true);
    expect(isBackground()).toBe(false);
  });
});
