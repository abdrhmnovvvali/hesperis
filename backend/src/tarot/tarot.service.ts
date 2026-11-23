import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  Logger,
  NotFoundException,
  ServiceUnavailableException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
  retryWhileBusy,
  StillWritingError,
  waitAtMost,
} from '../ai/ai-jobs.js';
import { asLanguage } from '../common/astro-names.js';
import { type Env, NodeEnv } from '../config/env.validation.js';
import { Prisma, type TarotReading } from '../generated/prisma/client.js';
import { PrismaService } from '../prisma/prisma.service.js';
import type {
  CreateTarotReadingDto,
  DeepReadingDto,
  TarotReadingDto,
} from './dto/tarot.dto.js';
import type { Spread } from './tarot.content.js';
import {
  type DeepReading,
  type DrawnCard,
  TarotInterpreter,
} from './tarot.interpreter.js';

/** A request waits this long for the reading, then gets 503. */
const ANSWER_WITHIN_MS = 20_000;
/** While the AI is busy, a reading keeps being retried this long. */
const KEEP_TRYING_MS = 150_000;

/** Rewarded videos that open one reading's deep interpretation. */
export const ADS_REQUIRED = 3;

/**
 * Tarot readings and their lock: the deep (AI) interpretation opens for
 * Premium, or after [ADS_REQUIRED] rewarded videos confirmed by the ad
 * network for that reading.
 */
@Injectable()
export class TarotService {
  private readonly logger = new Logger(TarotService.name);
  private readonly inFlight = new Map<string, Promise<DeepReading>>();
  private readonly trustClientAds: boolean;

  constructor(
    private readonly prisma: PrismaService,
    private readonly interpreter: TarotInterpreter,
    config: ConfigService<Env, true>,
  ) {
    this.trustClientAds =
      config.get('NODE_ENV', { infer: true }) !== NodeEnv.Production &&
      config.get('ADS_TRUST_CLIENT', { infer: true }) === 'true';
  }

  async create(
    userId: string,
    dto: CreateTarotReadingDto,
  ): Promise<TarotReadingDto> {
    if (new Set(dto.cards.map((c) => c.id)).size !== dto.cards.length) {
      throw new BadRequestException('The same card was drawn twice');
    }
    const row = await this.prisma.tarotReading.create({
      data: {
        userId,
        spread: dto.spread,
        cards: dto.cards.map((c) => ({ id: c.id, reversed: c.reversed })),
        question: dto.question?.trim() || null,
        language: asLanguage(dto.language),
      },
    });
    // Start writing now: by the time the videos are watched (or a Premium
    // reader taps "more") the text is ready. Still shown only once unlocked.
    this.prepare(row);
    return this.view(row, await this.isPremium(userId), 0);
  }

  /** Writes the deep reading in the background (once per reading). */
  private prepare(row: TarotReading): void {
    if (!this.interpreter.enabled || this.inFlight.has(row.id)) return;
    this.writeOnce(row).catch(() => {
      // Logged in write(); the reader's request retries.
    });
  }

  private writeOnce(row: TarotReading): Promise<DeepReading> {
    let pending = this.inFlight.get(row.id);
    if (!pending) {
      pending = this.write(row).finally(() => this.inFlight.delete(row.id));
      this.inFlight.set(row.id, pending);
    }
    return pending;
  }

  async get(userId: string, id: string): Promise<TarotReadingDto> {
    const row = await this.own(userId, id);
    return this.view(
      row,
      await this.isPremium(userId),
      await this.adsWatched(id),
    );
  }

  /** The deep interpretation: 403 while locked, written once, then cached. */
  async deep(userId: string, id: string): Promise<DeepReadingDto> {
    const row = await this.own(userId, id);
    const premium = await this.isPremium(userId);
    if (!premium && !row.unlockedBy) {
      throw new ForbiddenException({
        statusCode: 403,
        code: 'locked',
        message: 'Watch the videos or go Premium to open this reading',
        adsWatched: await this.adsWatched(id),
        adsRequired: ADS_REQUIRED,
      });
    }
    if (premium && !row.unlockedBy) {
      await this.prisma.tarotReading.update({
        where: { id },
        data: { unlockedBy: 'premium', unlockedAt: new Date() },
      });
    }
    if (row.deep) return row.deep as unknown as DeepReadingDto;
    try {
      // Never hang past the app's timeout: 503 while it is still written.
      return await waitAtMost(this.writeOnce(row), ANSWER_WITHIN_MS);
    } catch (err) {
      if (err instanceof StillWritingError)
        throw new ServiceUnavailableException(
          'Your reading is being written, try again shortly',
        );
      throw err;
    }
  }

  /**
   * One confirmed rewarded view for [readingId]. Replays (same
   * transaction id) are ignored; the third view unlocks the reading.
   */
  async recordReward(
    userId: string,
    readingId: string,
    transactionId: string,
    source: 'admob' | 'dev',
  ): Promise<TarotReadingDto> {
    const row = await this.own(userId, readingId);
    try {
      await this.prisma.adReward.create({
        data: { userId, readingId, transactionId, source },
      });
    } catch (err) {
      if (!(
        err instanceof Prisma.PrismaClientKnownRequestError &&
        err.code === 'P2002'
      ))
        throw err;
    }
    const watched = await this.adsWatched(readingId);
    if (watched >= ADS_REQUIRED && !row.unlockedBy) {
      await this.prisma.tarotReading.updateMany({
        where: { id: readingId, unlockedBy: null },
        data: { unlockedBy: 'ads', unlockedAt: new Date() },
      });
    }
    return this.get(userId, readingId);
  }

  /** Development: an ad view reported by the app itself. */
  async recordClientReward(
    userId: string,
    readingId: string,
    transactionId: string,
  ): Promise<TarotReadingDto> {
    if (!this.trustClientAds)
      throw new ForbiddenException('Ad rewards are verified server-side');
    return this.recordReward(userId, readingId, `dev:${transactionId}`, 'dev');
  }

  private async write(row: TarotReading): Promise<DeepReading> {
    // Written in the background meanwhile? Then it is stored already.
    const stored = await this.prisma.tarotReading.findUnique({
      where: { id: row.id },
      select: { deep: true },
    });
    if (stored?.deep) return stored.deep as unknown as DeepReading;
    if (!this.interpreter.enabled) {
      throw new ServiceUnavailableException(
        'Readings are not available right now',
      );
    }
    let deep: DeepReading;
    try {
      deep = await retryWhileBusy(
        () =>
          this.interpreter.interpret({
            spread: row.spread as Spread,
            cards: row.cards as unknown as DrawnCard[],
            question: row.question,
            language: asLanguage(row.language),
          }),
        KEEP_TRYING_MS,
      );
    } catch (err) {
      this.logger.warn(`Tarot reading ${row.id} failed: ${String(err)}`);
      // Nothing invented: the app says "being written" and retries.
      throw new ServiceUnavailableException(
        'Your reading is being written, try again shortly',
      );
    }
    await this.prisma.tarotReading.update({
      where: { id: row.id },
      data: { deep: deep as unknown as Prisma.InputJsonValue },
    });
    return deep;
  }

  private async own(userId: string, id: string): Promise<TarotReading> {
    const row = await this.prisma.tarotReading.findUnique({ where: { id } });
    if (!row || row.userId !== userId)
      throw new NotFoundException('Reading not found');
    return row;
  }

  private adsWatched(readingId: string): Promise<number> {
    return this.prisma.adReward.count({ where: { readingId } });
  }

  private async isPremium(userId: string): Promise<boolean> {
    const ent = await this.prisma.entitlement.findUnique({ where: { userId } });
    return !!ent?.premium && (!ent.expiresAt || ent.expiresAt > new Date());
  }

  private view(
    row: TarotReading,
    premium: boolean,
    adsWatched: number,
  ): TarotReadingDto {
    const unlockedBy =
      (row.unlockedBy as 'premium' | 'ads' | null) ??
      (premium ? 'premium' : null);
    return {
      id: row.id,
      spread: row.spread,
      unlocked: !!unlockedBy,
      unlockedBy,
      adsWatched: Math.min(adsWatched, ADS_REQUIRED),
      adsRequired: ADS_REQUIRED,
      deep: unlockedBy
        ? ((row.deep as unknown as DeepReadingDto | null) ?? null)
        : null,
    };
  }
}
