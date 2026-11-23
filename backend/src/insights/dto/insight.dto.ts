import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
  MinLength,
} from 'class-validator';
import { SIGNS } from '../../astro/astro.math.js';
import { LANGUAGES } from '../../common/astro-names.js';
import { COMPATIBILITY_MODES } from '../insight.writers.js';

export const INSIGHT_KINDS = [
  'dream',
  'natal',
  'compatibility',
  'numerology',
] as const;
export type InsightKindName = (typeof INSIGHT_KINDS)[number];

export class CreateInsightDto {
  @ApiProperty({ enum: INSIGHT_KINDS })
  @IsIn(INSIGHT_KINDS)
  kind: InsightKindName;

  @ApiProperty({ enum: LANGUAGES })
  @IsIn(LANGUAGES)
  language: string;

  /** dream: the dream as written. Interpreted, never stored. */
  @ApiPropertyOptional({ maxLength: 3000 })
  @IsOptional()
  @IsString()
  @MaxLength(3000)
  text?: string;

  /** compatibility: the reader's sign. */
  @ApiPropertyOptional({ enum: SIGNS })
  @IsOptional()
  @IsIn(SIGNS)
  sign?: string;

  /** compatibility: the other person's sign. */
  @ApiPropertyOptional({ enum: SIGNS })
  @IsOptional()
  @IsIn(SIGNS)
  partnerSign?: string;

  /** compatibility: love | friendship | work. */
  @ApiPropertyOptional({ enum: COMPATIBILITY_MODES })
  @IsOptional()
  @IsIn(COMPATIBILITY_MODES)
  mode?: string;

  /** numerology: 1–9, 11, 22 or 33. */
  @ApiPropertyOptional()
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(33)
  lifePath?: number;

  /** numerology: 1–9. */
  @ApiPropertyOptional()
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(9)
  birthday?: number;

  /** numerology: 1–9. */
  @ApiPropertyOptional()
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(9)
  personalYear?: number;
}

export class InsightResultRequestDto {
  /** dream only: the dream again (the server keeps it only in memory). */
  @ApiPropertyOptional({ maxLength: 3000 })
  @IsOptional()
  @IsString()
  @MaxLength(3000)
  text?: string;
}

export class InsightAdRewardDto {
  @ApiProperty()
  @IsString()
  @MinLength(8)
  @MaxLength(200)
  transactionId: string;
}

export class InsightSectionDto {
  @ApiProperty() heading: string;
  @ApiProperty() body: string;
}

export class InsightTextDto {
  @ApiProperty() title: string;
  @ApiProperty() summary: string;
  @ApiProperty({ type: [InsightSectionDto] }) sections: InsightSectionDto[];
  @ApiProperty() advice: string;
}

export class InsightDto {
  @ApiProperty() id: string;
  @ApiProperty({ enum: INSIGHT_KINDS }) kind: InsightKindName;
  @ApiProperty() unlocked: boolean;
  @ApiProperty({
    type: String,
    nullable: true,
    enum: ['free', 'premium', 'ads'],
  })
  unlockedBy: 'free' | 'premium' | 'ads' | null;
  @ApiProperty() adsWatched: number;
  @ApiProperty() adsRequired: number;
}
