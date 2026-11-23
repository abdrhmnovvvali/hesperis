# Hesperis

Spiritual lifestyle app: astrology, tarot, manifestation, moon energy, numerology, self-discovery.

| Folder | What |
|---|---|
| `mobile/` | Flutter app (iOS, Android) |
| `backend/` | NestJS API (see backend/README.md) |
| `docs/` | Architecture and product docs |

## Run the mobile app

```bash
cd mobile
flutter run --dart-define=ENV=dev --dart-define=API_BASE_URL=http://localhost:3000/api/v1
```

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for structure and conventions.

## Run the backend

```bash
cd backend && npm install && cp .env.example .env
npm run db:local        # or: docker compose up -d
npm run prisma:deploy && npm run start:dev
```

