// @ts-expect-error -- plain ESM script without type declarations
import { normalizePlace as importerNormalize } from '../../scripts/places-normalize.mjs';
import { normalizePlace } from './normalize.js';
import { type PlaceRow, rankPlaces } from './places.service.js';

const row = (over: Partial<PlaceRow>): PlaceRow => ({
  id: 1,
  name: 'X',
  aliases: [],
  country: 'XX',
  admin1: null,
  latitude: 0,
  longitude: 0,
  timezone: 'UTC',
  population: 0,
  ...over,
});

describe('places', () => {
  it('folds Azerbaijani, Turkish and accented letters', () => {
    expect(normalizePlace('Bakı')).toBe('baki');
    expect(normalizePlace('BAKI')).toBe('baki');
    expect(normalizePlace('Gəncə')).toBe('gence');
    expect(normalizePlace('Şuşa')).toBe('susa');
    expect(normalizePlace('İstanbul')).toBe('istanbul');
    expect(normalizePlace('Баку')).toBe('баку');
    expect(normalizePlace('Xankəndi (Stepanakert)')).toBe(
      'xankendi stepanakert',
    );
    expect(normalizePlace('50%_off')).toBe('50 off');
  });

  it('normalizes exactly like the importer', () => {
    const samples = [
      'Bakı',
      'Gəncə',
      'Şuşa',
      'İstanbul',
      'Ağdam',
      'Ölüdeniz',
      'Москва',
      'Łódź',
      "Ma'alot",
      'Straße',
      'Ærø',
    ];
    for (const s of samples)
      expect(normalizePlace(s)).toBe(importerNormalize(s));
  });

  it('prefers exact spellings, then the home country, then population', () => {
    const baku = row({
      id: 1,
      name: 'Baku',
      aliases: ['Baki', 'Bakı', 'Баку'],
      country: 'AZ',
      population: 2_000_000,
    });
    const bak = row({ id: 2, name: 'Bak', country: 'HU', population: 1_500 });
    const beijing = row({
      id: 3,
      name: 'Beijing',
      aliases: ['Bak Ging'],
      country: 'CN',
      population: 20_000_000,
    });

    const az = rankPlaces([beijing, baku, bak], 'Bak', 'az');
    expect(az.map((r) => r.row.id)).toEqual([1, 2, 3]);
    expect(az[0].name).toBe('Baku');

    // Without the home-country bonus the exact name wins.
    expect(rankPlaces([beijing, baku, bak], 'Bak', 'en')[0].row.id).toBe(2);
  });

  it('never shows lowercase transliterations', () => {
    const bacNinh = row({ name: 'Bac Ninh', aliases: ['bakuzan', 'Bac Ninh'] });
    expect(rankPlaces([bacNinh], 'baku', 'az')[0].name).toBe('Bac Ninh');
  });

  it('shows the spelling the user typed', () => {
    const baku = row({
      name: 'Baku',
      aliases: ['Baki', 'Bakı', 'Баку'],
      country: 'AZ',
    });
    expect(rankPlaces([baku], 'Bakı', 'az')[0].name).toBe('Bakı');
    expect(rankPlaces([baku], 'Баку', 'ru')[0].name).toBe('Баку');
    expect(rankPlaces([baku], 'baku', 'en')[0].name).toBe('Baku');
  });
});
