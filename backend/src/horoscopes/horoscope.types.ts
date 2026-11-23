export const SIGNS = [
  'aries',
  'taurus',
  'gemini',
  'cancer',
  'leo',
  'virgo',
  'libra',
  'scorpio',
  'sagittarius',
  'capricorn',
  'aquarius',
  'pisces',
] as const;
export type Sign = (typeof SIGNS)[number];

export const PERIODS = ['day', 'week', 'month'] as const;
export type Period = (typeof PERIODS)[number];

export const CATEGORIES = [
  'general',
  'love',
  'career',
  'money',
  'health',
] as const;
export type Category = (typeof CATEGORIES)[number];

export interface HoroscopeSection {
  /** 0–100 */
  score: number;
  headline: string;
  body: string;
}

/** Same shape the app's HoroscopeModel reads. */
export interface HoroscopePayload {
  summary: string;
  ratings: { love: number; career: number; health: number; energy: number };
  lucky: { colorName: string; color: string; number: number; time: string };
  sections: Record<Category, HoroscopeSection>;
  dos: string[];
  donts: string[];
  transit: { title: string; body: string };
}

export interface GenerateInput {
  sign: Sign;
  period: Period;
  /** YYYY-MM-DD: the day, the Monday of the week, or the 1st of the month. */
  periodStart: string;
  language: string;
}

/**
 * Produces horoscope text. Today: SampleHoroscopeGenerator. Next: an AI
 * generator (cron pre-generates 12 signs × periods × languages).
 */
export interface HoroscopeGenerator {
  readonly name: string;
  generate(input: GenerateInput): Promise<HoroscopePayload>;
}

export const HOROSCOPE_GENERATOR = Symbol('HOROSCOPE_GENERATOR');
