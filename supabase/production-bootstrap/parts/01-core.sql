-- AutoIntel clean-install bootstrap, part 01 of ordered migration groups.
-- Review and test before any production use. Original development SQL, no customer rows exported.

-- Migration 20261201122730 create_autointel_multitenant_core

create extension if not exists pgcrypto;

create table public.organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(trim(name)) between 2 and 160),
  organization_type text not null check (organization_type in ('dealer','body_shop','fleet','platform')),
  created_by uuid not null references auth.users(id) on delete restrict,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.organization_memberships (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('owner','admin','dealer','body_shop','technician','staff')),
  created_at timestamptz not null default now(),
  unique (organization_id, user_id)
);

create table public.vehicles (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  vin text not null check (length(regexp_replace(upper(vin), '[^A-HJ-NPR-Z0-9]', '', 'g')) = 17),
  year integer check (year between 1886 and 2100),
  make text,
  model text,
  trim text,
  mileage integer check (mileage is null or mileage >= 0),
  stock_number text,
  status text not null default 'in_stock' check (status in ('in_stock','in_repair','sold','rented','archived')),
  notes text,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id, vin)
);

create table public.repair_orders (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  vehicle_id uuid references public.vehicles(id) on delete set null,
  repair_order_number text,
  customer_name text,
  customer_email text,
  customer_phone text,
  complaint text,
  diagnosis text,
  status text not null default 'open' check (status in ('open','in_progress','waiting_parts','completed','closed','cancelled')),
  opened_at timestamptz not null default now(),
  completed_at timestamptz,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.repair_estimates (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  repair_order_id uuid references public.repair_orders(id) on delete set null,
  vehicle_id uuid references public.vehicles(id) on delete set null,
  estimate_number text,
  labor_total numeric(12,2) not null default 0 check (labor_total >= 0),
  parts_total numeric(12,2) not null default 0 check (parts_total >= 0),
  materials_total numeric(12,2) not null default 0 check (materials_total >= 0),
  tax_total numeric(12,2) not null default 0 check (tax_total >= 0),
  grand_total numeric(12,2) not null default 0 check (grand_total >= 0),
  status text not null default 'draft' check (status in ('draft','submitted','approved','declined','completed')),
  line_items jsonb not null default '[]'::jsonb,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.vehicle_reports (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  vehicle_id uuid references public.vehicles(id) on delete set null,
  vin text not null,
  provider text not null check (provider in ('nhtsa','carfax','autocheck','other')),
  report_status text not null default 'pending' check (report_status in ('pending','available','failed','not_connected')),
  provider_reference text,
  report_data jsonb,
  requested_by uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);

create index vehicles_org_created_idx on public.vehicles (organization_id, created_at desc);
create index vehicles_vin_idx on public.vehicles (vin);
create index repair_orders_org_status_idx on public.repair_orders (organization_id, status, created_at desc);
create index repair_estimates_org_created_idx on public.repair_estimates (organization_id, created_at desc);
create index vehicle_reports_org_vin_idx on public.vehicle_reports (organization_id, vin, created_at desc);

create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger organizations_set_updated_at before update on public.organizations
for each row execute function public.set_updated_at();
create trigger vehicles_set_updated_at before update on public.vehicles
for each row execute function public.set_updated_at();
create trigger repair_orders_set_updated_at before update on public.repair_orders
for each row execute function public.set_updated_at();
create trigger repair_estimates_set_updated_at before update on public.repair_estimates
for each row execute function public.set_updated_at();

alter table public.organizations enable row level security;
alter table public.organization_memberships enable row level security;
alter table public.vehicles enable row level security;
alter table public.repair_orders enable row level security;
alter table public.repair_estimates enable row level security;
alter table public.vehicle_reports enable row level security;

grant select, insert, update on public.organizations to authenticated;
grant select, insert on public.organization_memberships to authenticated;
grant select, insert, update, delete on public.vehicles to authenticated;
grant select, insert, update, delete on public.repair_orders to authenticated;
grant select, insert, update, delete on public.repair_estimates to authenticated;
grant select, insert on public.vehicle_reports to authenticated;

create policy "organization members can view their organizations"
on public.organizations for select to authenticated
using (
  created_by = (select auth.uid())
  or exists (
    select 1 from public.organization_memberships m
    where m.organization_id = organizations.id
      and m.user_id = (select auth.uid())
  )
);

create policy "authenticated users can create organizations for themselves"
on public.organizations for insert to authenticated
with check (created_by = (select auth.uid()));

create policy "organization owners can update their organizations"
on public.organizations for update to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = organizations.id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
)
with check (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = organizations.id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
);

create policy "users can view their own memberships"
on public.organization_memberships for select to authenticated
using (user_id = (select auth.uid()));

create policy "organization creator can add themselves as owner"
on public.organization_memberships for insert to authenticated
with check (
  user_id = (select auth.uid())
  and role = 'owner'
  and exists (
    select 1 from public.organizations o
    where o.id = organization_id and o.created_by = (select auth.uid())
  )
);

create policy "members can view organization vehicles"
on public.vehicles for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = vehicles.organization_id
      and m.user_id = (select auth.uid())
  )
);

create policy "authorized organization roles can add vehicles"
on public.vehicles for insert to authenticated
with check (
  created_by = (select auth.uid())
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = vehicles.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin','dealer','body_shop')
  )
);

create policy "authorized organization roles can update vehicles"
on public.vehicles for update to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = vehicles.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin','dealer','body_shop')
  )
)
with check (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = vehicles.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin','dealer','body_shop')
  )
);

create policy "authorized organization roles can delete vehicles"
on public.vehicles for delete to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = vehicles.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
);

create policy "members can view repair orders"
on public.repair_orders for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = repair_orders.organization_id
      and m.user_id = (select auth.uid())
  )
);

create policy "body shop roles can create repair orders"
on public.repair_orders for insert to authenticated
with check (
  created_by = (select auth.uid())
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = repair_orders.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin','body_shop','technician')
  )
);

create policy "body shop roles can update repair orders"
on public.repair_orders for update to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = repair_orders.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin','body_shop','technician')
  )
)
with check (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = repair_orders.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin','body_shop','technician')
  )
);

create policy "members can view estimates"
on public.repair_estimates for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = repair_estimates.organization_id
      and m.user_id = (select auth.uid())
  )
);

create policy "body shop roles can create estimates"
on public.repair_estimates for insert to authenticated
with check (
  created_by = (select auth.uid())
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = repair_estimates.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin','body_shop','technician')
  )
);

create policy "body shop roles can update estimates"
on public.repair_estimates for update to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = repair_estimates.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin','body_shop','technician')
  )
)
with check (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = repair_estimates.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin','body_shop','technician')
  )
);

create policy "members can view vehicle reports"
on public.vehicle_reports for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = vehicle_reports.organization_id
      and m.user_id = (select auth.uid())
  )
);

create policy "members can request vehicle reports"
on public.vehicle_reports for insert to authenticated
with check (
  requested_by = (select auth.uid())
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = vehicle_reports.organization_id
      and m.user_id = (select auth.uid())
  )
);


-- Migration 20261202042027 add_foreign_key_indexes
create index if not exists organization_memberships_user_id_idx on public.organization_memberships(user_id);
create index if not exists organizations_created_by_idx on public.organizations(created_by);
create index if not exists repair_estimates_created_by_idx on public.repair_estimates(created_by);
create index if not exists repair_estimates_repair_order_id_idx on public.repair_estimates(repair_order_id);
create index if not exists repair_estimates_vehicle_id_idx on public.repair_estimates(vehicle_id);
create index if not exists repair_orders_created_by_idx on public.repair_orders(created_by);
create index if not exists repair_orders_vehicle_id_idx on public.repair_orders(vehicle_id);
create index if not exists vehicle_reports_requested_by_idx on public.vehicle_reports(requested_by);
create index if not exists vehicle_reports_vehicle_id_idx on public.vehicle_reports(vehicle_id);
create index if not exists vehicles_created_by_idx on public.vehicles(created_by);

-- Migration 20261202042054 restrict_rls_auto_enable_function
REVOKE ALL PRIVILEGES ON FUNCTION public.rls_auto_enable() FROM PUBLIC, anon, authenticated, service_role;

-- Migration 20261202042248 add_fleet_membership_role_and_vehicle_access
alter table public.organization_memberships
  drop constraint organization_memberships_role_check;
alter table public.organization_memberships
  add constraint organization_memberships_role_check
  check (role = any (array['owner','admin','dealer','body_shop','fleet','technician','staff']));

drop policy if exists "authorized organization roles can add vehicles" on public.vehicles;
create policy "authorized organization roles can add vehicles"
on public.vehicles for insert to authenticated
with check (
  created_by = (select auth.uid())
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = vehicles.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner','admin','dealer','body_shop','fleet'])
  )
);

drop policy if exists "authorized organization roles can update vehicles" on public.vehicles;
create policy "authorized organization roles can update vehicles"
on public.vehicles for update to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = vehicles.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner','admin','dealer','body_shop','fleet'])
  )
)
with check (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = vehicles.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner','admin','dealer','body_shop','fleet'])
  )
);

-- Migration 20261202042409 create_fleet_rentals_and_maintenance
create unique index if not exists vehicles_id_organization_id_uidx
  on public.vehicles (id, organization_id);

create table if not exists public.rental_contracts (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  vehicle_id uuid not null,
  customer_name text not null,
  customer_email text,
  customer_phone text,
  start_at timestamptz not null,
  due_at timestamptz not null,
  returned_at timestamptz,
  daily_rate numeric(12,2) not null default 0 check (daily_rate >= 0),
  deposit_amount numeric(12,2) not null default 0 check (deposit_amount >= 0),
  total_amount numeric(12,2) check (total_amount is null or total_amount >= 0),
  odometer_out integer check (odometer_out is null or odometer_out >= 0),
  odometer_in integer check (odometer_in is null or odometer_in >= 0),
  status text not null default 'active'
    check (status in ('reserved','active','completed','cancelled','overdue')),
  notes text,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint rental_contracts_dates_check check (due_at > start_at),
  constraint rental_contracts_vehicle_org_fk
    foreign key (vehicle_id, organization_id)
    references public.vehicles(id, organization_id) on delete restrict
);

create table if not exists public.vehicle_maintenance (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  vehicle_id uuid not null,
  service_date date not null default current_date,
  mileage integer check (mileage is null or mileage >= 0),
  category text not null default 'general',
  description text not null,
  vendor text,
  cost numeric(12,2) not null default 0 check (cost >= 0),
  status text not null default 'completed'
    check (status in ('planned','in_progress','completed','cancelled')),
  next_service_date date,
  notes text,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint vehicle_maintenance_vehicle_org_fk
    foreign key (vehicle_id, organization_id)
    references public.vehicles(id, organization_id) on delete restrict
);

create index if not exists rental_contracts_org_status_idx
  on public.rental_contracts (organization_id, status, start_at);
create index if not exists rental_contracts_vehicle_idx
  on public.rental_contracts (vehicle_id, start_at desc);
create index if not exists vehicle_maintenance_org_date_idx
  on public.vehicle_maintenance (organization_id, service_date desc);
create index if not exists vehicle_maintenance_vehicle_idx
  on public.vehicle_maintenance (vehicle_id, service_date desc);

drop trigger if exists rental_contracts_set_updated_at on public.rental_contracts;
create trigger rental_contracts_set_updated_at
before update on public.rental_contracts
for each row execute function public.set_updated_at();

drop trigger if exists vehicle_maintenance_set_updated_at on public.vehicle_maintenance;
create trigger vehicle_maintenance_set_updated_at
before update on public.vehicle_maintenance
for each row execute function public.set_updated_at();

alter table public.rental_contracts enable row level security;
alter table public.vehicle_maintenance enable row level security;

create policy "fleet roles can view rental contracts"
on public.rental_contracts for select to authenticated
using (exists (
  select 1 from public.organization_memberships m
  where m.organization_id = rental_contracts.organization_id
    and m.user_id = (select auth.uid())
    and m.role in ('owner','admin','fleet')
));

create policy "fleet roles can create rental contracts"
on public.rental_contracts for insert to authenticated
with check (
  created_by = (select auth.uid())
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = rental_contracts.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin','fleet')
  )
);

create policy "fleet roles can update rental contracts"
on public.rental_contracts for update to authenticated
using (exists (
  select 1 from public.organization_memberships m
  where m.organization_id = rental_contracts.organization_id
    and m.user_id = (select auth.uid())
    and m.role in ('owner','admin','fleet')
))
with check (exists (
  select 1 from public.organization_memberships m
  where m.organization_id = rental_contracts.organization_id
    and m.user_id = (select auth.uid())
    and m.role in ('owner','admin','fleet')
));

create policy "owners and admins can delete rental contracts"
on public.rental_contracts for delete to authenticated
using (exists (
  select 1 from public.organization_memberships m
  where m.organization_id = rental_contracts.organization_id
    and m.user_id = (select auth.uid())
    and m.role in ('owner','admin')
));

create policy "vehicle service roles can view maintenance"
on public.vehicle_maintenance for select to authenticated
using (exists (
  select 1 from public.organization_memberships m
  where m.organization_id = vehicle_maintenance.organization_id
    and m.user_id = (select auth.uid())
));

create policy "vehicle service roles can create maintenance"
on public.vehicle_maintenance for insert to authenticated
with check (
  created_by = (select auth.uid())
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = vehicle_maintenance.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin','fleet','body_shop','technician')
  )
);

create policy "vehicle service roles can update maintenance"
on public.vehicle_maintenance for update to authenticated
using (exists (
  select 1 from public.organization_memberships m
  where m.organization_id = vehicle_maintenance.organization_id
    and m.user_id = (select auth.uid())
    and m.role in ('owner','admin','fleet','body_shop','technician')
))
with check (exists (
  select 1 from public.organization_memberships m
  where m.organization_id = vehicle_maintenance.organization_id
    and m.user_id = (select auth.uid())
    and m.role in ('owner','admin','fleet','body_shop','technician')
));

create policy "owners and admins can delete maintenance"
on public.vehicle_maintenance for delete to authenticated
using (exists (
  select 1 from public.organization_memberships m
  where m.organization_id = vehicle_maintenance.organization_id
    and m.user_id = (select auth.uid())
    and m.role in ('owner','admin')
));

grant select, insert, update, delete on public.rental_contracts to authenticated;
grant select, insert, update, delete on public.vehicle_maintenance to authenticated;
