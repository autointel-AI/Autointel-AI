import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

const source = await readFile(
  new URL("../supabase/functions/supplier-provider-connections/index.ts", import.meta.url),
  "utf8",
);

test("supplier connection endpoint authenticates and requires organization owner/admin", () => {
  assert.ok(source.includes("admin.auth.getUser(token)"));
  const bearerPattern = "authorization.replace(/^Bearer" + String.fromCharCode(92) + "s+/i, \"\")";
  assert.ok(source.includes(bearerPattern));
  assert.ok(source.includes('["owner", "admin"].includes(membership.role)'));
  assert.ok(source.includes("organization_branches"));
  assert.ok(source.includes('eq("organization_id", organizationId)'));
});

test("supplier connection endpoint only exposes safe metadata", () => {
  assert.ok(source.includes("const publicColumns"));
  const publicProjection = source.match(/const publicColumns = "([^"]+)"/)?.[1] || "";
  assert.ok(!publicProjection.includes("credential_secret_id"));
  assert.ok(source.includes('select("id,status,credential_version,credential_secret_id")'));
  assert.ok(source.includes("Credentials and activation fields are never accepted here."));
  assert.ok(source.includes("supplier_provider_store_credential"));
  assert.ok(source.includes("SUPPLIER_PLATFORM_ADMIN_USER_IDS"));
  assert.ok(source.includes("Credential payload must be a JSON object"));
  assert.ok(source.includes('verification: "pending"'));
  assert.ok(source.includes("p_actor_user_id: user.id"));
  assert.ok(source.includes('["list", "request", "transition", "provision_credential", "rotate_credential"].includes(action)'));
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


test("supplier lifecycle approvals are restricted to configured AutoIntel platform administrators", () => {
  assert.ok(source.includes("SUPPLIER_PLATFORM_ADMIN_USER_IDS"));
  assert.ok(source.includes("platformAdmins.includes(user.id)"));
  assert.ok(source.includes("AutoIntel platform administrator access is required"));
  assert.ok(source.includes("const transitions: Record<string, { event: string; from: string[] }>"));
});

test("supplier lifecycle cannot be marked connected without the separate credential verification flow", () => {
  assert.ok(!source.includes('connected: { event: "connected"'));
  assert.ok(source.includes('sandbox_testing: { event: "sandbox_started"'));
  assert.ok(source.includes("This supplier connection status transition is not allowed"));
});


test("supplier connection endpoint allows only AutoIntel-owned Vercel preview origins", () => {
  assert.ok(source.includes('host.startsWith("autointel-ai-git-")'));
  assert.ok(source.includes('host.endsWith("-auto-29e4.vercel.app")'));
  assert.ok(source.includes('parsed.protocol === "https:"'));
  assert.ok(source.includes('if (origin && !isAllowedOrigin(origin))'));
});
