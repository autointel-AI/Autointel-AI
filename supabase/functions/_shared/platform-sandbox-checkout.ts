// Pure server-side policy for platform subscription checkout.
// Caller must load membership, organization and plan from trusted database rows.
import { resolveSandboxPlanPrice } from "./platform-sandbox-prices.ts";
export function buildSandboxCheckout(input: {
  mode: unknown; role: unknown; founder: unknown; enforcement: unknown;
  organizationId: string; plan: unknown; interval: unknown; cents: unknown;
  active: unknown; pricingStatus: unknown; trialEndSeconds: number; nowSeconds: number;
}) {
  if (input.role !== "owner" || input.founder !== false || input.enforcement !== true) return null;
  if (input.active !== true || input.pricingStatus !== "configured") return null;
  if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(input.organizationId)) return null;
  const price = resolveSandboxPlanPrice(input.mode,input.plan,input.interval,input.cents);
  if (!price || !Number.isSafeInteger(input.trialEndSeconds) || !Number.isSafeInteger(input.nowSeconds) || input.nowSeconds <= 0 || input.trialEndSeconds <= 0) return null;
  const remaining = input.trialEndSeconds - input.nowSeconds;
  if (remaining > 30 * 86400) return null;
  // Fail closed within the provider minimum; never extend or charge before expiry.
  if (remaining > 0 && remaining < 48 * 3600) return null;
  const fields = new URLSearchParams({
    mode:"subscription",
    "line_items[0][price]":price.priceId,
    "line_items[0][quantity]":"1",
    "automatic_tax[enabled]":"true",
    billing_address_collection:"required",
    "tax_id_collection[enabled]":"true",
    "metadata[autointel_organization_id]":input.organizationId,
    "metadata[autointel_plan]":String(input.plan),
    "metadata[autointel_interval]":String(input.interval),
    "subscription_data[metadata][autointel_organization_id]":input.organizationId,
    "subscription_data[metadata][autointel_plan]":String(input.plan),
    "subscription_data[metadata][autointel_interval]":String(input.interval),
  });
  if (remaining > 0) fields.set("subscription_data[trial_end]",String(input.trialEndSeconds));
  return fields;
}

// Only a canonical HTTPS origin is accepted; never a path, credential or wildcard.
export function resolveSandboxQaOrigin(configured: string | undefined): string | undefined {
  try {
    const parsed = new URL(configured ?? "");
    if (parsed.protocol === "https:" && parsed.origin === configured && !parsed.hostname.includes("*") && !parsed.username && !parsed.password) return parsed.origin;
  } catch { /* Fail closed. */ }
  return undefined;
}
