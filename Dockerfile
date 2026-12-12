# syntax=docker/dockerfile:1

# ---- Build stage: compile the Flutter web app ----
FROM debian:bookworm-slim AS build

# Keep in sync with .fvmrc and pubspec.yaml (environment.flutter).
ARG FLUTTER_VERSION=3.47.7
# Backend base URL baked into the bundle at build time (public by nature, never put a secret here).
ARG API_BASE_URL
# This Dockerfile is only ever used for the real production Render deploy, hence the default.
ARG ENVIRONMENT=prod

RUN apt-get update \
    && apt-get install -y --no-install-recommends git curl unzip xz-utils ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Install Flutter from its git tag so the toolchain is exactly the pinned version.
ENV FLUTTER_HOME=/opt/flutter
ENV PATH="${FLUTTER_HOME}/bin:${PATH}"
# Sandboxed builders (e.g. Render) cannot chown to the uid/gid stored in Flutter's tar archives,
# which makes tar, and therefore `flutter precache`, fail. Skip restoring file ownership.
ENV TAR_OPTIONS="--no-same-owner"

RUN git clone --depth 1 --branch ${FLUTTER_VERSION} https://github.com/flutter/flutter.git ${FLUTTER_HOME} \
    && git config --global --add safe.directory ${FLUTTER_HOME}
RUN flutter config --no-analytics --enable-web
RUN flutter precache --web

WORKDIR /app

# Dependencies first: this layer is cached until pubspec.* changes.
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get

COPY . .
# *.freezed.dart / *.g.dart are generated, not committed (see CLAUDE.md).
RUN dart run build_runner build
# flutter_launcher_icons doesn't create its web output directory (see CLAUDE.md) - it's
# gitignored and doesn't exist on a fresh checkout. This image is web-only (.dockerignore
# strips android/ios/windows/macos from the build context), so only web/icons is needed here.
RUN mkdir -p web/icons
# Icon outputs are gitignored, regenerated right before each build (see CLAUDE.md). Uses the
# *-web.yaml variant, not the full per-platform config: that one defaults android/ios to
# enabled, which crashes here because the Docker build context has no android/ios directories.
RUN dart run flutter_launcher_icons -f tool/launcher_icons/${ENVIRONMENT}-web.yaml
RUN flutter build web --release --dart-define=API_BASE_URL=${API_BASE_URL} --dart-define=ENVIRONMENT=${ENVIRONMENT}

# ---- Runtime stage: static files served by nginx, as a non-root user ----
FROM nginxinc/nginx-unprivileged:stable-alpine AS runtime

# The nginx image renders /etc/nginx/templates/*.template at startup, substituting env vars.
# Render injects its own PORT; 8080 is the default for local runs.
ENV PORT=8080
COPY nginx/default.conf.template /etc/nginx/templates/default.conf.template
COPY --from=build /app/build/web /usr/share/nginx/html

EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=3s --retries=3 \
  CMD wget -q --spider http://127.0.0.1:${PORT}/healthz || exit 1
