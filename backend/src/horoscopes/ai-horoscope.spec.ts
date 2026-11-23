import { falseClaims } from './claims.js';
import {
  areaScores,
  horoscopeFacts,
  houseFrom,
  periodEnd,
  stars,
} from './facts.js';
import { validate } from './generators/gemini.generator.js';

// 22 Nov 2026 for Scorpio: Sun enters Sagittarius (house 2), Moon in Taurus,
// Mercury in Scorpio, Venus in Libra, Mars + Jupiter in Leo, Saturn and
// Neptune retrograde in Aries, Uranus retrograde in Gemini.
const facts = horoscopeFacts('scorpio', 'day', '2026-11-22');

describe('horoscope facts', () => {
  const where = (p: string) => facts.planets.find((x) => x.planet === p)!;

  it('places planets in solar houses counted from the sign', () => {
    expect(houseFrom('scorpio', 'scorpio')).toBe(1);
    expect(houseFrom('scorpio', 'sagittarius')).toBe(2);
    expect(houseFrom('scorpio', 'libra')).toBe(12);
    expect(where('sun')).toMatchObject({ sign: 'sagittarius', house: 2 });
    expect(where('mars')).toMatchObject({ sign: 'leo', house: 10 });
    expect(where('jupiter')).toMatchObject({ sign: 'leo', house: 10 });
    expect(where('saturn').retrograde).toBe(true);
    expect(facts.aspects).toContainEqual({
      a: 'mars',
      b: 'jupiter',
      type: 'conjunction',
    });
    expect(facts.events).toContainEqual(
      expect.objectContaining({
        type: 'ingress',
        planet: 'sun',
        sign: 'sagittarius',
        house: 2,
      }),
    );
  });

  it('covers whole weeks and months, without daily Moon sign changes', () => {
    expect(periodEnd('week', '2026-11-16')).toBe('2026-11-22');
    expect(periodEnd('month', '2026-02-01')).toBe('2026-02-28');
    const month = horoscopeFacts('leo', 'month', '2026-11-01');
    expect(month.events.some((e) => e.type === 'fullMoon')).toBe(true);
    expect(
      month.events.some((e) => e.planet === 'moon' && e.type === 'ingress'),
    ).toBe(false);
  });

  it('scores areas deterministically within range', () => {
    const scores = areaScores(facts);
    expect(areaScores(facts)).toEqual(scores);
    for (const v of Object.values(scores)) {
      expect(v).toBeGreaterThanOrEqual(55);
      expect(v).toBeLessThanOrEqual(94);
    }
    expect([stars(55), stars(72), stars(79), stars(94)]).toEqual([2, 3, 4, 5]);
  });
});

describe('false claim detection', () => {
  const check = (text: string, lang: 'az' | 'en' | 'ru' | 'tr' = 'az') =>
    falseClaims(text, facts, lang);

  it('accepts true statements in every language', () => {
    expect(
      check(
        'Mars və Yupiter Şir bürcündə birləşir. Saturn retroqraddır. Venera Tərəzidə, Merkuri isə Əqrəbdə.',
      ),
    ).toEqual([]);
    expect(
      check(
        'Венера в Весах, Марс во Льве. Ретроградный Сатурн просит пауз.',
        'ru',
      ),
    ).toEqual([]);
    expect(
      check("Güneş'in Yay burcuna geçişi; Mars Aslan burcunda.", 'tr'),
    ).toEqual([]);
    expect(
      check('The Sun enters Sagittarius while the Moon is in Taurus.', 'en'),
    ).toEqual([]);
  });

  it('flags a planet in the wrong sign', () => {
    expect(check('Venera Oğlaqda sənə sabitlik verir.')).toContain(
      'puts Venus in capricorn, but it is in libra',
    );
    expect(check('Марс в Тельце даёт упорство.', 'ru').join()).toMatch(
      /Mars in taurus/,
    );
    expect(check('The Moon in Leo lights you up.', 'en').join()).toMatch(
      /Moon in leo/,
    );
  });

  it('flags a planet wrongly called retrograde', () => {
    expect(check('Retroqrad Merkuri ünsiyyəti çətinləşdirir.')).toContain(
      'calls Mercury retrograde, but it moves direct',
    );
    expect(check('Mars retroqrad olduğu üçün yavaşla.')).toContain(
      'calls Mars retrograde, but it moves direct',
    );
    expect(
      check('Geriləyən Merkuri sözlərini yoxlamağı xatırladır.'),
    ).toContain('calls Mercury retrograde, but it moves direct');
    expect(check('Saturn retroqrad olduğu üçün yavaşla.')).toEqual([]);
    // "retrograde" belongs to the planet after "and", not before it.
    expect(check('Əqrəbdəki Günəş və geriləyən Saturn səbir istəyir.')).toEqual(
      [],
    );
  });

  it('ignores everyday words that look like sign names', () => {
    expect(check('Mars şirin sözlərlə yox, əməllə danışır.')).toEqual([]);
  });
});

describe('AI answer validation', () => {
  const section = { headline: 'Sakit gün', body: 'Ay sənə əminlik verir.' };
  const answer = (summary: string) => ({
    summary,
    sections: {
      general: section,
      love: section,
      career: section,
      money: section,
      health: section,
    },
    dos: ['Nəfəs al', 'Yaz', 'Gəz'],
    donts: ['Tələsmə', 'Mübahisə etmə', 'Yorulma'],
    transit: { title: 'Ay Buğada', body: 'Ay sakitlik gətirir.' },
  });

  it('accepts a grounded answer in the right language', () => {
    expect(
      validate(
        answer('Bu gün Marsın enerjisi səni irəli aparır.'),
        'az',
        facts,
      ),
    ).toEqual([]);
  });

  it('rejects contradictions, wrong language, dates, formal address and broken shapes', () => {
    expect(
      validate(answer('Venera Oğlaqda güclənir.'), 'az', facts).join(),
    ).toMatch(/Venus in capricorn/);
    expect(
      validate(answer('Today is calm and clear for you.'), 'az', facts),
    ).toContain('text is not in Azerbaijani');
    expect(
      validate(answer('22 noyabr 2026 əlamətdar gündür.'), 'az', facts),
    ).toContain('contains a year; do not write dates');
    expect(
      validate(answer('Siz bu gün sakitsiniz və sizin gününüz.'), 'az', facts),
    ).toContain('addresses the reader formally (siz); use sən');
    const ru = { ...answer('Уделите время себе, ваш день спокоен.') };
    ru.sections = Object.fromEntries(
      Object.keys(ru.sections).map((k) => [
        k,
        { headline: 'Тихий день', body: 'Луна дарит тебе покой.' },
      ]),
    ) as typeof ru.sections;
    ru.transit = { title: 'Луна в Тельце', body: 'Луна приносит тебе покой.' };
    expect(validate(ru, 'ru', facts)).toContain(
      'addresses the reader formally (вы); use ты',
    );
    expect(validate({ summary: 'x' }, 'az', facts).length).toBeGreaterThan(0);
    expect(validate('not json', 'az', facts)).toEqual([
      'answer is not the requested JSON object',
    ]);
  });
});
