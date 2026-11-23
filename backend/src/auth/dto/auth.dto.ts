import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsEnum,
  IsOptional,
  IsString,
  MaxLength,
  MinLength,
} from 'class-validator';
import { AuthProvider } from '../../generated/prisma/enums.js';

export class AnonymousSignInDto {
  /** Stable per-install id from the app (helps support; not an auth secret). */
  @ApiPropertyOptional({ maxLength: 200 })
  @IsOptional()
  @IsString()
  @MaxLength(200)
  deviceId?: string;
}

export class RefreshTokenDto {
  @ApiProperty()
  @IsString()
  @MinLength(20)
  @MaxLength(200)
  refreshToken: string;
}

export class TokenPairDto {
  @ApiProperty() accessToken: string;
  @ApiProperty() refreshToken: string;
  /** Access token lifetime in seconds. */
  @ApiProperty() expiresIn: number;
  @ApiProperty() userId: string;
}

export class SocialTokenDto {
  @ApiProperty({ enum: AuthProvider })
  @IsEnum(AuthProvider)
  provider: AuthProvider;

  /** OIDC identity token (JWT) from Sign in with Apple / Google Sign-In. */
  @ApiProperty()
  @IsString()
  @MinLength(20)
  @MaxLength(8000)
  idToken: string;

  /** Raw nonce the app generated for this request (required for Apple). */
  @ApiPropertyOptional({ maxLength: 200 })
  @IsOptional()
  @IsString()
  @MaxLength(200)
  nonce?: string;

  /** Apple only: one-time code, exchanged so the token can be revoked later. */
  @ApiPropertyOptional({ maxLength: 1000 })
  @IsOptional()
  @IsString()
  @MaxLength(1000)
  authorizationCode?: string;
}

export class SocialSignInDto extends SocialTokenDto {
  @ApiPropertyOptional({ maxLength: 200 })
  @IsOptional()
  @IsString()
  @MaxLength(200)
  deviceId?: string;
}

export class SocialSignInResponseDto extends TokenPairDto {
  /** No account had this Apple / Google identity: a new one was created. */
  @ApiProperty() isNewUser: boolean;
  /** The account already has a birth profile (the app can skip onboarding). */
  @ApiProperty() hasProfile: boolean;
}

export class IdentityDto {
  @ApiProperty({ enum: AuthProvider }) provider: AuthProvider;
  @ApiProperty({ type: String, nullable: true }) email: string | null;
  @ApiProperty() linkedAt: string;
}
