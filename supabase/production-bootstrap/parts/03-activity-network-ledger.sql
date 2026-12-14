-- AutoIntel clean-install bootstrap, ordered migration group 03.
-- Review and test before production use.

-- Migration 20261202071007 add_cross_department_activity_triggers

create or replace function private.record_activity_event()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v jsonb := to_jsonb(new);
  v_org uuid := (v->>'organization_id')::uuid;
  v_customer uuid;
  v_vehicle uuid;
  v_summary text;
  v_details jsonb;
begin
  if tg_table_name = 'customers' then
    v_customer := (v->>'id')::uuid;
  else
    v_customer := nullif(v->>'customer_id','')::uuid;
  end if;

  if tg_table_name = 'vehicles' then
    v_vehicle := (v->>'id')::uuid;
  else
    v_vehicle := nullif(v->>'vehicle_id','')::uuid;
  end if;

  if v_vehicle is null and tg_table_name = 'tow_jobs' and nullif(v->>'vehicle_vin','') is not null then
    select x.id into v_vehicle
    from public.vehicles x
    where x.organization_id = v_org and upper(x.vin) = upper(v->>'vehicle_vin')
    limit 1;
  end if;

  v_summary := case tg_table_name
    when 'customers' then 'Customer profile created: ' || coalesce(v->>'display_name','Customer')
    when 'vehicles' then 'Vehicle added: ' || trim(concat_ws(' ',v->>'year',v->>'make',v->>'model'))
    when 'repair_orders' then 'Repair order created: ' || coalesce(v->>'repair_order_number','Unnumbered')
    when 'repair_estimates' then 'Service estimate created: ' || coalesce(v->>'estimate_number','Unnumbered')
    when 'collision_estimates' then 'Collision estimate created: ' || coalesce(v->>'estimate_number','Unnumbered')
    when 'rental_contracts' then 'Rental contract started for ' || coalesce(v->>'customer_name','customer')
    when 'tow_jobs' then 'Tow job created: ' || coalesce(v->>'job_number','Unnumbered')
    else initcap(replace(tg_table_name,'_',' ')) || ' created'
  end;

  v_details := jsonb_strip_nulls(jsonb_build_object(
    'status',v->>'status',
    'job_status',v->>'job_status',
    'estimate_number',v->>'estimate_number',
    'repair_order_number',v->>'repair_order_number',
    'grand_total',v->>'grand_total',
    'vin',coalesce(v->>'vin',v->>'vehicle_vin')
  ));

  insert into public.activity_events (
    organization_id, customer_id, vehicle_id, event_type, source_module,
    entity_type, entity_id, summary, details, actor_user_id
  ) values (
    v_org, v_customer, v_vehicle, tg_table_name || '_created', tg_argv[0],
    tg_table_name, (v->>'id')::uuid, v_summary, v_details, (select auth.uid())
  );

  return new;
end;
$$;

drop trigger if exists activity_customer_created on public.customers;
create trigger activity_customer_created after insert on public.customers
for each row execute function private.record_activity_event('crm');

drop trigger if exists activity_vehicle_created on public.vehicles;
create trigger activity_vehicle_created after insert on public.vehicles
for each row execute function private.record_activity_event('dealer');

drop trigger if exists activity_repair_order_created on public.repair_orders;
create trigger activity_repair_order_created after insert on public.repair_orders
for each row execute function private.record_activity_event('service');

drop trigger if exists activity_repair_estimate_created on public.repair_estimates;
create trigger activity_repair_estimate_created after insert on public.repair_estimates
for each row execute function private.record_activity_event('service');

drop trigger if exists activity_collision_estimate_created on public.collision_estimates;
create trigger activity_collision_estimate_created after insert on public.collision_estimates
for each row execute function private.record_activity_event('collision');

drop trigger if exists activity_rental_contract_created on public.rental_contracts;
create trigger activity_rental_contract_created after insert on public.rental_contracts
for each row execute function private.record_activity_event('rental');

drop trigger if exists activity_tow_job_created on public.tow_jobs;
create trigger activity_tow_job_created after insert on public.tow_jobs
for each row execute function private.record_activity_event('tow');


-- Migration 20261202071414 add_ai_usage_tracking

create table public.ai_usage_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  conversation_id uuid references public.ai_conversations(id) on delete set null,
  provider text not null default 'vercel_ai_gateway',
  model text not null,
  input_tokens integer not null default 0,
  output_tokens integer not null default 0,
  total_tokens integer not null default 0,
  request_status text not null default 'success' check (request_status in ('success','failed','rate_limited')),
  created_at timestamptz not null default now()
);
create index ai_usage_events_org_created_idx on public.ai_usage_events(organization_id,created_at desc);
create index ai_usage_events_user_created_idx on public.ai_usage_events(user_id,created_at desc);
alter table public.ai_usage_events enable row level security;
grant select, insert on public.ai_usage_events to authenticated;
create policy "Organization admins can view AI usage" on public.ai_usage_events
for select to authenticated using (private.is_org_admin(organization_id));
create policy "Users can log their own AI usage" on public.ai_usage_events
for insert to authenticated with check (
  user_id=(select auth.uid()) and exists (
    select 1 from public.organization_memberships m
    where m.organization_id=ai_usage_events.organization_id and m.user_id=(select auth.uid())
  )
);


-- Migration 20261202071600 allow_users_to_view_own_ai_usage

create policy "Users can view their own AI usage" on public.ai_usage_events
for select to authenticated using (
  user_id=(select auth.uid()) and exists (
    select 1 from public.organization_memberships m
    where m.organization_id=ai_usage_events.organization_id and m.user_id=(select auth.uid())
  )
);


-- Migration 20261202072125 create_autointel_network_provider_directory

create table public.network_provider_profiles (
  organization_id uuid primary key references public.organizations(id) on delete cascade,
  company_name text not null check (length(trim(company_name)) between 2 and 160),
  categories text[] not null default '{}'::text[],
  description text,
  contact_phone text,
  contact_email text,
  website_url text,
  street_address text,
  city text,
  state text,
  postal_code text,
  service_radius_miles integer not null default 25 check (service_radius_miles between 1 and 1000),
  accepts_referrals boolean not null default false,
  verification_status text not null default 'pending' check (verification_status in ('pending','verified','rejected','suspended')),
  is_listed boolean not null default false,
  verified_at timestamptz,
  verified_by uuid references auth.users(id),
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint network_provider_categories_valid check (
    cardinality(categories) > 0
    and categories <@ array[
      'dealership','body_shop','mechanic','parts_supplier','towing',
      'rental','transport','insurance_support','finance_provider'
    ]::text[]
  )
);

create index network_provider_categories_gin_idx
  on public.network_provider_profiles using gin(categories);
create index network_provider_location_idx
  on public.network_provider_profiles(state, city);
create index network_provider_listing_idx
  on public.network_provider_profiles(is_listed, verification_status);

alter table public.network_provider_profiles enable row level security;

revoke all on public.network_provider_profiles from anon;
revoke all on public.network_provider_profiles from authenticated;
grant select, insert on public.network_provider_profiles to authenticated;
grant update (
  company_name, categories, description, contact_phone, contact_email,
  website_url, street_address, city, state, postal_code,
  service_radius_miles, accepts_referrals, updated_at
) on public.network_provider_profiles to authenticated;
grant all on public.network_provider_profiles to service_role;

create policy "Network providers are visible to members or verified listings"
on public.network_provider_profiles
for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = network_provider_profiles.organization_id
      and m.user_id = (select auth.uid())
  )
  or (is_listed = true and verification_status = 'verified')
);

create policy "Organization owners and admins register network providers"
on public.network_provider_profiles
for insert to authenticated
with check (
  created_by = (select auth.uid())
  and verification_status = 'pending'
  and is_listed = false
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = network_provider_profiles.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
);

create policy "Organization owners and admins update their network provider profile"
on public.network_provider_profiles
for update to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = network_provider_profiles.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
)
with check (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = network_provider_profiles.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
);


-- Migration 20261202072225 tighten_network_profile_permissions_and_indexes

revoke insert on public.network_provider_profiles from authenticated;
grant insert (
  organization_id, company_name, categories, description, contact_phone,
  contact_email, website_url, street_address, city, state, postal_code,
  service_radius_miles, accepts_referrals, created_by
) on public.network_provider_profiles to authenticated;

create index if not exists network_provider_created_by_idx
  on public.network_provider_profiles(created_by);
create index if not exists network_provider_verified_by_idx
  on public.network_provider_profiles(verified_by);


-- Migration 20261202073006 create_financial_transactions_ledger

create table if not exists public.financial_transactions (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  transaction_date date not null default current_date,
  direction text not null check (direction in ('income','expense')),
  department text not null check (department in ('dealership','service','collision','rental','towing','transport','parts','general')),
  category text not null,
  amount numeric(14,2) not null check (amount > 0),
  currency text not null default 'USD' check (currency = 'USD'),
  description text not null,
  reference_number text,
  counterparty text,
  payment_method text,
  vehicle_id uuid references public.vehicles(id) on delete set null,
  repair_order_id uuid references public.repair_orders(id) on delete set null,
  rental_contract_id uuid references public.rental_contracts(id) on delete set null,
  tow_job_id uuid references public.tow_jobs(id) on delete set null,
  status text not null default 'posted' check (status in ('posted','void')),
  notes text,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint financial_transaction_description_nonempty check (length(trim(description)) > 0),
  constraint financial_transaction_category_nonempty check (length(trim(category)) > 0)
);

create index if not exists financial_transactions_org_date_idx
  on public.financial_transactions (organization_id, transaction_date desc);
create index if not exists financial_transactions_org_department_date_idx
  on public.financial_transactions (organization_id, department, transaction_date desc);
create index if not exists financial_transactions_org_vehicle_idx
  on public.financial_transactions (organization_id, vehicle_id)
  where vehicle_id is not null;
create index if not exists financial_transactions_org_repair_idx
  on public.financial_transactions (organization_id, repair_order_id)
  where repair_order_id is not null;
create index if not exists financial_transactions_org_rental_idx
  on public.financial_transactions (organization_id, rental_contract_id)
  where rental_contract_id is not null;
create index if not exists financial_transactions_org_tow_idx
  on public.financial_transactions (organization_id, tow_job_id)
  where tow_job_id is not null;

alter table public.financial_transactions enable row level security;

create policy "Owners and admins can view organization financial transactions"
on public.financial_transactions for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = financial_transactions.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
);

create policy "Owners and admins can create organization financial transactions"
on public.financial_transactions for insert to authenticated
with check (
  created_by = (select auth.uid())
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = financial_transactions.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
);

create policy "Owners and admins can update organization financial transactions"
on public.financial_transactions for update to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = financial_transactions.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
)
with check (
  created_by = (select auth.uid())
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = financial_transactions.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
);

create policy "Owners and admins can delete organization financial transactions"
on public.financial_transactions for delete to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = financial_transactions.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
);

grant select, insert, update, delete on public.financial_transactions to authenticated;


-- Migration 20261202073109 validate_financial_transaction_organization_links
create or replace function public.validate_financial_transaction_links()
returns trigger
language plpgsql
security invoker
set search_path = pg_catalog, public
as $$
begin
  if new.vehicle_id is not null and not exists (
    select 1 from public.vehicles v where v.id = new.vehicle_id and v.organization_id = new.organization_id
  ) then raise exception 'Linked vehicle must belong to the same organization'; end if;
  if new.repair_order_id is not null and not exists (
    select 1 from public.repair_orders r where r.id = new.repair_order_id and r.organization_id = new.organization_id
  ) then raise exception 'Linked repair order must belong to the same organization'; end if;
  if new.rental_contract_id is not null and not exists (
    select 1 from public.rental_contracts r where r.id = new.rental_contract_id and r.organization_id = new.organization_id
  ) then raise exception 'Linked rental contract must belong to the same organization'; end if;
  if new.tow_job_id is not null and not exists (
    select 1 from public.tow_jobs t where t.id = new.tow_job_id and t.organization_id = new.organization_id
  ) then raise exception 'Linked tow job must belong to the same organization'; end if;
  return new;
end;
$$;
revoke all on function public.validate_financial_transaction_links() from public, anon, authenticated;
drop trigger if exists financial_transactions_validate_links on public.financial_transactions;
create trigger financial_transactions_validate_links
before insert or update of organization_id, vehicle_id, repair_order_id, rental_contract_id, tow_job_id
on public.financial_transactions
for each row execute function public.validate_financial_transaction_links();


-- Migration 20261202073123 make_financial_ledger_entries_immutable
create or replace function public.guard_financial_transaction_update()
returns trigger
language plpgsql
security invoker
set search_path = pg_catalog, public
as $$
begin
  if old.status <> 'posted' or new.status <> 'void' then
    raise exception 'Posted financial transactions can only be voided once';
  end if;
  if (to_jsonb(new) - 'status' - 'updated_at') is distinct from (to_jsonb(old) - 'status' - 'updated_at') then
    raise exception 'Financial transaction details are immutable; void and create a corrected entry';
  end if;
  new.updated_at := now();
  return new;
end;
$$;
revoke all on function public.guard_financial_transaction_update() from public, anon, authenticated;
grant execute on function public.validate_financial_transaction_links() to authenticated;
drop trigger if exists financial_transactions_guard_update on public.financial_transactions;
create trigger financial_transactions_guard_update
before update on public.financial_transactions
for each row execute function public.guard_financial_transaction_update();

drop policy if exists "Owners and admins can update organization financial transactions" on public.financial_transactions;
create policy "Owners and admins can void organization financial transactions"
on public.financial_transactions for update to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = financial_transactions.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
)
with check (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = financial_transactions.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
);
drop policy if exists "Owners and admins can delete organization financial transactions" on public.financial_transactions;
revoke delete on public.financial_transactions from authenticated;


-- Migration 20261202073201 preserve_financial_ledger_references
alter table public.financial_transactions drop constraint if exists financial_transactions_vehicle_id_fkey;
alter table public.financial_transactions add constraint financial_transactions_vehicle_id_fkey foreign key (vehicle_id) references public.vehicles(id) on delete restrict;
alter table public.financial_transactions drop constraint if exists financial_transactions_repair_order_id_fkey;
alter table public.financial_transactions add constraint financial_transactions_repair_order_id_fkey foreign key (repair_order_id) references public.repair_orders(id) on delete restrict;
alter table public.financial_transactions drop constraint if exists financial_transactions_rental_contract_id_fkey;
alter table public.financial_transactions add constraint financial_transactions_rental_contract_id_fkey foreign key (rental_contract_id) references public.rental_contracts(id) on delete restrict;
alter table public.financial_transactions drop constraint if exists financial_transactions_tow_job_id_fkey;
alter table public.financial_transactions add constraint financial_transactions_tow_job_id_fkey foreign key (tow_job_id) references public.tow_jobs(id) on delete restrict;


-- Migration 20261202073257 index_financial_transaction_foreign_keys
create index if not exists financial_transactions_created_by_idx on public.financial_transactions (created_by);
create index if not exists financial_transactions_vehicle_id_idx on public.financial_transactions (vehicle_id) where vehicle_id is not null;
create index if not exists financial_transactions_repair_order_id_idx on public.financial_transactions (repair_order_id) where repair_order_id is not null;
create index if not exists financial_transactions_rental_contract_id_idx on public.financial_transactions (rental_contract_id) where rental_contract_id is not null;
create index if not exists financial_transactions_tow_job_id_idx on public.financial_transactions (tow_job_id) where tow_job_id is not null;

