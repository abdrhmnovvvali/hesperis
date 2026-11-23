# What lives where — App vs Backend

Rule: anything **computable or static** runs on the device (works offline, instant).
Anything **shared, regularly refreshed, monetized or needing secrets** lives in the NestJS backend.

## On the device (Flutter)

| Feature | How |
|---|---|
| Sun sign from birth date | Pure Dart |
| Numerology (life path, personal year/day, birthday number) | Pure Dart |
| Angel numbers 111–999 | Bundled localized JSON |
| Moon phase, illumination, lunar calendar | Astronomical algorithm in Dart (no network) |
| Tarot deck (78 cards, upright/reversed meanings, 4 languages) | Bundled JSON + art assets |
| Card draw, spreads, Yes/No logic | Dart (secure random) |
| Affirmation library | Bundled JSON (can be refreshed from backend later) |
| 369 / 555 counters, ritual steps, daily progress | Local state (Hive), synced later |
| Journal (all entry types), shadow work, mood | **Encrypted local box** (hive_ce + key in secure storage) |
| Vision board images | Local files |
| Daily reminders (morning/evening) | `flutter_local_notifications`, scheduled on device |
| Basic sign compatibility (element table) | Pure Dart |
| Face ID journal lock | `local_auth` |

## In the backend (NestJS + PostgreSQL)

| Feature | Why server-side |
|---|---|
| Auth: anonymous device account → link Apple / Google, JWT access + refresh | Identity across devices |
| Profile + birth data sync | Restore on new phone |
| Natal chart (planets, houses, aspects) | Ephemeris + license; fix algorithm without an app release; cached per user |
| Daily / weekly / monthly horoscope text | AI-generated once per sign × language × period by cron, cached — cheap and consistent |
| "Bugünkü mesajın" personal synthesis | Combines horoscope + card + moon + number; AI or templates, per user per day |
| Transits, retrogrades, moon events calendar | One source of truth, drives push + UI banners |
| Subscriptions (RevenueCat webhooks → entitlements) | Server decides what premium content is returned |
| Push notifications (FCM topics: moon events, retrogrades; personal daily message) | Scheduled centrally |
| Friend invite + real chart compatibility | Needs both users' data |
| Journal cloud backup (optional, Premium) | **End-to-end encrypted blobs** — server stores, can't read |
| Streaks & achievements sync | Survive reinstall |
| Remote config (paywall variants, feature flags), content updates | Change without release |
| Account deletion + data export | App Store / GDPR requirement |

## Contract between them

- App works fully offline for on-device features; backend features show cached data + `OfflineBanner` when offline.
- Premium checks happen on the server for server content; the app only hides/locks UI based on the entitlement it receives.
- Journal text never leaves the device unencrypted.
