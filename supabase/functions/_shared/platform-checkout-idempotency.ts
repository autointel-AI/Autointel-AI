// Stable idempotency key for a single workspace's initial platform checkout.
// Never accept a caller-provided key or use plan/interval to bypass the lock.
// A durable database checkout reservation is still required beyond Stripe's retention window.
export function initialPlatformCheckoutKey(mode: unknown, organizationId: unknown) {
  if (mode !== "test" || typeof organizationId !== "string" ||
      !/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(organizationId)) return null;
  return "autointel-platform-initial-test-v1:"+organizationId.toLowerCase();
}
