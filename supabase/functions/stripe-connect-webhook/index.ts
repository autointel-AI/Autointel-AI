// Compatibility endpoint: preserve the signed Stripe payload verbatim.
// All payment posting and account updates are handled by stripe-payments.
Deno.serve(async (req: Request) => {
  const json = (body: unknown, status: number) => new Response(JSON.stringify(body), {
    status, headers: { "Content-Type": "application/json", "Cache-Control": "no-store" },
  });
  if (req.method !== "POST") return json({ error: "Method not allowed." }, 405);
  const signature = req.headers.get("stripe-signature");
  if (!signature) return json({ error: "Missing Stripe signature." }, 400);
  const base = Deno.env.get("SUPABASE_URL");
  if (!base) return json({ error: "Webhook forwarding is not configured." }, 503);
  try {
    const destination = new URL("/functions/v1/stripe-payments", base);
    if (destination.protocol !== "https:") return json({ error: "Invalid webhook destination." }, 503);
    const response = await fetch(destination, {
      method: "POST",
      headers: { "Content-Type": "application/json", "Stripe-Signature": signature },
      body: await req.arrayBuffer(),
      redirect: "error",
      signal: AbortSignal.timeout(55000),
    });
    return new Response(await response.arrayBuffer(), {
      status: response.status,
      headers: { "Content-Type": "application/json", "Cache-Control": "no-store" },
    });
  } catch {
    return json({ error: "Payment webhook forwarding failed; retry required." }, 502);
  }
});
