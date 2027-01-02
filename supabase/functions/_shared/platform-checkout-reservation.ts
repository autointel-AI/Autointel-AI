// Decide whether a reservation may initiate a provider request.
// inserted must be the result of an atomic INSERT ... ON CONFLICT DO NOTHING,
// not a preliminary SELECT or a value supplied by the client.
export function checkoutReservationAction(inserted: unknown, state: unknown, sessionId: unknown) {
  if (inserted === true && state === "reserved" && sessionId === null) return "create";
  if (inserted !== false) return "reconcile";
  if (state === "session_created" && typeof sessionId === "string" && /^cs_test_[A-Za-z0-9]+$/.test(sessionId)) return "retrieve";
  if (state === "completed") return "already_subscribed";
  return "reconcile";
}
