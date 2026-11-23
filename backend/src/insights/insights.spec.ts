import { AstroService } from '../astro/astro.service.js';
import { warmTargets } from '../horoscopes/horoscope.warmer.js';
import {
  compatibilityPrompt,
  dreamPrompt,
  natalPrompt,
  numerologyPrompt,
  validateInsight,
} from './insight.writers.js';

const good = (body: string) => ({
  title: 'Başlıq',
  summary: body,
  sections: [1, 2, 3].map((n) => ({ heading: `Hissə ${n}`, body })),
  advice: body,
});

describe('AI insight checks', () => {
  const az = 'Bu yuxu sənin daxili dəyişikliyini əks etdirə bilər.';

  it('accepts a well-formed answer and rejects broken structure', () => {
    const spec = dreamPrompt('Uçurdum və qorxmadım, hər şey sakit idi.', 'az');
    expect(validateInsight(good(az), 'az', spec)).toEqual([]);
    expect(validateInsight({ ...good(az), sections: [] }, 'az', spec)).toEqual([
      'sections must be 3–5 items with a heading and a body',
    ]);
    expect(validateInsight('text', 'az', spec)).toHaveLength(1);
  });

  it('checks language and informal address', () => {
    const spec = numerologyPrompt(6, 3, 9, 'az');
    expect(
      validateInsight(good('This is English text only.'), 'az', spec),
    ).toContain('text is not in Azerbaijani');
    expect(
      validateInsight(good('Sizin üçün bu il dəyişiklik ilidir.'), 'az', spec),
    ).toContain('addresses the reader formally (siz); use sən');
  });

  it('lets a dream mention a year, but nothing else', () => {
    const year = 'Bu yuxu 2019-cu ildəki hissləri xatırladır, sən dəyişirsən.';
    expect(validateInsight(good(year), 'az', dreamPrompt(year, 'az'))).toEqual(
      [],
    );
    expect(
      validateInsight(good(year), 'az', numerologyPrompt(6, 3, 9, 'az')),
    ).toContain('contains a year; do not write dates');
  });

  it('keeps the dream inside markers and grounds the others in facts', () => {
    expect(dreamPrompt('Bir quş gördüm.', 'en').prompt).toContain(
      '<<<\nBir quş gördüm.\n>>>',
    );
    const compat = compatibilityPrompt('leo', 'scorpio', 'love', 'en').prompt;
    expect(compat).toContain('Leo (fire, fixed)');
    expect(compat).toContain('Scorpio (water, fixed)');
    expect(compat).toContain('square');
    expect(numerologyPrompt(22, 3, 9, 'en').prompt).toContain(
      'Life path number: 22 — master number',
    );
  });

  it('rejects a natal reading that moves a planet to another sign', () => {
    const chart = new AstroService(null as never).natal({
      birthDate: '1997-11-14',
    });
    const spec = natalPrompt(chart, 'en');
    const sun = chart.planets.find((p) => p.planet === 'sun')!;
    expect(sun.sign).toBe('scorpio');
    expect(spec.prompt).toContain('- Sun: Scorpio');
    expect(spec.prompt).toContain('no ascendant and no houses');
    const wrong = good('Your Sun in Leo makes you shine at every gathering.');
    expect(validateInsight(wrong, 'en', spec).join()).toContain(
      'puts Sun in leo',
    );
  });
});

describe('horoscope warm-up targets', () => {
  it('covers today, tomorrow, this week and this month', () => {
    const t = warmTargets(new Date('2026-11-18T12:00:00Z')); // a Wednesday
    expect(t.map((x) => x.period)).toEqual(['day', 'day', 'week', 'month']);
  });

  it('adds next week on Sunday and next month on its last day', () => {
    const sunday = warmTargets(new Date('2026-11-22T12:00:00Z'));
    expect(sunday.filter((x) => x.period === 'week')).toHaveLength(2);
    const lastDay = warmTargets(new Date('2026-11-30T12:00:00Z'));
    expect(lastDay.filter((x) => x.period === 'month')).toHaveLength(2);
  });
});
