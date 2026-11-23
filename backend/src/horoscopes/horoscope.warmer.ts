import {
  Inject,
  Injectable,
  Logger,
  type OnApplicationBootstrap,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { Cron } from '@nestjs/schedule';
import { inBackground } from '../ai/ai-jobs.js';
import { LANGUAGES } from '../common/astro-names.js';
import { type Env, NodeEnv } from '../config/env.validation.js';
import {
  HOROSCOPE_GENERATOR,
  type HoroscopeGenerator,
  type Period,
  SIGNS,
} from './horoscope.types.js';
import { HoroscopesService, periodStart } from './horoscopes.service.js';

const DAY_MS = 86_400_000;
/** After this many failures in a row the AI is down: wait for the next run. */
const GIVE_UP_AFTER = 3;

/** What the app may ask for around [now]: day, week and month starts. */
export function warmTargets(now: Date): { period: Period; date: Date }[] {
  const today = new Date(now);
  const tomorrow = new Date(now.getTime() + DAY_MS);
  const nextWeek = new Date(now.getTime() + 7 * DAY_MS);
  const targets: { period: Period; date: Date }[] = [
    { period: 'day', date: today },
    // Users east of UTC are already in tomorrow; and it is ready at midnight.
    { period: 'day', date: tomorrow },
    { period: 'week', date: today },
    { period: 'month', date: today },
  ];
  // Close to the next week / month: write those ahead too.
  if (periodStart('week', tomorrow) !== periodStart('week', today))
    targets.push({ period: 'week', date: nextWeek });
  if (periodStart('month', tomorrow) !== periodStart('month', today))
    targets.push({ period: 'month', date: tomorrow });
  return targets;
}

/**
 * Writes every horoscope (sign × language × period) before anyone asks,
 * so the app reads a stored text instantly. Runs at startup and every 10
 * minutes; only missing texts are written, so a run with all of them in
 * place costs nothing. When the AI is busy it stops and the next run
 * carries on.
 */
@Injectable()
export class HoroscopeWarmer implements OnApplicationBootstrap {
  private readonly logger = new Logger(HoroscopeWarmer.name);
  private readonly enabled: boolean;
  private running = false;

  constructor(
    private readonly horoscopes: HoroscopesService,
    @Inject(HOROSCOPE_GENERATOR) generator: HoroscopeGenerator,
    config: ConfigService<Env, true>,
  ) {
    this.enabled =
      generator.name !== 'sample' &&
      config.get('NODE_ENV', { infer: true }) !== NodeEnv.Test;
  }

  onApplicationBootstrap(): void {
    if (this.enabled) setTimeout(() => void this.run(), 15_000).unref();
  }

  @Cron('*/10 * * * *')
  async onCron(): Promise<void> {
    if (this.enabled) await this.run();
  }

  /** One pass over everything missing. Returns how many were written. */
  run(now = new Date()): Promise<number> {
    // Paced by the Gemini client: people in the app go first.
    return inBackground(() => this.pass(now));
  }

  private async pass(now: Date): Promise<number> {
    if (this.running) return 0;
    this.running = true;
    let written = 0;
    let failures = 0;
    try {
      for (const { period, date } of warmTargets(now)) {
        for (const language of LANGUAGES) {
          for (const sign of SIGNS) {
            if (await this.horoscopes.has(sign, period, date, language))
              continue;
            try {
              await this.horoscopes.get(sign, period, date, language);
              written++;
              failures = 0;
            } catch {
              if (++failures >= GIVE_UP_AFTER) {
                this.logger.warn(
                  `AI busy, pausing after ${written} written; next run continues`,
                );
                return written;
              }
            }
          }
        }
      }
      if (written) this.logger.log(`Wrote ${written} horoscopes ahead`);
      return written;
    } finally {
      this.running = false;
    }
  }
}
