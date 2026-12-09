# syntax=docker/dockerfile:1
# The head-office server with the owner web app, in one image. Built from the repository root (compose.yaml does
# this): docker build -f deploy/Dockerfile .
# The build stage needs about 4 GB of memory, for the Flutter web build.

ARG FLUTTER_VERSION=3.47.2

FROM debian:bookworm-slim AS build
ARG FLUTTER_VERSION
RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential ca-certificates curl git unzip xz-utils zip \
    && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git /opt/flutter
ENV PATH=/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:$PATH
RUN flutter config --no-analytics --no-cli-animations && flutter --version

WORKDIR /src
# The workspace's pubspecs first, so dependencies are fetched again only when they change.
COPY pubspec.yaml pubspec.lock ./
COPY app/pubspec.yaml app/
COPY owner/pubspec.yaml owner/
COPY server/pubspec.yaml server/
COPY packages/phoebix_core/pubspec.yaml packages/phoebix_core/
COPY packages/phoebix_ui_kit/pubspec.yaml packages/phoebix_ui_kit/
COPY packages/phoebix_sync_protocol/pubspec.yaml packages/phoebix_sync_protocol/
RUN flutter pub get --enforce-lockfile

COPY . .
RUN cd owner && flutter build web --release --base-href /owner/
# dart build cli, not dart compile exe: it runs sqlite3's build hook, which puts libsqlite3.so in bundle/lib.
RUN cd server && dart build cli -t bin/server.dart -o /out/server && dart build cli -t bin/admin.dart -o /out/admin

FROM debian:bookworm-slim
# ca-certificates: Web Push goes out over https.
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --system --uid 10001 --home-dir /data phoebix \
    && mkdir /data && chown phoebix /data
COPY --from=build /out/server/bundle /app
COPY --from=build /out/admin/bundle/bin/admin /app/bin/admin
COPY --from=build /src/owner/build/web /app/web
ENV PATH=/app/bin:$PATH
USER phoebix
VOLUME /data
EXPOSE 8080
# 0.0.0.0 inside the container only: compose publishes no port for it, and Caddy reaches it on the compose network.
ENTRYPOINT ["/bin/sh", "-c", "exec server --db /data/hq.sqlite3 --host 0.0.0.0 --port 8080 --web /app/web --backup-dir /data/backups ${PHOEBIX_PUSH_SUBJECT:+--push-subject \"$PHOEBIX_PUSH_SUBJECT\"}"]
