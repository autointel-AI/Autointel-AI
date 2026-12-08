import test from "node:test";
import assert from "node:assert/strict";
import { getPasswordPolicyError } from "../src/lib/passwordPolicy.mjs";

test("accepts a password meeting the client-side policy", () => {
  assert.equal(getPasswordPolicyError("AutoIntel!2026Secure"), "");
});

test("rejects passwords shorter than 12 characters", () => {
  assert.match(getPasswordPolicyError("Aa1!short"), /at least 12 characters/i);
});

test("requires upper and lowercase letters", () => {
  assert.match(getPasswordPolicyError("autointel!2026secure"), /uppercase and one lowercase/i);
});

test("requires a number", () => {
  assert.match(getPasswordPolicyError("AutoIntel!Secure"), /at least one number/i);
});

test("requires a symbol", () => {
  assert.match(getPasswordPolicyError("AutoIntel2026Secure"), /at least one symbol/i);
});
