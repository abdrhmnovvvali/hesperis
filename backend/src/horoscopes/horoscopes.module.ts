import { Module } from '@nestjs/common';
import { GeminiClient } from '../ai/gemini.client.js';
import { GeminiHoroscopeGenerator } from './generators/gemini.generator.js';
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
    // Gemini when GEMINI_API_KEY is set, otherwise deterministic samples.
    {
      provide: HOROSCOPE_GENERATOR,
      inject: [GeminiClient],
      useFactory: (gemini: GeminiClient) =>
        gemini.enabled
          ? new GeminiHoroscopeGenerator(gemini)
          : new SampleHoroscopeGenerator(),
    },
  ],
  exports: [HoroscopesService],
})
export class HoroscopesModule {}
