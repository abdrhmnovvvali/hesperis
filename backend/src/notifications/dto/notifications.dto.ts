import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsBoolean,
  IsEnum,
  IsIn,
  IsOptional,
  IsString,
  IsTimeZone,
  Matches,
  MaxLength,
  MinLength,
} from 'class-validator';
import { DevicePlatform } from '../../generated/prisma/enums.js';
import { LANGUAGES } from '../notification-content.js';

const HHMM = /^([01]\d|2[0-3]):[0-5]\d$/;

export class RegisterDeviceDto {
  /** FCM registration token of this install. */
  @ApiProperty()
  @IsString()
  @MinLength(20)
  @MaxLength(4096)
  token: string;

  @ApiProperty({ enum: DevicePlatform })
  @IsEnum(DevicePlatform)
  platform: DevicePlatform;
}

export class RemoveDeviceDto {
  @ApiProperty()
  @IsString()
  @MinLength(20)
  @MaxLength(4096)
  token: string;
}

/** Partial update: only the given fields change. */
export class UpdateNotificationSettingsDto {
  @ApiPropertyOptional() @IsOptional() @IsBoolean() morning?: boolean;

  @ApiPropertyOptional({ example: '08:30' })
  @IsOptional()
  @Matches(HHMM, { message: 'morningTime must be HH:mm' })
  morningTime?: string;

  @ApiPropertyOptional() @IsOptional() @IsBoolean() evening?: boolean;

  @ApiPropertyOptional({ example: '21:30' })
  @IsOptional()
  @Matches(HHMM, { message: 'eveningTime must be HH:mm' })
  eveningTime?: string;

  @ApiPropertyOptional() @IsOptional() @IsBoolean() moon?: boolean;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() retrograde?: boolean;

  @ApiPropertyOptional({ example: 'Asia/Baku' })
  @IsOptional()
  @IsTimeZone()
  timezone?: string;

  @ApiPropertyOptional({ enum: LANGUAGES })
  @IsOptional()
  @IsIn(LANGUAGES)
  language?: string;
}

export class NotificationSettingsDto {
  @ApiProperty() morning: boolean;
  @ApiProperty() morningTime: string;
  @ApiProperty() evening: boolean;
  @ApiProperty() eveningTime: string;
  @ApiProperty() moon: boolean;
  @ApiProperty() retrograde: boolean;
  @ApiProperty() timezone: string;
  @ApiProperty() language: string;
}
