import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

const read = (path) => readFile(new URL(path, import.meta.url), "utf8");

test("adjustment reviews require an owner/admin and a different reviewer", async () => {
  const source = await read("../supabase/functions/stripe-payments/index.ts");
  assert.match(source, /if\(!isOwnerAdmin\).*review financial adjustments/);
  assert.match(source, /adjustment\.created_by===user\.id/);
  assert.match(source, /\.eq\("status","pending"\)\.eq\("amount",adjustment\.amount\)\.select\("id"\)\.maybeSingle\(\)/);
});

test("credit notes are balance-checked and only applied after server-side approval", async () => {
  const source = await read("../supabase/functions/stripe-payments/index.ts");
  assert.match(source, /adjustment\.adjustment_type==="credit_note"/);
  assert.match(source, /The credit note exceeds the remaining document balance/);
  assert.match(source, /status:"applied",approved_by:user\.id,approved_at:reviewedAt/);
  assert.match(source, /Another credit-note request is awaiting review/);
});

test("payment reversals require a verified Stripe Checkout payment and an idempotent refund", async () => {
  const source = await read("../supabase/functions/stripe-payments/index.ts");
  assert.match(source, /reference\.startsWith\("stripe:cs_"\)/);
  assert.match(source, /checkout\/sessions\/"\+encodeURIComponent\(sessionId\)/);
  assert.match(source, /"Idempotency-Key":idempotencyKey/);
  assert.match(source, /"auto-adjustment-"\+adjustment\.id/);
  assert.match(source, /paymentIntent/);
  assert.match(source, /session\.payment_status!=="paid"/);
  assert.match(source, /sessionOrganizationId!==organizationId/);
  assert.match(source, /paymentLink\.document_id!==doc\.id/);
  assert.match(source, /doc\.direction!=="receivable"/);
  assert.match(source, /refunds/);
});

test("adjustment review controls are hidden from the requester's own review", async () => {
  const source = await read("../src/CollectionsCenter.jsx");
  assert.match(source, /action:"review_adjustment"/);
  assert.match(source, /a\.created_by===user\.id/);
  assert.match(source, /Approve & refund/);
  assert.match(source, /Approve & post credit note/);
  assert.match(source, /Reject/);
});
