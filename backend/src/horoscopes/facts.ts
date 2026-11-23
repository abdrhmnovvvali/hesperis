import {
  type AspectType,
  findAspects,
  moonState,
  type MoonPhaseName,
  type Planet,
  planetPositions,
  SIGNS,
  type Sign,
  skyEvents,
} from '../astro/astro.math.js';
import type { Period } from './horoscope.types.js';

/**
 * Everything the AI may talk about for one sign and period, computed from
 * the ephemeris. The generator is told to use these facts only, and its
 * output is checked against them.
 */
export interface HoroscopeFacts {
  sign: Sign;
  period: Period;
  /** YYYY-MM-DD, inclusive. */
  from: string;
  to: string;
  /** Planets at the start of the period (noon UTC). */
  planets: {
    planet: Planet;
    sign: Sign;
    /** House counted from the reader's sign (solar / whole-sign houses). */
    house: number;
    retrograde: boolean;
  }[];
  moon: { phase: MoonPhaseName; illumination: number; sign: Sign };
  /** Tight sky aspects between planets at the start (Moon excluded). */
  aspects: { a: Planet; b: Planet; type: AspectType }[];
  /** Lunations, eclipses, ingresses and stations inside the period. */
  events: {
    date: string;
    type: string;
    planet?: Planet;
    sign: Sign;
    house: number;
    retrograde?: boolean;
  }[];
}

const DAY_MS = 86_400_000;

const iso = (d: Date): string => d.toISOString().slice(0, 10);

/** Whole-sign house of [sign] counted from [from] (1 = the sign itself). */
export const houseFrom = (from: Sign, sign: Sign): number =>
  ((SIGNS.indexOf(sign) - SIGNS.indexOf(from) + 12) % 12) + 1;

export function periodEnd(period: Period, start: string): string {
  const d = new Date(`${start}T00:00:00Z`);
  if (period === 'week') d.setUTCDate(d.getUTCDate() + 6);
  else if (period === 'month') d.setUTCMonth(d.getUTCMonth() + 1, 0);
  return iso(d);
}

export function horoscopeFacts(
  sign: Sign,
  period: Period,
  start: string,
): HoroscopeFacts {
  const to = periodEnd(period, start);
  const noon = new Date(`${start}T12:00:00Z`);
  const positions = planetPositions(noon);

  const planets = positions.map((p) => ({
    planet: p.planet,
    sign: p.sign,
    house: houseFrom(sign, p.sign),
    retrograde: p.retrograde,
  }));

  const slow = positions.filter((p) => p.planet !== 'moon');
  const aspects = findAspects(
    slow.map((p) => ({ name: p.planet, longitude: p.longitude })),
    undefined,
    0.5,
  ).map((a) => ({ a: a.a as Planet, b: a.b as Planet, type: a.type }));

  const rangeStart = new Date(`${start}T00:00:00Z`);
  const rangeEnd = new Date(new Date(`${to}T00:00:00Z`).getTime() + DAY_MS);
  const events = skyEvents(rangeStart, rangeEnd)
    // Moon sign changes matter for a day, are noise for a week or month.
    .filter(
      (e) => period === 'day' || !(e.type === 'ingress' && e.planet === 'moon'),
    )
    .filter((e) => e.type !== 'firstQuarter' && e.type !== 'lastQuarter')
    .map((e) => ({
      date: e.at.slice(0, 10),
      type: e.type,
      ...('planet' in e ? { planet: e.planet } : {}),
      sign: e.sign,
      house: houseFrom(sign, e.sign),
      ...(e.type === 'ingress' && e.retrograde ? { retrograde: true } : {}),
    }));

  const moon = moonState(noon);
  return {
    sign,
    period,
    from: start,
    to,
    planets,
    moon: {
      phase: moon.phase,
      illumination: moon.illumination,
      sign: moon.sign,
    },
    aspects,
    events,
  };
}

// ── Scores ───────────────────────────────────────────────────────────────

/** Life area → planets that colour it, and the houses that rule it. */
const AREAS = {
  love: { planets: ['venus', 'moon'], houses: [5, 7] },
  career: { planets: ['saturn', 'jupiter', 'sun'], houses: [10, 6] },
  money: { planets: ['jupiter', 'venus'], houses: [2, 8] },
  health: { planets: ['mars', 'sun'], houses: [6, 1] },
  energy: { planets: ['mars', 'sun', 'moon'], houses: [1, 5] },
} as const satisfies Record<string, { planets: Planet[]; houses: number[] }>;

export type Area = keyof typeof AREAS;

/** How a planet's house sits to the reader's sign (trine, square...). */
const HOUSE_TONE: Record<number, number> = {
  1: 4,
  2: 0,
  3: 3,
  4: -3,
  5: 5,
  6: -2,
  7: -2,
  8: -3,
  9: 5,
  10: 1,
  11: 4,
  12: -4,
};

/** A planet passing through an area's house: benefics lift it. */
const HOUSE_GUEST: Partial<Record<Planet, number>> = {
  jupiter: 5,
  venus: 5,
  sun: 3,
  mars: 2,
  moon: 1,
  saturn: -3,
};

/**
 * 55–94 per life area, derived from where the area's planets stand
 * relative to the sign, retrogrades and transits through the area's houses.
 * Deterministic: the AI never invents numbers.
 */
export function areaScores(facts: HoroscopeFacts): Record<Area, number> {
  const out = {} as Record<Area, number>;
  for (const [area, rule] of Object.entries(AREAS) as [
    Area,
    (typeof AREAS)[Area],
  ][]) {
    let score = 72;
    for (const p of facts.planets) {
      if ((rule.planets as readonly Planet[]).includes(p.planet)) {
        score += HOUSE_TONE[p.house] ?? 0;
        if (p.retrograde) score -= 3;
      }
      // Planets passing through the area's houses colour it too.
      if ((rule.houses as readonly number[]).includes(p.house)) {
        score += HOUSE_GUEST[p.planet] ?? 0;
      }
    }
    if (facts.moon.phase === 'fullMoon' && area === 'energy') score += 4;
    out[area] = Math.max(55, Math.min(94, Math.round(score)));
  }
  return out;
}

/** Score → 2–5 stars: the 72 baseline is 3, every 6 points one star. */
export const stars = (score: number): number =>
  Math.max(2, Math.min(5, Math.round(3 + (score - 72) / 6)));
