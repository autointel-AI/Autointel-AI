// Validate provider response before storing a sandbox checkout session.
export function validatePlatformSession(value: unknown, organizationId: string) {
  if (!value || typeof value !== "object") return null;
  const s = value as Record<string, unknown>;
  if (s.livemode !== false || s.mode !== "subscription" || s.status !== "open" ||
      typeof s.id !== "string" || !/^cs_test_[A-Za-z0-9]+$/.test(s.id) ||
      typeof s.url !== "string" || !s.metadata || typeof s.metadata !== "object") return null;
  if ((s.metadata as Record<string,unknown>).autointel_organization_id !== organizationId) return null;
  try {
    const url = new URL(s.url);
    if (url.protocol !== "https:" || url.hostname !== "checkout.stripe.com" || url.port || url.username || url.password) return null;
    // Bind the hosted URL to the validated session, not merely the Stripe hostname.
    if (url.pathname !== `/c/pay/${s.id}`) return null;
    return { sessionId:s.id, url:s.url };
  } catch { return null; }
}
