import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsDateString, IsIn, IsOptional, Matches } from 'class-validator';
import { LANGUAGES, type Language } from '../../users/dto/profile.dto.js';
import { PERIODS, type Period, SIGNS, type Sign } from '../horoscope.types.js';

export class HoroscopeParamsDto {
  @ApiProperty({ enum: SIGNS })
  @IsIn(SIGNS)
  sign: Sign;
}

export class HoroscopeQueryDto {
  @ApiPropertyOptional({ enum: PERIODS, default: 'day' })
  @IsOptional()
  @IsIn(PERIODS)
  period: Period = 'day';

  @ApiPropertyOptional({
    example: '2026-11-21',
    description: 'Defaults to today (UTC)',
  })
  @IsOptional()
  @IsDateString({ strict: true })
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  date?: string;

  @ApiPropertyOptional({ enum: LANGUAGES, default: 'az' })
  @IsOptional()
  @IsIn(LANGUAGES)
  lang: Language = 'az';
}
