import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Patch,
  Put,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOkResponse, ApiTags } from '@nestjs/swagger';
import {
  type AuthUser,
  CurrentUser,
} from '../common/decorators/current-user.decorator.js';
import {
  NotificationSettingsDto,
  RegisterDeviceDto,
  RemoveDeviceDto,
  UpdateNotificationSettingsDto,
} from './dto/notifications.dto.js';
import { NotificationsService } from './notifications.service.js';

@ApiTags('me')
@ApiBearerAuth()
@Controller('me')
export class NotificationsController {
  constructor(private readonly notifications: NotificationsService) {}

  /** Registers this install's FCM token (call on launch and token refresh). */
  @Put('devices')
  @HttpCode(204)
  async registerDevice(
    @CurrentUser() user: AuthUser,
    @Body() dto: RegisterDeviceDto,
  ): Promise<void> {
    await this.notifications.registerDevice(user.id, dto);
  }

  @Delete('devices')
  @HttpCode(204)
  async removeDevice(
    @CurrentUser() user: AuthUser,
    @Body() dto: RemoveDeviceDto,
  ): Promise<void> {
    await this.notifications.removeDevice(user.id, dto.token);
  }

  @Get('notifications')
  @ApiOkResponse({ type: NotificationSettingsDto })
  settings(@CurrentUser() user: AuthUser): Promise<NotificationSettingsDto> {
    return this.notifications.settings(user.id);
  }

  @Patch('notifications')
  @ApiOkResponse({ type: NotificationSettingsDto })
  update(
    @CurrentUser() user: AuthUser,
    @Body() dto: UpdateNotificationSettingsDto,
  ): Promise<NotificationSettingsDto> {
    return this.notifications.update(user.id, dto);
  }
}
