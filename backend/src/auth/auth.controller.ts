import { Body, Controller, Headers, HttpCode, Post } from '@nestjs/common';
import { ApiOkResponse, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import { Public } from '../common/decorators/public.decorator.js';
import { AuthService } from './auth.service.js';
import {
  AnonymousSignInDto,
  RefreshTokenDto,
  SocialSignInDto,
  SocialSignInResponseDto,
  TokenPairDto,
} from './dto/auth.dto.js';
import { IdentityService } from './social/identity.service.js';

@ApiTags('auth')
@Public()
@Throttle({ default: { limit: 10, ttl: 60_000 } })
@Controller('auth')
export class AuthController {
  constructor(
    private readonly auth: AuthService,
    private readonly identities: IdentityService,
  ) {}

  @Post('anonymous')
  @ApiOkResponse({ type: TokenPairDto })
  anonymous(
    @Body() dto: AnonymousSignInDto,
    @Headers('user-agent') userAgent?: string,
  ): Promise<TokenPairDto> {
    return this.auth.signInAnonymously(dto.deviceId, userAgent);
  }

  /**
   * Sign in with Apple / Google. Returns the account linked to that identity
   * (restoring profile and premium on a new device) or creates one.
   */
  @Post('social')
  @HttpCode(200)
  @ApiOkResponse({ type: SocialSignInResponseDto })
  social(
    @Body() dto: SocialSignInDto,
    @Headers('user-agent') userAgent?: string,
  ): Promise<SocialSignInResponseDto> {
    return this.identities.signIn(dto, userAgent);
  }

  @Post('refresh')
  @HttpCode(200)
  @ApiOkResponse({ type: TokenPairDto })
  refresh(
    @Body() dto: RefreshTokenDto,
    @Headers('user-agent') userAgent?: string,
  ): Promise<TokenPairDto> {
    return this.auth.refresh(dto.refreshToken, userAgent);
  }

  @Post('logout')
  @HttpCode(204)
  async logout(@Body() dto: RefreshTokenDto): Promise<void> {
    await this.auth.signOut(dto.refreshToken);
  }
}
