/**
 * Pure astrology math on top of astronomy-engine (MIT).
 * Tropical zodiac, geocentric apparent positions, true ecliptic of date.
 * All angles are degrees; all instants are UTC `Date`s.
 */
import * as Astronomy from 'astronomy-engine';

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

export const PLANETS = [
  'sun',
  'moon',
  'mercury',
  'venus',
  'mars',
  'jupiter',
  'saturn',
  'uranus',
  'neptune',
  'pluto',
] as const;
export type Planet = (typeof PLANETS)[number];

const BODY: Record<Planet, Astronomy.Body> = {
  sun: Astronomy.Body.Sun,
  moon: Astronomy.Body.Moon,
  mercury: Astronomy.Body.Mercury,
  venus: Astronomy.Body.Venus,
  mars: Astronomy.Body.Mars,
  jupiter: Astronomy.Body.Jupiter,
  saturn: Astronomy.Body.Saturn,
  uranus: Astronomy.Body.Uranus,
  neptune: Astronomy.Body.Neptune,
  pluto: Astronomy.Body.Pluto,
};

const RAD = Math.PI / 180;
const DAY_MS = 86_400_000;

export const norm360 = (x: number): number => ((x % 360) + 360) % 360;

/** Signed shortest difference b − a in (−180, 180]. */
export const angleDiff = (a: number, b: number): number => {
  const d = norm360(b - a);
  return d > 180 ? d - 360 : d;
};

export interface ZodiacPosition {
  longitude: number;
  sign: Sign;
  /** Degrees within the sign, 0 ≤ x < 30. */
  degree: number;
}

export const zodiac = (longitude: number): ZodiacPosition => {
  const lon = norm360(longitude);
  const index = Math.floor(lon / 30) % 12;
  return {
    longitude: round(lon),
    sign: SIGNS[index],
    degree: round(lon - index * 30),
  };
};

export const signIndex = (longitude: number): number =>
  Math.floor(norm360(longitude) / 30) % 12;

const round = (x: number, digits = 4): number => Number(x.toFixed(digits));

// ── Positions ─────────────────────────────────────────────────────────────

/** Apparent geocentric ecliptic longitude (true ecliptic of date). */
export function planetLongitude(planet: Planet, at: Date): number {
  if (planet === 'moon') return norm360(Astronomy.EclipticGeoMoon(at).lon);
  if (planet === 'sun') return norm360(Astronomy.SunPosition(at).elon);
  return norm360(
    Astronomy.Ecliptic(Astronomy.GeoVector(BODY[planet], at, true)).elon,
  );
}

/** Apparent motion in degrees per day (negative = retrograde). */
export function planetSpeed(planet: Planet, at: Date): number {
  const h = planet === 'moon' ? 0.05 : 0.5; // days
  const before = planetLongitude(planet, new Date(at.getTime() - h * DAY_MS));
  const after = planetLongitude(planet, new Date(at.getTime() + h * DAY_MS));
  return angleDiff(before, after) / (2 * h);
}

/** Mean lunar north node (Meeus 47.7). */
export function meanNorthNode(at: Date): number {
  const t = julianCenturies(at);
  return norm360(
    125.0445479 -
      1934.1362891 * t +
      0.0020754 * t * t +
      (t * t * t) / 467441 -
      t ** 4 / 60616000,
  );
}

const julianCenturies = (at: Date): number => Astronomy.MakeTime(at).tt / 36525;

export interface PlanetPosition extends ZodiacPosition {
  planet: Planet;
  speed: number;
  retrograde: boolean;
}

export function planetPositions(at: Date): PlanetPosition[] {
  return PLANETS.map((planet) => {
    const speed = planetSpeed(planet, at);
    return {
      planet,
      ...zodiac(planetLongitude(planet, at)),
      speed: round(speed),
      retrograde: planet !== 'sun' && planet !== 'moon' && speed < 0,
    };
  });
}

// ── Angles and houses ────────────────────────────────────────────────────

export interface Angles {
  ascendant: number;
  midheaven: number;
  /** Right ascension of the MC, degrees. */
  ramc: number;
  obliquity: number;
}

export function angles(at: Date, latitude: number, longitude: number): Angles {
  const time = Astronomy.MakeTime(at);
  const obliquity = Astronomy.e_tilt(time).tobl;
  const ramc = norm360(Astronomy.SiderealTime(time) * 15 + longitude);
  const e = obliquity * RAD;
  const t = ramc * RAD;
  const phi = latitude * RAD;
  const midheaven = norm360(
    Math.atan2(Math.sin(t), Math.cos(t) * Math.cos(e)) / RAD,
  );
  const ascendant = norm360(
    Math.atan2(
      Math.cos(t),
      -(Math.sin(t) * Math.cos(e) + Math.tan(phi) * Math.sin(e)),
    ) / RAD,
  );
  return { ascendant, midheaven, ramc, obliquity };
}

/** Ecliptic longitude of the point with right ascension `ra` (β = 0). */
const raToLongitude = (ra: number, obliquity: number): number =>
  norm360(
    Math.atan2(
      Math.sin(ra * RAD),
      Math.cos(ra * RAD) * Math.cos(obliquity * RAD),
    ) / RAD,
  );

const declination = (lon: number, obliquity: number): number =>
  Math.asin(Math.sin(obliquity * RAD) * Math.sin(lon * RAD)) / RAD;

/**
 * Placidus cusp: the ecliptic point that has covered `fraction` of its
 * semi-arc. `nocturnal` cusps (2, 3) are measured back from the IC.
 * Returns null when the iteration does not converge (polar latitudes).
 */
function placidusCusp(
  a: Angles,
  latitude: number,
  fraction: number,
  nocturnal: boolean,
): number | null {
  const phi = latitude * RAD;
  let lon = raToLongitude(
    a.ramc + (nocturnal ? 180 - 90 * fraction : 90 * fraction),
    a.obliquity,
  );
  for (let i = 0; i < 50; i++) {
    const x = Math.tan(phi) * Math.tan(declination(lon, a.obliquity) * RAD);
    if (Math.abs(x) >= 1) return null; // circumpolar: semi-arc undefined
    const ad = Math.asin(x) / RAD; // ascensional difference
    const ra = nocturnal
      ? a.ramc + 180 - fraction * (90 - ad)
      : a.ramc + fraction * (90 + ad);
    const next = raToLongitude(ra, a.obliquity);
    if (Math.abs(angleDiff(lon, next)) < 1e-7) return next;
    lon = next;
  }
  return null;
}

export type HouseSystem = 'placidus' | 'porphyry';

export interface Houses {
  system: HouseSystem;
  /** 12 cusp longitudes, index 0 = house 1 (ascendant). */
  cusps: number[];
}

/** Placidus, falling back to Porphyry above the polar circles. */
export function houses(a: Angles, latitude: number): Houses {
  const c11 = placidusCusp(a, latitude, 1 / 3, false);
  const c12 = placidusCusp(a, latitude, 2 / 3, false);
  const c2 = placidusCusp(a, latitude, 2 / 3, true);
  const c3 = placidusCusp(a, latitude, 1 / 3, true);
  if (c11 !== null && c12 !== null && c2 !== null && c3 !== null) {
    const cusps = [
      a.ascendant, // 1
      c2, // 2
      c3, // 3
      norm360(a.midheaven + 180), // 4
      norm360(c11 + 180), // 5
      norm360(c12 + 180), // 6
      norm360(a.ascendant + 180), // 7
      norm360(c2 + 180), // 8
      norm360(c3 + 180), // 9
      a.midheaven, // 10
      c11, // 11
      c12, // 12
    ];
    return { system: 'placidus', cusps };
  }
  // Porphyry: trisect each quadrant along the ecliptic.
  const asc = a.ascendant;
  const ic = norm360(a.midheaven + 180);
  const q1 = norm360(ic - asc) / 3; // houses 1-3
  const q2 = norm360(norm360(asc + 180) - ic) / 3; // houses 4-6
  const cusps = [asc, asc + q1, asc + 2 * q1, ic, ic + q2, ic + 2 * q2].map(
    norm360,
  );
  return {
    system: 'porphyry',
    cusps: [...cusps, ...cusps.map((c) => norm360(c + 180))],
  };
}

/** House number (1-12) containing `longitude`. */
export function houseOf(longitude: number, cusps: number[]): number {
  for (let i = 0; i < 12; i++) {
    const start = cusps[i];
    const end = cusps[(i + 1) % 12];
    if (norm360(longitude - start) < norm360(end - start)) return i + 1;
  }
  return 12;
}

// ── Aspects ──────────────────────────────────────────────────────────────

export const ASPECTS = [
  { type: 'conjunction', angle: 0, orb: 8 },
  { type: 'sextile', angle: 60, orb: 4 },
  { type: 'square', angle: 90, orb: 7 },
  { type: 'trine', angle: 120, orb: 7 },
  { type: 'opposition', angle: 180, orb: 8 },
] as const;
export type AspectType = (typeof ASPECTS)[number]['type'];

export interface Aspect {
  a: string;
  b: string;
  type: AspectType;
  /** Distance from exact, degrees. */
  orb: number;
}

export interface AspectPoint {
  name: string;
  longitude: number;
}

/**
 * Aspects between two point sets (or within one set when `others` is omitted).
 * `orbScale` shrinks the default orbs (transits use tighter orbs).
 */
export function findAspects(
  points: AspectPoint[],
  others?: AspectPoint[],
  orbScale = 1,
): Aspect[] {
  const result: Aspect[] = [];
  const pairs: [AspectPoint, AspectPoint][] = [];
  if (others) {
    for (const p of points) for (const q of others) pairs.push([p, q]);
  } else {
    for (let i = 0; i < points.length; i++)
      for (let j = i + 1; j < points.length; j++)
        pairs.push([points[i], points[j]]);
  }
  for (const [p, q] of pairs) {
    const sep = Math.abs(angleDiff(p.longitude, q.longitude));
    for (const asp of ASPECTS) {
      const orb = Math.abs(sep - asp.angle);
      if (orb <= asp.orb * orbScale) {
        result.push({
          a: p.name,
          b: q.name,
          type: asp.type,
          orb: round(orb, 2),
        });
        break;
      }
    }
  }
  return result.sort((x, y) => x.orb - y.orb);
}

// ── Moon ─────────────────────────────────────────────────────────────────

export const MOON_PHASES = [
  'newMoon',
  'waxingCrescent',
  'firstQuarter',
  'waxingGibbous',
  'fullMoon',
  'waningGibbous',
  'lastQuarter',
  'waningCrescent',
] as const;
export type MoonPhaseName = (typeof MOON_PHASES)[number];

export interface MoonState {
  phase: MoonPhaseName;
  /** Sun–Moon elongation, 0 = new, 180 = full. */
  angle: number;
  illumination: number;
  sign: Sign;
}

export function moonState(at: Date): MoonState {
  const angle = Astronomy.MoonPhase(at);
  // Exact phases get a ±1-day window (≈ ±12.2°); the rest fill the gaps.
  const phase: MoonPhaseName =
    angle < 12.2 || angle >= 347.8
      ? 'newMoon'
      : angle < 77.8
        ? 'waxingCrescent'
        : angle < 102.2
          ? 'firstQuarter'
          : angle < 167.8
            ? 'waxingGibbous'
            : angle < 192.2
              ? 'fullMoon'
              : angle < 257.8
                ? 'waningGibbous'
                : angle < 282.2
                  ? 'lastQuarter'
                  : 'waningCrescent';
  return {
    phase,
    angle: round(angle, 2),
    illumination: round(
      Astronomy.Illumination(Astronomy.Body.Moon, at).phase_fraction,
      3,
    ),
    sign: zodiac(planetLongitude('moon', at)).sign,
  };
}

// ── Sky events (calendar) ────────────────────────────────────────────────

export type SkyEvent =
  | {
      type: 'newMoon' | 'firstQuarter' | 'fullMoon' | 'lastQuarter';
      at: string;
      sign: Sign;
    }
  | {
      type: 'solarEclipse' | 'lunarEclipse';
      at: string;
      kind: string;
      sign: Sign;
    }
  | {
      type: 'ingress';
      at: string;
      planet: Planet;
      sign: Sign;
      retrograde: boolean;
    }
  | {
      type: 'stationRetrograde' | 'stationDirect';
      at: string;
      planet: Planet;
      sign: Sign;
    };

const QUARTERS = [
  'newMoon',
  'firstQuarter',
  'fullMoon',
  'lastQuarter',
] as const;

/** Bisects `f` (sign change between a and b) down to one minute. */
function bisect(a: Date, b: Date, f: (d: Date) => boolean): Date {
  let lo = a.getTime();
  let hi = b.getTime();
  const left = f(a);
  while (hi - lo > 60_000) {
    const mid = (lo + hi) / 2;
    if (f(new Date(mid)) === left) lo = mid;
    else hi = mid;
  }
  return new Date(Math.round(hi / 60_000) * 60_000);
}

/** Every sky event in [from, to). */
export function skyEvents(from: Date, to: Date): SkyEvent[] {
  const events: SkyEvent[] = [];
  const iso = (d: Date) => d.toISOString();

  // Lunar quarters.
  let mq = Astronomy.SearchMoonQuarter(from);
  while (mq.time.date < to) {
    const at = mq.time.date;
    events.push({
      type: QUARTERS[mq.quarter],
      at: iso(at),
      sign: zodiac(planetLongitude('moon', at)).sign,
    });
    mq = Astronomy.NextMoonQuarter(mq);
  }

  // Eclipses (search starts a little earlier so one near `from` is not skipped).
  const searchFrom = new Date(from.getTime() - DAY_MS);
  let lunar = Astronomy.SearchLunarEclipse(searchFrom);
  while (lunar.peak.date < to) {
    const at = lunar.peak.date;
    if (at >= from)
      events.push({
        type: 'lunarEclipse',
        at: iso(at),
        kind: lunar.kind,
        sign: zodiac(planetLongitude('moon', at)).sign,
      });
    lunar = Astronomy.NextLunarEclipse(lunar.peak);
  }
  let solar = Astronomy.SearchGlobalSolarEclipse(searchFrom);
  while (solar.peak.date < to) {
    const at = solar.peak.date;
    if (at >= from)
      events.push({
        type: 'solarEclipse',
        at: iso(at),
        kind: solar.kind,
        sign: zodiac(planetLongitude('sun', at)).sign,
      });
    solar = Astronomy.NextGlobalSolarEclipse(solar.peak);
  }

  // Ingresses and stations, by sampling then bisecting.
  for (const planet of PLANETS) {
    const step = (planet === 'moon' ? 3 : 12) * 3_600_000;
    let prevTime = from;
    let prevSign = signIndex(planetLongitude(planet, from));
    let prevSpeed = planetSpeed(planet, from);
    for (let t = from.getTime() + step; t < to.getTime() + step; t += step) {
      const now = new Date(Math.min(t, to.getTime()));
      const sign = signIndex(planetLongitude(planet, now));
      if (sign !== prevSign) {
        const at = bisect(
          prevTime,
          now,
          (d) => signIndex(planetLongitude(planet, d)) === prevSign,
        );
        const speed = planetSpeed(planet, at);
        events.push({
          type: 'ingress',
          at: iso(at),
          planet,
          sign: SIGNS[
            signIndex(planetLongitude(planet, new Date(at.getTime() + 60_000)))
          ],
          retrograde: speed < 0,
        });
      }
      if (planet !== 'sun' && planet !== 'moon') {
        const speed = planetSpeed(planet, now);
        if (Math.sign(speed) !== Math.sign(prevSpeed)) {
          const at = bisect(
            prevTime,
            now,
            (d) => planetSpeed(planet, d) > 0 === prevSpeed > 0,
          );
          events.push({
            type: speed < 0 ? 'stationRetrograde' : 'stationDirect',
            at: iso(at),
            planet,
            sign: zodiac(planetLongitude(planet, at)).sign,
          });
        }
        prevSpeed = speed;
      }
      prevSign = sign;
      prevTime = now;
      if (now.getTime() >= to.getTime()) break;
    }
  }

  return events
    .filter((e) => e.at >= iso(from) && e.at < iso(to))
    .sort((x, y) => x.at.localeCompare(y.at));
}

// ── Time zones ───────────────────────────────────────────────────────────

/** Offset of `zone` from UTC at `instant`, in milliseconds (uses ICU tz history). */
export function zoneOffsetMs(instant: Date, zone: string): number {
  const parts = new Intl.DateTimeFormat('en-US', {
    timeZone: zone,
    hourCycle: 'h23',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
    hour: '2-digit',
    minute: '2-digit',
    second: '2-digit',
  }).formatToParts(instant);
  const get = (t: string) => Number(parts.find((p) => p.type === t)?.value);
  const asUtc = Date.UTC(
    get('year'),
    get('month') - 1,
    get('day'),
    get('hour'),
    get('minute'),
    get('second'),
  );
  return asUtc - Math.floor(instant.getTime() / 1000) * 1000;
}

/** Local wall-clock time in `zone` → UTC instant. */
export function zonedToUtc(date: string, time: string, zone: string): Date {
  const [y, m, d] = date.split('-').map(Number);
  const [hh, mm] = time.split(':').map(Number);
  const wall = Date.UTC(y, m - 1, d, hh, mm);
  let utc = wall - zoneOffsetMs(new Date(wall), zone);
  // Second pass settles DST transitions.
  utc = wall - zoneOffsetMs(new Date(utc), zone);
  return new Date(utc);
}

export function isValidZone(zone: string): boolean {
  try {
    new Intl.DateTimeFormat('en-US', { timeZone: zone });
    return true;
  } catch {
    return false;
  }
}
