import { Injectable, Logger, UnauthorizedException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import { randomUUID } from 'node:crypto';
import type { Env } from '../config/env.validation.js';
import { PrismaService } from '../prisma/prisma.service.js';
import type { TokenPairDto } from './dto/auth.dto.js';
import { hashToken, newRefreshToken } from './token.util.js';

const DAY_MS = 24 * 60 * 60 * 1000;

@Injectable()
export class AuthService {
  private readonly logger = new Logger(AuthService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly jwt: JwtService,
    private readonly config: ConfigService<Env, true>,
  ) {}

  /** Creates an anonymous account for a fresh install. */
  async signInAnonymously(
    deviceId?: string,
    userAgent?: string,
  ): Promise<TokenPairDto> {
    const user = await this.prisma.user.create({ data: { deviceId } });
    return this.issue(user.id, randomUUID(), userAgent);
  }

  /**
   * Rotates a refresh token. Reusing an already-rotated token means it was
   * copied: the whole token family is revoked and the caller must sign in
   * again.
   */
  async refresh(
    refreshToken: string,
    userAgent?: string,
  ): Promise<TokenPairDto> {
    const session = await this.prisma.session.findUnique({
      where: { tokenHash: hashToken(refreshToken) },
    });
    if (!session) throw new UnauthorizedException('Invalid refresh token');

    if (session.revokedAt) {
      await this.revokeFamily(session.familyId);
      this.logger.warn(
        `Refresh token reuse detected (family ${session.familyId})`,
      );
      throw new UnauthorizedException('Refresh token reused');
    }
    if (session.expiresAt.getTime() <= Date.now()) {
      throw new UnauthorizedException('Refresh token expired');
    }

    // Conditional update: a concurrent refresh with the same token loses.
    const { count } = await this.prisma.session.updateMany({
      where: { id: session.id, revokedAt: null },
      data: { revokedAt: new Date() },
    });
    if (count === 0) {
      await this.revokeFamily(session.familyId);
      throw new UnauthorizedException('Refresh token reused');
    }
    return this.issue(session.userId, session.familyId, userAgent);
  }

  /** Revokes the given refresh token (idempotent). */
  async signOut(refreshToken: string): Promise<void> {
    await this.prisma.session.updateMany({
      where: { tokenHash: hashToken(refreshToken), revokedAt: null },
      data: { revokedAt: new Date() },
    });
  }

  /** Opens a new session (token family) for an existing user. */
  startSession(userId: string, userAgent?: string): Promise<TokenPairDto> {
    return this.issue(userId, randomUUID(), userAgent);
  }

  private async revokeFamily(familyId: string): Promise<void> {
    await this.prisma.session.updateMany({
      where: { familyId, revokedAt: null },
      data: { revokedAt: new Date() },
    });
  }

  private async issue(
    userId: string,
    familyId: string,
    userAgent?: string,
  ): Promise<TokenPairDto> {
    const expiresIn = this.config.get('JWT_ACCESS_TTL', { infer: true });
    const refreshDays = this.config.get('REFRESH_TTL_DAYS', { infer: true });
    const refreshToken = newRefreshToken();

    await this.prisma.session.create({
      data: {
        userId,
        familyId,
        tokenHash: hashToken(refreshToken),
        expiresAt: new Date(Date.now() + refreshDays * DAY_MS),
        userAgent: userAgent?.slice(0, 300),
      },
    });
    const accessToken = await this.jwt.signAsync(
      { sub: userId },
      { expiresIn },
    );
    return { accessToken, refreshToken, expiresIn, userId };
  }
}
