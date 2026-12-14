-- AutoIntel clean-install bootstrap, ordered migration group 13-trials-and-copilot-security.
-- Review and test before production use.

-- Migration 20261210024937 share_owner_trial_across_company_workspaces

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
  v_plan_id uuid;
  v_trial_days integer;
  v_started_at timestamptz;
  v_ends_at timestamptz;
  v_subscription_status text;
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


-- Migration 20261210025255 add_finance_company_workspace_type

ALTER TABLE public.organizations
  DROP CONSTRAINT IF EXISTS organizations_organization_type_check;

ALTER TABLE public.organizations
  ADD CONSTRAINT organizations_organization_type_check
  CHECK (organization_type = ANY (ARRAY[
    'dealer',
    'body_shop',
    'mechanic_shop',
    'rental_company',
    'fleet',
    'platform',
    'towing_company',
    'finance_company'
  ]::text[]));

-- Migration 20261210034738 exempt_founding_owner_from_workspace_trial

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


-- Migration 20261210050854 restrict_ai_table_destructive_grants

revoke all privileges on public.ai_conversations, public.ai_messages from anon; revoke truncate, delete, trigger, references on public.ai_conversations from authenticated; revoke update, delete, truncate, trigger, references on public.ai_messages from authenticated;

-- Migration 20261210050926 restrict_internal_copilot_conversation_access

create policy copilot_private_conversations_select on public.ai_conversations as restrictive for select to authenticated using (direction is distinct from 'internal' or created_by = (select auth.uid()));
create policy copilot_private_conversations_insert on public.ai_conversations as restrictive for insert to authenticated with check (direction is distinct from 'internal' or created_by = (select auth.uid()));
create policy copilot_private_conversations_update on public.ai_conversations as restrictive for update to authenticated using (direction is distinct from 'internal' or created_by = (select auth.uid())) with check (direction is distinct from 'internal' or created_by = (select auth.uid()));
create policy copilot_private_messages_select on public.ai_messages as restrictive for select to authenticated using (exists (select 1 from public.ai_conversations c where c.id = ai_messages.conversation_id and c.organization_id = ai_messages.organization_id));
create policy copilot_private_messages_insert on public.ai_messages as restrictive for insert to authenticated with check (exists (select 1 from public.ai_conversations c where c.id = ai_messages.conversation_id and c.organization_id = ai_messages.organization_id));
revoke update on public.ai_conversations from authenticated;
grant update (status, subject, assigned_to, ended_at, metadata) on public.ai_conversations to authenticated;

-- Migration 20261210051732 restrict_internal_copilot_message_roles

create policy copilot_internal_user_message_only on public.ai_messages as restrictive for insert to authenticated with check (role = 'user' or exists (select 1 from public.ai_conversations c where c.id = ai_messages.conversation_id and c.organization_id = ai_messages.organization_id and c.direction <> 'internal'));

-- Migration 20261210052919 protect_ai_usage_audit_records

revoke all privileges on public.ai_usage_events from anon;
revoke update, delete, truncate, trigger, references on public.ai_usage_events from authenticated;

-- Migration 20261210054127 unique_founding_owner_workspace_name

create unique index organizations_founding_owner_unique_name on public.organizations (created_by, lower(btrim(name))) where is_founding_owner is true;

-- Migration 20261210054410 restrict_organization_destructive_grants

revoke truncate, trigger, references on public.organizations from anon, authenticated;

-- Migration 20261210054512 restrict_public_table_destructive_client_grants

revoke truncate, trigger, references on all tables in schema public from anon, authenticated;

-- Migration 20261210054620 restrict_workspace_identity_and_billing_updates

revoke update on public.organizations from authenticated;
grant update (name, organization_type) on public.organizations to authenticated;
revoke update on public.organization_memberships from authenticated;
grant update (role, job_title) on public.organization_memberships to authenticated;
