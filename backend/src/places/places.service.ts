import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import { normalizePlace } from './normalize.js';

export interface PlaceResult {
  id: number;
  /** The spelling the user typed when an alias matches it ("Bakı", "Баку"). */
  name: string;
  region: string | null;
  countryCode: string;
  /** Country name in the requested language. */
  country: string;
  latitude: number;
  longitude: number;
  timezone: string;
}

export interface PlaceRow {
  id: number;
  name: string;
  aliases: string[];
  country: string;
  admin1: string | null;
  latitude: number;
  longitude: number;
  timezone: string;
  population: number;
}

/** Most users were born in the country of their app language. */
const HOME_COUNTRY: Record<string, string> = { az: 'AZ', tr: 'TR', ru: 'RU' };

/** Biggest places considered before ranking (prefix matches can be many). */
const CANDIDATES = 300;

@Injectable()
export class PlacesService {
  private readonly countryNames = new Map<string, Intl.DisplayNames>();

  constructor(private readonly prisma: PrismaService) {}

  /** Prefix search over every alias; see `rankPlaces` for the order. */
  async search(
    query: string,
    language: string,
    limit: number,
  ): Promise<PlaceResult[]> {
    const key = normalizePlace(query);
    if (key.length < 2) return [];
    // `%|key%` matches the start of any alias. LIKE wildcards cannot reach
    // the pattern: normalizePlace keeps only letters, digits and spaces.
    const rows = await this.prisma.$queryRaw<PlaceRow[]>`
      SELECT id, name, aliases, country, admin1, latitude, longitude, timezone, population
      FROM "Place"
      WHERE search LIKE ${`%|${key}%`}
      ORDER BY population DESC
      LIMIT ${CANDIDATES}`;
    return rankPlaces(rows, query, language)
      .slice(0, limit)
      .map(({ row, name }) => ({
        id: row.id,
        name,
        region: row.admin1,
        countryCode: row.country,
        country: this.countryName(row.country, language),
        latitude: row.latitude,
        longitude: row.longitude,
        timezone: row.timezone,
      }));
  }

  private countryName(code: string, language: string): string {
    let names = this.countryNames.get(language);
    if (!names) {
      names = new Intl.DisplayNames([language, 'en'], { type: 'region' });
      this.countryNames.set(language, names);
    }
    try {
      return names.of(code) ?? code;
    } catch {
      return code;
    }
  }
}

/**
 * Orders candidates by: exact spelling typed > same name after folding >
 * spelling prefix, then a bonus for the language's home country, then
 * population. Also picks the spelling to show.
 */
export function rankPlaces(
  rows: PlaceRow[],
  query: string,
  language: string,
): { row: PlaceRow; name: string }[] {
  const key = normalizePlace(query);
  const typed = query.trim().toLowerCase();
  const home = HOME_COUNTRY[language];
  return rows
    .map((row) => {
      const names = [row.name, ...row.aliases];
      const exact = names.find((n) => n.toLowerCase() === typed);
      const folded = names.find((n) => normalizePlace(n) === key);
      const prefix = names.find((n) => n.toLowerCase().startsWith(typed));
      const tier = exact ? 3 : folded ? 2 : prefix ? 1 : 0;
      const score = tier + (row.country === home ? 2 : 0);
      const mainMatches = normalizePlace(row.name).startsWith(key);
      // Show a properly capitalised spelling: GeoNames also lists lowercase
      // transliterations ("bakuzan") that look broken in the UI.
      const proper = (n: string | undefined) => !!n && n !== n.toLowerCase();
      const name =
        [
          exact,
          names.find((n) => proper(n) && n.toLowerCase().startsWith(typed)),
          mainMatches ? row.name : undefined,
          names.find((n) => proper(n) && normalizePlace(n) === key),
        ].find(proper) ?? row.name;
      return { row, name, score };
    })
    .sort((a, b) => b.score - a.score || b.row.population - a.row.population)
    .map(({ row, name }) => ({ row, name }));
}
