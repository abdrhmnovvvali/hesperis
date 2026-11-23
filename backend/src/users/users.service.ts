import { Injectable, UnauthorizedException } from '@nestjs/common';
import type { Profile } from '../generated/prisma/client.js';
import { IdentityService } from '../auth/social/identity.service.js';
import { InsightsService } from '../insights/insights.service.js';
import { PrismaService } from '../prisma/prisma.service.js';
import type { MeDto, ProfileDto, UpsertProfileDto } from './dto/profile.dto.js';

const toDate = (iso: string): Date => new Date(`${iso}T00:00:00.000Z`);
const fromDate = (d: Date): string => d.toISOString().slice(0, 10);

@Injectable()
export class UsersService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly identities: IdentityService,
    private readonly insights: InsightsService,
  ) {}

  async me(userId: string): Promise<MeDto> {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      include: { profile: true, entitlement: true },
    });
    if (!user) throw new UnauthorizedException('Account no longer exists');
    const ent = user.entitlement;
    return {
      id: user.id,
      createdAt: user.createdAt.toISOString(),
      premium: !!ent?.premium && (!ent.expiresAt || ent.expiresAt > new Date()),
      profile: user.profile ? this.toDto(user.profile) : null,
    };
  }

  async upsertProfile(
    userId: string,
    dto: UpsertProfileDto,
  ): Promise<ProfileDto> {
    await this.ensureUser(userId);
    const data = {
      name: dto.name.trim(),
      birthDate: toDate(dto.birthDate),
      birthTime: dto.birthTime ?? null,
      birthPlace: dto.birthPlace?.trim() || null,
      latitude: dto.latitude ?? null,
      longitude: dto.longitude ?? null,
      timezone: dto.timezone ?? null,
      interests: dto.interests ?? [],
      relationship: dto.relationship ?? null,
      ...(dto.language ? { language: dto.language } : {}),
    };
    const profile = await this.prisma.profile.upsert({
      where: { userId },
      create: { userId, ...data },
      update: data,
    });
    // The natal reading is written ahead, ready when it is opened.
    void this.insights.warmNatal(userId, profile.language);
    return this.toDto(profile);
  }

  /** Deletes the account and everything tied to it (cascade). */
  async deleteAccount(userId: string): Promise<void> {
    await this.ensureUser(userId);
    await this.identities.revokeAll(userId);
    await this.prisma.user.delete({ where: { id: userId } });
  }

  /** A valid token for a deleted account → 401, so the app drops its session. */
  private async ensureUser(userId: string): Promise<void> {
    const exists = await this.prisma.user.count({ where: { id: userId } });
    if (!exists) throw new UnauthorizedException('Account no longer exists');
  }

  private toDto(p: Profile): ProfileDto {
    return {
      name: p.name,
      birthDate: fromDate(p.birthDate),
      birthTime: p.birthTime,
      birthPlace: p.birthPlace,
      latitude: p.latitude,
      longitude: p.longitude,
      timezone: p.timezone,
      interests: p.interests,
      relationship: p.relationship,
      language: p.language,
    };
  }
}
