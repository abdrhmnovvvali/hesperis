import { Module } from '@nestjs/common';
import { AdMobVerifier } from '../ads/admob.verifier.js';
import { AdsController } from '../ads/ads.controller.js';
import { InsightsModule } from '../insights/insights.module.js';
import { TarotController } from './tarot.controller.js';
import { TarotInterpreter } from './tarot.interpreter.js';
import { TarotService } from './tarot.service.js';

@Module({
  imports: [InsightsModule],
  controllers: [TarotController, AdsController],
  providers: [TarotService, TarotInterpreter, AdMobVerifier],
})
export class TarotModule {}
