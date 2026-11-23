import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  ArrayMaxSize,
  IsArray,
  IsDateString,
  IsIn,
  IsLatitude,
  IsLongitude,
  IsOptional,
  IsString,
  IsTimeZone,
  Length,
  Matches,
  MaxLength,
} from 'class-validator';

export const INTERESTS = [
  'love',
  'career',
  'money',
  'growth',
  'spirit',
  'calm',
] as const;
export const RELATIONSHIPS = [
  'single',
  'dating',
  'partner',
  'complex',
] as const;
export const LANGUAGES = ['az', 'en', 'ru', 'tr'] as const;
export type Language = (typeof LANGUAGES)[number];

/** Mirrors the app's UserProfileLocalModel. */
export class UpsertProfileDto {
  @ApiProperty({ example: 'Nərmin' })
  @IsString()
  @Length(1, 60)
  name: string;

  @ApiProperty({
    example: '1997-11-14',
    description: 'Calendar date (YYYY-MM-DD)',
  })
  @IsDateString({ strict: true })
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  birthDate: string;

  @ApiPropertyOptional({
    example: '06:40',
    description: 'Local time HH:mm; omit if unknown',
  })
  @IsOptional()
  @Matches(/^([01]\d|2[0-3]):[0-5]\d$/)
  birthTime?: string;

  @ApiPropertyOptional({ example: 'Bakı' })
  @IsOptional()
  @IsString()
  @MaxLength(120)
  birthPlace?: string;

  @ApiPropertyOptional() @IsOptional() @IsLatitude() latitude?: number;
  @ApiPropertyOptional() @IsOptional() @IsLongitude() longitude?: number;

  @ApiPropertyOptional({ example: 'Asia/Baku' })
  @IsOptional()
  @IsTimeZone()
  timezone?: string;

  @ApiPropertyOptional({ enum: INTERESTS, isArray: true })
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(INTERESTS.length)
  @IsIn(INTERESTS, { each: true })
  interests?: string[];

  @ApiPropertyOptional({ enum: RELATIONSHIPS })
  @IsOptional()
  @IsIn(RELATIONSHIPS)
  relationship?: string;

  @ApiPropertyOptional({ enum: LANGUAGES })
  @IsOptional()
  @IsIn(LANGUAGES)
  language?: Language;
}

export class ProfileDto {
  @ApiProperty() name: string;
  @ApiProperty() birthDate: string;
  @ApiPropertyOptional() birthTime: string | null;
  @ApiPropertyOptional() birthPlace: string | null;
  @ApiPropertyOptional() latitude: number | null;
  @ApiPropertyOptional() longitude: number | null;
  @ApiPropertyOptional() timezone: string | null;
  @ApiProperty({ isArray: true, type: String }) interests: string[];
  @ApiPropertyOptional() relationship: string | null;
  @ApiProperty() language: string;
}

export class MeDto {
  @ApiProperty() id: string;
  @ApiProperty() createdAt: string;
  @ApiProperty() premium: boolean;
  @ApiPropertyOptional({ type: ProfileDto, nullable: true })
  profile: ProfileDto | null;
}
