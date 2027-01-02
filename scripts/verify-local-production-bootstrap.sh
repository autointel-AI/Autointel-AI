#!/usr/bin/env bash
# Run only against a disposable local Supabase instance.
set -euo pipefail
cd "$(dirname "$0")/.."
db='postgresql://postgres:postgres@127.0.0.1:54322/postgres'
export PGCONNECT_TIMEOUT=5
count="$(psql "$db" -XAt -v ON_ERROR_STOP=1 -c "select count(*) from pg_tables where schemaname='public'")"
[[ "$count" == 0 ]] || { echo 'Refusing nonempty local database' >&2; exit 1; }
python3 - <<'PY'
import pathlib,json,re
root=pathlib.Path('supabase/production-bootstrap')
manifest=json.loads((root/'migration-manifest.json').read_text())
parts=sorted((root/'parts').glob('*.sql'))
assert len(parts)==14
markers=[v for p in parts for v in re.findall(r'^-- Migration (\d{14}) ',p.read_text(),re.M)]
assert len(markers)==104 and markers==[m['version'] for m in manifest['migrations']]
PY
# The hosted development database includes this managed helper; local CLI may not.
if [[ "$(psql "$db" -XAt -v ON_ERROR_STOP=1 -c "select to_regprocedure('public.rls_auto_enable()') is null")" == t ]]; then
  psql "$db" -X -v ON_ERROR_STOP=1 -f supabase/production-bootstrap/prerequisite-rls-helper.sql
fi
for part in supabase/production-bootstrap/parts/*.sql; do
  printf 'Replaying %s\n' "$part"
  psql "$db" -X -v ON_ERROR_STOP=1 -f "$part"
done
for check in supabase/production-bootstrap/verify-*.sql; do
  printf 'Checking %s\n' "$check"
  psql "$db" -X -v ON_ERROR_STOP=1 -f "$check"
done
psql "$db" -X -v ON_ERROR_STOP=1 -c "DO \$\$ BEGIN IF (SELECT count(*) FROM pg_tables WHERE schemaname='public') <> 73 OR EXISTS (SELECT 1 FROM pg_tables WHERE schemaname='public' AND NOT rowsecurity) THEN RAISE EXCEPTION 'Public table count or RLS mismatch'; END IF; END \$\$;"
echo 'Replay completed; compare fingerprint output with committed development baseline before approval.'
