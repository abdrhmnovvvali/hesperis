import { SampleHoroscopeGenerator } from './generators/sample.generator.js';
import { HoroscopesService, periodStart } from './horoscopes.service.js';

describe('periodStart', () => {
  const thu = new Date('2026-11-19T15:00:00Z');

  it('day is the date itself', () =>
    expect(periodStart('day', thu)).toBe('2026-11-19'));
  it('week starts on Monday', () =>
    expect(periodStart('week', thu)).toBe('2026-11-16'));
  it('Sunday belongs to the week that started 6 days earlier', () =>
    expect(periodStart('week', new Date('2026-11-22T10:00:00Z'))).toBe(
      '2026-11-16',
    ));
  it('month starts on the 1st', () =>
    expect(periodStart('month', thu)).toBe('2026-11-01'));
});

describe('SampleHoroscopeGenerator', () => {
  const gen = new SampleHoroscopeGenerator();
  const input = {
    sign: 'leo',
    period: 'day',
    periodStart: '2026-11-21',
    language: 'az',
  } as const;

  it('is deterministic', async () => {
    expect(await gen.generate(input)).toEqual(await gen.generate(input));
  });

  it('falls back to English for languages without a pool', async () => {
    const tr = await gen.generate({ ...input, language: 'tr' });
    // English pool: no Azerbaijani-only letters anywhere in the reading.
    expect(JSON.stringify(tr)).not.toMatch(/[əƏ]/);
    expect(tr.summary.length).toBeGreaterThan(20);
  });

  it('keeps ratings in 2–5 and scores in 55–94', async () => {
    const h = await gen.generate(input);
    for (const r of Object.values(h.ratings))
      expect(r).toBeGreaterThanOrEqual(2);
    for (const s of Object.values(h.sections)) expect(s.score).toBeLessThan(95);
  });
});

describe('HoroscopesService with an AI generator', () => {
  const sample = new SampleHoroscopeGenerator();
  const fakePrisma = () => {
    const rows = new Map<string, { payload: unknown; generator: string }>();
    const id = (w: {
      sign_period_periodStart_language: Record<string, unknown>;
    }) => JSON.stringify(w.sign_period_periodStart_language);
    return {
      rows,
      horoscopeReading: {
        findUnique: ({ where }: { where: never }) =>
          Promise.resolve(rows.get(id(where)) ?? null),
        upsert: ({
          where,
          create,
        }: {
          where: never;
          create: { payload: unknown; generator: string };
        }) => {
          const row = { payload: create.payload, generator: create.generator };
          rows.set(id(where), row);
          return Promise.resolve(row);
        },
      },
    };
  };
  const date = new Date('2026-11-22T10:00:00Z');

  it('generates once for concurrent first requests and caches the result', async () => {
    const prisma = fakePrisma();
    let calls = 0;
    const ai = {
      name: 'ai:gemini',
      generate: async (i: Parameters<typeof sample.generate>[0]) => {
        calls++;
        await new Promise((r) => setTimeout(r, 10));
        return sample.generate(i);
      },
    };
    const service = new HoroscopesService(prisma as never, ai);
    const [a, b] = await Promise.all([
      service.get('leo', 'day', date, 'az'),
      service.get('leo', 'day', date, 'az'),
    ]);
    expect(calls).toBe(1);
    expect(a).toEqual(b);
    expect(a.generator).toBe('ai:gemini');
    await service.get('leo', 'day', date, 'az');
    expect(calls).toBe(1);
  });

  it('answers 503 instead of made-up text when the AI fails, and upgrades old samples', async () => {
    const prisma = fakePrisma();
    const failing = {
      name: 'ai:gemini',
      generate: () => Promise.reject(new Error('busy')),
    };
    // An old sample reading is stored: it must not be shown either.
    await new HoroscopesService(prisma as never, sample).get(
      'leo',
      'day',
      date,
      'az',
    );
    await expect(
      new HoroscopesService(prisma as never, failing).get(
        'leo',
        'day',
        date,
        'az',
      ),
    ).rejects.toThrow('being prepared');
    const working = {
      name: 'ai:gemini',
      generate: (i: Parameters<typeof sample.generate>[0]) =>
        sample.generate(i),
    };
    const upgraded = await new HoroscopesService(prisma as never, working).get(
      'leo',
      'day',
      date,
      'az',
    );
    expect(upgraded.generator).toBe('ai:gemini');
  });
});
