import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.4";

// Hosted Edge Functions may receive named JSON key maps instead of legacy JWT keys.
// Only the documented default key and an explicit server-only fallback are accepted.
const modernKey = (value: unknown, prefix: string): string | undefined =>
  typeof value === "string" && value.startsWith(prefix) && value.length > prefix.length ? value : undefined;
const defaultApiKey = (variable: string, prefix: string): string | undefined => {
  try {
    const parsed = JSON.parse(Deno.env.get(variable) || "{}");
    return parsed && typeof parsed === "object" && !Array.isArray(parsed)
      ? modernKey(parsed.default, prefix) : undefined;
  } catch {
    return undefined;
  }
};
const serverApiKey = (): string | undefined => Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")
  || defaultApiKey("SUPABASE_SECRET_KEYS", "sb_secret_")
  || modernKey(Deno.env.get("SUPABASE_SECRET_KEY"), "sb_secret_")
  || modernKey(Deno.env.get("AUTOINTEL_SERVER_SECRET_KEY"), "sb_secret_");

const allowedOrigins = new Set([
  "https://autointel-ai.online",
  "https://www.autointel-ai.online",
]);
const isAllowedOrigin = (origin: string | null) => {
  if (!origin) return false;
  try {
    const parsed = new URL(origin);
    const host = parsed.hostname.toLowerCase();
    return parsed.protocol === "https:" && (
      allowedOrigins.has(parsed.origin) ||
      host === "autointel-ai-r9ge.vercel.app" ||
      host === "autointel-ai-production.vercel.app" ||
      (host.startsWith("autointel-ai-production-") && host.endsWith("-auto-29e4.vercel.app")) ||
      (host.startsWith("autointel-ai-mgqr-") && host.endsWith("-auto-29e4.vercel.app")) ||
      (host.startsWith("autointel-ai-r9ge-") && host.endsWith("-auto-29e4.vercel.app"))
    );
  } catch {
    return false;
  }
};
const headersFor = (origin: string | null) => ({
  "Access-Control-Allow-Origin": isAllowedOrigin(origin) ? origin! : "https://autointel-ai.online",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Vary": "Origin",
  "Content-Type": "application/json",
});
const respond = (body: unknown, status = 200, origin: string | null = null) =>
  new Response(JSON.stringify(body), { status, headers: headersFor(origin) });

const relatedOne = <T>(value: T | T[] | null | undefined): T | undefined =>
  Array.isArray(value) ? value[0] : value ?? undefined;

const allowedTypes = new Set([
  "dealer",
  "body_shop",
  "mechanic_shop",
  "rental_company",
  "fleet",
  "towing_company",
  "finance_company",
]);

Deno.serve(async (request: Request) => {
  const origin = request.headers.get("origin");
  if (request.method === "OPTIONS") {
    if (origin && !isAllowedOrigin(origin)) return respond({ error: "Origin not allowed." }, 403, origin);
    return new Response("ok", { headers: headersFor(origin) });
  }
  if (request.method !== "POST") return respond({ error: "Method not allowed." }, 405, origin);
  if (origin && !isAllowedOrigin(origin)) return respond({ error: "Origin not allowed." }, 403, origin);

  const authorization = request.headers.get("Authorization") || "";
  if (!authorization.startsWith("Bearer ")) return respond({ error: "Sign in to create a workspace." }, 401, origin);
  const token = authorization.slice(7);
  const url = Deno.env.get("SUPABASE_URL");
  const serviceKey = serverApiKey();
  if (!url || !serviceKey) return respond({ error: "Workspace setup is temporarily unavailable." }, 503, origin);

  const admin = createClient(url, serviceKey, { auth: { persistSession: false, autoRefreshToken: false } });
  let createdOrganizationId: string | null = null;

  try {
    const { data: authData, error: authError } = await admin.auth.getUser(token);
    if (authError || !authData.user) {
      return respond({ error: "Your session is invalid or expired. Please sign in again." }, 401, origin);
    }
    const user = authData.user;
    const body = await request.json().catch(() => ({}));
    const name = typeof body.name === "string" ? body.name.trim() : "";
    const organizationType = typeof body.organization_type === "string" ? body.organization_type : "";

    if (name.length < 2 || name.length > 160) {
      return respond({ error: "Enter a company name between 2 and 160 characters." }, 400, origin);
    }
    if (!allowedTypes.has(organizationType)) {
      return respond({ error: "Choose a supported business type." }, 400, origin);
    }

    const { data: existingMemberships, error: membershipLookupError } = await admin
      .from("organization_memberships")
      .select("organization_id,role,organizations!inner(created_by,is_founding_owner)")
      .eq("user_id", user.id);
    if (membershipLookupError) {
      return respond({ error: "Could not verify your existing workspace access." }, 500, origin);
    }
    // Additional company workspaces are allowed only for the same verified owner account.
    // Employee/admin/customer memberships must never be converted into a new owner workspace.
    const ownsEveryExistingWorkspace = (existingMemberships || []).every((membership) =>
      membership.role === "owner" && (Array.isArray(membership.organizations) ? membership.organizations[0]?.created_by : (membership.organizations as { created_by?: string } | null)?.created_by) === user.id
    );
    if (existingMemberships?.length && !ownsEveryExistingWorkspace) {
      return respond({ error: "Only the owner of all existing company workspaces can add another company to this owner account." }, 403, origin);
    }

    const prestigeDivisions: Record<string, string[]> = {
      "prestige auto works": ["dealer", "mechanic_shop"],
      "prestige auto body": ["body_shop"],
      "prestige auto rental": ["rental_company"],
      "prestige auto finance": ["finance_company"],
    };
    const isFoundingOwner = ownsEveryExistingWorkspace && (existingMemberships || []).some((membership) => {
      const workspace = (Array.isArray(membership.organizations) ? membership.organizations[0] : membership.organizations) as { created_by?: string; is_founding_owner?: boolean } | null;
      return membership.role === "owner" && workspace?.created_by === user.id && workspace?.is_founding_owner === true;
    }) && (prestigeDivisions[name.toLowerCase()] || []).includes(organizationType);

    if (isFoundingOwner) {
      const { data: existingDivision, error: divisionError } = await admin
        .from("organizations")
        .select("id")
        .eq("created_by", user.id)
        .eq("is_founding_owner", true)
                .or(name.toLowerCase() === "prestige auto finance" ? "name.ilike.Prestige Auto Finance,name.ilike.Prestige Auto Finance Inc,name.ilike.Prestige Auto Finance Inc." : `name.ilike.${name}`)
        .limit(1);
      if (divisionError) return respond({ error: "Could not verify founding-owner division access." }, 503, origin);
      if (existingDivision?.length) return respond({ error: "This founding-owner division already exists. Select its existing workspace." }, 409, origin);
    }

    const { data: trialPlan, error: planError } = await admin
      .from("subscription_plans")
      .select("id,trial_days")
      .eq("plan_code", "business")
      .eq("is_active", true)
      .maybeSingle();
    if (!isFoundingOwner && (planError || !trialPlan || trialPlan.trial_days !== 30)) {
      return respond({ error: "The 30-day free-trial plan is not configured. Please contact AutoIntel support." }, 503, origin);
    }

    const { data: organization, error: organizationError } = await admin
      .from("organizations")
      .insert({
        name,
        organization_type: organizationType,
        created_by: user.id,
        subscription_enforcement_enabled: false,
        is_founding_owner: isFoundingOwner,
      })
      .select("id,name,organization_type,subscription_enforcement_enabled,is_founding_owner,created_at")
      .single();
    if (organizationError || !organization) {
      return respond({ error: "Could not create your company workspace." }, 500, origin);
    }
    createdOrganizationId = organization.id;

    const { error: ownerError } = await admin
      .from("organization_memberships")
      .insert({ organization_id: organization.id, user_id: user.id, role: "owner", job_title: "Owner" });
    if (ownerError) {
      await admin.from("organizations").delete().eq("id", organization.id);
      createdOrganizationId = null;
      console.error("Workspace owner membership setup failed", ownerError.message);
      return respond({ error: "Could not finish workspace setup. Please try again." }, 500, origin);
    }

    if (isFoundingOwner) {
      return respond({ organization, trial: { status: "founding_owner", included_modules: [] } }, 201, origin);
    }
    if (!trialPlan) throw new Error("Trial plan unavailable.");

    // The database trigger is the single source of truth for trial claims and included modules.
    // Do not create a second plan or module subscription here.
    const { data: trialSubscription, error: trialLookupError } = await admin
      .from("organization_plan_subscriptions")
      .select("status,starts_at,ends_at,subscription_plans(plan_code,plan_name,trial_days)")
      .eq("organization_id", organization.id)
      .eq("plan_id", trialPlan.id)
      .maybeSingle();

    if (trialLookupError) {
      console.error("Workspace trial verification needs follow-up", trialLookupError.message);
      return respond({
        organization: { ...organization, subscription_enforcement_enabled: true },
        trial: { status: "verification_pending", trial_days: 30, included_modules: [] },
      }, 201, origin);
    }

    if (!trialSubscription) {
      const { data: priorClaim, error: claimError } = await admin
        .from("organization_trial_claims")
        .select("ends_at")
        .eq("user_id", user.id)
        .maybeSingle();
      if (claimError) {
        console.error("Workspace trial claim lookup failed", claimError.message);
        return respond({
          organization: { ...organization, subscription_enforcement_enabled: true },
          trial: { status: "verification_pending", trial_days: 30, included_modules: [] },
        }, 201, origin);
      }
      await admin.from("organizations").delete().eq("id", organization.id);
      createdOrganizationId = null;
      return respond({
        error: priorClaim
          ? "The shared owner trial could not be attached to this company workspace. No workspace was activated; please try again or contact support."
          : "The workspace was not activated because its free trial could not be created. Please try again or contact support.",
      }, 500, origin);
    }

    const { data: moduleRows, error: moduleError } = await admin
      .from("organization_subscriptions")
      .select("subscription_catalog(product_code)")
      .eq("organization_id", organization.id)
      .eq("status", "trialing");
    if (moduleError) console.error("Trial module list could not be verified", moduleError.message);
    const includedModules = (moduleRows || [])
      .map((row) => relatedOne(row.subscription_catalog as { product_code?: string } | { product_code?: string }[] | null)?.product_code)
      .filter((code: string | undefined): code is string => Boolean(code));

    return respond({
      organization: { ...organization, subscription_enforcement_enabled: true },
      trial: {
        status: trialSubscription.status,
        starts_at: trialSubscription.starts_at,
        ends_at: trialSubscription.ends_at,
        trial_days: relatedOne(trialSubscription.subscription_plans as { trial_days?: number } | { trial_days?: number }[] | null)?.trial_days ?? trialPlan.trial_days,
        included_modules: includedModules,
      },
    }, 201, origin);
  } catch (error) {
    if (createdOrganizationId) {
      const { error: cleanupError } = await admin.from("organizations").delete().eq("id", createdOrganizationId);
      if (cleanupError) console.error("Workspace cleanup failed after setup error", cleanupError.message);
    }
    console.error("Workspace creation failed", error instanceof Error ? error.message : "unknown error");
    return respond({ error: error instanceof Error ? error.message : "Could not finish workspace setup. Please try again." }, 500, origin);
  }
});
