# syntax=docker/dockerfile:1.7
# Imagem de PRODUÇÃO do Laravel Rust (publicada no GHCR pela esteira, deploy via Kronn).
# Contexto de build = raiz do repo; o app fica em app/.

# 1) Assets do frontend (Vite → public/build)
FROM node:24-bookworm-slim AS assets
WORKDIR /src
COPY app/package.json app/package-lock.json ./
RUN --mount=type=cache,target=/root/.npm npm ci --no-audit --no-fund
COPY app/ ./
RUN npm run build

# 2) Binário de release (migrações vão embutidas no binário)
FROM rust:1-bookworm AS build
WORKDIR /src
# O .cargo/config.toml do app manda o build-dir para o CARGO_HOME; aqui fica dentro do target/ (cacheado)
ENV CARGO_BUILD_BUILD_DIR=/src/target CARGO_TERM_COLOR=always
COPY app/ ./
RUN --mount=type=cache,target=/usr/local/cargo/registry \
    --mount=type=cache,target=/usr/local/cargo/git \
    --mount=type=cache,target=/src/target \
    cargo build --release --locked && cp target/release/app /usr/local/bin/app

# 3) Runtime: só o binário + public/ + resources/views/ + storage/
FROM debian:bookworm-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates tzdata curl \
 && rm -rf /var/lib/apt/lists/* \
 && useradd --system --uid 10001 --create-home --home-dir /home/app app
WORKDIR /srv/app
COPY --from=build /usr/local/bin/app /srv/app/app
COPY --from=assets /src/public /srv/app/public
COPY app/resources/views /srv/app/resources/views
COPY docker/entrypoint.sh /usr/local/bin/entrypoint
RUN mkdir -p storage/app storage/logs && chown -R app:app storage && chmod +x /usr/local/bin/entrypoint
USER app

ENV APP_ENV=production \
    APP_DEBUG=false \
    LOG_CHANNEL=stderr \
    SERVER_HOST=0.0.0.0 \
    SERVER_PORT=8000 \
    RUN_MIGRATIONS=true \
    TZ=America/Sao_Paulo

EXPOSE 8000
HEALTHCHECK --interval=15s --timeout=3s --start-period=20s --retries=3 \
  CMD curl -fsS "http://127.0.0.1:${SERVER_PORT}/up" >/dev/null || exit 1

ENTRYPOINT ["entrypoint"]
CMD ["serve"]
