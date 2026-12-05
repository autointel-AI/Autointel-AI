import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

const read = (path) => readFile(new URL(path, import.meta.url), "utf8");

test("workspace trial initializer authenticates users and validates business types", async () => {
  const source = await read("../supabase/functions/create-workspace-with-trial/index.ts");
  assert.match(source, /authorization\.startsWith\("Bearer "\)/);
  assert.match(source, /admin\.auth\.getUser\(token\)/);
  for (const type of ["dealer", "body_shop", "mechanic_shop", "rental_company", "fleet", "towing_company"]) {
    assert.ok(source.includes('"'+type+'"'), "missing supported organization type: "+type);
  }
  assert.match(source, /organization_memberships/);
  assert.match(source, /eq\("user_id", user\.id\)/);
  assert.match(source, /already connected to a workspace/);
});

test("workspace trial activates a zero-cost 30-day subscription before enforcement", async () => {
  const source = await read("../supabase/functions/create-workspace-with-trial/index.ts");
  assert.match(source, /plan_code", "autointel_30_day_trial"/);
  assert.match(source, /Math\.min\(Number\(plan\.trial_days\) \|\| 30, 30\)/);
  assert.match(source, /status: "trialing"/);
  assert.match(source, /agreed_price_cents: 0/);
  assert.match(source, /organization_plan_subscriptions/);
  assert.ok(source.indexOf('from("organization_plan_subscriptions").insert') < source.indexOf('update({ subscription_enforcement_enabled: true })'));
  assert.match(source, /Workspace cleanup failed after setup error/);
});

test("workspace trial never trusts signup metadata for authorization or charges during setup", async () => {
  const source = await read("../supabase/functions/create-workspace-with-trial/index.ts");
  assert.doesNotMatch(source, /user_metadata/);
  assert.doesNotMatch(source, /stripe\.checkout|stripe\.subscriptions\.create/i);
  assert.match(source, /No payment|agreed_price_cents: 0|trialing/);
});
