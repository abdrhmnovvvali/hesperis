import {
  ConflictException,
  Injectable,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import type { AuthIdentity } from '../../generated/prisma/client.js';
import { AuthProvider } from '../../generated/prisma/enums.js';
import { PrismaService } from '../../prisma/prisma.service.js';
import { AuthService } from '../auth.service.js';
import type {
  IdentityDto,
  SocialSignInDto,
  SocialSignInResponseDto,
  SocialTokenDto,
} from '../dto/auth.dto.js';
import { AppleTokenService } from './apple-tokens.service.js';
import { IdTokenVerifier, type VerifiedIdentity } from './id-token.verifier.js';

const isUniqueViolation = (err: unknown): boolean =>
  typeof err === 'object' &&
  err !== null &&
  (err as { code?: string }).code === 'P2002';

/** Apple / Google accounts: sign in with one, link it, unlink it. */
@Injectable()
export class IdentityService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly auth: AuthService,
    private readonly verifier: IdTokenVerifier,
    private readonly apple: AppleTokenService,
  ) {}

  /**
   * Signs in with an Apple / Google identity. A known identity returns its
   * account (profile, premium); an unknown one gets a fresh account.
   */
  async signIn(
    dto: SocialSignInDto,
    userAgent?: string,
  ): Promise<SocialSignInResponseDto> {
    const identity = await this.verifier.verify(
      dto.provider,
      dto.idToken,
      dto.nonce,
    );
    let existing = await this.find(identity);
    let isNewUser = false;

    if (!existing) {
      const appleRefreshToken = await this.exchange(dto);
      try {
        const user = await this.prisma.user.create({
          data: {
            deviceId: dto.deviceId,
            identities: {
              create: { ...this.fields(identity), appleRefreshToken },
            },
          },
          include: { identities: true },
        });
        existing = user.identities[0];
        isNewUser = true;
      } catch (err) {
        // A concurrent request created it first: use that account.
        if (!isUniqueViolation(err)) throw err;
        existing = await this.find(identity);
        if (!existing) throw err;
      }
    } else {
      await this.refresh(existing, identity, dto);
    }

    const { accessToken, refreshToken, expiresIn, userId } =
      await this.auth.startSession(existing.userId, userAgent);
    const hasProfile =
      (await this.prisma.profile.count({
        where: { userId },
      })) > 0;
    return {
      accessToken,
      refreshToken,
      expiresIn,
      userId,
      isNewUser,
      hasProfile,
    };
  }

  /**
   * Links an Apple / Google identity to the signed-in (usually anonymous)
   * account, so it can be restored on another device.
   * 409 `identity_in_use`: that identity already belongs to another account
   * (the app offers to switch to it). 409 `provider_already_linked`: this
   * account has a different identity of the same provider.
   */
  async link(userId: string, dto: SocialTokenDto): Promise<IdentityDto[]> {
    const identity = await this.verifier.verify(
      dto.provider,
      dto.idToken,
      dto.nonce,
    );
    await this.ensureUser(userId);
    const existing = await this.find(identity);

    if (existing && existing.userId !== userId) {
      throw new ConflictException({
        statusCode: 409,
        code: 'identity_in_use',
        message: 'This account is already linked to another Hesperis account',
      });
    }
    if (existing) {
      await this.refresh(existing, identity, dto);
      return this.list(userId);
    }

    const sameProvider = await this.prisma.authIdentity.findUnique({
      where: { userId_provider: { userId, provider: identity.provider } },
    });
    if (sameProvider) {
      throw new ConflictException({
        statusCode: 409,
        code: 'provider_already_linked',
        message: `Another ${identity.provider} account is already linked`,
      });
    }

    const appleRefreshToken = await this.exchange(dto);
    try {
      await this.prisma.authIdentity.create({
        data: { userId, ...this.fields(identity), appleRefreshToken },
      });
    } catch (err) {
      if (isUniqueViolation(err)) {
        throw new ConflictException({
          statusCode: 409,
          code: 'identity_in_use',
          message: 'This account is already linked to another Hesperis account',
        });
      }
      throw err;
    }
    return this.list(userId);
  }

  async list(userId: string): Promise<IdentityDto[]> {
    const rows = await this.prisma.authIdentity.findMany({
      where: { userId },
      orderBy: { createdAt: 'asc' },
    });
    return rows.map((r) => ({
      provider: r.provider,
      email: r.email,
      linkedAt: r.createdAt.toISOString(),
    }));
  }

  async unlink(userId: string, provider: AuthProvider): Promise<void> {
    const row = await this.prisma.authIdentity.findUnique({
      where: { userId_provider: { userId, provider } },
    });
    if (!row) throw new NotFoundException(`No ${provider} account is linked`);
    if (row.appleRefreshToken) await this.apple.revoke(row.appleRefreshToken);
    await this.prisma.authIdentity.delete({ where: { id: row.id } });
  }

  /** Revokes Apple access before the account is deleted (best effort). */
  async revokeAll(userId: string): Promise<void> {
    const rows = await this.prisma.authIdentity.findMany({
      where: { userId, appleRefreshToken: { not: null } },
    });
    await Promise.all(rows.map((r) => this.apple.revoke(r.appleRefreshToken!)));
  }

  private find(identity: VerifiedIdentity): Promise<AuthIdentity | null> {
    return this.prisma.authIdentity.findUnique({
      where: {
        provider_subject: {
          provider: identity.provider,
          subject: identity.subject,
        },
      },
    });
  }

  private fields(identity: VerifiedIdentity) {
    return {
      provider: identity.provider,
      subject: identity.subject,
      email: identity.email ?? null,
    };
  }

  /** Keeps the email current and stores a newer Apple refresh token. */
  private async refresh(
    row: AuthIdentity,
    identity: VerifiedIdentity,
    dto: SocialTokenDto,
  ): Promise<void> {
    const appleRefreshToken = await this.exchange(dto);
    const email = identity.email ?? row.email;
    if (email === row.email && !appleRefreshToken) return;
    await this.prisma.authIdentity.update({
      where: { id: row.id },
      data: { email, ...(appleRefreshToken ? { appleRefreshToken } : {}) },
    });
  }

  private async exchange(dto: SocialTokenDto): Promise<string | null> {
    if (dto.provider !== AuthProvider.apple || !dto.authorizationCode)
      return null;
    return this.apple.exchangeCode(dto.authorizationCode);
  }

  private async ensureUser(userId: string): Promise<void> {
    const exists = await this.prisma.user.count({ where: { id: userId } });
    if (!exists) throw new UnauthorizedException('Account no longer exists');
  }
}
