import { isDue, localClock, sunSignOf } from './notification.scheduler.js';
import {
  eveningContent,
  moonContent,
  morningContent,
  stationContent,
  teaser,
} from './notification-content.js';

describe('notification timing', () => {
  it('reads the local date and time in the user zone, across midnight and DST', () => {
    // 2026-11-22 20:45 UTC = 00:45 next day in Baku (UTC+4).
    expect(localClock(new Date('2026-11-22T20:45:00Z'), 'Asia/Baku')).toEqual({
      date: '2026-11-23',
      minutes: 45,
    });
    // New York is UTC-4 in July, UTC-5 in November.
    expect(
      localClock(new Date('2026-07-01T12:30:00Z'), 'America/New_York').minutes,
    ).toBe(8 * 60 + 30);
    expect(
      localClock(new Date('2026-11-22T13:30:00Z'), 'America/New_York').minutes,
    ).toBe(8 * 60 + 30);
  });

  it('is due from the chosen time for one hour', () => {
    const at = (h: number, m: number) => ({
      date: '2026-11-22',
      minutes: h * 60 + m,
    });
    expect(isDue('08:30', at(8, 29))).toBe(false);
    expect(isDue('08:30', at(8, 30))).toBe(true);
    expect(isDue('08:30', at(9, 29))).toBe(true);
    expect(isDue('08:30', at(9, 30))).toBe(false);
    expect(isDue('23:30', at(0, 10))).toBe(false);
  });

  it('uses the same sun-sign table as the app', () => {
    expect(sunSignOf(new Date('1997-11-14'))).toBe('scorpio');
    expect(sunSignOf(new Date('1990-11-23'))).toBe('sagittarius');
    expect(sunSignOf(new Date('1990-01-05'))).toBe('capricorn');
    expect(sunSignOf(new Date('1990-12-22'))).toBe('capricorn');
    expect(sunSignOf(new Date('1990-01-20'))).toBe('aquarius');
  });
});

describe('notification content', () => {
  it('builds localized messages with routes', () => {
    expect(
      morningContent('az', 'Aysel', 'Bu gün sənin günündür. Daha çox mətn.'),
    ).toEqual({
      type: 'morning',
      title: 'Səhər mesajın hazırdır',
      body: 'Aysel, bu gün sənin günündür.',
      route: '/cosmos/horoscope',
    });
    expect(eveningContent('en', 3).title).toBe('Close your day');
    expect(moonContent('az', 'fullMoon', 'gemini')).toMatchObject({
      title: 'Bu gün Tam Ay · Əkizlər',
      route: '/ritual/full-moon',
    });
    expect(moonContent('ru', 'lunarEclipse', 'virgo').title).toBe(
      'Сегодня лунное затмение · Дева',
    );
    expect(stationContent('tr', 'stationRetrograde', 'mercury').title).toBe(
      'Merkür bugün retro hareketine başlıyor',
    );
    // Unknown language falls back to Azerbaijani.
    expect(eveningContent('de', 0).title).toBe('Günü bağla');
  });

  it('keeps lock-screen previews short', () => {
    expect(teaser('a'.repeat(300)).length).toBe(160);
  });
});
