// Imports the GeoNames gazetteer (cities with population ≥ 1000, CC BY 4.0)
// into the Place table. Safe to re-run: it replaces the table in one transaction.
//   npm run places:import                       → downloads from geonames.org
//   PLACES_SOURCE_DIR=/path npm run places:import → uses cities1000.txt and
//                                                   admin1CodesASCII.txt there
// Needs DATABASE_URL (loaded from .env) and the `unzip` command for downloads.
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import pg from 'pg';
import { normalizePlace } from './places-normalize.mjs';

const BASE = 'https://download.geonames.org/export/dump';
const BATCH = 2000;
// Keep names a user could type: Latin or Cyrillic letters, no airport codes.
const TYPEABLE = /^[\p{Script=Latin}\p{Script=Cyrillic}0-9 .()'’ʻ-]{2,40}$/u;

async function download(name, dir) {
  const res = await fetch(`${BASE}/${name}`);
  if (!res.ok) throw new Error(`${name}: HTTP ${res.status}`);
  const path = join(dir, name);
  writeFileSync(path, Buffer.from(await res.arrayBuffer()));
  return path;
}

async function sourceFiles() {
  const local = process.env.PLACES_SOURCE_DIR;
  if (local) return { cities: join(local, 'cities1000.txt'), admin1: join(local, 'admin1CodesASCII.txt') };
  const dir = mkdtempSync(join(tmpdir(), 'geonames-'));
  console.log('Downloading GeoNames cities1000 (~11 MB)...');
  const zip = await download('cities1000.zip', dir);
  execFileSync('unzip', ['-o', '-q', zip, '-d', dir]);
  return { cities: join(dir, 'cities1000.txt'), admin1: await download('admin1CodesASCII.txt', dir) };
}

function parse({ cities, admin1 }) {
  const regions = new Map(
    readFileSync(admin1, 'utf8')
      .split('\n')
      .filter(Boolean)
      .map((line) => {
        const [code, , ascii] = line.split('\t');
        return [code, ascii];
      }),
  );
  const rows = [];
  for (const line of readFileSync(cities, 'utf8').split('\n')) {
    if (!line) continue;
    const f = line.split('\t');
    const [id, name, ascii, alternates, lat, lon] = f;
    const country = f[8];
    const timezone = f[17];
    if (!timezone || country.length !== 2) continue;
    // `aliases` keeps every spelling ("Baki" and "Bakı"); `seen` holds the
    // folded search keys, which collapse them.
    const seen = new Set();
    const spellings = new Set();
    const aliases = [];
    for (const alias of [name, ascii, ...(alternates ? alternates.split(',') : [])]) {
      const trimmed = alias.trim();
      if (!TYPEABLE.test(trimmed) || /^[A-Z]{3,4}$/.test(trimmed)) continue;
      // All-lowercase alternates are machine transliterations of CJK/Thai
      // names ("bakure" = Berkeley); they only add confusing matches.
      if (trimmed !== name && trimmed === trimmed.toLowerCase()) continue;
      const key = normalizePlace(trimmed);
      if (!key || spellings.has(trimmed.toLowerCase())) continue;
      spellings.add(trimmed.toLowerCase());
      seen.add(key);
      aliases.push(trimmed);
    }
    if (!aliases.length) continue;
    rows.push({
      id: Number(id),
      name,
      aliases,
      search: `|${[...seen].join('|')}|`,
      country,
      admin1: regions.get(`${country}.${f[10]}`) ?? null,
      latitude: Number(lat),
      longitude: Number(lon),
      timezone,
      population: Number(f[14]) || 0,
    });
  }
  return rows;
}

async function main() {
  if (!process.env.DATABASE_URL) throw new Error('DATABASE_URL is not set');
  const rows = parse(await sourceFiles());
  console.log(`Parsed ${rows.length} places`);
  const client = new pg.Client({ connectionString: process.env.DATABASE_URL });
  await client.connect();
  try {
    await client.query('BEGIN');
    await client.query('TRUNCATE "Place"');
    const cols = ['id', 'name', 'aliases', 'search', 'country', 'admin1', 'latitude', 'longitude', 'timezone', 'population'];
    for (let i = 0; i < rows.length; i += BATCH) {
      const batch = rows.slice(i, i + BATCH);
      const values = [];
      const tuples = batch.map((row, r) => {
        cols.forEach((c) => values.push(row[c]));
        return `(${cols.map((_, c) => `$${r * cols.length + c + 1}`).join(',')})`;
      });
      await client.query(
        `INSERT INTO "Place" (${cols.map((c) => `"${c}"`).join(',')}) VALUES ${tuples.join(',')}`,
        values,
      );
    }
    await client.query('COMMIT');
    console.log(`Imported ${rows.length} places`);
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    await client.end();
  }
}

await main();
