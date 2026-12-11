# Hesperis API

NestJS 12 + PostgreSQL (Prisma 7). Accounts, birth profiles and shared
astrology content for the Hesperis app. Journal content never reaches the server.

## Run locally

```bash
npm install
cp .env.example .env               # then set JWT_ACCESS_SECRET (openssl rand -base64 48)
```

Database, pick one:

```bash
docker compose up -d               # Postgres on :5432 (default DATABASE_URL)
npm run db:local                   # or: embedded Postgres on :5433, no Docker
```

With `db:local`, set `DATABASE_URL=postgresql://hesperis:hesperis@localhost:5433/hesperis`.

```bash
npm run prisma:deploy              # apply migrations
npm run places:import              # load the birth-place gazetteer (~172k places, ~5 s)
npm run start:dev                  # http://localhost:3000/api/v1
```

API docs (Swagger): http://localhost:3000/docs (disabled in production).

## Endpoints (`/api/v1`)

| Method | Path | Auth | Purpose |
|---|---|---|---|
| GET | `/health` | – | Liveness + DB check |
| POST | `/auth/anonymous` | – | New anonymous account → `{accessToken, refreshToken, expiresIn, userId}` |
| POST | `/auth/social` | – | Sign in with Apple / Google `{provider, idToken, nonce?, authorizationCode?}` → tokens + `isNewUser`, `hasProfile` |
| POST | `/auth/refresh` | – | Rotate refresh token (reuse revokes the whole family) |
| POST | `/auth/logout` | – | Revoke a refresh token |
| GET | `/me` | Bearer | Account, premium flag, profile |
| PUT | `/me/profile` | Bearer | Create/replace birth profile |
| DELETE | `/me` | Bearer | Delete account and all server data (revokes Apple tokens) |
| GET | `/me/identities` | Bearer | Linked Apple / Google accounts |
| POST | `/me/identities` | Bearer | Link Apple / Google; 409 `code: identity_in_use` / `provider_already_linked` |
| DELETE | `/me/identities/:provider` | Bearer | Unlink |
| PUT | `/me/devices` | Bearer | Register this install's FCM token `{token, platform: ios\|android}` |
| DELETE | `/me/devices` | Bearer | Remove a token `{token}` |
| GET | `/me/notifications` | Bearer | Push settings: morning/evening (on + `HH:mm`), moon, retrograde, timezone, language |
| PATCH | `/me/notifications` | Bearer | Change any of those fields |
| POST | `/tarot/readings` | Bearer | Save a 3-card spread `{spread, cards:[{id, reversed}], question?, language}` → lock state |
| GET | `/tarot/readings/:id` | Bearer | Lock state `{unlocked, unlockedBy, adsWatched, adsRequired, deep}` |
| POST | `/tarot/readings/:id/deep` | Bearer | AI deep reading; 403 `code: locked`, 503 while being written |
| POST | `/tarot/readings/:id/ad-reward` | Bearer | Dev only (`ADS_TRUST_CLIENT`): count a test rewarded ad |
| POST | `/insights` | Bearer | AI analysis `{kind: dream\|natal\|compatibility\|numerology, language, …}`; writing starts at once → lock state |
| GET | `/insights/:id` | Bearer | Lock state `{unlocked, unlockedBy, adsWatched, adsRequired}` |
| POST | `/insights/:id/result` | Bearer | The text `{title, summary, sections, advice}` (dreams resend `{text}`); 403 `locked`, 503 while being written |
| POST | `/insights/:id/ad-reward` | Bearer | Dev only (`ADS_TRUST_CLIENT`): count a test rewarded ad |
| GET | `/ads/admob/ssv` | signed | AdMob rewarded-ad server-side verification callback |
| GET | `/horoscopes/:sign?period=day\|week\|month&date=YYYY-MM-DD&lang=az` | Bearer | Cached horoscope |
| POST | `/astro/natal` | Bearer | Natal chart for any birth data: planets, houses (Placidus), ascendant/MC, node, aspects |
| GET | `/astro/sky?at=` | Bearer | Planet positions now (or at `at`), Moon phase, retrogrades, sky aspects |
| GET | `/astro/calendar?month=YYYY-MM` | Bearer | Lunations, eclipses, ingresses, retrograde stations (UTC) |
| GET | `/me/chart` | Bearer | Natal chart from the stored profile (404 without one) |
| GET | `/me/transits?at=` | Bearer | Today's planets in the user's natal houses + transit→natal aspects |
| GET | `/places/search?q=&lang=&limit=` | Bearer | Birth-place autocomplete with coordinates and IANA zone |

Errors use Nest's shape `{statusCode, message, error}`; the app reads `message`.
A token for a deleted account gets **401** so the app drops its session.

## Design notes

- **Tokens:** HS256 access JWT (15 min). Refresh tokens are 384-bit opaque
  values; only SHA-256 hashes are stored. Each refresh rotates the token;
  presenting an already-rotated token revokes its family (theft detection).
- **Horoscopes:** written once per sign × period × start date × language
  on the first request and cached in `HoroscopeReading`. With
  `ANTHROPIC_API_KEY` set, Claude (`AI_MODEL`, default `claude-haiku-5-5`,
  then `AI_FALLBACK_MODEL` when busy) writes them from the real sky: the server computes the facts
  (planets in solar houses, retrogrades, Moon phase, aspects, the period's
  lunations / eclipses / ingresses / stations), the prompt allows only those,
  and the answer is checked (language, informal address, no dates, no planet
  in the wrong sign, no false retrograde); a rejected answer is retried once.
  Scores, stars and lucky values are computed, never written by the AI. If
  the AI can't deliver, the API answers 503 instead of inventing text.
  Without a key, a deterministic sample generator is used.
- **Astrology:** `astronomy-engine` (MIT) for apparent geocentric positions
  on the true ecliptic of date (tropical zodiac, ~1′ accuracy). Placidus houses,
  Porphyry above the polar circles. Birth time is converted to UTC with the
  birth place's IANA zone, so historical DST is respected. Unknown time →
  local noon and no houses/ascendant.
- **Places:** GeoNames `cities1000` (CC BY 4.0, attribution required in the
  app's About screen), Latin + Cyrillic aliases, trigram-indexed prefix search.
  Ranking: exact spelling > folded match > prefix, a bonus for the language's
  home country (az→AZ, tr→TR, ru→RU), then population.
- **Apple / Google:** accounts start anonymous; linking an identity
  (`AuthIdentity`, unique per provider+subject) lets the user restore the same
  account on another device. Identity tokens are verified against the
  providers' JWKS (signature, issuer, audience = `APPLE_CLIENT_IDS` /
  `GOOGLE_CLIENT_IDS`, expiry, nonce; Apple carries SHA-256 of the raw nonce).
  With `APPLE_TEAM_ID` / `APPLE_KEY_ID` / `APPLE_PRIVATE_KEY` set, Apple's
  authorization code is exchanged for a refresh token that is revoked on
  account deletion or unlink (App Store guideline 5.1.1(v)).
- **Push notifications:** Firebase Cloud Messaging via `firebase-admin`
  (`FIREBASE_SERVICE_ACCOUNT`, default `./firebase-service-account.json`,
  gitignored; without it push is off). A cron every 5 minutes sends, in each
  user's own time zone: the morning message (first line of today's horoscope
  for their sun sign), the evening reflection prompt, and on the day of a New /
  Full Moon, eclipse or Mercury/Venus/Mars station an alert at the morning
  time. Each user/slot/local date is claimed with a conditional update first,
  so several instances never double-send. Tokens FCM rejects are deleted.
- **Tarot unlocks:** a spread is saved as `TarotReading`; its deep reading
  (Claude, grounded in the drawn cards' own meanings from `content/tarot`,
  checked for language, address and cards that weren't drawn) opens for
  Premium or after 3 rewarded videos *for that reading*. Videos count only
  when AdMob's signed SSV callback arrives (`AdReward`, unique per
  transaction, so replays don't count). Set the rewarded ad unit's SSV URL to
  `https://<api-host>/api/v1/ads/admob/ssv`. `content/tarot` is a copy of the
  app's `assets/content/tarot` (a test keeps them identical).
- **Rate limits:** 120 req/min/IP globally, 10 req/min on `/auth/*`.
- **Not yet:** RevenueCat webhook → `Entitlement`,
  premium gating of week/month, personal (natal-based) AI readings.

### Nobody waits for the AI
- Horoscopes (12 signs × 4 languages × day/week/month) are written ahead by `HoroscopeWarmer` at startup and every 10 minutes — today, tomorrow, this week, this month (and the next week / month near the turn). Only missing texts are written; when the AI is busy it stops and the next run continues.
- A tarot deep reading starts being written when the spread is saved; it is still shown only after unlocking.
- Insights start being written on request; natal readings already when the birth profile is saved. Compatibility, numerology and natal texts are shared in `InsightText` (one write per subject and language).
- Dreams are private: the text and the interpretation stay in memory (2 h) and are never stored. One free interpretation per UTC day, then 3 rewarded videos or Premium (`custom_data = i:<insight id>` in the AdMob callback).

## Tests

```bash
npm test             # unit
npm run test:e2e     # e2e against a throwaway real PostgreSQL (embedded, no Docker)
npm run lint
```
