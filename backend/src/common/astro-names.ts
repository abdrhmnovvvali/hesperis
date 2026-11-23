import type { Planet, Sign } from '../astro/astro.math.js';

export const LANGUAGES = ['az', 'en', 'ru', 'tr'] as const;
export type Language = (typeof LANGUAGES)[number];
export type Texts = Record<Language, string>;

export const asLanguage = (language: string): Language =>
  (LANGUAGES as readonly string[]).includes(language)
    ? (language as Language)
    : 'az';

export const LANGUAGE_NAMES: Record<Language, string> = {
  az: 'Azerbaijani',
  en: 'English',
  ru: 'Russian',
  tr: 'Turkish',
};

export const SIGN_NAMES: Record<Sign, Texts> = {
  aries: { az: 'Qoç', en: 'Aries', ru: 'Овен', tr: 'Koç' },
  taurus: { az: 'Buğa', en: 'Taurus', ru: 'Телец', tr: 'Boğa' },
  gemini: { az: 'Əkizlər', en: 'Gemini', ru: 'Близнецы', tr: 'İkizler' },
  cancer: { az: 'Xərçəng', en: 'Cancer', ru: 'Рак', tr: 'Yengeç' },
  leo: { az: 'Şir', en: 'Leo', ru: 'Лев', tr: 'Aslan' },
  virgo: { az: 'Qız', en: 'Virgo', ru: 'Дева', tr: 'Başak' },
  libra: { az: 'Tərəzi', en: 'Libra', ru: 'Весы', tr: 'Terazi' },
  scorpio: { az: 'Əqrəb', en: 'Scorpio', ru: 'Скорпион', tr: 'Akrep' },
  sagittarius: { az: 'Oxatan', en: 'Sagittarius', ru: 'Стрелец', tr: 'Yay' },
  capricorn: { az: 'Oğlaq', en: 'Capricorn', ru: 'Козерог', tr: 'Oğlak' },
  aquarius: { az: 'Dolça', en: 'Aquarius', ru: 'Водолей', tr: 'Kova' },
  pisces: { az: 'Balıqlar', en: 'Pisces', ru: 'Рыбы', tr: 'Balık' },
};

export const PLANET_NAMES: Record<Planet, Texts> = {
  sun: { az: 'Günəş', en: 'Sun', ru: 'Солнце', tr: 'Güneş' },
  moon: { az: 'Ay', en: 'Moon', ru: 'Луна', tr: 'Ay' },
  mercury: { az: 'Merkuri', en: 'Mercury', ru: 'Меркурий', tr: 'Merkür' },
  venus: { az: 'Venera', en: 'Venus', ru: 'Венера', tr: 'Venüs' },
  mars: { az: 'Mars', en: 'Mars', ru: 'Марс', tr: 'Mars' },
  jupiter: { az: 'Yupiter', en: 'Jupiter', ru: 'Юпитер', tr: 'Jüpiter' },
  saturn: { az: 'Saturn', en: 'Saturn', ru: 'Сатурн', tr: 'Satürn' },
  uranus: { az: 'Uran', en: 'Uranus', ru: 'Уран', tr: 'Uranüs' },
  neptune: { az: 'Neptun', en: 'Neptune', ru: 'Нептун', tr: 'Neptün' },
  pluto: { az: 'Pluton', en: 'Pluto', ru: 'Плутон', tr: 'Plüton' },
};

/**
 * Word starts that identify a planet in running text, any grammatical
 * case ("Merkurinin", "Меркурия", "Venüs'ün"). Sun and Moon are left out:
 * they are always allowed and "Ay" is also an everyday word.
 */
export const PLANET_STEMS: Partial<Record<Planet, string[]>> = {
  mercury: ['merkuri', 'mercury', 'меркури', 'merkür'],
  venus: ['venera', 'venus', 'венер', 'venüs'],
  mars: ['mars', 'марс'],
  jupiter: ['yupiter', 'jupiter', 'юпитер', 'jüpiter'],
  saturn: ['saturn', 'сатурн', 'satürn'],
  uranus: ['uran', 'уран'],
  neptune: ['neptun', 'нептун', 'neptün'],
  pluto: ['pluton', 'pluto', 'плутон', 'plüton'],
};

/** Moon phase names (astro.math MoonPhaseName keys). */
export const PHASE_NAMES: Record<string, Texts> = {
  newMoon: { az: 'Yeni Ay', en: 'new moon', ru: 'новолуние', tr: 'Yeni Ay' },
  waxingCrescent: {
    az: 'böyüyən hilal',
    en: 'waxing crescent',
    ru: 'растущий серп',
    tr: 'büyüyen hilal',
  },
  firstQuarter: {
    az: 'ilk rüb',
    en: 'first quarter',
    ru: 'первая четверть',
    tr: 'ilk dördün',
  },
  waxingGibbous: {
    az: 'böyüyən Ay',
    en: 'waxing gibbous',
    ru: 'растущая Луна',
    tr: 'büyüyen Ay',
  },
  fullMoon: { az: 'Tam Ay', en: 'full moon', ru: 'полнолуние', tr: 'Dolunay' },
  waningGibbous: {
    az: 'azalan Ay',
    en: 'waning gibbous',
    ru: 'убывающая Луна',
    tr: 'küçülen Ay',
  },
  lastQuarter: {
    az: 'son rüb',
    en: 'last quarter',
    ru: 'последняя четверть',
    tr: 'son dördün',
  },
  waningCrescent: {
    az: 'azalan hilal',
    en: 'waning crescent',
    ru: 'убывающий серп',
    tr: 'küçülen hilal',
  },
};

/** Sky event names as the reader should see them. */
export const EVENT_NAMES: Record<string, Texts> = {
  newMoon: { az: 'Yeni Ay', en: 'New Moon', ru: 'новолуние', tr: 'Yeni Ay' },
  fullMoon: { az: 'Tam Ay', en: 'Full Moon', ru: 'полнолуние', tr: 'Dolunay' },
  solarEclipse: {
    az: 'Günəş tutulması',
    en: 'solar eclipse',
    ru: 'солнечное затмение',
    tr: 'Güneş tutulması',
  },
  lunarEclipse: {
    az: 'Ay tutulması',
    en: 'lunar eclipse',
    ru: 'лунное затмение',
    tr: 'Ay tutulması',
  },
  ingress: {
    az: 'bürcə keçid',
    en: 'enters the sign',
    ru: 'переход в знак',
    tr: 'burca geçiş',
  },
  stationRetrograde: {
    az: 'retroqrad olur',
    en: 'turns retrograde',
    ru: 'становится ретроградным',
    tr: 'retro harekete başlar',
  },
  stationDirect: {
    az: 'düz hərəkətə keçir',
    en: 'turns direct',
    ru: 'переходит в директное движение',
    tr: 'düz harekete geçer',
  },
};
