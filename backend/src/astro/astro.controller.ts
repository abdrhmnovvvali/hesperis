import { Body, Controller, Get, HttpCode, Post, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import {
  type AuthUser,
  CurrentUser,
} from '../common/decorators/current-user.decorator.js';
import {
  type NatalChart,
  type PersonalTransits,
  type SkySnapshot,
  AstroService,
} from './astro.service.js';
import {
  CalendarQueryDto,
  NatalChartDto,
  SkyQueryDto,
  parseInstant,
} from './dto/astro.dto.js';

@ApiTags('astro')
@ApiBearerAuth()
@Controller('astro')
export class AstroController {
  constructor(private readonly astro: AstroService) {}

  /** Natal chart for any birth data (e.g. a partner for synastry). */
  @Post('natal')
  @HttpCode(200)
  natal(@Body() dto: NatalChartDto): NatalChart {
    return this.astro.natal(dto);
  }

  /** Where every planet is right now (or at `at`), Moon phase, retrogrades. */
  @Get('sky')
  sky(@Query() query: SkyQueryDto): SkySnapshot {
    return this.astro.sky(parseInstant(query.at));
  }

  /** Lunations, eclipses, ingresses and stations in a month. */
  @Get('calendar')
  calendar(@Query() query: CalendarQueryDto) {
    return this.astro.calendar(query.month);
  }
}

@ApiTags('me')
@ApiBearerAuth()
@Controller('me')
export class MeAstroController {
  constructor(private readonly astro: AstroService) {}

  /** Natal chart from the stored birth profile. */
  @Get('chart')
  async chart(@CurrentUser() user: AuthUser): Promise<NatalChart> {
    return this.astro.natal(await this.astro.birthDataOf(user.id));
  }

  /** Today's (or `at`) sky against the user's natal chart. */
  @Get('transits')
  async transits(
    @CurrentUser() user: AuthUser,
    @Query() query: SkyQueryDto,
  ): Promise<PersonalTransits> {
    const natal = this.astro.natal(await this.astro.birthDataOf(user.id));
    return this.astro.transits(natal, parseInstant(query.at));
  }
}
