import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

const read = (path) => readFile(new URL(path, import.meta.url), "utf8");

test("supplier adapter contract includes RepairLink, PartsTech and Nexpart without enabling them", async () => {
  const adapter = await read("../supabase/functions/_shared/supplier-provider-adapter.ts");
  const registry = await read("../supabase/functions/_shared/supplier-provider-registry.ts");
  for (const provider of ["repairlink", "partstech", "nexpart"]) {
    assert.ok(adapter.includes(`"${provider}"`) || registry.includes(`"${provider}"`));
  }
  assert.match(adapter, /createDisabledSupplierAdapter/);
  assert.match(adapter, /ProviderNotEnabledError/);
  assert.match(adapter, /Partner approval, credentials and sandbox validation are required/);
  assert.match(registry, /createDisabledSupplierAdapter\(provider\)/);
  assert.match(registry, /createDefaultSupplierProviderRegistry/);
});

test("unified provider search fans out independently and preserves successful providers", async () => {
  const registry = await read("../supabase/functions/_shared/supplier-provider-registry.ts");
  assert.match(registry, /Promise\.all\(/);
  assert.match(registry, /outcomes\.flatMap\(\(outcome\) => outcome\.results\)/);
  assert.match(registry, /Provider search failed\. Other supplier results remain available/);
  assert.match(registry, /providerEntitlements\.includes\(provider\)/);
  assert.match(registry, /not_entitled/);
  assert.match(registry, /not_connected/);
  assert.match(registry, /message: "Provider connection is not active\."/);
});

test("provider search cannot override the authenticated branch context", async () => {
  const registry = await read("../supabase/functions/_shared/supplier-provider-registry.ts");
  assert.match(registry, /query\.branchId !== context\.branchId/);
  assert.match(registry, /const scopedQuery = \{ \.\.\.query, branchId: context\.branchId \}/);
  assert.match(registry, /searchParts\(context, scopedQuery\)/);
});

test("provider quote normalization validates identity, price, timestamp and quantity", async () => {
  const registry = await read("../supabase/functions/_shared/supplier-provider-registry.ts");
  assert.match(registry, /quote\.provider !== expectedProvider/);
  assert.match(registry, /Number\.isFinite\(quote\.unitPrice\)/);
  assert.match(registry, /Date\.parse\(quote\.checkedAt\)/);
  assert.match(registry, /Number\.isInteger\(quote\.availableQuantity\)/);
  assert.match(registry, /priceComponents\.some\(/);
  assert.match(registry, /quote\.fitmentStatus === "verified" && !isNonEmptyString\(quote\.fitmentEvidence\)/);
  assert.match(registry, /estimatedDeliveryAt, quote\.expiresAt/);
  assert.match(registry, /providerQuoteId/);
  assert.match(registry, /supplierName/);
});

test("provider order submission fails closed unless an injected verifier confirms approval", async () => {
  const registry = await read("../supabase/functions/_shared/supplier-provider-registry.ts");
  assert.match(registry, /verifyOrderApproval: SupplierOrderApprovalVerifier = async \(\) => false/);
  assert.match(registry, /await this\.verifyOrderApproval\(/);
  assert.match(registry, /A verified, authorized order approval is required/);
  assert.match(registry, /idempotencyKey/);
  assert.match(registry, /explicitApprovalId/);
});

test("provider adapter foundation does not scrape catalogs or expose credentials to the browser", async () => {
  const adapter = await read("../supabase/functions/_shared/supplier-provider-adapter.ts");
  const registry = await read("../supabase/functions/_shared/supplier-provider-registry.ts");
  assert.doesNotMatch(adapter + registry, /fetch\(["'`].*(partstech|nexpart|repairlink)/i);
  assert.doesNotMatch(adapter + registry, /localStorage|sessionStorage|VITE_.*(KEY|SECRET)/i);
  assert.match(adapter, /Never replace with scraping or browser automation/);
});
