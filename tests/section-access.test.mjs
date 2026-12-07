import test from "node:test";
import assert from "node:assert/strict";
import { canAccessWorkspaceSection } from "../src/access/sectionAccess.mjs";

test("employees need the matching permission for copilot and tow network", () => {
  assert.equal(canAccessWorkspaceSection({ section: "copilot", role: "staff" }), false);
  assert.equal(canAccessWorkspaceSection({ section: "copilot", role: "staff", permissions: { dashboard: true } }), true);
  assert.equal(canAccessWorkspaceSection({ section: "network", role: "staff" }), false);
  assert.equal(canAccessWorkspaceSection({ section: "network", role: "staff", permissions: { tow: true } }), true);
});

test("unknown sections fail closed instead of granting implicit access", () => {
  assert.equal(canAccessWorkspaceSection({ section: "not-a-real-section", role: "staff" }), false);
});

test("owners retain full workspace access and vendor catalog remains visible", () => {
  assert.equal(canAccessWorkspaceSection({ section: "finance", role: "owner" }), true);
  assert.equal(canAccessWorkspaceSection({ section: "integrations", role: "staff" }), true);
});

test("sensitive owner and admin sections keep their role restrictions", () => {
  assert.equal(canAccessWorkspaceSection({ section: "subscriptions", role: "admin", permissions: { subscriptions: true } }), false);
  assert.equal(canAccessWorkspaceSection({ section: "finance", role: "admin", permissions: { financials: true } }), false);
  assert.equal(canAccessWorkspaceSection({ section: "finance", role: "staff", permissions: { financials: true } }), true);
  assert.equal(canAccessWorkspaceSection({ section: "ai_studio", role: "staff" }), false);
  assert.equal(canAccessWorkspaceSection({ section: "ai_studio", role: "admin" }), true);
});

test("platform administration requires platform-admin status for non-owners", () => {
  assert.equal(canAccessWorkspaceSection({ section: "platform_admin", role: "staff" }), false);
  assert.equal(canAccessWorkspaceSection({ section: "platform_admin", role: "staff", isPlatformAdmin: true }), true);
});
