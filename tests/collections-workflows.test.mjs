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


const edgeSource = await readFile(
  new URL("../supabase/functions/customer-notifications/index.ts", import.meta.url),
  "utf8",
);
const reminderMigration = await readFile(
  new URL("../supabase/migrations/20261204000100_atomic_customer_reminder_claims.sql", import.meta.url),
  "utf8",
);

test("scheduled overdue reminders claim atomically through the database", () => {
  assert.match(edgeSource, /rpc\("claim_customer_overdue_reminder"/);
  assert.doesNotMatch(edgeSource, /ar_ap_reminder_events"\)\.select\("id,status"\)/);
  assert.doesNotMatch(edgeSource, /ar_ap_reminder_events"\)\.insert\(/);
  assert.match(edgeSource, /eq\("id",reminderId\)/);
});

test("atomic reminder claims serialize workers and recheck consent and balance", () => {
  assert.match(reminderMigration, /pg_advisory_xact_lock/);
  assert.match(reminderMigration, /email_notifications_enabled = true/);
  assert.match(reminderMigration, /email_consent_at is not null/);
  assert.match(reminderMigration, /v_balance/);
  assert.match(reminderMigration, /interval '7 days'/);
  assert.match(reminderMigration, /interval '30 minutes'/);
  assert.match(reminderMigration, /grant execute .* to service_role/i);
});

test("manual customer reminders require recorded opt-in consent, not only the toggle", () => {
  const manualSend = edgeSource.slice(edgeSource.indexOf('if(action==="send_reminder")'));
  assert.match(manualSend, /email_consent_at/);
  assert.match(manualSend, /email_consent_source/);
  assert.match(manualSend, /!customer\.email_consent_at\|\|!customer\.email_consent_source/);
  assert.match(manualSend, /Recorded customer email consent/);
});
