import { Module } from '@nestjs/common';
import { AiClient } from '../ai/ai.client.js';
import { AiHoroscopeGenerator } from './generators/ai.generator.js';
import { SampleHoroscopeGenerator } from './generators/sample.generator.js';
import { HOROSCOPE_GENERATOR } from './horoscope.types.js';
import { HoroscopesController } from './horoscopes.controller.js';
import { HoroscopeWarmer } from './horoscope.warmer.js';
import { HoroscopesService } from './horoscopes.service.js';

@Module({
  controllers: [HoroscopesController],
  providers: [
    HoroscopesService,
    HoroscopeWarmer,
    // Claude when ANTHROPIC_API_KEY is set, otherwise deterministic samples.
    {
      provide: HOROSCOPE_GENERATOR,
      inject: [AiClient],
      useFactory: (ai: AiClient) =>
        ai.enabled
          ? new AiHoroscopeGenerator(ai)
          : new SampleHoroscopeGenerator(),
    },
  ],
  exports: [HoroscopesService],
})
export class HoroscopesModule {}
