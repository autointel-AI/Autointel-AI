// Platform SaaS prices, separate from merchant invoice checkout.
// Sandbox only. Live IDs must be provisioned and verified separately.
const sandboxPrices = {
  starter: { monthly: ["price_1UmOhh0r2ESwUqSRlup5qw35", 14900], annual: ["price_1UmOho0r2ESwUqSRxQfr889o", 151980] },
  professional: { monthly: ["price_1UmOhq0r2ESwUqSRXEFlHLJ7", 29900], annual: ["price_1UmOhs0r2ESwUqSRx90W1R4T", 305000] },
  business: { monthly: ["price_1UmOht0r2ESwUqSRvWQbAgT7", 59900], annual: ["price_1UmOhv0r2ESwUqSRHmZ121TB", 611000] },
} as const;

export function resolveSandboxPlanPrice(mode: unknown, plan: unknown, interval: unknown, expectedCents: unknown) {
  if (mode !== "test" || typeof plan !== "string" || !Object.hasOwn(sandboxPrices, plan)) return null;
  if (interval !== "monthly" && interval !== "annual") return null;
  const [priceId, cents] = sandboxPrices[plan as keyof typeof sandboxPrices][interval];
  if (expectedCents !== cents) return null;
  return { priceId, cents, currency: "usd", interval: interval === "monthly" ? "month" : "year" };
}
