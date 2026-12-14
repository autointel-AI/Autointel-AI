// Pure server-side policy for platform subscription checkout.
// Caller must load membership, organization and plan from trusted database rows.
import { resolveSandboxPlanPrice } from "./platform-sandbox-prices.ts";
export function buildSandboxCheckout(input: {
  mode: unknown; role: unknown; founder: unknown; enforcement: unknown;
  organizationId: string; plan: unknown; interval: unknown; cents: unknown;
  active: unknown; pricingStatus: unknown; remainingTrialDays: number;
}) {
  if (input.role !== "owner" || input.founder !== false || input.enforcement !== true) return null;
  if (input.active !== true || input.pricingStatus !== "configured") return null;
  if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(input.organizationId)) return null;
  const price = resolveSandboxPlanPrice(input.mode,input.plan,input.interval,input.cents);
  if (!price || !Number.isInteger(input.remainingTrialDays) || input.remainingTrialDays < 0 || input.remainingTrialDays > 30) return null;
  // Never reset the existing workspace trial. A one-day remainder is not extended
  // to satisfy Stripe's minimum trial duration; defer that case to reconciliation.
  if (input.remainingTrialDays === 1) return null;
  const fields = new URLSearchParams({
    mode:"subscription",
    "line_items[0][price]":price.priceId,
    "line_items[0][quantity]":"1",
    "automatic_tax[enabled]":"true",
    billing_address_collection:"required",
    "tax_id_collection[enabled]":"true",
    "metadata[autointel_organization_id]":input.organizationId,
    "subscription_data[metadata][autointel_organization_id]":input.organizationId,
    "subscription_data[metadata][autointel_plan]":String(input.plan),
    "subscription_data[metadata][autointel_interval]":String(input.interval),
  });
  if (input.remainingTrialDays > 0) fields.set("subscription_data[trial_period_days]",String(input.remainingTrialDays));
  return fields;
}
