import { createParamDecorator, ExecutionContext } from '@nestjs/common';

export interface AuthUser {
  /** User id (JWT `sub`). */
  id: string;
}

/** The authenticated user set by JwtAuthGuard. */
export const CurrentUser = createParamDecorator(
  (_: unknown, ctx: ExecutionContext): AuthUser =>
    ctx.switchToHttp().getRequest<{ user: AuthUser }>().user,
);
