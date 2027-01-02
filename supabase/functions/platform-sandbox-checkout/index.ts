import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.4";
import { buildSandboxCheckout, resolveSandboxQaOrigin } from "../_shared/platform-sandbox-checkout.ts";
import { resolveOriginalTrialEnd } from "../_shared/platform-trial-expiry.ts";
import { initialPlatformCheckoutKey } from "../_shared/platform-checkout-idempotency.ts";
import { platformReservationStore } from "../_shared/platform-reservation-store.ts";
import { platformStripeTransport } from "../_shared/platform-stripe-transport.ts";
import { executeReservedCheckout } from "../_shared/platform-checkout-execution.ts";

// QA only; do not deploy until schema, secrets and end-to-end acceptance are verified.
Deno.serve(async (req) => {
  const origin = resolveSandboxQaOrigin(Deno.env.get("AUTOINTEL_PLATFORM_QA_ORIGIN"));
  const requestOrigin = req.headers.get("Origin");
  const headers = new Headers({"Content-Type":"application/json","Cache-Control":"no-store","Vary":"Origin"});
  if (origin && requestOrigin === origin) {
    headers.set("Access-Control-Allow-Origin",origin);
    headers.set("Access-Control-Allow-Methods","POST, OPTIONS");
    headers.set("Access-Control-Allow-Headers","authorization, apikey, content-type, x-client-info");
  }
  const reply = (body: unknown,status=200) => new Response(JSON.stringify(body),{status,headers});
  if (!origin) return reply({error:"Checkout unavailable"},503);
  if (requestOrigin !== null && requestOrigin !== origin) return reply({error:"Origin not allowed"},403);
  if (req.method === "OPTIONS") return requestOrigin === origin ? new Response(null,{status:204,headers}) : reply({error:"Origin required"},403);
  if (req.method !== "POST") return reply({error:"Method not allowed"},405);
  const token = req.headers.get("Authorization");
  if (!token?.startsWith("Bearer ")) return reply({error:"Sign in required"},401);
  try {
    const url = Deno.env.get("SUPABASE_URL"), service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    const secret = Deno.env.get("AUTOINTEL_PLATFORM_STRIPE_TEST_KEY");
    if (!url || !service || !secret || Deno.env.get("AUTOINTEL_PLATFORM_STRIPE_MODE") !== "test") return reply({error:"Checkout unavailable"},503);
    const db = createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}});
    const auth = await db.auth.getUser(token.slice(7));
    if (auth.error || !auth.data.user) return reply({error:"Sign in required"},401);
    const body = await req.json().catch(() => null);
    if (!body || typeof body !== "object" || Array.isArray(body)) return reply({error:"Invalid request"},400);
    const orgId = body.organization_id, plan = body.plan, interval = body.interval;
    const key = initialPlatformCheckoutKey("test",orgId);
    if (!key || typeof plan !== "string" || typeof interval !== "string" || !["starter","professional","business"].includes(plan) || !["monthly","annual"].includes(interval)) return reply({error:"Invalid selection"},400);
    const member = await db.from("organization_memberships").select("role").eq("organization_id",orgId).eq("user_id",auth.data.user.id).maybeSingle();
    if (member.error || member.data?.role !== "owner") return reply({error:"Owner access required"},403);
    const org = await db.from("organizations").select("created_by,is_founding_owner,subscription_enforcement_enabled").eq("id",orgId).single();
    if (org.error || org.data.created_by !== auth.data.user.id || org.data.is_founding_owner !== false || org.data.subscription_enforcement_enabled !== true) return reply({error:"Workspace not eligible"},403);
    const selected = await db.from("subscription_plans").select("id,is_active,pricing_status,monthly_price_cents,annual_price_cents").eq("plan_code",plan).single();
    const claim = await db.from("organization_trial_claims").select("ends_at").eq("user_id",auth.data.user.id).eq("organization_id",orgId).single();
    const subs = await db.from("organization_plan_subscriptions").select("status,ends_at,external_subscription_id").eq("organization_id",orgId);
    if (selected.error || claim.error || subs.error) return reply({error:"Billing verification unavailable"},503);
    if (subs.data.some(s=>s.external_subscription_id || !["trialing","expired","canceled"].includes(s.status))) return reply({error:"Existing subscription requires reconciliation"},409);
    const trials = subs.data.filter(s=>s.status==="trialing" || s.status==="expired");
    if (trials.length !== 1) return reply({error:"Trial verification required"},409);
    const end = resolveOriginalTrialEnd(claim.data.ends_at,trials[0].ends_at);
    if (end === null) return reply({error:"Trial verification required"},409);
    const fields = buildSandboxCheckout({mode:"test",role:member.data.role,founder:org.data.is_founding_owner,enforcement:org.data.subscription_enforcement_enabled,organizationId:orgId,plan,interval,cents:interval==="monthly"?selected.data.monthly_price_cents:selected.data.annual_price_cents,active:selected.data.is_active,pricingStatus:selected.data.pricing_status,trialEndSeconds:end,nowSeconds:Math.floor(Date.now()/1000)});
    if (!fields) return reply({error:"Checkout not eligible; contact support"},409);
    // Return only to the explicitly configured protected QA origin; never trust client redirects.
    fields.set("success_url",origin + "/?sandbox_checkout=success");
    fields.set("cancel_url",origin + "/?sandbox_checkout=cancel");
    const stripe = platformStripeTransport(secret,"acct_1UmLIY0r2ESwUqSR");
    // Verify sandbox account before consuming the workspace's one-time reservation.
    // The transport rechecks before any Stripe create/retrieve operation.
    await stripe.verifyAccount();
    const store = platformReservationStore(db,orgId,selected.data.id,interval,key);
    const result = await executeReservedCheckout(orgId,fields,key,{...store,create:(f,k)=>stripe.create(f,k),retrieve:(id)=>stripe.retrieve(id)});
    return reply(result,result.status==="ready"?200:409);
  } catch { return reply({error:"Checkout unavailable"},503); }
});
