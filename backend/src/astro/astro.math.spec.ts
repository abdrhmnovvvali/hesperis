import {
  angleDiff,
  angles,
  findAspects,
  houseOf,
  houses,
  moonState,
  planetLongitude,
  planetPositions,
  skyEvents,
  zodiac,
  zonedToUtc,
} from './astro.math.js';

const BAKU = { lat: 40.37767, lon: 49.89201 };

describe('astro math', () => {
  it('matches published positions at J2000.0', () => {
    const j2000 = new Date('2000-01-01T12:00:00Z');
    // Apparent Sun 280.37°, Moon 223.32° (true ecliptic of date).
    expect(planetLongitude('sun', j2000)).toBeCloseTo(280.37, 1);
    expect(planetLongitude('moon', j2000)).toBeCloseTo(223.32, 1);
  });

  it('converts local birth time with historical zone offsets', () => {
    // Baku was UTC+4 in November 1997 and UTC+5 (DST) in July 1997.
    expect(zonedToUtc('1997-11-14', '06:40', 'Asia/Baku').toISOString()).toBe(
      '1997-11-14T02:40:00.000Z',
    );
    expect(zonedToUtc('1997-07-01', '12:00', 'Asia/Baku').toISOString()).toBe(
      '1997-07-01T07:00:00.000Z',
    );
    expect(zonedToUtc('2020-01-01', '00:00', 'UTC').toISOString()).toBe(
      '2020-01-01T00:00:00.000Z',
    );
  });

  it('places the ascendant east of the MC and the pre-dawn Sun in house 1', () => {
    const utc = zonedToUtc('1997-11-14', '06:40', 'Asia/Baku');
    const a = angles(utc, BAKU.lat, BAKU.lon);
    expect(zodiac(a.ascendant).sign).toBe('scorpio');
    expect(zodiac(a.midheaven).sign).toBe('leo');
    const h = houses(a, BAKU.lat);
    expect(h.system).toBe('placidus');
    expect(houseOf(planetLongitude('sun', utc), h.cusps)).toBe(1);
  });

  it('builds 12 ordered Placidus cusps with opposite pairs', () => {
    for (const lat of [-45, 0, 21.3, 40.4, 60]) {
      const a = angles(new Date('2024-03-20T08:00:00Z'), lat, 30);
      const h = houses(a, lat);
      expect(h.system).toBe('placidus');
      expect(h.cusps[0]).toBeCloseTo(a.ascendant, 6);
      expect(h.cusps[9]).toBeCloseTo(a.midheaven, 6);
      for (let i = 0; i < 6; i++) {
        expect(Math.abs(angleDiff(h.cusps[i], h.cusps[i + 6]))).toBeCloseTo(
          180,
          6,
        );
      }
      // Cusps advance counter-clockwise through the zodiac.
      for (let i = 0; i < 12; i++) {
        expect(angleDiff(h.cusps[i], h.cusps[(i + 1) % 12])).toBeGreaterThan(0);
      }
    }
  });

  it('falls back to Porphyry above the polar circle', () => {
    const a = angles(new Date('1997-11-14T02:40:00Z'), 69.65, 18.96);
    expect(houses(a, 69.65).system).toBe('porphyry');
  });

  it('flags retrograde planets', () => {
    // Saturn, Uranus and Neptune were retrograde on 22 Nov 2026.
    const retro = planetPositions(new Date('2026-11-22T12:00:00Z'))
      .filter((p) => p.retrograde)
      .map((p) => p.planet);
    expect(retro).toEqual(['saturn', 'uranus', 'neptune']);
  });

  it('finds aspects within orb, closest first', () => {
    const aspects = findAspects([
      { name: 'a', longitude: 10 },
      { name: 'b', longitude: 131 }, // trine, orb 1
      { name: 'c', longitude: 100.5 }, // square to a, orb 0.5
    ]);
    expect(aspects.map((x) => [x.a, x.b, x.type])).toEqual([
      ['a', 'c', 'square'],
      ['a', 'b', 'trine'],
    ]);
  });

  it('describes the Moon', () => {
    const m = moonState(new Date('2026-11-24T14:54:00Z'));
    expect(m.phase).toBe('fullMoon');
    expect(m.sign).toBe('gemini');
    expect(m.illumination).toBeGreaterThan(0.99);
  });

  it('lists the sky events of November 2026', () => {
    const events = skyEvents(
      new Date('2026-11-01T00:00:00Z'),
      new Date('2026-12-01T00:00:00Z'),
    );
    const find = (type: string, planet?: string) =>
      events.find(
        (e) =>
          e.type === type &&
          (!planet || ('planet' in e && e.planet === planet)),
      );
    expect(find('newMoon')).toMatchObject({ sign: 'scorpio' });
    expect(find('newMoon')!.at.slice(0, 10)).toBe('2026-11-09');
    expect(find('fullMoon')!.at.slice(0, 10)).toBe('2026-11-24');
    expect(find('stationDirect', 'mercury')!.at.slice(0, 10)).toBe(
      '2026-11-13',
    );
    expect(find('ingress', 'sun')).toMatchObject({ sign: 'sagittarius' });
    expect(find('ingress', 'sun')!.at.slice(0, 10)).toBe('2026-11-22');
    const times = events.map((e) => e.at);
    expect(times).toEqual([...times].sort());
  });

  it('reports eclipses', () => {
    // Total lunar eclipse of 3 March 2026.
    const events = skyEvents(
      new Date('2026-03-01T00:00:00Z'),
      new Date('2026-04-01T00:00:00Z'),
    );
    const eclipse = events.find((e) => e.type === 'lunarEclipse');
    expect(eclipse).toMatchObject({ kind: 'total' });
    expect(eclipse!.at.slice(0, 10)).toBe('2026-03-03');
  });
});
