import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.4";

const corsHeaders = {
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Origin": "*",
  "Vary": "Origin",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...corsHeaders, "Content-Type": "application/json" } });

const allowedTypes = new Set(["dealer", "body_shop", "mechanic_shop", "rental_company", "fleet", "towing_company"]);

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Method not allowed." }, 405);

  const authorization = req.headers.get("Authorization") || "";
  if (!authorization.startsWith("Bearer ")) return json({ error: "Sign in to create a workspace." }, 401);
  const token = authorization.slice(7);
  const url = Deno.env.get("SUPABASE_URL");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || Deno.env.get("SUPABASE_SECRET_KEY");
  if (!url || !serviceKey) return json({ error: "Workspace setup is temporarily unavailable." }, 503);

  const admin = createClient(url, serviceKey, { auth: { persistSession: false, autoRefreshToken: false } });
  let createdOrganizationId: string | null = null;

  try {
    const { data: authData, error: authError } = await admin.auth.getUser(token);
    if (authError || !authData.user) return json({ error: "Your session is invalid or expired. Please sign in again." }, 401);
    const user = authData.user;
    const body = await req.json().catch(() => ({}));
    const name = typeof body.name === "string" ? body.name.trim() : "";
    const organizationType = typeof body.organization_type === "string" ? body.organization_type : "";

    if (name.length < 2 || name.length > 160) return json({ error: "Enter a company name between 2 and 160 characters." }, 400);
    if (!allowedTypes.has(organizationType)) return json({ error: "Choose a supported business type." }, 400);

    const { data: existingMemberships, error: membershipLookupError } = await admin
      .from("organization_memberships").select("organization_id").eq("user_id", user.id).limit(1);
    if (membershipLookupError) return json({ error: "Could not verify your existing workspace access." }, 500);
    if (existingMemberships?.length) return json({ error: "Your account is already connected to a workspace. Contact support if you need another company workspace." }, 409);

    const { data: plan, error: planError } = await admin.from("subscription_plans")
      .select("id,trial_days,included_modules").eq("plan_code", "autointel_30_day_trial").eq("is_active", true).maybeSingle();
    if (planError || !plan) return json({ error: "The free-trial plan is not configured. Please contact AutoIntel support." }, 503);
    const trialDays = Math.max(1, Math.min(Number(plan.trial_days) || 30, 30));
    const startsAt = new Date();
    const endsAt = new Date(startsAt.getTime() + trialDays * 24 * 60 * 60 * 1000);
    const included = Array.isArray(plan.included_modules) ? plan.included_modules.filter((x: unknown) => typeof x === "string") : [];
    const moduleCodes = included.filter((x: string) => x !== "all_core_modules");

    const { data: organization, error: organizationError } = await admin.from("organizations")
      .insert({ name, organization_type: organizationType, created_by: user.id, subscription_enforcement_enabled: false })
      .select("id,name,organization_type,subscription_enforcement_enabled,created_at").single();
    if (organizationError || !organization) return json({ error: "Could not create your company workspace." }, 500);
    createdOrganizationId = organization.id;

    const { error: ownerError } = await admin.from("organization_memberships")
      .insert({ organization_id: organization.id, user_id: user.id, role: "owner", job_title: "Owner" });
    if (ownerError) throw new Error("Workspace was created, but owner access could not be set up.");

    const { error: trialError } = await admin.from("organization_plan_subscriptions").insert({
      organization_id: organization.id,
      plan_id: plan.id,
      status: "trialing",
      billing_interval: "monthly",
      agreed_price_cents: 0,
      currency: "USD",
      starts_at: startsAt.toISOString(),
      ends_at: endsAt.toISOString(),
    });
    if (trialError) throw new Error("Workspace was created, but its free trial could not be activated.");

    if (moduleCodes.length) {
      const { data: products, error: productsError } = await admin.from("subscription_catalog")
        .select("id,product_code").in("product_code", moduleCodes).eq("is_active", true);
      if (productsError) throw new Error("Could not load the trial's included modules.");
      const foundCodes = new Set((products || []).map((p: { product_code: string }) => p.product_code));
      const missingCodes = moduleCodes.filter((code: string) => !foundCodes.has(code));
      if (missingCodes.length) throw new Error("The free-trial module catalog is incomplete. Please contact AutoIntel support.");
      const moduleRows = (products || []).map((product: { id: string }) => ({
        organization_id: organization.id,
        catalog_product_id: product.id,
        status: "trialing",
        billing_interval: "monthly",
        agreed_price_cents: 0,
        currency: "USD",
        starts_at: startsAt.toISOString(),
        ends_at: endsAt.toISOString(),
      }));
      const { error: modulesError } = await admin.from("organization_subscriptions").insert(moduleRows);
      if (modulesError) throw new Error("Could not activate all included trial modules.");
    }

    const { data: activatedOrganization, error: activationError } = await admin.from("organizations")
      .update({ subscription_enforcement_enabled: true }).eq("id", organization.id)
      .select("id,name,organization_type,subscription_enforcement_enabled,created_at").single();
    if (activationError || !activatedOrganization) throw new Error("The trial was created, but workspace access could not be activated.");

    return json({
      organization: activatedOrganization,
      trial: { status: "trialing", starts_at: startsAt.toISOString(), ends_at: endsAt.toISOString(), trial_days: trialDays, included_modules: moduleCodes },
    }, 201);
  } catch (error) {
    if (createdOrganizationId) {
      const { error: cleanupError } = await admin.from("organizations").delete().eq("id", createdOrganizationId);
      if (cleanupError) console.error("Workspace cleanup failed after setup error", cleanupError.message);
    }
    console.error("Workspace trial activation failed", error);
    return json({ error: error instanceof Error ? error.message : "Could not finish workspace setup. Please try again." }, 500);
  }
});
