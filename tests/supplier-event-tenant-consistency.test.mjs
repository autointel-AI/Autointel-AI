import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

const migration = await readFile(
  new URL("../supabase/migrations/20261204191000_supplier_event_tenant_consistency.sql", import.meta.url),
  "utf8",
);

test("supplier connection audit events are constrained to the same organization as their connection", () => {
  assert.match(migration, /unique \(id, organization_id\)/);
  assert.match(migration, /foreign key \(connection_id, organization_id\)/);
  assert.match(migration, /references public\.supplier_provider_connections \(id, organization_id\)/);
  assert.match(migration, /validate constraint supplier_provider_connection_events_connection_org_fk/);
});
