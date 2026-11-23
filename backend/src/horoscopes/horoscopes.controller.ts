import { Controller, Get, Param, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { HoroscopeParamsDto, HoroscopeQueryDto } from './dto/horoscope.dto.js';
import {
  type HoroscopeResponse,
  HoroscopesService,
} from './horoscopes.service.js';

@ApiTags('horoscopes')
@ApiBearerAuth()
@Controller('horoscopes')
export class HoroscopesController {
  constructor(private readonly horoscopes: HoroscopesService) {}

  /**
   * `GET /horoscopes/scorpio?period=week&date=2026-11-21&lang=az`
   * TODO(premium): gate week/month detail once RevenueCat entitlements exist.
   */
  @Get(':sign')
  get(
    @Param() params: HoroscopeParamsDto,
    @Query() query: HoroscopeQueryDto,
  ): Promise<HoroscopeResponse> {
    const date = query.date
      ? new Date(`${query.date}T00:00:00.000Z`)
      : new Date();
    return this.horoscopes.get(params.sign, query.period, date, query.lang);
  }
}
