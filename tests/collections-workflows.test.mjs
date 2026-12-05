import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

const source = await readFile(
  new URL("../src/CollectionsCenter.jsx", import.meta.url),
  "utf8",
);

test("vendor approvals respect the one-record-per-document lifecycle", () => {
  assert.match(source, /const approvalFor=d=>approvals\.find\(a=>a\.document_id===d\.id\)/);
  assert.match(source, /const priorApproval=approvalFor\(d\);if\(priorApproval\)/);
  assert.match(source, /This vendor bill was rejected\. Create a revised bill before requesting another approval\./);
  assert.match(source, /approvalFor\(d\)\.status==="rejected"/);
});

test("recurring bill generation uses a stable period reference to avoid duplicate retries", () => {
  assert.match(source, /AUTOINTEL-RECURRING:/);
  assert.match(source, /eq\("reference_number",generatedReference\)/);
  assert.match(source, /if\(!existingBill\)/);
  assert.match(source, /existingBill\?"This period already had a bill; the schedule was advanced without creating a duplicate\."/);
});

test("recurring vendor bills preserve configured payment terms", () => {
  assert.match(source, /payment_terms_days:terms/);
  assert.match(source, /Payment terms \(days\)/);
  assert.match(source, /due\.setDate\(due\.getDate\(\)\+Number\(t\.payment_terms_days\?\?30\)\)/);
  assert.match(source, /terms<0\|\|terms>365/);
});
