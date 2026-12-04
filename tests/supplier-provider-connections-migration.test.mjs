import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

const migration = await readFile(
  new URL("../supabase/migrations/20261204190000_supplier_provider_connection_management.sql", import.meta.url),
  "utf8",
);

test("supplier connection metadata is organization and branch scoped", () => {
  assert.match(migration, /organization_id uuid not null references public\\.organizations/);
  assert.match(migration, /foreign key \\(branch_id, organization_id\\)/);
  assert.match(migration, /supplier_provider_connections_admin_read/);
  assert.match(migration, /m\\.role in \\('owner','admin'\\)/);
});

test("supplier connection records never accept credentials from authenticated clients", () => {
  assert.match(migration, /credential_secret_id uuid/);
  assert.match(migration, /Credentials are stored separately in Supabase Vault/);
  assert.match(migration, /revoke all on public\\.supplier_provider_connections from public, anon, authenticated/);
  assert.doesNotMatch(migration, /grant (insert|update|delete|all) on public\\.supplier_provider_connections to authenticated/i);
  assert.doesNotMatch(migration, /decrypted_secret|access_token text|refresh_token text|client_secret text|password text/i);
});

test("connected status requires a Vault reference and a successful verification timestamp", () => {
  assert.match(migration, /status <> 'connected' or \\(credential_secret_id is not null and last_verified_at is not null\\)/);
});

test("connection lifecycle audit is readable only by organization admins and writable by service role", () => {
  assert.match(migration, /supplier_provider_connection_events_admin_read/);
  assert.match(migration, /grant insert, select on public\\.supplier_provider_connection_events to service_role/);
  assert.doesNotMatch(migration, /grant insert on public\\.supplier_provider_connection_events to authenticated/i);
  assert.match(migration, /Never include credentials, tokens, or provider response bodies/);
});

test("provider keys and lifecycle states are constrained", () => {
  assert.match(migration, /provider_key in \\('repairlink','partstech','nexpart'\\)/);
  assert.match(migration, /'requested','contract_review','approved_for_build','sandbox_testing','connected','paused','revoked'/);
});
