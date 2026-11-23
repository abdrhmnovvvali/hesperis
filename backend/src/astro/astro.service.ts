import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import {
  type Aspect,
  type HouseSystem,
  type MoonState,
  type Planet,
  type PlanetPosition,
  type SkyEvent,
  type ZodiacPosition,
  angles,
  findAspects,
  houseOf,
  houses,
  meanNorthNode,
  moonState,
  planetPositions,
  skyEvents,
  zodiac,
  zonedToUtc,
} from './astro.math.js';

export interface BirthData {
  /** YYYY-MM-DD (local calendar date). */
  birthDate: string;
  /** HH:mm local; null/undefined when unknown. */
  birthTime?: string | null;
  latitude?: number | null;
  longitude?: number | null;
  /** IANA zone of the birth place. */
  timezone?: string | null;
  /**
   * Fallback UTC offset (minutes) for the birth moment when no place is
   * known, e.g. the phone's zone. Ignored when `timezone` is given.
   */
  utcOffsetMinutes?: number | null;
}

export interface NatalPlanet extends PlanetPosition {
  /** Null without a known birth time and place. */
  house: number | null;
}

export interface NatalChart {
  /** Birth instant used for the chart (UTC). */
  utc: string;
  timeKnown: boolean;
  placeKnown: boolean;
  houseSystem: HouseSystem | null;
  ascendant: ZodiacPosition | null;
  midheaven: ZodiacPosition | null;
  northNode: ZodiacPosition;
  planets: NatalPlanet[];
  houses: (ZodiacPosition & { house: number })[] | null;
  aspects: Aspect[];
  elements: Record<'fire' | 'earth' | 'air' | 'water', number>;
  modalities: Record<'cardinal' | 'fixed' | 'mutable', number>;
}

export interface SkySnapshot {
  at: string;
  planets: PlanetPosition[];
  moon: MoonState;
  retrogrades: Planet[];
  aspects: Aspect[];
}

export interface PersonalTransits {
  at: string;
  /** Transiting planets with the natal house they move through. */
  planets: (PlanetPosition & { natalHouse: number | null })[];
  /** Transit → natal aspects, tight orbs, closest first. */
  aspects: Aspect[];
}

const ELEMENTS = ['fire', 'earth', 'air', 'water'] as const;
const MODALITIES = ['cardinal', 'fixed', 'mutable'] as const;
const CALENDAR_CACHE_SIZE = 36;

@Injectable()
export class AstroService {
  private readonly calendarCache = new Map<string, SkyEvent[]>();

  constructor(private readonly prisma: PrismaService) {}

  natal(input: BirthData): NatalChart {
    const placeKnown =
      input.latitude != null && input.longitude != null && !!input.timezone;
    if (
      !placeKnown &&
      (input.latitude != null || input.longitude != null || input.timezone)
    ) {
      throw new BadRequestException(
        'latitude, longitude and timezone go together',
      );
    }
    const timeKnown = !!input.birthTime;
    // Unknown time → local noon (Moon within ~±7°). Unknown place → the
    // client's offset if sent, else UTC.
    const local = input.birthTime ?? '12:00';
    const utc = placeKnown
      ? zonedToUtc(input.birthDate, local, input.timezone!)
      : new Date(
          zonedToUtc(input.birthDate, local, 'UTC').getTime() -
            (input.utcOffsetMinutes ?? 0) * 60_000,
        );

    const positions = planetPositions(utc);
    const withHouses = timeKnown && placeKnown;
    const a = withHouses
      ? angles(utc, input.latitude!, input.longitude!)
      : null;
    const h = a ? houses(a, input.latitude!) : null;

    const planets = positions.map((p) => ({
      ...p,
      house: h ? houseOf(p.longitude, h.cusps) : null,
    }));
    const aspectPoints = [
      ...positions.map((p) => ({ name: p.planet, longitude: p.longitude })),
      ...(a
        ? [
            { name: 'ascendant', longitude: a.ascendant },
            { name: 'midheaven', longitude: a.midheaven },
          ]
        : []),
    ];

    const elements = { fire: 0, earth: 0, air: 0, water: 0 };
    const modalities = { cardinal: 0, fixed: 0, mutable: 0 };
    for (const p of positions) {
      const i = Math.floor(p.longitude / 30);
      elements[ELEMENTS[i % 4]]++;
      modalities[MODALITIES[i % 3]]++;
    }

    return {
      utc: utc.toISOString(),
      timeKnown,
      placeKnown,
      houseSystem: h?.system ?? null,
      ascendant: a ? zodiac(a.ascendant) : null,
      midheaven: a ? zodiac(a.midheaven) : null,
      northNode: zodiac(meanNorthNode(utc)),
      planets,
      houses: h
        ? h.cusps.map((c, i) => ({ house: i + 1, ...zodiac(c) }))
        : null,
      aspects: findAspects(aspectPoints),
      elements,
      modalities,
    };
  }

  sky(at: Date): SkySnapshot {
    const planets = planetPositions(at);
    return {
      at: at.toISOString(),
      planets,
      moon: moonState(at),
      retrogrades: planets.filter((p) => p.retrograde).map((p) => p.planet),
      // Sky-wide aspects: half the natal orbs.
      aspects: findAspects(
        planets.map((p) => ({ name: p.planet, longitude: p.longitude })),
        undefined,
        0.5,
      ),
    };
  }

  /** Every sky event in a calendar month (UTC), cached per month. */
  calendar(month: string): { month: string; events: SkyEvent[] } {
    let events = this.calendarCache.get(month);
    if (!events) {
      const [y, m] = month.split('-').map(Number);
      events = skyEvents(
        new Date(Date.UTC(y, m - 1, 1)),
        new Date(Date.UTC(y, m, 1)),
      );
      if (this.calendarCache.size >= CALENDAR_CACHE_SIZE) {
        this.calendarCache.delete(this.calendarCache.keys().next().value!);
      }
      this.calendarCache.set(month, events);
    }
    return { month, events };
  }

  transits(natal: NatalChart, at: Date): PersonalTransits {
    const planets = planetPositions(at);
    const cusps = natal.houses?.map((h) => h.longitude) ?? null;
    const natalPoints = [
      ...natal.planets.map((p) => ({
        name: `natal.${p.planet}`,
        longitude: p.longitude,
      })),
      ...(natal.ascendant
        ? [{ name: 'natal.ascendant', longitude: natal.ascendant.longitude }]
        : []),
      ...(natal.midheaven
        ? [{ name: 'natal.midheaven', longitude: natal.midheaven.longitude }]
        : []),
    ];
    return {
      at: at.toISOString(),
      planets: planets.map((p) => ({
        ...p,
        natalHouse: cusps ? houseOf(p.longitude, cusps) : null,
      })),
      // A quarter of the natal orbs: 2° conjunctions/oppositions, 1° sextiles.
      aspects: findAspects(
        planets.map((p) => ({ name: p.planet, longitude: p.longitude })),
        natalPoints,
        0.25,
      ),
    };
  }

  /** Birth data from the stored profile. */
  async birthDataOf(userId: string): Promise<BirthData> {
    const profile = await this.prisma.profile.findUnique({ where: { userId } });
    if (!profile) throw new NotFoundException('No birth profile yet');
    const placeKnown =
      profile.latitude != null &&
      profile.longitude != null &&
      !!profile.timezone;
    return {
      birthDate: profile.birthDate.toISOString().slice(0, 10),
      birthTime: profile.birthTime,
      ...(placeKnown
        ? {
            latitude: profile.latitude,
            longitude: profile.longitude,
            timezone: profile.timezone,
          }
        : {}),
    };
  }
}
