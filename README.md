# Gift Card Front-End

Flutter front-end (web, desktop and mobile from one codebase) for the Gift Card Service backend ([giftCardMicroService](https://github.com/bbesaut/giftCardMicroService)).

Project conventions and architecture rules live in [CLAUDE.md](CLAUDE.md).

## Downloads

Testable Android and desktop builds, no local build required:

| | Production | Staging |
|---|---|---|
| Android (`.apk`), Windows (`-setup.exe`), macOS (`.dmg`), Linux (`.deb`) | **[GitHub Releases](https://github.com/bbesaut/giftCardFrontend/releases)** — latest `vX.Y.Z` tag | **[Staging builds](https://github.com/bbesaut/giftCardFrontend/releases/tag/staging)** — rebuilt and replaced on every merge to `develop` |

Nothing is signed yet: expect a Gatekeeper (macOS), SmartScreen (Windows) or "unknown sources" (Android) warning on first launch. Web needs no download — open it directly in the browser (production is deployed on Render).

## Prerequisites

- [FVM](https://fvm.app) (Flutter Version Management). The Flutter version is pinned in `.fvmrc` and `pubspec.yaml` (`environment.flutter`); update both together.
- Chrome, to run the web target locally.

## Setup

```bash
fvm install                       # Install the pinned Flutter version
fvm flutter pub get               # Fetch dependencies
git config core.hooksPath .githooks  # Enable the pre-push hook (format + analyze, see below)
```

## Configuration

Settings are compile-time values (Flutter apps cannot read a `.env` at runtime), loaded from a JSON file with `--dart-define-from-file`. They end up in the bundle, so they are **public**: never put a secret in them.

| File | Purpose | Committed |
|---|---|---|
| `config/dev.json` | Shared dev settings (backend on `https://localhost:8080`) | yes |
| `config/local.json` | Your personal overrides | no (gitignored) |

| Key | Meaning | Default |
|---|---|---|
| `API_BASE_URL` | Backend base URL, no trailing slash | `https://localhost:8080` |
| `ENVIRONMENT` | Build target (`dev`/`staging`/`prod`); drives which app icon is baked into the build | `dev` |

Code reads them through `AppConfig` (`lib/core/config/app_config.dart`), never with `String.fromEnvironment` directly. In production the value comes from the Render service environment (passed to the Docker build as `API_BASE_URL`).

### App icon

Launcher icons are generated, not committed (same policy as `*.g.dart`/`*.freezed.dart` - see `CLAUDE.md`). Before building for a given environment, regenerate them from the matching source master in `assets/icon/`:

```bash
mkdir -p ios/Runner/Assets.xcassets/AppIcon.appiconset macos/Runner/Assets.xcassets/AppIcon.appiconset windows/runner/resources web/icons  # these are gitignored, create them first
dart run flutter_launcher_icons -f tool/launcher_icons/dev.yaml       # or staging.yaml / prod.yaml
```

Run this right after `fvm flutter pub get`, before `fvm flutter build ...` or `fvm flutter run ...` with the matching `ENVIRONMENT` define.

## Run

Each command below runs against the `dev` environment, so it's preceded by the same launcher-icons regen command as the "App icon" section above - skip it if you already ran it for this environment.

### Web

The backend's CORS allowlist only accepts the exact origin `https://localhost:4200` (see the backend's dev profile): run the web target on that port, over HTTPS, with a [mkcert](https://github.com/FiloSottile/mkcert) certificate, or every API call fails CORS. `certs/` is gitignored — generate `dev-cert.pem`/`dev-key.pem` yourself (see the backend repo's "Dev HTTPS" section) before your first run.

```bash
mkdir -p ios/Runner/Assets.xcassets/AppIcon.appiconset macos/Runner/Assets.xcassets/AppIcon.appiconset windows/runner/resources web/icons  # these are gitignored, create them first
dart run flutter_launcher_icons -f tool/launcher_icons/dev.yaml
fvm flutter run -d chrome --web-port 4200 --web-tls-cert-path certs/dev-cert.pem --web-tls-cert-key-path certs/dev-key.pem --dart-define-from-file=config/dev.json
```

In VS Code, the launch configuration `gift_card_front (dev, chrome)` does the same - its `preLaunchTask` (`.vscode/tasks.json`) runs the icon regen automatically before launch.

### Desktop

No browser involved, so no CORS and no certificate to set up:

```bash
mkdir -p ios/Runner/Assets.xcassets/AppIcon.appiconset macos/Runner/Assets.xcassets/AppIcon.appiconset windows/runner/resources web/icons  # these are gitignored, create them first
dart run flutter_launcher_icons -f tool/launcher_icons/dev.yaml
fvm flutter run -d windows --dart-define-from-file=config/dev.json   # or -d macos / -d linux, on the matching OS
```

On Windows, building a plugin with native code (e.g. `flutter_secure_storage`) needs Developer Mode enabled - see the "Windows gotcha" in [CLAUDE.md](CLAUDE.md).

### Android

```bash
mkdir -p ios/Runner/Assets.xcassets/AppIcon.appiconset macos/Runner/Assets.xcassets/AppIcon.appiconset windows/runner/resources web/icons  # these are gitignored, create them first
dart run flutter_launcher_icons -f tool/launcher_icons/dev.yaml
fvm flutter devices                                                   # find the emulator/device id
fvm flutter run -d <device-id> --dart-define-from-file=config/dev.json
```

## Quality gate

Run these commands **in this order** before opening a pull request. They are exactly the steps of the CI job `Quality gate` (`.github/workflows/ci.yml`), cheapest first, so a failure shows up as early as possible.

```bash
fvm flutter pub get                                      # 1. Install dependencies
fvm dart format --output=none --set-exit-if-changed .    # 2. Formatting check (does not modify files)
fvm flutter analyze --fatal-infos                        # 3. Static analysis (infos fail the build too)
fvm flutter test --coverage                              # 4. Tests, writes coverage/lcov.info
mkdir -p ios/Runner/Assets.xcassets/AppIcon.appiconset macos/Runner/Assets.xcassets/AppIcon.appiconset windows/runner/resources web/icons  # 5a. These are gitignored, create them first
dart run flutter_launcher_icons -f tool/launcher_icons/dev.yaml  # 5. Regenerate the (dev) app icon - see "App icon" below
fvm flutter build web --release --dart-define=ENVIRONMENT=dev    # 6. Production build must compile
```

To fix formatting instead of only checking it: `fvm dart format .`

The CI also runs a second job, `Docker image` (requires Docker), in parallel with the quality gate:

```bash
docker build --build-arg API_BASE_URL=https://api.example.invalid -t gift-card-front:local .  # 7. Production image builds
docker run --rm -e PORT=8080 -p 8080:8080 gift-card-front:local                                # 8. Serve it, then open http://localhost:8080 (health: /healthz)
```

A `SAST` job sends the code and the coverage report to [SonarQube Cloud](https://sonarcloud.io) (bugs, vulnerabilities, code smells, secrets) and fails when its quality gate fails. It runs only in CI (it needs the `SONAR_TOKEN` secret). Results: the project page on SonarQube Cloud, and the quality gate comment on each pull request.

A third CI job, `Desktop build`, compiles the app on each desktop OS (one runner per OS, because Flutter cannot cross-compile desktop targets). Locally, only your own OS can be built:

```bash
mkdir -p ios/Runner/Assets.xcassets/AppIcon.appiconset macos/Runner/Assets.xcassets/AppIcon.appiconset windows/runner/resources web/icons  # 9a. These are gitignored, create them first
dart run flutter_launcher_icons -f tool/launcher_icons/dev.yaml    # 9. Regenerate the (dev) app icon, same as step 5
mkdir -p linux/runner/resources                                    #    Linux only - also gitignored, create it before the copy below
cp assets/icon/dev.png linux/runner/resources/app_icon.png         #    Linux only - flutter_launcher_icons doesn't cover it, see CLAUDE.md
fvm flutter build windows --release --dart-define=ENVIRONMENT=dev  # 10. On Windows (needs Visual Studio with "Desktop development with C++")
fvm flutter build macos --release --dart-define=ENVIRONMENT=dev    #     On macOS (needs Xcode)
fvm flutter build linux --release --dart-define=ENVIRONMENT=dev    #     On Linux (needs clang, cmake, ninja, pkg-config, libgtk-3-dev)
```

On Windows, the same job then builds the installer with [Inno Setup](https://jrsoftware.org/isinfo.php) and smoke tests it (silent install, checks, silent uninstall). Install Inno Setup once (`winget install --id JRSoftware.InnoSetup -e`), then:

```powershell
./installer/windows/build-installer.ps1 -Version 0.0.0-local  # 11. Writes gift-card-front-0.0.0-local-windows-x64-setup.exe at the repo root
./installer/windows/test-installer.ps1 -Version 0.0.0-local   # 12. Installs for the current user in a temp folder, checks, uninstalls
```

The installer script is `installer/windows/setup.iss`. Its `AppId` identifies the app to Windows across versions: never change it.

macOS and Linux follow the same build-then-test pattern, on their own OS (run after the matching `flutter build`):

```bash
./installer/macos/build-dmg.sh 0.0.0-local   # 13. macOS: gift-card-front-0.0.0-local-macos.dmg (app + shortcut to /Applications)
./installer/macos/test-dmg.sh 0.0.0-local    #     mounts the image, checks its content
./installer/linux/build-deb.sh 0.0.0-local   # 14. Linux: gift-card-front_0.0.0-local_amd64.deb (needs dpkg-deb)
./installer/linux/test-deb.sh 0.0.0-local    #     really installs it with apt, checks, removes it: run in a throwaway VM or container
```

Whenever a new kind of check is added to the CI (golden tests, integration tests, coverage threshold...), it is added to this list in the same pull request, in the same position.

## CI/CD

- **CI**: GitHub Actions, `.github/workflows/ci.yml`. Runs on every pull request and every push to `develop` and `main`: quality gate, SAST, Docker image and desktop builds.
- **CD (web)**: Docker image served by nginx, built and deployed by Render on every merge to `main`, once CI passes.
- **Release (desktop & Android)**: `.github/workflows/release.yml` builds Windows, macOS, Linux and Android packages when a `vX.Y.Z` tag is pushed and attaches them, with a `SHA256SUMS.txt` checksum file, to a GitHub Release. Each OS ships an installer: Windows `-setup.exe`, macOS `.dmg`, Linux `.deb` (plus a portable `.tar.gz`), Android `.apk`. Nothing is signed yet.
- **Staging builds (mobile & desktop)**: `.github/workflows/mobile-staging.yml` and `desktop-staging.yml` build an Android APK and Windows/macOS/Linux installers pointed at the staging backend on every merge to `develop`, and publish them to the same rolling `staging` release (see Downloads above).

## Releasing

Versions are automated with [release-please](https://github.com/googleapis/release-please), driven by [Conventional Commits](https://www.conventionalcommits.org) (`feat:` bumps the minor, `fix:` the patch, `feat!:` or a `BREAKING CHANGE:` footer the major; `ci:`, `docs:`, `chore:` do not release).

1. Merge `develop` into `main` through a pull request, as usual.
2. The `Release Please` workflow opens (or updates) a pull request on `main` named `chore(main): release X.Y.Z`. It contains the `pubspec.yaml` version bump and the `CHANGELOG.md` entry.
3. Review it, wait for CI, and merge it with a merge commit. This creates the `vX.Y.Z` tag and the GitHub Release.
4. The tag triggers the `Release` workflow, which builds the desktop packages and attaches them to that release.
5. Merge `main` back into `develop` through a pull request, so `develop` gets the version bump and the changelog.

Never edit `version:` in `pubspec.yaml` by hand: the `# x-release-please-version` marker on that line is how the tool finds it. The workflow needs a repository secret `RELEASE_PLEASE_TOKEN` (a personal access token with contents and pull requests write access): pull requests and tags created with the default token do not trigger other workflows.

## Git workflow

Gitflow: `main` (production), `develop`, `feature/*`. Both long-lived branches are protected by a ruleset: pull request required, `Quality gate` and `SAST` checks must be green, no force push. Merge with a merge commit to keep the atomic commit history.

A `pre-push` git hook (`.githooks/pre-push`) runs formatting and static analysis before each push, so a broken format/analyze is caught locally instead of on CI. It is local-only and bypassable (`git push --no-verify`): the real gate is the CI check on the pull request. Enable it once per clone with the command in [Setup](#setup).
