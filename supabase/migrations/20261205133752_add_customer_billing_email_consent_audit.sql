alter table public.customers
  add column if not exists email_notifications_enabled boolean not null default false,
  add column if not exists email_consent_at timestamptz,
  add column if not exists email_consent_source text;
alter table public.customers drop constraint if exists customers_email_consent_source_check;
alter table public.customers add constraint customers_email_consent_source_check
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
