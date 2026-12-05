# Schema environment inventory

Read-only production catalog snapshot, 2026-12-02. No records copied.

## Installed extensions

- `pgcrypto` 1.3 in schema `extensions`
- `uuid-ossp` 1.1 in schema `extensions`
- `supabase_vault` 0.3.2 in schema `vault`
- `pg_stat_statements` 1.11 in schema `extensions`
- `plpgsql` 1.0 in schema `pg_catalog`

Extensions merely available but not installed are intentionally omitted; do not install them in staging by default.

## Public relations

- 61 base tables, all with RLS enabled.
- 9 views.
- 227 indexes in public.
- 43 user-defined trigger definitions across public tables (61 trigger event rows).
- 223 public RLS policies.
- 39 public/private functions.
- No public enum types were found in the catalog query.

## Important dependency note

This snapshot references Supabase-managed objects such as `auth.users`, `auth.uid()`, and `service_role`. Those are platform-provided and must not be recreated as application objects. The `private` schema and its grants must be created/reviewed separately.
