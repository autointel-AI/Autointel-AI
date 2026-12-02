create table public.vehicle_lifecycle_events (
 id uuid primary key default gen_random_uuid(),
 organization_id uuid not null references public.organizations(id) on delete cascade,
 vehicle_id uuid not null references public.vehicles(id) on delete cascade,
 event_type text not null check (event_type in ('auction_acquired','inventory_received','recon_started','recon_completed','retail_listed','retail_sold','service_opened','service_completed','rental_started','rental_returned','wholesale_sold','disposed','transported','status_update')),
 lifecycle_stage text not null check (lifecycle_stage in ('acquisition','inventory','reconditioning','retail','service','rental','wholesale','disposed')),
 event_date date not null default current_date,
 odometer integer check (odometer is null or odometer >= 0),
 counterparty text,
 amount numeric(12,2) check (amount is null or amount >= 0),
 amount_kind text check (amount_kind is null or amount_kind in ('acquisition_cost','reconditioning_cost','sale_proceeds','rental_revenue','service_revenue','operating_expense','other_income','other_expense')),
 currency text not null default 'USD' check (currency='USD'),
 linked_entity_type text check (linked_entity_type is null or linked_entity_type in ('repair_order','rental_contract','tow_job','estimate','sale','purchase_order','other')),
 linked_entity_id uuid,
 source text not null default 'manual',
 notes text,
 created_by uuid not null default auth.uid() references auth.users(id),
 created_at timestamptz not null default now(),
 check ((amount is null and amount_kind is null) or (amount is not null and amount_kind is not null))
);
create index vehicle_lifecycle_events_vehicle_date_idx on public.vehicle_lifecycle_events(organization_id,vehicle_id,event_date desc,created_at desc);
create index vehicle_lifecycle_events_stage_idx on public.vehicle_lifecycle_events(organization_id,lifecycle_stage,event_date desc);
create unique index if not exists vehicles_organization_id_id_unique on public.vehicles(organization_id,id);
alter table public.vehicle_lifecycle_events add constraint vehicle_lifecycle_events_org_vehicle_fk foreign key (organization_id,vehicle_id) references public.vehicles(organization_id,id) on delete cascade;
alter table public.vehicle_lifecycle_events enable row level security;
revoke all on public.vehicle_lifecycle_events from anon,authenticated;
grant select,insert,delete on public.vehicle_lifecycle_events to authenticated;
create policy "Organization members view vehicle lifecycle" on public.vehicle_lifecycle_events for select to authenticated using (exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_lifecycle_events.organization_id and m.user_id=(select auth.uid())));
create policy "Authorized staff add vehicle lifecycle events" on public.vehicle_lifecycle_events for insert to authenticated with check (created_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_lifecycle_events.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin','dealer','body_shop','fleet','technician')));
create policy "Owners and admins delete vehicle lifecycle events" on public.vehicle_lifecycle_events for delete to authenticated using (exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_lifecycle_events.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
