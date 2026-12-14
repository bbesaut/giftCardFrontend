# CLAUDE.md - Gift Card Front-End

Flutter front-end (**web, desktop and mobile** from one codebase) for the Gift Card Service backend (Spring Boot, repo `bbesaut/giftCardMicroService`, local path `c:\Users\bapti\Downloads\p2p`). Built and operated the way a company would: pinned toolchain, layered architecture, CI gates, automated deploy.

## 🎯 Milestone 0 ("walking skeleton") - done
Proved the whole delivery chain end to end (commit -> CI -> build -> deploy -> live URL) before business code existed:
- [x] Project scaffolded with a pinned Flutter version (FVM), all platforms enabled (web, android, ios, windows, macos, linux)
- [x] One screen displaying a text, covered by a widget test
- [x] CI on every PR: format check, `analyze --fatal-infos`, tests with coverage, `build web`
- [x] Production build served on Render over HTTPS, deployed automatically only after CI passes on `main`
- [x] README documents setup, commands and the release flow

## 🎯 Current state
Login/session (email+password, silent restore via the refresh-token cookie, transparent refresh-on-401, logout) is implemented end to end, backed by a real layered architecture (`domain`/`data`/`presentation` per feature). The CI/CD pipeline now covers **all** platforms, not just web - see CI/CD below: every PR builds and smoke-tests Windows/macOS/Linux desktop and the Docker web image, and tagging a release builds signed-pending installers for Windows, macOS, Linux and an Android APK.

## 📋 Stack
- Flutter (stable, pinned with FVM in `.fvmrc` **and** `pubspec.yaml` `environment.flutter`; update both together) + Dart. Platforms: web, Android, iOS, Windows, macOS, Linux - all built and released by CI (see CI/CD below); iOS has no release pipeline yet (needs a macOS runner, not set up). Bundle id / org: `com.finovago`
- Planned, added only when a feature needs it (ask before adding any dependency): `flutter_bloc` (Cubit), `get_it` (composition root), `dio`, `freezed` + `json_serializable`, `fpdart` (`Either<Failure, T>`), `go_router`, `bloc_test` + `mocktail`
- Same conventions as the author's `flutter_demo` project (`c:\Users\bapti\Downloads\flutter_demo`, see its `ARCHITECTURE.md`)
- Hosting: Render, same account as the backend
- CI: GitHub Actions

## ⚙️ Commands
```bash
fvm install                                   # Install the pinned Flutter version
fvm flutter pub get
fvm flutter run -d chrome                     # Dev
fvm dart format --set-exit-if-changed .       # Format check (CI)
fvm flutter analyze --fatal-infos             # Static analysis (CI)
fvm flutter test --coverage                   # Unit + widget tests (CI)
fvm flutter build web --release --dart-define=API_BASE_URL=<url>   # Production build
```

**Windows gotcha**: `fvm use` needs to create a symlink (`.fvm/flutter_sdk` -> the pinned SDK), which Windows blocks without Developer Mode or an elevated terminal (`Cannot create link... Le client ne dispose pas d'un privilège nécessaire`). Either enable Developer Mode once, or just always prefix commands with `fvm` (`fvm flutter ...`, `fvm dart ...`) without running `fvm use` globally. The same symlink restriction can also surface when `flutter pub get`/`pub add` tries to build a plugin with native platform code (e.g. `flutter_secure_storage`) - same fix, enable Developer Mode (`start ms-settings:developers`) once.

## 🏗️ Architecture (target)
Feature-first Clean Architecture, dependencies point inward: `presentation -> domain <- data`. The domain layer imports nothing from Flutter, Dio or any storage package.

```
lib/
├── core/        config (AppConfig via --dart-define), di, errors (sealed Failure), logging, network, theme
└── features/<feature>/{domain,data,presentation}
```

Rules:
- Constructor injection only; only `main()` resolves from the service locator.
- No exceptions across layers: repositories map them to `Failure` and return `Either<Failure, T>`.
- `build()` stays pure; split screens into small `const` widget classes, never `_buildX()` methods.
- No business logic in widgets; widgets render state, Cubits own it.
- Platform-specific code (cookies/CORS on web vs. secure storage on mobile/desktop) hides behind `domain` interfaces, never `if (kIsWeb)` in widgets.
- Configuration is build-time only (`--dart-define`), never hardcoded, **no secrets in the bundle** (any client app can be decompiled).

## 🔌 Backend Contract (what the front must respect)
- Base URL comes from `API_BASE_URL`. Endpoints live under `/api/v1/...`.
- **Auth**: access token (JWT, ~15 min) is returned in the JSON body and kept **in memory only**, never in `localStorage`. The refresh token is an `HttpOnly; Secure; SameSite=None` cookie on `/api/v1/auth` that JS cannot read: the HTTP client must send credentials on cross-origin calls (Dio web adapter: `withCredentials = true`). Every outgoing request to a protected endpoint gets `Authorization: Bearer <token>` from an app-wide `AuthInterceptor` (`lib/core/network/auth_interceptor.dart`) reading the in-memory store — nothing else attaches it, so a new endpoint needs no extra wiring for this. `AuthInterceptor` never attaches it to `login`/`refresh`/`logout` - see the `authOnlyPaths` gotcha below. On app boot (startup, or a web page reload), `SessionGate` (`lib/app.dart`) calls `SessionCubit.restoreSession()`, which exchanges the `refresh_token` cookie for a new access token (`POST /refresh`) before falling back to `LoginPage`.
- **Backend gotcha, worked around on the front**: the backend's `JwtAuthenticationFilter` (Spring Security) runs *before* its own public-route allowlist is checked, and 401s outright on any request carrying an expired `Authorization: Bearer` header - even on `login`/`refresh`/`logout`, which are meant to be public. This silently broke the 401-refresh flow below: the very call meant to recover from an expired token (`POST /refresh`) was rejected by the filter before ever reaching the controller, because `AuthInterceptor` was attaching the (expired) access token to that call too. Worked around on the front: `authOnlyPaths` (`lib/core/network/auth_only_paths.dart`), shared by `AuthInterceptor` and `TokenRefreshInterceptor`, lists `login`/`refresh`/`logout` as paths that never get the Bearer header - they authenticate via the `refresh_token` cookie anyway. Not fixed on the backend (`giftCardMicroService`, a different repo) - worth revisiting there so the filter skips validation on public routes instead of relying on every client never sending a header.
- **Cookie jar gotcha (desktop/mobile), resolved**: `dart:io HttpClient` (what Dio's `io` adapter uses — every platform except web, and also anything run under `flutter test`) has **no automatic cookie jar at all**. It can read a `Set-Cookie` response header, but nothing stores it or resends it as `Cookie` on the next request — not even within the same running process, let alone across an app restart. Verified by hand: after a real login against the local backend, the very next request's `Cookie` header was `null`. On web this doesn't matter — the browser's `fetch`/`XHR` layer manages cookies itself (that's what `withCredentials: true` plugs into), nothing to do with Dio. Fixed with a targeted fix rather than a generic cookie jar: `RefreshCookieInterceptor` (`lib/core/network/refresh_cookie_interceptor.dart`) reads the `refresh_token` from `Set-Cookie` and re-attaches it as a `Cookie` header on `/api/v1/auth/*` requests; `RefreshTokenStore` (`lib/core/network/refresh_token_store.dart`) persists that one value encrypted via `flutter_secure_storage` (Keychain/Keystore/DPAPI), never in plain `SharedPreferences`. Wired only for non-web (`!kIsWeb`) in `service_locator.dart` — on web the cookie is already handled by the browser, and `Set-Cookie` is never readable from JS anyway. `cookie_jar`/`dio_cookie_manager` were considered and rejected: their default storage writes cookies in plaintext on disk, and full RFC 6265 semantics are overkill for one backend-controlled cookie.
- **Gift card list filters**: `GET /api/v1/giftcards` filters server-side (`code` partial and case-insensitive, `active` Boolean, `createdAfter`/`createdBefore` as `yyyy-MM-dd` inclusive bounds) and returns `totalElements`. The front sends only the params that are set (`GiftCardApiClient`), always with `sortBy=CREATED_AT&sortDirection=DESC`, and the Cubit resets to page 0 on every filter change. Day bounds are the calendar day the user typed, sent as-is with no timezone conversion - checked by hand against the real backend.
- **CORS**: the backend allows an exact origin allowlist (`CORS_ALLOWED_ORIGINS`, no wildcard, HTTPS required in prod). The deployed front origin must be added there, not in code. Dev default is `https://localhost:4200`, so run the dev server on that origin: `flutter run -d chrome --web-port 4200 --web-tls-cert-path <crt> --web-tls-cert-key-path <key>` with a mkcert certificate (see the backend's "Dev HTTPS").
- Headers readable from JS: `X-Correlation-Id`, `X-Response-Time`, `Retry-After`. Surface the correlation id in error reports.
- `X-Api-Key` is backend-to-backend only: the front never uses or stores one.
- Errors share one shape `{ "error": "...", "message": "..." }`; 403 `Email Not Verified` -> "check your inbox" screen (not implemented yet), 429 -> honor `Retry-After`. 401 is handled by a general interceptor: `TokenRefreshInterceptor` (`lib/core/network/token_refresh_interceptor.dart`), registered last in the Dio chain (see its own doc on Dio's FIFO interceptor order). It catches a 401 on any path except `login`/`refresh`/`logout`, calls `POST /refresh` once - concurrent 401s share that single call instead of each firing their own - then either retries the original request transparently on success, or clears the session and calls `SessionCubit.expireSession()` on failure. Implements "map 401 -> refresh once then logout" with no per-repository wiring: a new authenticated call gets this for free, nothing extra to write.

## 🚀 CI/CD
- `.github/workflows/ci.yml`: on every PR and push to `develop`/`main` -> quality gate (`pub get`, format, analyze, test + coverage, `build web`), `sast` (SonarQube Cloud, `sonar-project.properties`, secret `SONAR_TOKEN`), `Docker image` (builds and smoke-tests the nginx web image, `/healthz`) and `Desktop build` (compiles Windows/macOS/Linux - one runner per OS, Flutter can't cross-compile desktop targets - then builds and smoke-tests the installer on each). All four run on every PR; see the README's "Quality gate" section for the exact commands, in CI order.
- Mobile/desktop pipeline is fully functional, not just web: `.github/workflows/release.yml` builds Windows (`-setup.exe`), macOS (`.dmg`), Linux (`.deb` + portable `.tar.gz`) and Android (`.apk`) packages on a `vX.Y.Z` tag and attaches them to a GitHub Release with a `SHA256SUMS.txt`. `mobile-staging.yml`/`desktop-staging.yml` rebuild the same targets against the staging backend on every merge to `develop`. Nothing is code-signed yet - expect Gatekeeper/SmartScreen/"unknown sources" warnings.
- Deploy (web): Render, Docker image served by nginx, built with the real `API_BASE_URL`. Auto-deploy gated on CI (Render "After CI Checks Pass") for `main` only. The SPA has a fallback to `index.html` and security headers.
- Branch protection on `main`/`develop`: PR required, `Quality gate` and `SAST` checks green required, no force push.

## 📌 Conventions
- All code, comments and docs in English.
- Unit/widget tests required for public behavior; tests mirror `lib/` structure.
- Never hardcode secrets; never commit `.env` or certificates (`certs/` gitignored).
- Ask before adding a dependency.
- Date gotcha: `DateTime(2025, 2, 29)` silently rolls over to 2025-03-01 instead of failing - when parsing typed dates, round-trip the year/month/day (see `parseDate`, `lib/features/gift_cards/presentation/widgets/date_text_parser.dart`).
- Prefer clear code over clever code; senior-level, production-ready quality.
- Generated files (`*.g.dart`, `*.freezed.dart`) are not committed. Any pipeline that builds from a clean checkout (CI, Docker, a new dev's machine) must run `dart run build_runner build` right after `pub get`, before analyze/test/build - easy to forget since it's silent until the first `freezed`/`json_serializable` feature lands and every build step fails on missing generated files. Same category: `flutter_launcher_icons` output (per-platform launcher icon files, listed under a dedicated section in `.gitignore`) is also generated, not committed - regenerate with `dart run flutter_launcher_icons -f tool/launcher_icons/<env>.yaml` (`<env>` is `dev`/`staging`/`prod`) right after `pub get`, before any build. Source masters live at `assets/icon/{dev,staging,prod}.png` (tracked). Gotcha, worked around on purpose: this package version (`flutter_launcher_icons: 0.14.4`, pinned exactly - see `pubspec.yaml`) auto-detects a build "flavor" by scanning the **repo root** for *any* file matching `flutter_launcher_icons-*.yaml`, and the moment one exists it ignores `-f` entirely, running every such file it finds and writing Android/iOS output to flavor-specific locations (`android/app/src/<flavor>/res/...`, `ios/Runner/Assets.xcassets/AppIcon-<flavor>.appiconset/`) instead of the default `src/main`/`AppIcon.appiconset` that an unflavored build actually uses - and for macOS/Windows/Web (which have no per-flavor output in this version), the single global location ends up holding whichever flavor the filesystem enumerated last, not reliably the one passed to `-f`. Fixed by never giving the config files a repo-root `flutter_launcher_icons-*.yaml` name: they live at `tool/launcher_icons/{dev,staging,prod}.yaml` instead, so the package never enters flavor mode and `-f tool/launcher_icons/<env>.yaml` deterministically overwrites only the default/main location for every platform, one environment at a time - verified by hashing each platform's output file across three consecutive runs (dev/staging/prod) and confirming no `android/app/src/{dev,staging,prod}/` or `ios/.../AppIcon-{dev,staging,prod}.appiconset/` directory ever gets created. Second gotcha with the same package version, not yet worked around, only documented: running it also corrupts `ios/Runner.xcodeproj/project.pbxproj`, flipping `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS` from `YES` to `AppIcon` on the Debug/Release configs (it patches any build-setting line merely containing the substring "ASSETCATALOG", not just the one it means to touch) - confirmed reproducible on every run, not a one-off. Low real impact today (no Swift code in this project reads those generated asset symbols, and there's no iOS CI pipeline yet to run this unattended), but always `git diff ios/Runner.xcodeproj/project.pbxproj` after running the tool on iOS and revert that line if it changed, before committing. Third gotcha, worked around: the `Dockerfile` builds a web-only image whose build context has no `android`/`ios`/`windows`/`macos` directories at all (`.dockerignore` strips them - "Native platforms are not part of the web image"), but this package defaults `android`/`ios` to **enabled** unless a config explicitly sets them to `false` (`isNeedingNewAndroidIcon => android != false`, same for iOS) - pointing the Docker build at the full `tool/launcher_icons/{dev,staging,prod}.yaml` (used by CI/desktop/mobile, which do check out those directories) crashes with `PathNotFoundException: ... android/app/src/main/AndroidManifest.xml` because that file was never copied into the Docker context. Fixed with dedicated web-only configs, `tool/launcher_icons/{dev,staging,prod}-web.yaml` (`android: false`, `ios: false`, no `windows`/`macos` keys at all - omitting a platform's config block already skips it, no need for `generate: false`), used only by the `Dockerfile`'s icon-gen step; the 5 CI/desktop/mobile pipelines keep using the full per-platform configs unchanged.

## 📝 Git
- Gitflow: `main` (prod), `develop`, `feature/*`, `fix/*`. Never force push to `main`. Never push to `main` without CI green.
- Atomic commits, one concern each (tooling vs. feature vs. CI vs. docs). Messages written like a human: short, terse dashes, no filler.
- Conventional prefixes: `feat:`, `fix:`, `ci:`, `docs:`, `test:`, `chore:`.
- **Release flow gotcha**: step 5 of the release flow (README "Release process") - merging `main` back into `develop` after a release - is easy to forget, because nothing automated reminds you. If skipped, the *next* `develop -> main` PR shows "This branch is out-of-date with the base branch" and GitHub's one-click "Update branch" button is itself blocked by `develop`'s branch protection rules ("Repository rule violations found... changes must be made through a pull request"). Symptom to watch for: `git log --oneline origin/develop..origin/main` is non-empty (commits exist on `main`, typically the `chore(main): release X.Y.Z` commit, that never reached `develop`). Fix: open a dedicated sync PR instead of relying on the UI button -
  ```
  git fetch origin
  git checkout -b chore/sync-develop-with-main origin/develop
  git merge origin/main --no-edit
  git push -u origin chore/sync-develop-with-main
  ```
  then open a PR from that branch into `develop` (title `chore: sync develop with main (vX.Y.Z release)`) and merge it. Once merged, the original `develop -> main` PR is unblocked.

## ⛔ DO NOT
- Store tokens in `localStorage`/`sessionStorage` (web) or plain `SharedPreferences` (mobile/desktop: use secure storage)
- Commit secrets, certificates or `.env`
- Put a wildcard or http origin into the backend CORS config to "make it work"
- Deploy from a laptop: production only ships through the pipeline
