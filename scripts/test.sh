#!/usr/bin/env bash
# Install one module on a fresh Odoo database and run its tests.
# Usage: scripts/test.sh <module> [image]   (image defaults to odoo:19.0)
set -euo pipefail

module="$1"
image="${2:-odoo:19.0}"
repo="$(cd "$(dirname "$0")/.." && pwd)"
net=odoo-ports
db_container=odoo-ports-db
db="test_${module}"

docker network inspect "$net" >/dev/null 2>&1 || docker network create "$net" >/dev/null
if ! docker container inspect "$db_container" >/dev/null 2>&1; then
  docker run -d --name "$db_container" --network "$net" \
    -e POSTGRES_USER=odoo -e POSTGRES_PASSWORD=odoo -e POSTGRES_DB=postgres \
    postgres:16 >/dev/null
fi
docker start "$db_container" >/dev/null
docker exec "$db_container" sh -c 'until pg_isready -U odoo -q; do sleep 1; done'
docker exec "$db_container" dropdb -U odoo --if-exists "$db"

mkdir -p "$repo/logs"
log="$repo/logs/${module}-$(date +%Y%m%d-%H%M%S).log"

set +e
docker run --rm --network "$net" \
  -e HOST="$db_container" -e USER=odoo -e PASSWORD=odoo \
  -v "$repo:/mnt/extra-addons:ro" \
  "$image" odoo -d "$db" -i "$module" --test-tags "/$module" \
  --stop-after-init --log-level=test >"$log" 2>&1
set -e

summary="$(grep -E '[0-9]+ failed, [0-9]+ error\(s\) of [0-9]+ tests' "$log" | tail -1 || true)"
grep -E ' (ERROR|CRITICAL) ' "$log" | head -40 || true
echo "log: $log"
echo "time: ${SECONDS}s"
if [[ "$summary" =~ \ 0\ failed,\ 0\ error\(s\)\ of\ ([1-9][0-9]*)\ tests ]]; then
  echo "PASS: ${BASH_REMATCH[1]} tests"
else
  echo "FAIL: ${summary:-no test summary in the log}"
  exit 1
fi
