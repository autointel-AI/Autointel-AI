CREATE OR REPLACE FUNCTION public.start_first_workspace_trial()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_created_by uuid;
  v_plan_id uuid;
  v_trial_days integer;
  v_included_modules jsonb;
  v_started_at timestamptz := pg_catalog.now();
  v_ends_at timestamptz;
  v_claimed boolean := false;
  v_expected_modules integer;
  v_found_modules integer;
BEGIN
  IF NEW.role <> 'owner' THEN
    RETURN NEW;
  END IF;

  SELECT o.created_by INTO v_created_by
  FROM public.organizations o
  WHERE o.id = NEW.organization_id;

  IF v_created_by IS DISTINCT FROM NEW.user_id THEN
    RETURN NEW;
  END IF;

  SELECT p.id, p.trial_days, p.included_modules
    INTO v_plan_id, v_trial_days, v_included_modules
  FROM public.subscription_plans p
  WHERE p.plan_code = 'autointel_30_day_trial'
    AND p.is_active = true
  LIMIT 1;

  IF v_plan_id IS NULL THEN
    RAISE EXCEPTION 'AutoIntel 30-day trial plan is not configured';
  END IF;

  v_trial_days := pg_catalog.least(pg_catalog.greatest(v_trial_days, 1), 30);
  v_ends_at := v_started_at + pg_catalog.make_interval(days => v_trial_days);

  UPDATE public.organizations
  SET subscription_enforcement_enabled = true
  WHERE id = NEW.organization_id;

  INSERT INTO public.organization_trial_claims
    (user_id, organization_id, started_at, ends_at)
  VALUES
    (NEW.user_id, NEW.organization_id, v_started_at, v_ends_at)
  ON CONFLICT (user_id) DO NOTHING
  RETURNING true INTO v_claimed;

  IF NOT COALESCE(v_claimed, false) THEN
    RETURN NEW;
  END IF;

  INSERT INTO public.organization_plan_subscriptions
    (organization_id, plan_id, status, billing_interval, agreed_price_cents, currency, starts_at, ends_at)
  VALUES
    (NEW.organization_id, v_plan_id, 'trialing', 'monthly', 0, 'USD', v_started_at, v_ends_at)
  ON CONFLICT (organization_id, plan_id) DO NOTHING;

  SELECT pg_catalog.count(*) INTO v_expected_modules
  FROM pg_catalog.jsonb_array_elements_text(v_included_modules) AS module_code(value)
  WHERE module_code.value <> 'all_core_modules';

  SELECT pg_catalog.count(*) INTO v_found_modules
  FROM public.subscription_catalog c
  WHERE c.is_active = true
    AND c.product_type IN ('platform_module', 'service_addon')
    AND c.product_code IN (
      SELECT module_code.value
      FROM pg_catalog.jsonb_array_elements_text(v_included_modules) AS module_code(value)
      WHERE module_code.value <> 'all_core_modules'
    );

  IF v_found_modules <> v_expected_modules THEN
    RAISE EXCEPTION 'AutoIntel 30-day trial module catalog is incomplete';
  END IF;

  INSERT INTO public.organization_subscriptions
    (organization_id, catalog_product_id, status, billing_interval, agreed_price_cents, currency, starts_at, ends_at)
  SELECT
    NEW.organization_id, c.id, 'trialing', 'monthly', 0, 'USD', v_started_at, v_ends_at
  FROM public.subscription_catalog c
  WHERE c.is_active = true
    AND c.product_type IN ('platform_module', 'service_addon')
    AND c.product_code IN (
      SELECT module_code.value
      FROM pg_catalog.jsonb_array_elements_text(v_included_modules) AS module_code(value)
      WHERE module_code.value <> 'all_core_modules'
    )
  ON CONFLICT (organization_id, catalog_product_id) DO NOTHING;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.start_first_workspace_trial() FROM PUBLIC, anon, authenticated;
