-- REVIEW DRAFT ONLY: not an applied migration.
-- A single initial checkout reservation per workspace, independent of selected plan.
create table public.platform_sandbox_checkout_reservations (
  organization_id uuid primary key references public.organizations(id) on delete restrict,
  plan_id uuid not null references public.subscription_plans(id) on delete restrict,
  billing_interval text not null check (billing_interval in ('monthly','annual')),
  idempotency_key text not null unique check (idempotency_key = 'autointel-platform-initial-test-v1:' || organization_id::text),
  stripe_session_id text unique check (stripe_session_id ~ '^cs_test_[A-Za-z0-9]+),
  state text not null default 'reserved' check (state in ('reserved','session_created','completed','reconciliation_required')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (state not in ('session_created','completed') or stripe_session_id is not null)
);
alter table public.platform_sandbox_checkout_reservations enable row level security;
revoke all on public.platform_sandbox_checkout_reservations from public, anon, authenticated;
grant select, insert, update on public.platform_sandbox_checkout_reservations to service_role;
create index platform_sandbox_checkout_reservations_plan_idx on public.platform_sandbox_checkout_reservations(plan_id);
-- Reserve with INSERT ... ON CONFLICT DO NOTHING, then read existing row.
-- Never delete or reset an uncertain reservation automatically. Reconcile with Stripe first.
-- Only the winning request may initiate Stripe checkout; retry policy must verify provider state.
),
  state text not null default 'reserved' check (state in ('reserved','session_created','completed','reconciliation_required')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (state not in ('session_created','completed') or stripe_session_id is not null)
);
alter table public.platform_sandbox_checkout_reservations enable row level security;
revoke all on public.platform_sandbox_checkout_reservations from public, anon, authenticated;
grant select, insert, update on public.platform_sandbox_checkout_reservations to service_role;
create index platform_sandbox_checkout_reservations_plan_idx on public.platform_sandbox_checkout_reservations(plan_id);
-- Reserve with INSERT ... ON CONFLICT DO NOTHING, then read existing row.
-- Never delete or reset an uncertain reservation automatically. Reconcile with Stripe first.
-- Only the winning request may initiate Stripe checkout; retry policy must verify provider state.
