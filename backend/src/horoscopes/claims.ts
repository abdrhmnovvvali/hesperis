import { PLANETS, type Planet, type Sign } from '../astro/astro.math.js';
import {
  type Language,
  PLANET_NAMES,
  PLANET_STEMS,
} from '../common/astro-names.js';
import type { HoroscopeFacts } from './facts.js';

/**
 * Catches the two ways a horoscope can contradict the sky: calling a planet
 * retrograde when it isn't, and putting a planet in the wrong sign. Only
 * looks at a planet name and the words right after (or before) it, so a
 * sentence about two planets isn't misread.
 */

const L = '\\p{L}';
/** "and" ends a phrase too: "the Sun and retrograde Mercury". */
const AND = '(?:və|и|ve|and)(?!\\p{L})';
/**
 * Up to [n] whole words in between, separated by spaces only: a comma, a
 * full stop or "and" ends the phrase, so "Venus in Libra, Mercury in
 * Scorpio" pairs each planet with its own sign.
 */
const gap = (n: number) => `(?:\\s+(?!${AND})${L}+){0,${n}}\\s+`;
/** A word with any case ending, Turkish apostrophe included ("Güneş'in"). */
const word = (stem: string) => `(?:^|[^\\p{L}])${stem}${L}*(?:['’]${L}+)?`;

/** Word starts for Sun and Moon (others come from PLANET_STEMS). */
const LIGHT_STEMS: Partial<
  Record<Planet, Partial<Record<Language, string[]>>>
> = {
  sun: { az: ['günəş'], en: ['sun'], ru: ['солнц'], tr: ['güneş'] },
  // "Ay" is also an ordinary word in Azerbaijani / Turkish: not checked.
  moon: { en: ['moon'], ru: ['лун'] },
};

/** "Retrograde" and its everyday synonyms, as a regex alternation. */
const RETRO: Record<Language, string> = {
  az: '(?:retroqrad|geriləy|geri hərəkət)',
  en: '(?:retrograde|backward)',
  ru: '(?:ретроград|попятн)',
  tr: '(?:retro|geri hareket)',
};

/**
 * Sign names as they appear in running text. Names that are also common
 * words ("qız" girl, "şirin" sweet, "yay" summer, "balık" fish) only
 * count when followed by the word for "sign".
 */
const SIGN_PATTERNS: Record<Language, Record<Sign, string>> = {
  az: {
    aries: 'qoç',
    taurus: 'buğa',
    gemini: 'əkizlər',
    cancer: 'xərçəng',
    leo: 'şir[^\\s]*\\s+bürc',
    virgo: 'qız[^\\s]*\\s+bürc',
    libra: 'tərəzi',
    scorpio: 'əqrəb',
    sagittarius: 'oxatan',
    capricorn: 'oğlaq',
    aquarius: 'dolça',
    pisces: 'balıqlar',
  },
  en: {
    aries: 'aries',
    taurus: 'taurus',
    gemini: 'gemini',
    cancer: 'cancer',
    leo: 'leo(?!\\p{L})',
    virgo: 'virgo',
    libra: 'libra',
    scorpio: 'scorpio',
    sagittarius: 'sagittarius',
    capricorn: 'capricorn',
    aquarius: 'aquarius',
    pisces: 'pisces',
  },
  ru: {
    aries: '(?:овн|овен)',
    taurus: '(?:тельц|телец)',
    gemini: 'близнец',
    cancer: 'рак(?:е|а|у)?(?!\\p{L})',
    leo: '(?:льв|лев(?!\\p{L}))',
    virgo: 'дев(?:а|е|ы|у)(?!\\p{L})',
    libra: 'вес(?:ы|ах|ам)(?!\\p{L})',
    scorpio: 'скорпион',
    sagittarius: 'стрел(?:ьц|ец)',
    capricorn: 'козерог',
    aquarius: 'водоле',
    pisces: 'рыб(?:ы|ах|ам)(?!\\p{L})',
  },
  tr: {
    aries: 'koç',
    taurus: 'boğa',
    gemini: 'ikizler',
    cancer: 'yengeç',
    leo: 'aslan',
    virgo: 'başak',
    libra: 'terazi',
    scorpio: 'akrep',
    sagittarius: 'yay[^\\s]*\\s+burc',
    capricorn: 'oğlak',
    aquarius: 'kova',
    pisces: 'balık[^\\s]*\\s+burc',
  },
};

function stemsFor(planet: Planet, language: Language): string[] {
  const light = LIGHT_STEMS[planet];
  if (light) return light[language] ?? [];
  return PLANET_STEMS[planet] ?? [];
}

/** Signs a planet may truthfully be said to be in during the period. */
function validSigns(facts: HoroscopeFacts, planet: Planet): Set<Sign> {
  const signs = new Set<Sign>();
  const at = facts.planets.find((p) => p.planet === planet);
  if (at) signs.add(at.sign);
  for (const e of facts.events)
    if (e.planet === planet && e.type === 'ingress') signs.add(e.sign);
  return signs;
}

function isRetrograde(facts: HoroscopeFacts, planet: Planet): boolean {
  if (facts.planets.find((p) => p.planet === planet)?.retrograde) return true;
  return facts.events.some(
    (e) =>
      e.planet === planet &&
      (e.type === 'stationRetrograde' || e.type === 'stationDirect'),
  );
}

export function falseClaims(
  text: string,
  facts: HoroscopeFacts,
  language: Language,
): string[] {
  const lower = text.toLocaleLowerCase(language);
  const problems: string[] = [];
  const retro = RETRO[language];

  for (const planet of PLANETS) {
    // The Moon changes sign every 2–3 days: only checked for a single day.
    if (planet === 'moon' && facts.period !== 'day') continue;
    const name = PLANET_NAMES[planet].en;
    for (const stem of stemsFor(planet, language)) {
      const p = word(stem);

      if (
        !isRetrograde(facts, planet) &&
        (new RegExp(`${p}${gap(2)}${retro}`, 'u').test(lower) ||
          new RegExp(`${retro}${L}*${gap(1)}${stem}`, 'u').test(lower))
      ) {
        problems.push(`calls ${name} retrograde, but it moves direct`);
      }

      const valid = validSigns(facts, planet);
      for (const [sign, pattern] of Object.entries(SIGN_PATTERNS[language]) as [
        Sign,
        string,
      ][]) {
        if (valid.has(sign)) continue;
        if (new RegExp(`${p}${gap(2)}${pattern}`, 'u').test(lower)) {
          problems.push(
            `puts ${name} in ${sign}, but it is in ${[...valid].join(' / ')}`,
          );
        }
      }
    }
  }
  return [...new Set(problems)];
}
