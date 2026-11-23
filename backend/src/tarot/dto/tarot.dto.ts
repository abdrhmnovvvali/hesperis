import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  ArrayMinSize,
  IsArray,
  IsBoolean,
  IsIn,
  IsOptional,
  IsString,
  Matches,
  MaxLength,
  MinLength,
  ValidateNested,
} from 'class-validator';
import { LANGUAGES } from '../../common/astro-names.js';
import { SPREADS } from '../tarot.content.js';

export class DrawnCardDto {
  @ApiProperty({ example: 'major_00' })
  @Matches(
    /^(major_(0\d|1\d|2[01])|(cups|swords|wands|pentacles)_(0[1-9]|1[0-4]))$/,
  )
  id: string;

  @ApiProperty()
  @IsBoolean()
  reversed: boolean;
}

export class CreateTarotReadingDto {
  @ApiProperty({ enum: Object.keys(SPREADS) })
  @IsIn(Object.keys(SPREADS))
  spread: string;

  @ApiProperty({ type: [DrawnCardDto] })
  @IsArray()
  @ArrayMinSize(3)
  @ArrayMaxSize(3)
  @ValidateNested({ each: true })
  @Type(() => DrawnCardDto)
  cards: DrawnCardDto[];

  @ApiPropertyOptional({ maxLength: 300 })
  @IsOptional()
  @IsString()
  @MaxLength(300)
  question?: string;

  @ApiProperty({ enum: LANGUAGES })
  @IsIn(LANGUAGES)
  language: string;
}

export class AdRewardDto {
  @ApiProperty()
  @IsString()
  @MinLength(8)
  @MaxLength(200)
  transactionId: string;
}

export class DeepReadingDto {
  @ApiProperty() overview: string;
  @ApiProperty() cards: { position: string; title: string; body: string }[];
  @ApiProperty() advice: string;
  @ApiProperty({ type: String, nullable: true }) answer: string | null;
}

export class TarotReadingDto {
  @ApiProperty() id: string;
  @ApiProperty() spread: string;
  @ApiProperty() unlocked: boolean;
  @ApiProperty({ type: String, nullable: true, enum: ['premium', 'ads'] })
  unlockedBy: 'premium' | 'ads' | null;
  @ApiProperty() adsWatched: number;
  @ApiProperty() adsRequired: number;
  @ApiProperty({ type: DeepReadingDto, nullable: true })
  deep: DeepReadingDto | null;
}
