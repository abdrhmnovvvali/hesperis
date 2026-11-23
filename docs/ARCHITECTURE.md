# Hesperis — Mobile Architecture

Based on the `gringo-dev` conventions, with a hybrid (feature-grouped) layout.

## Layers

```
Page (presentation) ──► Cubit ──► Contract (abstract) ◄── Repository ──► DataSource ──► Dio / Hive
```

- **Contract** (`data/contracts/<feature>/`): the abstract interface cubits depend on.
- **Repository** (`data/repositories/<feature>/`): implements the contract, combines data sources.
- **DataSource** (`data/data_sources/remote|local/<feature>/`): one per backend resource or local box. Gets `Dio` from the locator.
- **Cubit** (`cubits/<feature>/<name>/`): data-loading cubits **extend `BaseCubit<T>`** and call `run(...)`.
  `BaseCubit` handles Loading / Success(data) / Failure / NetworkFailure and Sentry.
- **Page** (`presentation/pages/<feature>/`): UI only. Feature widgets live in `widgets/` next to the page.
- **Pager** (`core/helpers/pager.dart`): the only place that wraps pages with `BlocProvider`s.

## Folder layout (hybrid)

```
lib/
  core/            # shared infra: base, constants, di, helpers, initialization, network, services
  cubits/
    app/           # splash, language, connectivity
    astrology/  tarot/  manifestation/  moon/  numerology/  self_discovery/  journal/  profile/
  data/
    contracts/<feature>/  repositories/<feature>/  data_sources/{remote,local}/<feature>/  models/{local,remote}/<feature>/
  presentation/
    app.dart
    pages/<feature>/<page>/{<page>_page.dart, widgets/}
    widgets/       # shared widgets
  router/app_router.dart
```

## Conventions

- DI: `get_it` (`core/di/locator.dart`). Data sources and repositories: lazy singletons. Repositories registered **by contract type**. Cubits: factories.
- Initialization: `core/initialization/` (one `Initializer` per concern).
- Strings: never hardcoded. Add the key to `LocaleKeys` and to all 4 `assets/lang/{az,en,ru,tr}.json`; use `context.tr(LocaleKeys.x)`.
- Design source of truth: `docs/design/*.dc.html` (Foundations + Components boards). Tokens in code: `AppColors`, `AppTextStyles`, `AppSpacing`, `AppRadii`, `AppSizes`, `AppGradients`, `AppShadows`, icons in `AppIcons` (render with `AppIcon`). Never hardcode hex colors or font sizes in pages.
- Shared widgets live in `presentation/widgets/{background,buttons,inputs,cards,progress,feedback,navigation,text}`. Every screen uses `HesperisScaffold` (star background + safe area).
- Zodiac/planet glyphs: always `AppTextStyles.glyph(...)` (Noto Sans Symbols), otherwise iOS renders emoji tiles.
- Localized titles with a gold italic accent use `*word*` markup + `AccentTitle`. Placeholders use `{name}` + `String.fill`.
- On-device astro math: `core/astro/` (sun sign, moon sign/phase). See `docs/BACKEND_VS_APP.md` for what belongs to the backend.
- Navigation: `go_router`. The 5 main tabs use `StatefulShellRoute.indexedStack` (Today, Cosmos, Tarot, Ritual, Me).
- Environment: `--dart-define` (`ENV`, `API_BASE_URL`, `SENTRY_DSN`); no secrets in code.
- Auth tokens: **only** in `flutter_secure_storage` via `TokenStorageService` (never Hive). iOS Keychain uses `first_unlock_this_device` (not synced or restored to other devices); Android uses Keystore-wrapped AES-GCM and excludes `FlutterSecureStorage.xml` from backups (`res/xml/*_rules.xml`). On a fresh install (no `installMarker` in the settings box) leftover Keychain tokens are wiped. `_TokenInterceptor` sends `Bearer` and refreshes once on 401 via `POST /auth/refresh` → `{ accessToken, refreshToken }`.
- Privacy: Sentry never sends PII or screenshots. Journals will use an encrypted local box.
- Deterministic content (daily card, sample horoscope) must use `stableHash` (`core/utils/stable_hash.dart`), never `Object.hash`/`hashCode` — Dart randomizes those per app run.
- `Ink` paints on the nearest `Material`; inside `HesperisScaffold` always wrap it in `Material(type: MaterialType.transparency)` or it renders under the star background.
- Pills/chips inside a `Wrap`: don't give the `Container` an `alignment` (it expands to full width); use `Row(mainAxisSize: MainAxisSize.min)`.
- Feature sections own `pages/<f>/`, `cubits/<f>/`, `data/**/<f>/`, `core/di/modules/<f>_module.dart`, `l10n/<f>.json`; regenerate strings with `python3 tool/gen_l10n.py`.

