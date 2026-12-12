import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.4";

const allowedOrigins = new Set(["https://autointel-ai.online", "https://www.autointel-ai.online"]);
const allowedPreview = (host: string) => host === "autointel-ai-r9ge.vercel.app" ||
  /^autointel-ai(?:-[a-z0-9-]+)?-auto-29e4\.vercel\.app$/.test(host);
const originAllowed = (origin: string | null) => {
  if (!origin) return true;
  try { const u = new URL(origin); return u.protocol === "https:" && (allowedOrigins.has(u.origin) || allowedPreview(u.hostname)); }
  catch { return false; }
};
const cors = (origin: string | null) => ({
  "Access-Control-Allow-Origin": origin && originAllowed(origin) ? origin : "https://autointel-ai.online",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Vary": "Origin", "Content-Type": "application/json", "Cache-Control": "no-store", "Referrer-Policy": "no-referrer",
});
const reply = (body: unknown, status = 200, origin: string | null = null) =>
  new Response(JSON.stringify(body), { status, headers: cors(origin) });
const uuid = (v: unknown) => typeof v === "string" && /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(v);
const hashToken = async (token: string) => {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(token));
  return [...new Uint8Array(digest)].map(x => x.toString(16).padStart(2, "0")).join("");
};
const newToken = () => {
  const bytes = crypto.getRandomValues(new Uint8Array(32));
  let binary = ""; bytes.forEach(x => binary += String.fromCharCode(x));
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/g, "");
};

Deno.serve(async request => {
  const origin = request.headers.get("origin");
  if (request.method === "OPTIONS") {
    if (!originAllowed(origin)) return new Response("Origin not allowed.", { status: 403 });
    return new Response("ok", { headers: cors(origin) });
  }
  if (request.method !== "POST") return reply({ error: "Method not allowed." }, 405, origin);
  if (!originAllowed(origin)) return reply({ error: "Origin not allowed." }, 403, origin);
  try {
    const url = Deno.env.get("SUPABASE_URL"), service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if (!url || !service) return reply({ error: "Progress service is not configured." }, 503, origin);
    const admin = createClient(url, service, { auth: { persistSession: false, autoRefreshToken: false } });
    const body = await request.json().catch(() => ({}));
    const action = String(body.action || "");

    if (action === "view") {
      const token = String(body.token || "");
      if (!/^[A-Za-z0-9_-]{43}$/.test(token)) return reply({ error: "This progress link is invalid or expired." }, 404, origin);
      const tokenHash = await hashToken(token);
      const { data: link, error: linkError } = await admin.from("customer_progress_links").select("id,organization_id,customer_id,repair_order_id,expires_at,revoked_at").eq("token_hash", tokenHash).maybeSingle();
      if (linkError || !link || link.revoked_at || new Date(link.expires_at).getTime() <= Date.now()) return reply({ error: "This progress link is invalid or expired. Please contact the business for a new link." }, 404, origin);

      // A database row lock serializes concurrent views and enforces the rolling limit.
      const { data: viewAllowed, error: rateError } = await admin.rpc("consume_customer_progress_view", {
        p_link_id: link.id, p_organization_id: link.organization_id, p_max_per_minute: 30,
      });
      if (rateError) throw rateError;
      if (viewAllowed !== true) return reply({ error: "This progress link is invalid, expired, or temporarily rate-limited. Please try again later." }, 429, origin);

      const [{ data: ro, error: roError }, { data: updates, error: updatesError }, { data: company, error: companyError }] = await Promise.all([
        admin.from("repair_orders").select("id,organization_id,customer_id,repair_order_number,status,vehicle_id").eq("id", link.repair_order_id).eq("organization_id", link.organization_id).eq("customer_id", link.customer_id).maybeSingle(),
        admin.from("customer_repair_updates").select("stage,message,created_at").eq("organization_id", link.organization_id).eq("customer_id", link.customer_id).eq("repair_order_id", link.repair_order_id).order("created_at", { ascending: false }).limit(50),
        admin.from("organizations").select("name").eq("id", link.organization_id).maybeSingle(),
      ]);
      if (roError || updatesError || companyError) throw new Error("Progress information could not be loaded.");
      if (!ro) return reply({ error: "This progress link is no longer available." }, 404, origin);
      let vehicle = null;
      if (ro.vehicle_id) {
        const { data, error } = await admin.from("vehicles").select("year,make,model").eq("id", ro.vehicle_id).eq("organization_id", link.organization_id).maybeSingle();
        if (error) throw new Error("Vehicle information could not be loaded.");
        if (data) vehicle = data;
      }
      return reply({
        companyName: company?.name || "Your service provider",
        repairOrder: { number: ro.repair_order_number || null, status: ro.status || "in_progress", vehicle },
        updates: (updates || []).map((u: any) => ({ stage: u.stage, message: u.message, createdAt: u.created_at })),
        linkExpiresAt: link.expires_at,
        lastUpdatedAt: updates?.[0]?.created_at || null,
      }, 200, origin);
    }

    const bearer = request.headers.get("authorization") || "";
    const token = bearer.startsWith("Bearer ") ? bearer.slice(7) : "";
    if (!token) return reply({ error: "Sign in to manage customer progress links." }, 401, origin);
    const { data: auth, error: authError } = await admin.auth.getUser(token);
    if (authError || !auth?.user) return reply({ error: "Your session is invalid or expired." }, 401, origin);
    const user = auth.user;
    const organizationId = String(body.organization_id || "");
    if (!uuid(organizationId)) return reply({ error: "Choose a valid company workspace." }, 400, origin);
    const { data: membership, error: membershipError } = await admin.from("organization_memberships").select("role").eq("organization_id", organizationId).eq("user_id", user.id).maybeSingle();
    if (membershipError) throw membershipError;
    if (!membership || !["owner", "admin"].includes(membership.role)) return reply({ error: "Only a company owner or admin can manage public progress links." }, 403, origin);

    if (action === "create") {
      const repairOrderId = String(body.repair_order_id || "");
      const customerId = String(body.customer_id || "");
      if (!uuid(repairOrderId) || !uuid(customerId)) return reply({ error: "Choose a valid repair order and customer." }, 400, origin);
      const { data: ro, error: roError } = await admin.from("repair_orders").select("id,organization_id,customer_id,branch_id").eq("id", repairOrderId).eq("organization_id", organizationId).eq("customer_id", customerId).maybeSingle();
      if (roError) throw roError;
      if (!ro) return reply({ error: "The repair order does not belong to this customer and company." }, 404, origin);
      // Prefer the requesting preview/site origin so a preview link never falls back to production.
      const baseCandidate = origin && originAllowed(origin) ? origin : Deno.env.get("APP_BASE_URL");
      if (!baseCandidate || !originAllowed(baseCandidate)) {
        return reply({ error: "The progress-link website address is not configured for this environment." }, 503, origin);
      }
      const base = new URL(baseCandidate).origin;
      const rawToken = newToken(), tokenHash = await hashToken(rawToken);
      const expiresAt = new Date(Date.now() + 30 * 86400000).toISOString();
      const { data: link, error: insertError } = await admin.from("customer_progress_links").insert({
        organization_id: organizationId, customer_id: customerId, repair_order_id: repairOrderId,
        branch_id: ro.branch_id || null, token_hash: tokenHash, expires_at: expiresAt, created_by: user.id,
      }).select("id,expires_at").single();
      if (insertError || !link) throw insertError || new Error("Could not create a progress link.");
      await admin.from("customer_progress_link_events").insert({ organization_id: organizationId, link_id: link.id, event_type: "created", actor_user_id: user.id });

      return reply({ linkId: link.id, url: base + "/customer-progress?token=" + rawToken, expiresAt: link.expires_at }, 200, origin);
    }

    if (action === "revoke") {
      const linkId = String(body.link_id || "");
      if (!uuid(linkId)) return reply({ error: "Choose a valid progress link." }, 400, origin);
      const { data: link, error: lookupError } = await admin.from("customer_progress_links").select("id").eq("id", linkId).eq("organization_id", organizationId).is("revoked_at", null).maybeSingle();
      if (lookupError) throw lookupError;
      if (!link) return reply({ error: "Progress link not found or already revoked." }, 404, origin);
      const { error: revokeError } = await admin.from("customer_progress_links").update({ revoked_at: new Date().toISOString() }).eq("id", link.id).eq("organization_id", organizationId);
      if (revokeError) throw revokeError;
      await admin.from("customer_progress_link_events").insert({ organization_id: organizationId, link_id: link.id, event_type: "revoked", actor_user_id: user.id });
      return reply({ revoked: true }, 200, origin);
    }
    return reply({ error: "Unsupported progress action." }, 400, origin);
  } catch (error) {
    console.error("Customer progress request failed", error instanceof Error ? error.message : "unknown error");
    return reply({ error: "The customer progress request could not be completed." }, 500, origin);
  }
});
