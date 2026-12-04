import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

const source = await readFile(
  new URL("../supabase/functions/supplier-provider-connections/index.ts", import.meta.url),
  "utf8",
);

test("supplier connection endpoint authenticates and requires organization owner/admin", () => {
  assert.ok(source.includes("admin.auth.getUser(token)"));
  assert.ok(source.includes("authorization.replace(/^Bearer\\\\s+/i, \"\" )") || source.includes("authorization.replace(/^Bearer\\\\s+/i, \"\" )".replace(" \"", "\"")));
  assert.ok(source.includes('["owner", "admin"].includes(membership.role)'));
  assert.ok(source.includes("organization_branches"));
  assert.ok(source.includes('eq("organization_id", organizationId)'));
});

test("supplier connection endpoint only exposes safe metadata", () => {
  assert.ok(source.includes("const publicColumns"));
  assert.ok(!source.includes("credential_secret_id"));
  assert.ok(source.includes("Credentials and activation fields are never accepted here."));
  assert.ok(source.includes('["list", "request"].includes(action)'));
});

test("supplier connection requests are always created in requested state and audited", () => {
  assert.ok(source.includes('status: "requested"'));
  assert.ok(source.includes('event_type: "requested"'));
  assert.ok(source.includes("supplier_provider_connection_events"));
});

test("supplier connection endpoint never calls supplier adapters or provider APIs", () => {
  assert.ok(!source.includes("fetch("));
  assert.ok(!source.includes("submitOrder"));
  assert.ok(!source.includes("searchParts"));
});
