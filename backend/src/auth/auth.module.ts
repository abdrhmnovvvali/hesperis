import { Module } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { APP_GUARD } from '@nestjs/core';
import { JwtModule } from '@nestjs/jwt';
import type { Env } from '../config/env.validation.js';
import { AuthController } from './auth.controller.js';
import { AuthService } from './auth.service.js';
import { IdentitiesController } from './identities.controller.js';
import { JwtAuthGuard } from './jwt-auth.guard.js';
import { AppleTokenService } from './social/apple-tokens.service.js';
import { IdTokenVerifier } from './social/id-token.verifier.js';
import { IdentityService } from './social/identity.service.js';

@Module({
  imports: [
    JwtModule.registerAsync({
      inject: [ConfigService],
      useFactory: (config: ConfigService<Env, true>) => ({
        secret: config.get('JWT_ACCESS_SECRET', { infer: true }),
        signOptions: { algorithm: 'HS256' },
        verifyOptions: { algorithms: ['HS256'] },
      }),
    }),
  ],
  controllers: [AuthController, IdentitiesController],
  providers: [
    AuthService,
    IdTokenVerifier,
    AppleTokenService,
    IdentityService,
    { provide: APP_GUARD, useClass: JwtAuthGuard },
  ],
  exports: [IdentityService],
})
export class AuthModule {}
