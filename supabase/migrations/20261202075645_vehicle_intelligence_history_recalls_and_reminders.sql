create table public.vehicle_ownership_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  vehicle_id uuid not null references public.vehicles(id) on delete cascade,
  event_type text not null check (event_type in ('acquired','ownership_transfer','sold','title_update','trade_in','other')),
  event_date date not null default current_date,
  owner_name text,
  counterparty text,
  odometer integer check (odometer is null or odometer >= 0),
  title_state text,
  title_status text,
  source text not null default 'manual',
  notes text,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now()
);
create index vehicle_ownership_events_vehicle_date_idx on public.vehicle_ownership_events(organization_id,vehicle_id,event_date desc);

create table public.vehicle_recall_records (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  vehicle_id uuid not null references public.vehicles(id) on delete cascade,
  campaign_number text not null,
  component text,
  summary text,
  consequence text,
  remedy text,
  report_date date,
  status text not null default 'open' check (status in ('open','repaired','not_applicable')),
  source text not null default 'NHTSA',
  source_url text,
  last_checked_at timestamptz,
  verified_at timestamptz,
  notes text,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id,vehicle_id,campaign_number)
);
create index vehicle_recall_records_vehicle_status_idx on public.vehicle_recall_records(organization_id,vehicle_id,status);

create table public.vehicle_service_reminders (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  vehicle_id uuid not null references public.vehicles(id) on delete cascade,
  reminder_type text not null default 'maintenance',
  description text not null check (length(trim(description)) between 2 and 500),
  due_date date,
  due_mileage integer check (due_mileage is null or due_mileage >= 0),
  status text not null default 'pending' check (status in ('pending','completed','dismissed')),
  completed_at timestamptz,
  completed_by uuid references auth.users(id),
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (due_date is not null or due_mileage is not null)
);
create index vehicle_service_reminders_due_idx on public.vehicle_service_reminders(organization_id,status,due_date,due_mileage);

alter table public.vehicle_reports
  add column if not exists report_type text not null default 'history',
  add column if not exists provider_order_id text,
  add column if not exists imported_at timestamptz,
  add column if not exists source_url text,
  add column if not exists report_notes text;

alter table public.vehicle_ownership_events enable row level security;
alter table public.vehicle_recall_records enable row level security;
alter table public.vehicle_service_reminders enable row level security;

revoke all on public.vehicle_ownership_events from anon, authenticated;
revoke all on public.vehicle_recall_records from anon, authenticated;
revoke all on public.vehicle_service_reminders from anon, authenticated;
grant select,insert,update,delete on public.vehicle_ownership_events to authenticated;
grant select,insert,update,delete on public.vehicle_recall_records to authenticated;
grant select,insert,update,delete on public.vehicle_service_reminders to authenticated;
grant select,insert,update on public.vehicle_reports to authenticated;

create policy "Organization members view vehicle ownership history"
on public.vehicle_ownership_events for select to authenticated
using (exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_ownership_events.organization_id and m.user_id=(select auth.uid())));

create policy "Authorized vehicle staff add ownership events"
on public.vehicle_ownership_events for insert to authenticated
with check (created_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_ownership_events.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin','dealer','body_shop','fleet')));

create policy "Authorized vehicle staff update ownership events"
on public.vehicle_ownership_events for update to authenticated
using (exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_ownership_events.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin','dealer','body_shop','fleet')))
with check (exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_ownership_events.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin','dealer','body_shop','fleet')));

create policy "Owners and admins delete ownership events"
on public.vehicle_ownership_events for delete to authenticated
using (exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_ownership_events.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));

create policy "Organization members view vehicle recalls"
on public.vehicle_recall_records for select to authenticated
using (exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_recall_records.organization_id and m.user_id=(select auth.uid())));

create policy "Authorized vehicle staff add recall records"
on public.vehicle_recall_records for insert to authenticated
with check (created_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_recall_records.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin','dealer','body_shop','fleet','technician')));

create policy "Authorized vehicle staff update recall records"
on public.vehicle_recall_records for update to authenticated
using (exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_recall_records.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin','dealer','body_shop','fleet','technician')))
with check (exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_recall_records.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin','dealer','body_shop','fleet','technician')));

create policy "Owners and admins delete recall records"
on public.vehicle_recall_records for delete to authenticated
using (exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_recall_records.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));

create policy "Organization members view vehicle reminders"
on public.vehicle_service_reminders for select to authenticated
using (exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_service_reminders.organization_id and m.user_id=(select auth.uid())));

create policy "Authorized vehicle staff add reminders"
on public.vehicle_service_reminders for insert to authenticated
with check (created_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_service_reminders.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin','dealer','body_shop','fleet','technician')));

create policy "Authorized vehicle staff update reminders"
on public.vehicle_service_reminders for update to authenticated
using (exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_service_reminders.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin','dealer','body_shop','fleet','technician')))
with check (exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_service_reminders.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin','dealer','body_shop','fleet','technician')));

create policy "Owners and admins delete reminders"
on public.vehicle_service_reminders for delete to authenticated
using (exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_service_reminders.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));

create policy "Owners and admins update vehicle report imports"
on public.vehicle_reports for update to authenticated
using (exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_reports.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin','dealer')))
with check (exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_reports.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin','dealer')));

create policy "Owners and admins delete vehicle report imports"
on public.vehicle_reports for delete to authenticated
using (exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_reports.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
