import {
  BadRequestException,
  Controller,
  Get,
  Logger,
  Req,
} from '@nestjs/common';
import { ApiExcludeController } from '@nestjs/swagger';
import { SkipThrottle } from '@nestjs/throttler';
import type { Request } from 'express';
import { Public } from '../common/decorators/public.decorator.js';
import { InsightsService } from '../insights/insights.service.js';
import { TarotService } from '../tarot/tarot.service.js';
import { AdMobVerifier } from './admob.verifier.js';

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** Callbacks from ad networks (no user token: the request is signed). */
@ApiExcludeController()
@Public()
@SkipThrottle()
@Controller('ads')
export class AdsController {
  private readonly logger = new Logger(AdsController.name);

  constructor(
    private readonly verifier: AdMobVerifier,
    private readonly tarot: TarotService,
    private readonly insights: InsightsService,
  ) {}

  /**
   * AdMob rewarded-ad server-side verification. Set this URL as the SSV
   * callback of the rewarded ad unit; the app passes our user id as
   * `user_id` and, as `custom_data`, a tarot reading id or `i:<insight id>`.
   */
  @Get('admob/ssv')
  async admob(@Req() req: Request): Promise<{ ok: true }> {
    const query = req.originalUrl.split('?')[1] ?? '';
    const reward = await this.verifier.verify(query);
    if (!reward) throw new BadRequestException('Invalid signature');
    // AdMob's console "verify URL" sends no user / custom data: accept it.
    const insightId = reward.customData.startsWith('i:')
      ? reward.customData.slice(2)
      : null;
    const target = insightId ?? reward.customData;
    if (!UUID.test(reward.userId) || !UUID.test(target)) return { ok: true };
    const tx = `admob:${reward.transactionId}`;
    try {
      if (insightId)
        await this.insights.recordReward(reward.userId, insightId, tx, 'admob');
      else await this.tarot.recordReward(reward.userId, target, tx, 'admob');
    } catch (err) {
      // A deleted reading or account: acknowledge, nothing to unlock.
      this.logger.warn(`AdMob reward not applied: ${String(err)}`);
    }
    return { ok: true };
  }
}
