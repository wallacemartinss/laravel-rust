#!/bin/sh
# Sobe o servidor (padrão) ou qualquer comando do app: `queue:work`, `schedule:run`, `migrate --force`...
# Com RUN_MIGRATIONS=true (padrão), o container web roda as migrações antes de servir.
# Em worker de fila/scheduler, use RUN_MIGRATIONS=false para só um container migrar.
set -e
cd /srv/app
if [ "${1:-serve}" = "serve" ] && [ "${RUN_MIGRATIONS:-true}" = "true" ]; then
  ./app migrate --force
fi
exec ./app "$@"
