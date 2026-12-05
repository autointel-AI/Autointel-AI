import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

const read = (path) => readFile(new URL(path, import.meta.url), "utf8");

test("supplier provider adapters fail closed until partner credentials and sandbox are approved", async () => {
  const adapter = await read("../supabase/functions/_shared/supplier-provider-adapter.ts");
  const registry = await read("../supabase/functions/_shared/supplier-provider-registry.ts");
  assert.match(adapter, /createDisabledSupplierAdapter/);
  assert.match(adapter, /throw new ProviderNotEnabledError\(provider\)/);
  assert.match(adapter, /getConnectionStatus: async \(\) => \(\{\s*connected: false/);
  assert.match(adapter, /Never replace with scraping or browser automation/);
  assert.match(registry, /createDisabledSupplierAdapter\(provider\)/);
  assert.match(registry, /createDefaultSupplierProviderRegistry/);
});

test("supplier searches require authenticated tenant context, entitlement and matching branch", async () => {
  const registry = await read("../supabase/functions/_shared/supplier-provider-registry.ts");
  assert.match(registry, /assertConnectionContext\(context\)/);
  assert.match(registry, /context\.providerEntitlements\.includes\(provider\)/);
  assert.match(registry, /query\.branchId !== context\.branchId/);
  assert.match(registry, /const scopedQuery = \{ \.\.\.query, branchId: context\.branchId \}/);
  assert.match(registry, /Provider search failed\. Other supplier results remain available\./);
  assert.match(registry, /Do not expose provider response bodies, credentials, or stack traces/);
});

test("supplier quotes validate price, availability, timestamps and fitment evidence", async () => {
  const registry = await read("../supabase/functions/_shared/supplier-provider-registry.ts");
  assert.match(registry, /quote\.provider !== expectedProvider/);
  assert.match(registry, /priceComponents\.some\(\(value\) => !Number\.isFinite\(value\) \|\| value < 0\)/);
  assert.match(registry, /Date\.parse\(quote\.checkedAt\)/);
  assert.match(registry, /quote\.availableQuantity/);
  assert.match(registry, /quote\.fitmentStatus === "verified" && !isNonEmptyString\(quote\.fitmentEvidence\)/);
});

test("supplier ordering requires verified explicit approval and an idempotency key", async () => {
  const registry = await read("../supabase/functions/_shared/supplier-provider-registry.ts");
  assert.match(registry, /verifyOrderApproval/);
  assert.match(registry, /explicitApprovalId/);
  assert.match(registry, /idempotencyKey/);
  assert.match(registry, /A verified, authorized order approval is required/);
  assert.match(registry, /Provider connection is not active/);
  assert.ok(registry.indexOf("verifyOrderApproval({") < registry.indexOf("adapter.submitOrder("),
    "the approval verifier must run before any external order submission");
});

test("supplier onboarding never stores provider passwords or API secrets in the request table", async () => {
  const migration = await read("../supabase/migrations/20261202241000_supplier_provider_onboarding.sql");
  assert.match(migration, /contact_email text/);
  assert.doesNotMatch(migration, /password|api_secret|access_token|refresh_token|client_secret/i);
  assert.match(migration, /status in \('requested','contract_review','approved_for_build','sandbox_testing','connected','paused','rejected'\)/);
});


test("billing and customer notification functions allow only AutoIntel-owned HTTPS branch previews", async () => {
  const stripe = await read("../supabase/functions/stripe-payments/index.ts");
  const notifications = await read("../supabase/functions/customer-notifications/index.ts");
  for (const source of [stripe, notifications]) {
    assert.match(source, /host\.startsWith\("autointel-ai-git-"\)/);
    assert.match(source, /host\.endsWith\("-auto-29e4\.vercel\.app"\)/);
    assert.match(source, /parsed\.protocol === "https:"/);
  }
});


test("parts inventory accepts the same restricted AutoIntel branch preview origin", async () => {
  const source = await read("../supabase/functions/parts-inventory/index.ts");
  assert.match(source, /host\.startsWith\("autointel-ai-git-"\)/);
  assert.match(source, /host\.endsWith\("-auto-29e4\.vercel\.app"\)/);
  assert.match(source, /parsed\.protocol === "https:"/);
});
