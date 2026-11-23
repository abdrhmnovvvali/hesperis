import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { Cron } from '@nestjs/schedule';
import { inBackground } from '../ai/ai-jobs.js';
import { AstroService } from '../astro/astro.service.js';
import type { Sign } from '../astro/astro.math.js';
import { NodeEnv, type Env } from '../config/env.validation.js';
import { HoroscopesService } from '../horoscopes/horoscopes.service.js';
import { PrismaService } from '../prisma/prisma.service.js';
import {
  eveningContent,
  moonContent,
  morningContent,
  type NotificationContent,
  STATION_PLANETS,
  stationContent,
} from './notification-content.js';
import { type PushMessage, PushSender } from './push.sender.js';

/** A push goes out within this many minutes after its local time. */
export const SEND_WINDOW_MINUTES = 60;

/** Same calendar table as the app's ZodiacSign.fromDate. */
const SIGN_STARTS: [number, Sign][] = [
  [120, 'aquarius'],
  [219, 'pisces'],
  [321, 'aries'],
  [420, 'taurus'],
  [521, 'gemini'],
  [621, 'cancer'],
  [723, 'leo'],
  [823, 'virgo'],
  [923, 'libra'],
  [1024, 'scorpio'],
  [1123, 'sagittarius'],
  [1222, 'capricorn'],
];

export function sunSignOf(birthDate: Date): Sign {
  const md = (birthDate.getUTCMonth() + 1) * 100 + birthDate.getUTCDate();
  let sign: Sign = 'capricorn';
  for (const [start, s] of SIGN_STARTS) if (md >= start) sign = s;
  return sign;
}

export interface LocalClock {
  /** YYYY-MM-DD in the zone. */
  date: string;
  /** Minutes since local midnight. */
  minutes: number;
}

export function localClock(now: Date, timezone: string): LocalClock {
  const parts = Object.fromEntries(
    new Intl.DateTimeFormat('en-CA', {
      timeZone: timezone,
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
      hour: '2-digit',
      minute: '2-digit',
      hourCycle: 'h23',
    })
      .formatToParts(now)
      .map((p) => [p.type, p.value]),
  );
  return {
    date: `${parts.year}-${parts.month}-${parts.day}`,
    minutes: Number(parts.hour) * 60 + Number(parts.minute),
  };
}

const toMinutes = (hhmm: string): number => {
  const [h, m] = hhmm.split(':').map(Number);
  return h * 60 + m;
};

/** True from [hhmm] until the window closes (never across midnight). */
export function isDue(hhmm: string, clock: LocalClock): boolean {
  const start = toMinutes(hhmm);
  return clock.minutes >= start && clock.minutes < start + SEND_WINDOW_MINUTES;
}

type Slot = 'lastMorningOn' | 'lastEveningOn' | 'lastEventsOn';

/**
 * Every 5 minutes: sends each user's morning / evening message and the
 * day's New / Full Moon and retrograde-station alerts at their local time.
 * Each (user, slot, local date) is claimed with a conditional update first,
 * so overlapping runs or several API instances never send twice.
 */
@Injectable()
export class NotificationScheduler {
  private readonly logger = new Logger(NotificationScheduler.name);
  private running = false;

  constructor(
    private readonly prisma: PrismaService,
    private readonly sender: PushSender,
    private readonly astro: AstroService,
    private readonly horoscopes: HoroscopesService,
    private readonly config: ConfigService<Env, true>,
  ) {}

  @Cron('*/5 * * * *')
  async onCron(): Promise<void> {
    if (this.config.get('NODE_ENV', { infer: true }) === NodeEnv.Test) return;
    if (!this.sender.enabled || this.running) return;
    this.running = true;
    try {
      const sent = await this.tick(new Date());
      if (sent) this.logger.log(`Sent ${sent} notifications`);
    } catch (err) {
      this.logger.error(`Notification run failed: ${String(err)}`);
    } finally {
      this.running = false;
    }
  }

  /** One pass at [now]; returns how many pushes were delivered. */
  async tick(now: Date): Promise<number> {
    const rows = await this.prisma.notificationSettings.findMany({
      where: {
        user: { devices: { some: {} } },
        OR: [
          { morning: true },
          { evening: true },
          { moon: true },
          { retrograde: true },
        ],
      },
      include: {
        user: {
          select: { devices: { select: { token: true } }, profile: true },
        },
      },
    });

    const messages: PushMessage[] = [];
    for (const row of rows) {
      const clock = localClock(now, row.timezone);
      const contents: NotificationContent[] = [];
      const morningDue = isDue(row.morningTime, clock);

      if (
        row.morning &&
        morningDue &&
        (await this.claim(row.userId, 'lastMorningOn', clock.date))
      ) {
        const content = await this.morning(row.language, row.user.profile, now);
        if (content) contents.push(content);
      }
      if (
        row.evening &&
        isDue(row.eveningTime, clock) &&
        (await this.claim(row.userId, 'lastEveningOn', clock.date))
      ) {
        contents.push(eveningContent(row.language, dayNumber(clock.date)));
      }
      if (
        (row.moon || row.retrograde) &&
        morningDue &&
        (await this.claim(row.userId, 'lastEventsOn', clock.date))
      ) {
        contents.push(...this.events(row, clock.date));
      }

      for (const content of contents) {
        for (const { token } of row.user.devices)
          messages.push({ token, content });
      }
    }

    if (!messages.length) return 0;
    const { sent, invalidTokens } = await this.sender.send(messages);
    if (invalidTokens.length) {
      await this.prisma.pushDevice.deleteMany({
        where: { token: { in: invalidTokens } },
      });
    }
    return sent;
  }

  /** Marks the slot done for [date]; false when another run already did. */
  private async claim(
    userId: string,
    slot: Slot,
    date: string,
  ): Promise<boolean> {
    const day = new Date(`${date}T00:00:00.000Z`);
    const { count } = await this.prisma.notificationSettings.updateMany({
      where: { userId, OR: [{ [slot]: null }, { [slot]: { not: day } }] },
      data: { [slot]: day },
    });
    return count === 1;
  }

  private async morning(
    language: string,
    profile: { name: string; birthDate: Date } | null,
    now: Date,
  ): Promise<NotificationContent | null> {
    if (!profile) return null;
    const name = profile.name.split(' ')[0] || null;
    try {
      const reading = await inBackground(() =>
        this.horoscopes.get(sunSignOf(profile.birthDate), 'day', now, language),
      );
      return morningContent(language, name, reading.summary);
    } catch (err) {
      // AI busy: still remind, without inventing a line from the sky.
      this.logger.warn(`Morning reading unavailable: ${String(err)}`);
      return morningContent(language, name, null);
    }
  }

  /** New / Full Moons, eclipses and stations whose local date is [date]. */
  private events(
    row: {
      moon: boolean;
      retrograde: boolean;
      timezone: string;
      language: string;
    },
    date: string,
  ): NotificationContent[] {
    const months = new Set([
      date.slice(0, 7),
      shiftMonth(date.slice(0, 7), -1),
      shiftMonth(date.slice(0, 7), 1),
    ]);
    const out: NotificationContent[] = [];
    // An eclipse is also a New / Full Moon: send one Moon push, the eclipse.
    let moon: NotificationContent | null = null;
    let moonIsEclipse = false;
    for (const month of months) {
      for (const e of this.astro.calendar(month).events) {
        if (localClock(new Date(e.at), row.timezone).date !== date) continue;
        if (
          row.moon &&
          (e.type === 'newMoon' ||
            e.type === 'fullMoon' ||
            e.type === 'solarEclipse' ||
            e.type === 'lunarEclipse')
        ) {
          const eclipse =
            e.type === 'solarEclipse' || e.type === 'lunarEclipse';
          if (!moon || (eclipse && !moonIsEclipse)) {
            moon = moonContent(row.language, e.type, e.sign);
            moonIsEclipse = eclipse;
          }
        } else if (
          row.retrograde &&
          (e.type === 'stationRetrograde' || e.type === 'stationDirect') &&
          STATION_PLANETS.has(e.planet)
        ) {
          out.push(stationContent(row.language, e.type, e.planet));
        }
      }
    }
    return moon ? [moon, ...out] : out;
  }
}

const dayNumber = (date: string): number =>
  Math.floor(Date.parse(`${date}T00:00:00Z`) / 86_400_000);

function shiftMonth(month: string, by: number): string {
  const [y, m] = month.split('-').map(Number);
  const d = new Date(Date.UTC(y, m - 1 + by, 1));
  return d.toISOString().slice(0, 7);
}
