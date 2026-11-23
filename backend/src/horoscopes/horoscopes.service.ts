import {
  Inject,
  Injectable,
  Logger,
  ServiceUnavailableException,
} from '@nestjs/common';
import { Prisma } from '../generated/prisma/client.js';
import { PrismaService } from '../prisma/prisma.service.js';
import { SampleHoroscopeGenerator } from './generators/sample.generator.js';
import {
  HOROSCOPE_GENERATOR,
  type HoroscopeGenerator,
  type HoroscopePayload,
  type Period,
  type Sign,
} from './horoscope.types.js';

export interface HoroscopeResponse extends HoroscopePayload {
  sign: Sign;
  period: Period;
  periodStart: string;
  language: string;
  generator: string;
}

const iso = (d: Date) => d.toISOString().slice(0, 10);

/** Start of the period that contains [date] (UTC calendar). */
export function periodStart(period: Period, date: Date): string {
  const d = new Date(
    Date.UTC(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate()),
  );
  if (period === 'week') {
    const weekday = (d.getUTCDay() + 6) % 7; // Monday = 0
    d.setUTCDate(d.getUTCDate() - weekday);
  } else if (period === 'month') {
    d.setUTCDate(1);
  }
  return iso(d);
}

/**
 * Serves a horoscope from the cache, generating it once on first request.
 * Every user with the same sign/period/day/language shares one row.
 */
@Injectable()
export class HoroscopesService {
  private readonly logger = new Logger(HoroscopesService.name);
  /** Generations in flight, so concurrent first requests share one call. */
  private readonly inFlight = new Map<string, Promise<HoroscopeResponse>>();
  private readonly fallback = new SampleHoroscopeGenerator();

  constructor(
    private readonly prisma: PrismaService,
    @Inject(HOROSCOPE_GENERATOR) private readonly generator: HoroscopeGenerator,
  ) {}

  /**
   * Serves a horoscope from the cache, generating it on first request.
   * Every user with the same sign/period/day/language shares one row.
   * Sample rows are upgraded once an AI generator is configured. If the AI
   * fails the request gets 503 (a stored sample is never shown instead):
   * nothing invented, nothing cached, the next request tries again.
   */
  get(
    sign: Sign,
    period: Period,
    date: Date,
    language: string,
  ): Promise<HoroscopeResponse> {
    const start = periodStart(period, date);
    const id = `${sign}|${period}|${start}|${language}`;
    let pending = this.inFlight.get(id);
    if (!pending) {
      pending = this.load(sign, period, start, language).finally(() =>
        this.inFlight.delete(id),
      );
      this.inFlight.set(id, pending);
    }
    return pending;
  }

  /** Whether the text is stored and current (no generation needed). */
  async has(
    sign: Sign,
    period: Period,
    date: Date,
    language: string,
  ): Promise<boolean> {
    const row = await this.prisma.horoscopeReading.findUnique({
      where: {
        sign_period_periodStart_language: {
          sign,
          period,
          periodStart: new Date(`${periodStart(period, date)}T00:00:00.000Z`),
          language,
        },
      },
      select: { generator: true },
    });
    return (
      !!row &&
      !(
        row.generator === this.fallback.name &&
        this.generator.name !== this.fallback.name
      )
    );
  }

  private async load(
    sign: Sign,
    period: Period,
    start: string,
    language: string,
  ): Promise<HoroscopeResponse> {
    const key = {
      sign,
      period,
      periodStart: new Date(`${start}T00:00:00.000Z`),
      language,
    };
    const where = { sign_period_periodStart_language: key };
    const row = await this.prisma.horoscopeReading.findUnique({ where });
    const upgrade =
      row &&
      row.generator === this.fallback.name &&
      this.generator.name !== this.fallback.name;
    if (row && !upgrade)
      return this.response(
        row.payload,
        row.generator,
        sign,
        period,
        start,
        language,
      );

    const input = { sign, period, periodStart: start, language };
    let payload: HoroscopePayload;
    try {
      payload = await this.generator.generate(input);
    } catch (err) {
      this.logger.warn(
        `Horoscope generation failed (${sign}/${period}/${start}/${language}): ${String(err)}`,
      );
      // Never serve made-up text: the app shows "being prepared" and retries.
      throw new ServiceUnavailableException(
        'Horoscope is being prepared, try again shortly',
      );
    }

    const data = {
      payload: payload as unknown as Prisma.InputJsonValue,
      generator: this.generator.name,
    };
    const saved = await this.prisma.horoscopeReading.upsert({
      where,
      create: { ...key, ...data },
      update: data,
    });
    return this.response(
      saved.payload,
      saved.generator,
      sign,
      period,
      start,
      language,
    );
  }

  private response(
    payload: unknown,
    generator: string,
    sign: Sign,
    period: Period,
    start: string,
    language: string,
  ): HoroscopeResponse {
    return {
      ...(payload as HoroscopePayload),
      sign,
      period,
      periodStart: start,
      language,
      generator,
    };
  }
}
