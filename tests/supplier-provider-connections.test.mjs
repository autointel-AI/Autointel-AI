import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

const source = await readFile(new URL("../supabase/functions/supplier-provider-connections/index.ts", import.meta.url), "utf8");

test("supplier connection endpoint authenticates the caller with Supabase Auth", () => {
  assert.ok(source.includes('request.headers.get("authorization")'));
  assert.ok(source.includes('admin.auth.getUser(token)'));
  assert.ok(source.includes('return respond({ error: "Invalid or expired session" }, 401, origin)'));
});

test("supplier connection management is restricted to organization owners and admins", () => {
  assert.ok(source.includes('.from("organization_memberships")'));
  assert.ok(source.includes('.eq("user_id", user.id)'));
  assert.ok(source.includes('["owner", "admin"].includes(membership.role)'));
});

test("supplier endpoint rejects credential and activation fields", () => {
  assert.ok(source.includes('const allowedKeys = action === "list"'));
  assert.ok(source.includes('"Unsupported fields. Credentials and activation fields are never accepted here."'));
  assert.ok(!/body\.(api_key|password|access_token|refresh_token|secret)/i.test(source));
});

test("supplier connections cannot be activated by a dealer request", () => {
  assert.ok(source.includes('if (!["list", "request", "transition", "provision_credential", "rotate_credential"].includes(action)'));
  assert.ok(source.includes('if (action === "transition")'));
  assert.ok(!source.includes('connected: { event: "connected"'));
  assert.ok(source.includes('status: "requested"'));
  assert.ok(!/status:\s*["']connected["']/i.test(source));
});

test("branch IDs are validated and must belong to the selected organization", () => {
  assert.ok(source.includes('if (branchId && !uuidPattern.test(branchId))'));
  assert.ok(source.includes('.eq("id", branchId)'));
  assert.ok(source.includes('.eq("organization_id", organizationId)'));
  assert.ok(source.includes('if (!branch) return respond({ error: "Branch does not belong to this organization" }, 403, origin)'));
});

test("supplier credentials are never included in the public connection projection", () => {
  assert.ok(source.includes('const publicColumns = "id,organization_id,branch_id,provider_key,connection_label,status,external_account_ref,credential_version,granted_scopes,last_verified_at,expires_at,created_at,updated_at"'));
  assert.ok(!/credential_value|secret_value|access_token|refresh_token|password_hash/i.test(source));
});


test("supplier endpoint returns a client error for malformed JSON bodies", () => {
  assert.ok(source.includes("let body: unknown;"));
  assert.ok(source.includes('return respond({ error: "Request body must contain valid JSON" }, 400, origin)'));
});
