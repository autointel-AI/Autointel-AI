-- Start one 30-day, no-card trial when a user creates their first workspace.
-- Trial access is server-managed; client roles cannot create or extend trials.
CREATE TABLE IF NOT EXISTS public.organization_trial_claims (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE RESTRICT,
  organization_id uuid NOT NULL UNIQUE REFERENCES public.organizations(id) ON DELETE CASCADE,
  started_at timestamptz NOT NULL,
  ends_at timestamptz NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT organization_trial_claims_valid_window CHECK (ends_at > started_at)
);

ALTER TABLE public.organization_trial_claims ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.organization_trial_claims FROM PUBLIC, anon, authenticated;

-- Keep the plan catalogue aligned with the advertised 30-day trial.
UPDATE public.subscription_plans
SET trial_days = 30, updated_at = now()
WHERE trial_days IS DISTINCT FROM 30;

CREATE OR REPLACE FUNCTION public.start_first_workspace_trial()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_created_by uuid;
  v_plan_id uuid;
  v_started_at timestamptz := now();
  v_ends_at timestamptz := now() + interval '30 days';
  v_claimed boolean := false;
BEGIN
  IF NEW.role <> 'owner' THEN
    RETURN NEW;
  END IF;

  SELECT o.created_by
    INTO v_created_by
  FROM public.organizations o
  WHERE o.id = NEW.organization_id;

  IF v_created_by IS DISTINCT FROM NEW.user_id THEN
    RETURN NEW;
  END IF;

  -- Enforce subscriptions on newly created workspaces. If this user has
  -- already used their trial, premium modules remain locked until subscribed.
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

  SELECT id
    INTO v_plan_id
  FROM public.subscription_plans
  WHERE plan_code = 'business' AND is_active = true
  LIMIT 1;

  IF v_plan_id IS NULL THEN
    RAISE EXCEPTION 'AutoIntel Business trial plan is not configured';
  END IF;

  INSERT INTO public.organization_plan_subscriptions
    (organization_id, plan_id, status, billing_interval, agreed_price_cents, starts_at, ends_at)
  VALUES
    (NEW.organization_id, v_plan_id, 'trialing', 'monthly', NULL, v_started_at, v_ends_at)
  ON CONFLICT (organization_id, plan_id) DO NOTHING;

  -- Include all first-party platform modules and service add-ons for the
  -- trial. Third-party integrations are excluded because they require
  -- separate vendor contracts, credentials, and entitlements.
  INSERT INTO public.organization_subscriptions
    (organization_id, catalog_product_id, status, billing_interval, agreed_price_cents, starts_at, ends_at)
  SELECT
    NEW.organization_id, c.id, 'trialing', 'monthly', NULL, v_started_at, v_ends_at
  FROM public.subscription_catalog c
  WHERE c.is_active = true
    AND c.product_type IN ('platform_module', 'service_addon')
  ON CONFLICT (organization_id, catalog_product_id) DO NOTHING;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS organization_owner_starts_first_trial
  ON public.organization_memberships;

CREATE TRIGGER organization_owner_starts_first_trial
AFTER INSERT ON public.organization_memberships
FOR EACH ROW
EXECUTE FUNCTION public.start_first_workspace_trial();

COMMENT ON TABLE public.organization_trial_claims IS
  'One-time 30-day AutoIntel workspace trial claims. Managed only by the database trigger.';
