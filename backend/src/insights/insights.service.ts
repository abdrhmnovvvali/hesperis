import { createHash, randomUUID } from 'node:crypto';
import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  Logger,
  NotFoundException,
  ServiceUnavailableException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { SIGNS, type Sign } from '../astro/astro.math.js';
import {
  inBackground,
  retryWhileBusy,
  StillWritingError,
  waitAtMost,
} from '../ai/ai-jobs.js';
import { AstroService } from '../astro/astro.service.js';
import { asLanguage, type Language } from '../common/astro-names.js';
import { type Env, NodeEnv } from '../config/env.validation.js';
import {
  type Insight,
  type InsightKind,
  Prisma,
} from '../generated/prisma/client.js';
import { PrismaService } from '../prisma/prisma.service.js';
import type { CreateInsightDto, InsightDto } from './dto/insight.dto.js';
import { InsightWriter } from './insight.writer.js';
import {
  COMPATIBILITY_MODES,
  type CompatibilityMode,
  compatibilityPrompt,
  dreamPrompt,
  type InsightPrompt,
  type InsightText,
  LIFE_PATHS,
  natalPrompt,
  numerologyPrompt,
} from './insight.writers.js';

/** Rewarded videos that open one locked analysis. */
export const INSIGHT_ADS_REQUIRED = 3;
/** Dream interpretations a free user gets each (UTC) day. */
export const FREE_DREAMS_PER_DAY = 1;
/** A request waits this long for the text, then gets 503 (still writing). */
const ANSWER_WITHIN_MS = 20_000;
/** While the AI is busy, a text keeps being retried this long. */
const KEEP_TRYING_MS = 150_000;
/** How long a dream's interpretation stays in memory (never in the DB). */
const DREAM_TTL_MS = 2 * 60 * 60 * 1000;

interface DreamJob {
  pending: Promise<InsightText>;
  result?: InsightText;
  expiresAt: number;
}

/**
 * AI analyses beyond horoscopes and tarot: dream interpretation, natal
 * chart, sign compatibility and numerology. Each starts being written the
 * moment it is requested, so it is usually ready by the time it is
 * unlocked. Dreams are private: their text and interpretation live only in
 * memory for a short while and are never written to the database.
 */
@Injectable()
export class InsightsService {
  private readonly logger = new Logger(InsightsService.name);
  private readonly texts = new Map<string, Promise<InsightText>>();
  private readonly dreams = new Map<string, DreamJob>();
  private readonly trustClientAds: boolean;

  constructor(
    private readonly prisma: PrismaService,
    private readonly writer: InsightWriter,
    private readonly astro: AstroService,
    config: ConfigService<Env, true>,
  ) {
    this.trustClientAds =
      config.get('NODE_ENV', { infer: true }) !== NodeEnv.Production &&
      config.get('ADS_TRUST_CLIENT', { infer: true }) === 'true';
  }

  async create(userId: string, dto: CreateInsightDto): Promise<InsightDto> {
    const language = asLanguage(dto.language);
    const premium = await this.isPremium(userId);

    if (dto.kind === 'dream') {
      const dream = dto.text?.trim() ?? '';
      if (dream.length < 10)
        throw new BadRequestException('Describe the dream in a few words');
      const free = !premium && (await this.freeDreamsLeft(userId)) > 0;
      const row = await this.prisma.insight.create({
        data: {
          userId,
          kind: 'dream',
          subject: randomUUID(),
          language,
          unlockedBy: premium ? 'premium' : free ? 'free' : null,
          unlockedAt: premium || free ? new Date() : null,
        },
      });
      this.startDream(row.id, dream, language);
      return this.view(row, premium, 0);
    }

    const subject = await this.subjectOf(userId, dto);
    const existing = await this.prisma.insight.findFirst({
      where: { userId, kind: dto.kind, subject, language },
      orderBy: { createdAt: 'desc' },
    });
    const row =
      existing ??
      (await this.prisma.insight.create({
        data: { userId, kind: dto.kind, subject, language },
      }));
    // Write it now (or reuse the shared text): ready when it is opened.
    this.prepare(row);
    return this.view(row, premium, await this.adsWatched(row.id));
  }

  async get(userId: string, id: string): Promise<InsightDto> {
    const row = await this.own(userId, id);
    return this.view(
      row,
      await this.isPremium(userId),
      await this.adsWatched(id),
    );
  }

  /**
   * The text: 403 `locked`, 503 while it is still being written. For a
   * dream the app sends the dream again (the server kept it only in memory).
   */
  async result(
    userId: string,
    id: string,
    dreamText?: string,
  ): Promise<InsightText> {
    const row = await this.own(userId, id);
    const premium = await this.isPremium(userId);
    if (!premium && !row.unlockedBy) {
      throw new ForbiddenException({
        statusCode: 403,
        code: 'locked',
        message: 'Watch the videos or go Premium to open this',
        adsWatched: await this.adsWatched(id),
        adsRequired: INSIGHT_ADS_REQUIRED,
      });
    }
    if (premium && !row.unlockedBy) {
      await this.prisma.insight.update({
        where: { id },
        data: { unlockedBy: 'premium', unlockedAt: new Date() },
      });
    }

    try {
      if (row.kind === 'dream') {
        let job = this.dreams.get(id);
        if (!job || job.expiresAt < Date.now()) {
          const dream = dreamText?.trim() ?? '';
          if (dream.length < 10)
            throw new BadRequestException('Send the dream text again');
          job = this.startDream(id, dream, asLanguage(row.language));
        }
        return await waitAtMost(job.pending, ANSWER_WITHIN_MS);
      }
      return await waitAtMost(this.textFor(row), ANSWER_WITHIN_MS);
    } catch (err) {
      if (err instanceof BadRequestException) throw err;
      // Still running: it keeps going and the app asks again shortly.
      if (!(err instanceof StillWritingError))
        this.logger.warn(`Insight ${row.kind} ${id} failed: ${String(err)}`);
      // Nothing invented: the app says "being written" and retries.
      throw new ServiceUnavailableException(
        'Your reading is being written, try again shortly',
      );
    }
  }

  /** One confirmed rewarded view; the third one unlocks. Replays ignored. */
  async recordReward(
    userId: string,
    insightId: string,
    transactionId: string,
    source: 'admob' | 'dev',
  ): Promise<InsightDto> {
    const row = await this.own(userId, insightId);
    try {
      await this.prisma.adReward.create({
        data: { userId, insightId, transactionId, source },
      });
    } catch (err) {
      if (!(
        err instanceof Prisma.PrismaClientKnownRequestError &&
        err.code === 'P2002'
      ))
        throw err;
    }
    if (
      (await this.adsWatched(insightId)) >= INSIGHT_ADS_REQUIRED &&
      !row.unlockedBy
    ) {
      await this.prisma.insight.updateMany({
        where: { id: insightId, unlockedBy: null },
        data: { unlockedBy: 'ads', unlockedAt: new Date() },
      });
    }
    return this.get(userId, insightId);
  }

  /** Development: an ad view reported by the app itself. */
  recordClientReward(
    userId: string,
    insightId: string,
    transactionId: string,
  ): Promise<InsightDto> {
    if (!this.trustClientAds)
      throw new ForbiddenException('Ad rewards are verified server-side');
    return this.recordReward(userId, insightId, `dev:${transactionId}`, 'dev');
  }

  /** After the birth profile changes: write the natal reading ahead. */
  async warmNatal(userId: string, language: string): Promise<void> {
    if (!this.writer.enabled) return;
    try {
      const subject = await this.natalSubject(userId);
      void inBackground(() =>
        this.text('natal', subject, asLanguage(language), () =>
          this.natalPromptFor(userId, asLanguage(language)),
        ),
      ).catch(() => undefined);
    } catch {
      // No profile yet: nothing to write.
    }
  }

  // ── Writing ──────────────────────────────────────────────────────────

  private prepare(row: Insight): void {
    if (!this.writer.enabled) return;
    this.textFor(row).catch(() => {
      // Logged when the reader asks; that request retries.
    });
  }

  private textFor(row: Insight): Promise<InsightText> {
    const language = asLanguage(row.language);
    switch (row.kind) {
      case 'natal':
        return this.text('natal', row.subject, language, () =>
          this.natalPromptFor(row.userId, language),
        );
      case 'compatibility': {
        const [me, partner, mode] = row.subject.split('|');
        return this.text('compatibility', row.subject, language, () =>
          Promise.resolve(
            compatibilityPrompt(
              me as Sign,
              partner as Sign,
              mode as CompatibilityMode,
              language,
            ),
          ),
        );
      }
      case 'numerology': {
        const [lp, bd, py] = row.subject.split('|').map(Number);
        return this.text('numerology', row.subject, language, () =>
          Promise.resolve(numerologyPrompt(lp, bd, py, language)),
        );
      }
      default:
        return Promise.reject(new Error(`No shared text for ${row.kind}`));
    }
  }

  /** The shared text for kind|subject|language: stored, in flight, or new. */
  private text(
    kind: InsightKind,
    subject: string,
    language: Language,
    promptOf: () => Promise<InsightPrompt>,
  ): Promise<InsightText> {
    const key = `${kind}|${subject}|${language}`;
    let pending = this.texts.get(key);
    if (!pending) {
      pending = (async () => {
        const stored = await this.prisma.insightText.findUnique({
          where: { key },
        });
        if (stored) return stored.payload as unknown as InsightText;
        const spec = await promptOf();
        const text = await retryWhileBusy(
          () => this.writer.write(spec, language),
          KEEP_TRYING_MS,
        );
        await this.prisma.insightText.upsert({
          where: { key },
          create: {
            key,
            kind,
            payload: text as unknown as Prisma.InputJsonValue,
            generator: 'ai',
          },
          update: {},
        });
        return text;
      })().finally(() => this.texts.delete(key));
      this.texts.set(key, pending);
    }
    return pending;
  }

  private startDream(id: string, dream: string, language: Language): DreamJob {
    const now = Date.now();
    for (const [key, job] of this.dreams)
      if (job.expiresAt < now) this.dreams.delete(key);
    const job: DreamJob = {
      pending: Promise.resolve() as unknown as Promise<InsightText>,
      expiresAt: now + DREAM_TTL_MS,
    };
    const spec = dreamPrompt(dream, language);
    job.pending = retryWhileBusy(
      () => this.writer.write(spec, language),
      KEEP_TRYING_MS,
    ).then((text) => (job.result = text));
    // A failure is reported when the reader asks; drop it so a retry
    // starts over.
    job.pending.catch(() => {
      if (this.dreams.get(id) === job) this.dreams.delete(id);
    });
    this.dreams.set(id, job);
    return job;
  }

  // ── Subjects ─────────────────────────────────────────────────────────

  private async subjectOf(
    userId: string,
    dto: CreateInsightDto,
  ): Promise<string> {
    switch (dto.kind) {
      case 'natal':
        return this.natalSubject(userId);
      case 'compatibility': {
        const { sign, partnerSign, mode } = dto;
        if (
          !SIGNS.includes(sign as Sign) ||
          !SIGNS.includes(partnerSign as Sign) ||
          !COMPATIBILITY_MODES.includes(mode as CompatibilityMode)
        )
          throw new BadRequestException('sign, partnerSign and mode needed');
        return `${sign}|${partnerSign}|${mode}`;
      }
      case 'numerology': {
        const { lifePath, birthday, personalYear } = dto;
        const digit = (n?: number) => !!n && n >= 1 && n <= 9;
        if (
          !LIFE_PATHS.includes(lifePath ?? 0) ||
          !digit(birthday) ||
          !digit(personalYear)
        )
          throw new BadRequestException(
            'lifePath, birthday and personalYear needed',
          );
        return `${lifePath}|${birthday}|${personalYear}`;
      }
      default:
        throw new BadRequestException('Unknown kind');
    }
  }

  /** The natal chart's identity: a hash of the birth data (no raw data). */
  private async natalSubject(userId: string): Promise<string> {
    const birth = await this.astro.birthDataOf(userId);
    return createHash('sha256')
      .update(JSON.stringify(birth))
      .digest('hex')
      .slice(0, 32);
  }

  private async natalPromptFor(
    userId: string,
    language: Language,
  ): Promise<InsightPrompt> {
    const chart = this.astro.natal(await this.astro.birthDataOf(userId));
    return natalPrompt(chart, language);
  }

  // ── State ────────────────────────────────────────────────────────────

  private async freeDreamsLeft(userId: string): Promise<number> {
    const start = new Date();
    start.setUTCHours(0, 0, 0, 0);
    const used = await this.prisma.insight.count({
      where: {
        userId,
        kind: 'dream',
        unlockedBy: 'free',
        createdAt: { gte: start },
      },
    });
    return Math.max(0, FREE_DREAMS_PER_DAY - used);
  }

  private async own(userId: string, id: string): Promise<Insight> {
    const row = await this.prisma.insight.findUnique({ where: { id } });
    if (!row || row.userId !== userId) throw new NotFoundException('Not found');
    return row;
  }

  private adsWatched(insightId: string): Promise<number> {
    return this.prisma.adReward.count({ where: { insightId } });
  }

  private async isPremium(userId: string): Promise<boolean> {
    const ent = await this.prisma.entitlement.findUnique({ where: { userId } });
    return !!ent?.premium && (!ent.expiresAt || ent.expiresAt > new Date());
  }

  private view(row: Insight, premium: boolean, adsWatched: number): InsightDto {
    const unlockedBy =
      (row.unlockedBy as InsightDto['unlockedBy']) ??
      (premium ? 'premium' : null);
    return {
      id: row.id,
      kind: row.kind,
      unlocked: !!unlockedBy,
      unlockedBy,
      adsWatched: Math.min(adsWatched, INSIGHT_ADS_REQUIRED),
      adsRequired: INSIGHT_ADS_REQUIRED,
    };
  }
}
