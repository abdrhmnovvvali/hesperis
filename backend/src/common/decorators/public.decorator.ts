import { SetMetadata } from '@nestjs/common';

export const IS_PUBLIC = 'isPublic';

/** Skips the global JWT guard (auth endpoints, health, public content). */
export const Public = () => SetMetadata(IS_PUBLIC, true);
