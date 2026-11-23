# Hesperis

Monorepo: `mobile/` (Flutter), `backend/` (NestJS 12 + Prisma 7 + PostgreSQL, see backend/AGENTS.md), `docs/`.
Follow `docs/ARCHITECTURE.md` for all mobile code (layers, hybrid folder layout, BaseCubit, get_it, LocaleKeys + 4 languages: az, en, ru, tr).
Before finishing mobile work: `cd mobile && dart format lib test && flutter analyze && flutter test`.
Before finishing backend work: `cd backend && npx tsc --noEmit && npm run lint && npm test && npm run test:e2e`.
