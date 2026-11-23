import { Injectable, UnauthorizedException } from '@nestjs/common';
import type { NotificationSettings } from '../generated/prisma/client.js';
import { PrismaService } from '../prisma/prisma.service.js';
import type {
  NotificationSettingsDto,
  RegisterDeviceDto,
  UpdateNotificationSettingsDto,
} from './dto/notifications.dto.js';

/** Push tokens and per-user notification settings. */
@Injectable()
export class NotificationsService {
  constructor(private readonly prisma: PrismaService) {}

  /** Idempotent. A token seen on another account moves to this one. */
  async registerDevice(userId: string, dto: RegisterDeviceDto): Promise<void> {
    await this.ensureUser(userId);
    await this.prisma.pushDevice.upsert({
      where: { token: dto.token },
      create: { userId, token: dto.token, platform: dto.platform },
      update: { userId, platform: dto.platform },
    });
  }

  async removeDevice(userId: string, token: string): Promise<void> {
    await this.prisma.pushDevice.deleteMany({ where: { userId, token } });
  }

  async settings(userId: string): Promise<NotificationSettingsDto> {
    await this.ensureUser(userId);
    const row = await this.prisma.notificationSettings.upsert({
      where: { userId },
      create: { userId, language: await this.profileLanguage(userId) },
      update: {},
    });
    return toDto(row);
  }

  async update(
    userId: string,
    dto: UpdateNotificationSettingsDto,
  ): Promise<NotificationSettingsDto> {
    await this.ensureUser(userId);
    // Only the fields that were sent (a plain object, not the DTO instance).
    const data = {
      morning: dto.morning,
      morningTime: dto.morningTime,
      evening: dto.evening,
      eveningTime: dto.eveningTime,
      moon: dto.moon,
      retrograde: dto.retrograde,
      timezone: dto.timezone,
      language: dto.language,
    };
    const row = await this.prisma.notificationSettings.upsert({
      where: { userId },
      create: {
        userId,
        ...data,
        language: dto.language ?? (await this.profileLanguage(userId)),
      },
      update: data,
    });
    return toDto(row);
  }

  private async profileLanguage(userId: string): Promise<string> {
    const profile = await this.prisma.profile.findUnique({
      where: { userId },
      select: { language: true },
    });
    return profile?.language ?? 'az';
  }

  private async ensureUser(userId: string): Promise<void> {
    const exists = await this.prisma.user.count({ where: { id: userId } });
    if (!exists) throw new UnauthorizedException('Account no longer exists');
  }
}

const toDto = (r: NotificationSettings): NotificationSettingsDto => ({
  morning: r.morning,
  morningTime: r.morningTime,
  evening: r.evening,
  eveningTime: r.eveningTime,
  moon: r.moon,
  retrograde: r.retrograde,
  timezone: r.timezone,
  language: r.language,
});
