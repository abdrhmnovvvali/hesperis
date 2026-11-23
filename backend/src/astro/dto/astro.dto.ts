import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsDateString,
  IsInt,
  IsLatitude,
  IsLongitude,
  IsOptional,
  IsTimeZone,
  Matches,
  Max,
  Min,
} from 'class-validator';

export class NatalChartDto {
  @ApiProperty({
    example: '1997-11-14',
    description: 'Local calendar date of birth',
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

  @ApiPropertyOptional({ example: 40.4093 })
  @IsOptional()
  @IsLatitude()
  latitude?: number;

  @ApiPropertyOptional({ example: 49.8671 })
  @IsOptional()
  @IsLongitude()
  longitude?: number;

  @ApiPropertyOptional({
    example: 'Asia/Baku',
    description: 'IANA zone of the birth place',
  })
  @IsOptional()
  @IsTimeZone()
  timezone?: string;

  @ApiPropertyOptional({
    example: 240,
    description:
      'UTC offset of the birth moment in minutes, used only without a place (e.g. the phone zone)',
  })
  @IsOptional()
  @IsInt()
  @Min(-840)
  @Max(840)
  utcOffsetMinutes?: number;
}

export class SkyQueryDto {
  @ApiPropertyOptional({
    example: '2026-11-21T12:00:00Z',
    description: 'ISO instant or YYYY-MM-DD (noon UTC); defaults to now',
  })
  @IsOptional()
  @IsDateString({ strict: true })
  at?: string;
}

export class CalendarQueryDto {
  @ApiProperty({
    example: '2026-11',
    description: 'Calendar month (UTC), 1900-2100',
  })
  @Matches(/^(19\d\d|20\d\d|2100)-(0[1-9]|1[0-2])$/)
  month: string;
}

/** `YYYY-MM-DD` means noon UTC that day; anything else is an ISO instant. */
export const parseInstant = (value?: string): Date =>
  !value
    ? new Date()
    : /^\d{4}-\d{2}-\d{2}$/.test(value)
      ? new Date(`${value}T12:00:00Z`)
      : new Date(value);
