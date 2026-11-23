import {
  Body,
  Controller,
  Get,
  HttpCode,
  Param,
  ParseUUIDPipe,
  Post,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiTags } from '@nestjs/swagger';
import {
  type AuthUser,
  CurrentUser,
} from '../common/decorators/current-user.decorator.js';
import {
  CreateInsightDto,
  InsightAdRewardDto,
  InsightDto,
  InsightResultRequestDto,
  InsightTextDto,
} from './dto/insight.dto.js';
import { InsightsService } from './insights.service.js';

@ApiTags('insights')
@ApiBearerAuth()
@Controller('insights')
export class InsightsController {
  constructor(private readonly insights: InsightsService) {}

  /**
   * Asks for an AI analysis (dream, natal, compatibility, numerology). It
   * starts being written right away; the response says if it is unlocked.
   */
  @Post()
  @ApiOkResponse({ type: InsightDto })
  create(
    @CurrentUser() user: AuthUser,
    @Body() dto: CreateInsightDto,
  ): Promise<InsightDto> {
    return this.insights.create(user.id, dto);
  }

  /** Lock state and progress (polled after a rewarded video). */
  @Get(':id')
  @ApiOkResponse({ type: InsightDto })
  get(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
  ): Promise<InsightDto> {
    return this.insights.get(user.id, id);
  }

  /** The text: 403 `locked`, 503 while it is being written. */
  @Post(':id/result')
  @HttpCode(200)
  @ApiOkResponse({ type: InsightTextDto })
  result(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: InsightResultRequestDto,
  ): Promise<InsightTextDto> {
    return this.insights.result(user.id, id, dto.text);
  }

  /** Development only (ADS_TRUST_CLIENT): count a test ad the app reports. */
  @Post(':id/ad-reward')
  @HttpCode(200)
  @ApiOkResponse({ type: InsightDto })
  adReward(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: InsightAdRewardDto,
  ): Promise<InsightDto> {
    return this.insights.recordClientReward(user.id, id, dto.transactionId);
  }
}
