-- AutoIntel clean-install bootstrap, ordered migration group 08-billing-trials.
-- Review and test before production use.

-- Migration 20261205133732 add_payment_provider_accounts_and_receipt_delivery


create table if not exists public.payment_provider_accounts (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null unique references public.organizations(id) on delete cascade,
  provider text not null default 'stripe' check (provider = 'stripe'),
  stripe_account_id text unique,
  charges_enabled boolean not null default false,
  payouts_enabled boolean not null default false,
  details_submitted boolean not null default false,
  onboarding_completed_at timestamptz,
  requirements_due jsonb not null default '[]'::jsonb,
  last_synced_at timestamptz,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists payment_provider_accounts_org_idx on public.payment_provider_accounts(organization_id);

alter table public.payment_provider_accounts enable row level security;
drop policy if exists payment_provider_accounts_owner_admin_select on public.payment_provider_accounts;
create policy payment_provider_accounts_owner_admin_select
on public.payment_provider_accounts for select to authenticated
using (exists (
  select 1 from public.organization_memberships m
  where m.organization_id = payment_provider_accounts.organization_id
    and m.user_id = (select auth.uid())
    and m.role in ('owner','admin')
));

create table if not exists public.payment_receipt_deliveries (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  payment_id uuid not null references public.ar_ap_payments(id) on delete cascade,
  recipient_email text not null,
  status text not null default 'queued' check (status in ('queued','sent','failed','skipped')),
  provider_message_id text,
  error_message text,
  sent_at timestamptz,
  created_at timestamptz not null default now(),
  unique(payment_id, recipient_email)
);
create index if not exists payment_receipt_deliveries_org_created_idx
  on public.payment_receipt_deliveries(organization_id, created_at desc);

alter table public.payment_receipt_deliveries enable row level security;
drop policy if exists payment_receipt_deliveries_owner_admin_select on public.payment_receipt_deliveries;
create policy payment_receipt_deliveries_owner_admin_select
on public.payment_receipt_deliveries for select to authenticated
using (exists (
  select 1 from public.organization_memberships m
  where m.organization_id = payment_receipt_deliveries.organization_id
    and m.user_id = (select auth.uid())
    and m.role in ('owner','admin')
));


-- Migration 20261205133752 add_customer_billing_email_consent_audit


alter table public.customers
  add column if not exists email_notifications_enabled boolean not null default false,
  add column if not exists email_consent_at timestamptz,
  add column if not exists email_consent_source text;

alter table public.customers
  drop constraint if exists customers_email_consent_source_check;
alter table public.customers
  add constraint customers_email_consent_source_check
  check (email_consent_source is null or email_consent_source in ('customer_verbal_permission','customer_written_permission'));

create table if not exists public.customer_email_consent_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  customer_id uuid not null references public.customers(id) on delete cascade,
  changed_by uuid references auth.users(id) on delete set null,
  enabled boolean not null,
  source text not null check (source in ('customer_verbal_permission','customer_written_permission')),
  notes text,
  created_at timestamptz not null default now()
);
create index if not exists customer_email_consent_events_org_customer_idx
  on public.customer_email_consent_events(organization_id,customer_id,created_at desc);
alter table public.customer_email_consent_events enable row level security;
drop policy if exists customer_email_consent_events_owner_admin_select on public.customer_email_consent_events;
create policy customer_email_consent_events_owner_admin_select
on public.customer_email_consent_events for select to authenticated
using (exists (
  select 1 from public.organization_memberships m
  where m.organization_id = customer_email_consent_events.organization_id
    and m.user_id = (select auth.uid())
    and m.role in ('owner','admin')
));


-- Migration 20261205133844 enforce_idempotent_stripe_invoice_payments


create unique index if not exists ar_ap_payments_stripe_session_unique
  on public.ar_ap_payments(reference_number)
  where payment_method = 'card' and reference_number is not null;


-- Migration 20261205133922 make_billing_webhook_events_explicitly_service_only


drop policy if exists billing_webhook_events_deny_client_access on public.billing_webhook_events;
create policy billing_webhook_events_deny_client_access
on public.billing_webhook_events for all to anon, authenticated
using (false) with check (false);


-- Migration 20261205134122 align_payment_provider_and_email_consent_contracts


alter table public.payment_provider_accounts
  add column if not exists provider_account_id text;
update public.payment_provider_accounts
set provider_account_id = stripe_account_id
where provider_account_id is null and stripe_account_id is not null;
create unique index if not exists payment_provider_accounts_provider_account_id_unique
  on public.payment_provider_accounts(provider_account_id)
  where provider_account_id is not null;

create or replace function public.record_customer_email_consent(
  p_organization_id uuid,
  p_customer_id uuid,
  p_enabled boolean,
  p_source text,
  p_notes text,
  p_actor_user_id uuid
) returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_source not in ('customer_verbal_permission','customer_written_permission') then
    raise exception 'A valid customer permission source is required.';
  end if;
  if not exists (
    select 1 from public.organization_memberships m
    where m.organization_id = p_organization_id
      and m.user_id = p_actor_user_id
      and m.role in ('owner','admin')
  ) then
    raise exception 'Only a workspace owner or admin can change customer billing-email consent.';
  end if;
  if not exists (
    select 1 from public.customers c
    where c.id = p_customer_id
      and c.organization_id = p_organization_id
      and (not p_enabled or (c.status = 'active' and c.email is not null and length(trim(c.email)) > 0))
  ) then
    raise exception 'An active customer with an email address is required.';
  end if;
  update public.customers
  set email_notifications_enabled = p_enabled,
      email_consent_at = pg_catalog.now(),
      email_consent_source = p_source,
      updated_at = pg_catalog.now()
  where id = p_customer_id and organization_id = p_organization_id;
  insert into public.customer_email_consent_events(
    organization_id,customer_id,changed_by,enabled,source,notes
  ) values (
    p_organization_id,p_customer_id,p_actor_user_id,p_enabled,p_source,left(coalesce(p_notes,''),500)
  );
end;
$$;
revoke all on function public.record_customer_email_consent(uuid,uuid,boolean,text,text,uuid) from public, anon, authenticated;
grant execute on function public.record_customer_email_consent(uuid,uuid,boolean,text,text,uuid) to service_role;


-- Migration 20261205141139 revoke_client_grants_on_billing_sensitive_tables

-- Remove broad default client grants from billing-sensitive tables.
-- RLS does not protect TRUNCATE, so table privileges must also be least-privilege.
revoke all privileges on table
  public.payment_provider_accounts,
  public.payment_receipt_deliveries,
  public.customer_email_consent_events,
  public.billing_webhook_events
from public, anon, authenticated;

-- Signed-in workspace owners/admins may read only the rows allowed by the
-- existing SELECT RLS policies. All writes remain service-role only.
grant select on table
  public.payment_provider_accounts,
  public.payment_receipt_deliveries,
  public.customer_email_consent_events
to authenticated;

-- billing_webhook_events intentionally has no client grants at all.


-- Migration 20261205152306 allow_mechanic_and_rental_workspace_types

-- Keep the database workspace types aligned with the public signup options.
-- This permits mechanical repair and rental businesses to create their own
-- isolated organization workspaces without changing membership or RLS rules.
alter table public.organizations
  drop constraint if exists organizations_organization_type_check;

alter table public.organizations
  add constraint organizations_organization_type_check
  check (
    organization_type = any (
      array[
        'dealer'::text,
        'body_shop'::text,
        'mechanic_shop'::text,
        'rental_company'::text,
        'fleet'::text,
        'platform'::text,
        'towing_company'::text
      ]
    )
  );


-- Migration 20261205154328 create_30_day_workspace_trials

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


-- Migration 20261205154538 lock_down_trial_initializer_execution

-- The trial initializer is trigger-only. It must not be callable through PostgREST RPC.
REVOKE ALL ON FUNCTION public.start_first_workspace_trial() FROM PUBLIC, anon, authenticated;

