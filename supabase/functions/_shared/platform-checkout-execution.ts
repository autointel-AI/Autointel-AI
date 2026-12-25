import { checkoutReservationAction } from "./platform-checkout-reservation.ts";
import { validatePlatformSession } from "./platform-checkout-session.ts";

// Server-only orchestration. Dependencies must use trusted DB and sandbox Stripe credentials.
type Reservation = { inserted: boolean; state: string; sessionId: string | null };
type Dependencies = {
  reserve: () => Promise<Reservation>;
  create: (fields: URLSearchParams, key: string) => Promise<unknown>;
  retrieve: (sessionId: string) => Promise<unknown>;
  persist: (sessionId: string) => Promise<boolean>;
};
export async function executeReservedCheckout(orgId: string, fields: URLSearchParams, key: string, deps: Dependencies) {
  try {
    const reservation = await deps.reserve();
    const action = checkoutReservationAction(reservation.inserted,reservation.state,reservation.sessionId);
    if (action === "already_subscribed" || action === "reconcile") return {status:action};
    const raw = action === "create" ? await deps.create(fields,key) : await deps.retrieve(reservation.sessionId!);
    const session = validatePlatformSession(raw,orgId);
    const metadata = (raw as {metadata?: Record<string,unknown>} | null)?.metadata;
    for (const name of ["autointel_plan","autointel_interval"]) {
      const expected = fields.get("metadata["+name+"]");
      if (!expected || metadata?.[name] !== expected) return {status:"reconcile"};
    }
    if (!session || (action === "retrieve" && session.sessionId !== reservation.sessionId)) return {status:"reconcile"};
    if (action === "create" && !(await deps.persist(session.sessionId))) return {status:"reconcile"};
    return {status:"ready",url:session.url};
  } catch {
    // Never release the reservation on an ambiguous network or persistence failure.
    return {status:"reconcile"};
  }
}
