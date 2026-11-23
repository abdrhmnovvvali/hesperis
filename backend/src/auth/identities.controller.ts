import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Param,
  ParseEnumPipe,
  Post,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiTags } from '@nestjs/swagger';
import { Throttle } from '@nestjs/throttler';
import {
  type AuthUser,
  CurrentUser,
} from '../common/decorators/current-user.decorator.js';
import { AuthProvider } from '../generated/prisma/enums.js';
import { IdentityDto, SocialTokenDto } from './dto/auth.dto.js';
import { IdentityService } from './social/identity.service.js';

/** Apple / Google accounts linked to the signed-in account. */
@ApiTags('me')
@ApiBearerAuth()
@Controller('me/identities')
export class IdentitiesController {
  constructor(private readonly identities: IdentityService) {}

  @Get()
  @ApiOkResponse({ type: [IdentityDto] })
  list(@CurrentUser() user: AuthUser): Promise<IdentityDto[]> {
    return this.identities.list(user.id);
  }

  /** Links an Apple / Google account; 409 when it belongs to another account. */
  @Post()
  @HttpCode(200)
  @Throttle({ default: { limit: 10, ttl: 60_000 } })
  @ApiOkResponse({ type: [IdentityDto] })
  link(
    @CurrentUser() user: AuthUser,
    @Body() dto: SocialTokenDto,
  ): Promise<IdentityDto[]> {
    return this.identities.link(user.id, dto);
  }

  @Delete(':provider')
  @HttpCode(204)
  async unlink(
    @CurrentUser() user: AuthUser,
    @Param('provider', new ParseEnumPipe(AuthProvider)) provider: AuthProvider,
  ): Promise<void> {
    await this.identities.unlink(user.id, provider);
  }
}
