import { Body, Controller, Delete, Get, HttpCode, Put } from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiTags } from '@nestjs/swagger';
import {
  type AuthUser,
  CurrentUser,
} from '../common/decorators/current-user.decorator.js';
import { MeDto, ProfileDto, UpsertProfileDto } from './dto/profile.dto.js';
import { UsersService } from './users.service.js';

@ApiTags('me')
@ApiBearerAuth()
@Controller('me')
export class MeController {
  constructor(private readonly users: UsersService) {}

  @Get()
  @ApiOkResponse({ type: MeDto })
  me(@CurrentUser() user: AuthUser): Promise<MeDto> {
    return this.users.me(user.id);
  }

  /** Creates or replaces the birth profile. */
  @Put('profile')
  @ApiOkResponse({ type: ProfileDto })
  upsertProfile(
    @CurrentUser() user: AuthUser,
    @Body() dto: UpsertProfileDto,
  ): Promise<ProfileDto> {
    return this.users.upsertProfile(user.id, dto);
  }

  /** Permanently deletes the account (App Store requirement). */
  @Delete()
  @HttpCode(204)
  async delete(@CurrentUser() user: AuthUser): Promise<void> {
    await this.users.deleteAccount(user.id);
  }
}
