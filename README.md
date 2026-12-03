# Laravel Rust — ambiente de DEV (testes locais)

Laravel Rust 0.1.x (beta) na rede `devhub`, usando a estrutura dela: Postgres `postgres` (banco `laravel_rust`) e Redis `redis` (DBs 6 e 7), de `/opt/docker`.

| Serviço | Container | Na devhub | No host |
|---|---|---|---|
| App (`laravel dev`: server + queue + vite) | `laravel-rust` | `laravel-rust:8000` | http://localhost:8000 · Vite :5173 |
| Postgres (compartilhado) | `postgres` | `postgres:5432` / banco `laravel_rust` | `127.0.0.1:5432` |
| Redis (compartilhado) | `redis` | `redis:6379` / DB 6 (default) e 7 (cache) | `127.0.0.1:6379` |

Conexões em `app/.env` (credencial do Postgres = a de `/opt/docker/8. Pgsql/.env`). Cache e fila em Redis.

```sh
docker compose up -d                 # sobe tudo; o app roda `laravel dev` (hot reload via nodemon)
docker compose logs -f laravel-rust
docker exec -it laravel-rust bash    # shell no app (/workspace/app), usuário uid 1000
docker exec laravel-rust laravel migrate
docker exec laravel-rust laravel migrate:fresh --seed
docker exec laravel-rust cargo test
docker compose down                  # para; `down -v` apaga só o cache do cargo
```

Notas:
- O servidor do Laravel Rust escuta em `127.0.0.1` por padrão: `SERVER_HOST=0.0.0.0` vem do compose.
- O Vite lê `VITE_SERVER_HOST` (ajuste em `app/vite.config.ts`); o navegador usa `localhost:5173`.
- Cache de compilação do Cargo fica em volumes nomeados (`cargo_*`); o primeiro build leva ~1 min.
- Sem rede própria do projeto: o Docker do host esgotou os pools de sub-rede.
- Terreno animado da tela inicial (WebGPU): o Chrome do sistema já abre na NVIDIA (`~/.local/share/applications/google-chrome.desktop`); para apresentar em perfil limpo e tela cheia, `./apresentacao.sh`. Detalhes no Runbook "Chrome na NVIDIA" do Obsidian.
- `migrate:fresh` só afeta o banco `laravel_rust`; não use `FLUSHALL` no Redis compartilhado.

## Imagem de produção (GHCR)

Todo push na `main` dispara `.github/workflows/docker-publish.yml`, que gera a imagem a partir do `Dockerfile` e publica em `ghcr.io/wallacemartinss/laravel-rust` com as tags `latest` e `main-<sha>` (tag `vX.Y.Z` gera `X.Y.Z` e `X.Y`). O deploy é feito no Kronn.

A imagem tem só o binário de release, `public/` (assets do Vite), `resources/views/` e `storage/`; roda como uid 10001 na porta **8000**, com healthcheck em `/up`.

Variáveis que o container precisa:

| Variável | Valor |
|---|---|
| `APP_KEY` | gerar com `docker run --rm --entrypoint /srv/app/app ghcr.io/wallacemartinss/laravel-rust key:generate --show` |
| `APP_URL` | domínio público. **Obrigatório certo**: em produção o framework responde 400 para qualquer outro host |
| `DATABASE_URL` | `postgres://usuario:senha@host:5432/banco` |
| `REDIS_URL`, `CACHE_STORE`, `QUEUE_CONNECTION` | se usar Redis (`redis://host:6379`, `redis`, `redis`) |

Já vêm na imagem: `APP_ENV=production`, `APP_DEBUG=false`, `SERVER_HOST=0.0.0.0`, `SERVER_PORT=8000`, `RUN_MIGRATIONS=true`.

O comando padrão (`serve`) roda `migrate --force` antes de subir o servidor. Para um worker de fila, use o comando `queue:work` com `RUN_MIGRATIONS=false`.
