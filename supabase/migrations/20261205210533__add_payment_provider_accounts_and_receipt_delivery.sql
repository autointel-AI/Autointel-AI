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
