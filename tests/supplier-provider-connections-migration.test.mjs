import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

const migration = await readFile(
  new URL("../supabase/migrations/20261204190000_supplier_provider_connection_management.sql", import.meta.url),
  "utf8",
);

test("supplier connection metadata is organization and branch scoped", () => {
  assert.ok(migration.includes("organization_id uuid not null references public.organizations"));
  assert.ok(migration.includes("foreign key (branch_id, organization_id)"));
  assert.ok(migration.includes("supplier_provider_connections_admin_read"));
  assert.ok(migration.includes("m.role in ('owner','admin')"));
});

test("supplier connection records never accept credentials from authenticated clients", () => {
  assert.ok(migration.includes("credential_secret_id uuid"));
  assert.ok(migration.includes("Credentials are stored separately in Supabase Vault"));
  assert.ok(migration.includes("revoke all on public.supplier_provider_connections from public, anon, authenticated"));
  assert.ok(!migration.includes("grant insert, update, delete on public.supplier_provider_connections to authenticated"));
  assert.ok(!/decrypted_secret|access_token text|refresh_token text|client_secret text|password text/i.test(migration));
});

test("connected status requires a Vault reference and a successful verification timestamp", () => {
  assert.ok(migration.includes("status <> 'connected' or (credential_secret_id is not null and last_verified_at is not null)"));
});

test("connection lifecycle audit is readable only by organization admins and writable by service role", () => {
  assert.ok(migration.includes("supplier_provider_connection_events_admin_read"));
  assert.ok(migration.includes("grant insert, select on public.supplier_provider_connection_events to service_role"));
  assert.ok(!migration.includes("grant insert on public.supplier_provider_connection_events to authenticated"));
  assert.ok(migration.includes("Never include credentials, tokens, or provider response bodies"));
});

test("provider keys and lifecycle states are constrained", () => {
  assert.ok(migration.includes("provider_key in ('repairlink','partstech','nexpart')"));
  assert.ok(migration.includes("'requested','contract_review','approved_for_build','sandbox_testing','connected','paused','revoked'"));
});
