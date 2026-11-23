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
  ) {}

  /**
   * AdMob rewarded-ad server-side verification. Set this URL as the SSV
   * callback of the rewarded ad unit; the app passes our user id and the
   * tarot reading id as `user_id` / `custom_data`.
   */
  @Get('admob/ssv')
  async admob(@Req() req: Request): Promise<{ ok: true }> {
    const query = req.originalUrl.split('?')[1] ?? '';
    const reward = await this.verifier.verify(query);
    if (!reward) throw new BadRequestException('Invalid signature');
    // AdMob's console "verify URL" sends no user / custom data: accept it.
    if (!UUID.test(reward.userId) || !UUID.test(reward.customData))
      return { ok: true };
    try {
      await this.tarot.recordReward(
        reward.userId,
        reward.customData,
        `admob:${reward.transactionId}`,
        'admob',
      );
    } catch (err) {
      // A deleted reading or account: acknowledge, nothing to unlock.
      this.logger.warn(`AdMob reward not applied: ${String(err)}`);
    }
    return { ok: true };
  }
}
