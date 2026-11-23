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
  AdRewardDto,
  CreateTarotReadingDto,
  DeepReadingDto,
  TarotReadingDto,
} from './dto/tarot.dto.js';
import { TarotService } from './tarot.service.js';

@ApiTags('tarot')
@ApiBearerAuth()
@Controller('tarot/readings')
export class TarotController {
  constructor(private readonly tarot: TarotService) {}

  /** Saves a drawn spread; its deep reading starts locked (unless Premium). */
  @Post()
  @ApiOkResponse({ type: TarotReadingDto })
  create(
    @CurrentUser() user: AuthUser,
    @Body() dto: CreateTarotReadingDto,
  ): Promise<TarotReadingDto> {
    return this.tarot.create(user.id, dto);
  }

  /** Lock state and progress (polled after a rewarded video). */
  @Get(':id')
  @ApiOkResponse({ type: TarotReadingDto })
  get(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
  ): Promise<TarotReadingDto> {
    return this.tarot.get(user.id, id);
  }

  /** The AI deep reading: 403 `locked`, 503 while it is being written. */
  @Post(':id/deep')
  @HttpCode(200)
  @ApiOkResponse({ type: DeepReadingDto })
  deep(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
  ): Promise<DeepReadingDto> {
    return this.tarot.deep(user.id, id);
  }

  /** Development only (ADS_TRUST_CLIENT): count a test ad the app reports. */
  @Post(':id/ad-reward')
  @HttpCode(200)
  @ApiOkResponse({ type: TarotReadingDto })
  adReward(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: AdRewardDto,
  ): Promise<TarotReadingDto> {
    return this.tarot.recordClientReward(user.id, id, dto.transactionId);
  }
}
