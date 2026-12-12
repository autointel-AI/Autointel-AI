-- Share one owner's original 30-day trial across separately isolated company workspaces.
-- The claim remains unique per user; every owner-created workspace receives a subscription
-- using the original claim's start/end timestamps. No additional trial window is created.

CREATE OR REPLACE FUNCTION public.start_first_workspace_trial()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_created_by uuid;
  v_founding_owner boolean;
  v_plan_id uuid;
  v_trial_days integer;
  v_started_at timestamptz;
  v_ends_at timestamptz;
  v_subscription_status text;
BEGIN
  IF NEW.role <> 'owner' THEN
    RETURN NEW;
  END IF;

  SELECT o.created_by, o.is_founding_owner
    INTO v_created_by, v_founding_owner
  FROM public.organizations o
  WHERE o.id = NEW.organization_id;

  IF v_created_by IS DISTINCT FROM NEW.user_id THEN
    RETURN NEW;
  END IF;

  IF v_founding_owner IS TRUE THEN
    RETURN NEW;
  END IF;

  SELECT id, trial_days
    INTO v_plan_id, v_trial_days
  FROM public.subscription_plans
  WHERE plan_code = 'business'
    AND is_active = true
  ORDER BY created_at
  LIMIT 1;

  IF v_plan_id IS NULL THEN
    RAISE EXCEPTION 'AutoIntel Business trial plan is not configured';
  END IF;

  UPDATE public.organizations
  SET subscription_enforcement_enabled = true
  WHERE id = NEW.organization_id;

  -- The first company workspace establishes the one-time trial window for this owner.
  -- Later company workspaces reuse these exact timestamps; they never restart the clock.
  INSERT INTO public.organization_trial_claims
    (user_id, organization_id, started_at, ends_at)
  VALUES
    (NEW.user_id, NEW.organization_id, now(), now() + make_interval(days => v_trial_days))
  ON CONFLICT (user_id) DO NOTHING;

  SELECT started_at, ends_at
    INTO v_started_at, v_ends_at
  FROM public.organization_trial_claims
  WHERE user_id = NEW.user_id
  FOR UPDATE;

  IF v_started_at IS NULL OR v_ends_at IS NULL THEN
    RAISE EXCEPTION 'Shared workspace trial claim could not be verified';
  END IF;

  v_subscription_status := CASE
    WHEN v_ends_at > now() THEN 'trialing'
    ELSE 'suspended'
  END;

  INSERT INTO public.organization_plan_subscriptions
    (organization_id, plan_id, status, billing_interval, agreed_price_cents, starts_at, ends_at)
  VALUES
    (NEW.organization_id, v_plan_id, v_subscription_status, 'monthly', NULL, v_started_at, v_ends_at)
  ON CONFLICT (organization_id, plan_id) DO NOTHING;

  -- Each separate workspace gets its own module entitlements, but all expire with
  -- the owner's original shared trial. Third-party integrations remain excluded.
  INSERT INTO public.organization_subscriptions
    (organization_id, catalog_product_id, status, billing_interval, agreed_price_cents, starts_at, ends_at)
  SELECT
    NEW.organization_id, c.id, v_subscription_status, 'monthly', NULL, v_started_at, v_ends_at
  FROM public.subscription_catalog c
  WHERE c.is_active = true
    AND c.product_type IN ('platform_module', 'service_addon')
  ON CONFLICT (organization_id, catalog_product_id) DO NOTHING;

  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION public.start_first_workspace_trial() FROM PUBLIC, anon, authenticated;
