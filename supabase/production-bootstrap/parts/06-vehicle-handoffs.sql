-- AutoIntel clean-install bootstrap, ordered migration group 06.
-- Review and test before production use.

-- Migration 20261202080921 vehicle_lifecycle_module_handoffs


alter table public.vehicle_lifecycle_events drop constraint if exists vehicle_lifecycle_events_event_type_check;
alter table public.vehicle_lifecycle_events add constraint vehicle_lifecycle_events_event_type_check
  check (event_type in ('auction_acquired','inventory_received','recon_started','recon_completed','retail_listed','retail_sold','service_opened','service_completed','rental_started','rental_returned','wholesale_sold','disposed','transported','status_update','tow_requested','tow_completed','tow_status_update'));

alter table public.vehicle_lifecycle_events drop constraint if exists vehicle_lifecycle_events_linked_entity_type_check;
alter table public.vehicle_lifecycle_events add constraint vehicle_lifecycle_events_linked_entity_type_check
  check (linked_entity_type is null or linked_entity_type in ('vehicle','repair_order','rental_contract','tow_job','maintenance','estimate','sale','purchase_order','other'));

drop policy if exists "Authorized staff add vehicle lifecycle events" on public.vehicle_lifecycle_events;
create policy "Organization members add vehicle lifecycle events"
  on public.vehicle_lifecycle_events for insert to authenticated
  with check (
    created_by = (select auth.uid())
    and exists (
      select 1 from public.organization_memberships m
      where m.organization_id = vehicle_lifecycle_events.organization_id
        and m.user_id = (select auth.uid())
    )
  );

create unique index if not exists vehicle_lifecycle_auto_event_dedupe_idx
  on public.vehicle_lifecycle_events(linked_entity_type, linked_entity_id, event_type, event_date, source)
  where linked_entity_id is not null and source like 'auto:%';

create or replace function private.sync_vehicle_lifecycle_event()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $function$
declare
  v_org uuid;
  v_vehicle uuid;
  v_actor uuid := (select auth.uid());
  v_event_type text;
  v_stage text;
  v_event_date date := current_date;
  v_odometer integer;
  v_counterparty text;
  v_amount numeric;
  v_amount_kind text;
  v_link_type text;
  v_link_id uuid;
  v_notes text;
  v_source text;
  v_status text;
  v_old_status text;
  v_vehicle_status text;
  v_match_count integer;
begin
  if v_actor is null then
    return new;
  end if;

  v_org := (to_jsonb(new)->>'organization_id')::uuid;
  v_status := coalesce(to_jsonb(new)->>'status', to_jsonb(new)->>'job_status');
  if tg_op = 'UPDATE' then
    v_old_status := coalesce(to_jsonb(old)->>'status', to_jsonb(old)->>'job_status');
    if v_status is not distinct from v_old_status then
      return new;
    end if;
  end if;

  if tg_table_name = 'vehicles' then
    v_vehicle := (to_jsonb(new)->>'id')::uuid;
    v_vehicle_status := v_status;
    v_event_type := case when tg_op = 'INSERT' and v_vehicle_status = 'in_stock' then 'inventory_received' else 'status_update' end;
    v_stage := case v_vehicle_status
      when 'in_stock' then 'inventory'
      when 'in_repair' then 'service'
      when 'sold' then 'retail'
      when 'rented' then 'rental'
      when 'archived' then 'disposed'
      else 'inventory' end;
    v_event_date := coalesce((to_jsonb(new)->>'created_at')::timestamptz::date, current_date);
    v_odometer := nullif(to_jsonb(new)->>'mileage','')::integer;
    v_link_type := 'vehicle';
    v_link_id := v_vehicle;
    v_notes := case when tg_op = 'INSERT' then 'Vehicle added to AutoIntel inventory.' else 'Vehicle status changed from ' || coalesce(v_old_status,'unknown') || ' to ' || coalesce(v_status,'unknown') || '.' end;
    v_source := 'auto:vehicles:' || tg_op || ':' || coalesce(v_old_status,'none') || '->' || coalesce(v_status,'none');

  elsif tg_table_name = 'repair_orders' then
    v_vehicle := nullif(to_jsonb(new)->>'vehicle_id','')::uuid;
    if v_vehicle is null then return new; end if;
    v_event_type := case
      when tg_op = 'INSERT' then 'service_opened'
      when v_status in ('completed','closed') then 'service_completed'
      else 'status_update' end;
    v_stage := 'service';
    v_event_date := case when v_event_type = 'service_completed'
      then coalesce((to_jsonb(new)->>'completed_at')::timestamptz::date,current_date)
      else coalesce((to_jsonb(new)->>'opened_at')::timestamptz::date,current_date) end;
    v_link_type := 'repair_order';
    v_link_id := (to_jsonb(new)->>'id')::uuid;
    v_notes := 'Repair order ' || coalesce(to_jsonb(new)->>'repair_order_number','(unnumbered)') || ' · ' || coalesce(v_status,'status updated');
    v_source := 'auto:repair_orders:' || tg_op || ':' || coalesce(v_old_status,'none') || '->' || coalesce(v_status,'none');

  elsif tg_table_name = 'rental_contracts' then
    v_vehicle := nullif(to_jsonb(new)->>'vehicle_id','')::uuid;
    if v_vehicle is null then return new; end if;
    v_event_type := case
      when v_status = 'completed' then 'rental_returned'
      when v_status = 'active' then 'rental_started'
      else 'status_update' end;
    v_stage := 'rental';
    v_event_date := case when v_event_type = 'rental_returned'
      then coalesce((to_jsonb(new)->>'returned_at')::timestamptz::date,current_date)
      else coalesce((to_jsonb(new)->>'start_at')::timestamptz::date,current_date) end;
    v_odometer := case when v_event_type = 'rental_returned'
      then nullif(to_jsonb(new)->>'odometer_in','')::integer
      else nullif(to_jsonb(new)->>'odometer_out','')::integer end;
    v_counterparty := to_jsonb(new)->>'customer_name';
    v_link_type := 'rental_contract';
    v_link_id := (to_jsonb(new)->>'id')::uuid;
    v_notes := 'Rental ' || coalesce(v_status,'status updated') || ' for ' || coalesce(v_counterparty,'customer') || '.';
    v_source := 'auto:rental_contracts:' || tg_op || ':' || coalesce(v_old_status,'none') || '->' || coalesce(v_status,'none');

  elsif tg_table_name = 'vehicle_maintenance' then
    v_vehicle := nullif(to_jsonb(new)->>'vehicle_id','')::uuid;
    if v_vehicle is null then return new; end if;
    v_event_type := case when v_status = 'completed' then 'service_completed'
      when tg_op = 'INSERT' then 'service_opened' else 'status_update' end;
    v_stage := 'service';
    v_event_date := coalesce((to_jsonb(new)->>'service_date')::date,current_date);
    v_odometer := nullif(to_jsonb(new)->>'mileage','')::integer;
    v_counterparty := to_jsonb(new)->>'vendor';
    if v_status = 'completed' then
      v_amount := nullif(to_jsonb(new)->>'cost','')::numeric;
      v_amount_kind := 'operating_expense';
    end if;
    v_link_type := 'maintenance';
    v_link_id := (to_jsonb(new)->>'id')::uuid;
    v_notes := coalesce(to_jsonb(new)->>'category','Service') || ': ' || coalesce(to_jsonb(new)->>'description','');
    v_source := 'auto:vehicle_maintenance:' || tg_op || ':' || coalesce(v_old_status,'none') || '->' || coalesce(v_status,'none');

  elsif tg_table_name = 'tow_jobs' then
    if nullif(to_jsonb(new)->>'vehicle_vin','') is null then return new; end if;
    select count(*), min(x.id) into v_match_count, v_vehicle
    from public.vehicles x
    where x.organization_id = v_org
      and upper(x.vin) = upper(to_jsonb(new)->>'vehicle_vin');
    if v_match_count <> 1 or v_vehicle is null then return new; end if;
    select x.status into v_vehicle_status from public.vehicles x where x.id = v_vehicle and x.organization_id = v_org;
    v_stage := case v_vehicle_status
      when 'in_stock' then 'inventory'
      when 'in_repair' then 'service'
      when 'sold' then 'retail'
      when 'rented' then 'rental'
      when 'archived' then 'disposed'
      else 'inventory' end;
    v_event_type := case
      when tg_op = 'INSERT' then 'tow_requested'
      when v_status = 'completed' then 'tow_completed'
      else 'tow_status_update' end;
    v_event_date := coalesce((to_jsonb(new)->>'scheduled_at')::timestamptz::date,(to_jsonb(new)->>'created_at')::timestamptz::date,current_date);
    v_counterparty := to_jsonb(new)->>'customer_name';
    v_link_type := 'tow_job';
    v_link_id := (to_jsonb(new)->>'id')::uuid;
    v_notes := 'Tow job ' || coalesce(to_jsonb(new)->>'job_number','(unnumbered)') || ' · ' || coalesce(v_status,'status updated')
      || ' · Pickup: ' || coalesce(to_jsonb(new)->>'pickup_address','not recorded')
      || ' · Delivery: ' || coalesce(to_jsonb(new)->>'delivery_address','not recorded');
    v_source := 'auto:tow_jobs:' || tg_op || ':' || coalesce(v_old_status,'none') || '->' || coalesce(v_status,'none');

  else
    return new;
  end if;

  if v_vehicle is null then return new; end if;

  insert into public.vehicle_lifecycle_events (
    organization_id, vehicle_id, event_type, lifecycle_stage, event_date,
    odometer, counterparty, amount, amount_kind, linked_entity_type,
    linked_entity_id, source, notes, created_by
  ) values (
    v_org, v_vehicle, v_event_type, v_stage, v_event_date,
    v_odometer, v_counterparty, v_amount, v_amount_kind, v_link_type,
    v_link_id, v_source, v_notes, v_actor
  )
  on conflict do nothing;

  return new;
end;
$function$;

drop trigger if exists vehicle_lifecycle_sync on public.vehicles;
create trigger vehicle_lifecycle_sync
  after insert or update of status on public.vehicles
  for each row execute function private.sync_vehicle_lifecycle_event();

drop trigger if exists repair_order_lifecycle_sync on public.repair_orders;
create trigger repair_order_lifecycle_sync
  after insert or update of status on public.repair_orders
  for each row execute function private.sync_vehicle_lifecycle_event();

drop trigger if exists rental_contract_lifecycle_sync on public.rental_contracts;
create trigger rental_contract_lifecycle_sync
  after insert or update of status on public.rental_contracts
  for each row execute function private.sync_vehicle_lifecycle_event();

drop trigger if exists vehicle_maintenance_lifecycle_sync on public.vehicle_maintenance;
create trigger vehicle_maintenance_lifecycle_sync
  after insert or update of status on public.vehicle_maintenance
  for each row execute function private.sync_vehicle_lifecycle_event();

drop trigger if exists tow_job_lifecycle_sync on public.tow_jobs;
create trigger tow_job_lifecycle_sync
  after insert or update of job_status on public.tow_jobs
  for each row execute function private.sync_vehicle_lifecycle_event();

revoke all on function private.sync_vehicle_lifecycle_event() from public, anon;


-- Migration 20261202081012 fix_vehicle_lifecycle_tow_vin_lookup


create or replace function private.sync_vehicle_lifecycle_event()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $function$
declare
  v_org uuid;
  v_vehicle uuid;
  v_actor uuid := (select auth.uid());
  v_event_type text;
  v_stage text;
  v_event_date date := current_date;
  v_odometer integer;
  v_counterparty text;
  v_amount numeric;
  v_amount_kind text;
  v_link_type text;
  v_link_id uuid;
  v_notes text;
  v_source text;
  v_status text;
  v_old_status text;
  v_vehicle_status text;
  v_match_count integer;
begin
  if v_actor is null then return new; end if;

  v_org := (to_jsonb(new)->>'organization_id')::uuid;
  v_status := coalesce(to_jsonb(new)->>'status', to_jsonb(new)->>'job_status');
  if tg_op = 'UPDATE' then
    v_old_status := coalesce(to_jsonb(old)->>'status', to_jsonb(old)->>'job_status');
    if v_status is not distinct from v_old_status then return new; end if;
  end if;

  if tg_table_name = 'vehicles' then
    v_vehicle := (to_jsonb(new)->>'id')::uuid;
    v_vehicle_status := v_status;
    v_event_type := case when tg_op = 'INSERT' and v_vehicle_status = 'in_stock' then 'inventory_received' else 'status_update' end;
    v_stage := case v_vehicle_status when 'in_stock' then 'inventory' when 'in_repair' then 'service' when 'sold' then 'retail' when 'rented' then 'rental' when 'archived' then 'disposed' else 'inventory' end;
    v_event_date := coalesce((to_jsonb(new)->>'created_at')::timestamptz::date,current_date);
    v_odometer := nullif(to_jsonb(new)->>'mileage','')::integer;
    v_link_type := 'vehicle'; v_link_id := v_vehicle;
    v_notes := case when tg_op='INSERT' then 'Vehicle added to AutoIntel inventory.' else 'Vehicle status changed from '||coalesce(v_old_status,'unknown')||' to '||coalesce(v_status,'unknown')||'.' end;
    v_source := 'auto:vehicles:'||tg_op||':'||coalesce(v_old_status,'none')||'->'||coalesce(v_status,'none');

  elsif tg_table_name = 'repair_orders' then
    v_vehicle := nullif(to_jsonb(new)->>'vehicle_id','')::uuid;
    if v_vehicle is null then return new; end if;
    v_event_type := case when tg_op='INSERT' then 'service_opened' when v_status in ('completed','closed') then 'service_completed' else 'status_update' end;
    v_stage := 'service';
    v_event_date := case when v_event_type='service_completed' then coalesce((to_jsonb(new)->>'completed_at')::timestamptz::date,current_date) else coalesce((to_jsonb(new)->>'opened_at')::timestamptz::date,current_date) end;
    v_link_type := 'repair_order'; v_link_id := (to_jsonb(new)->>'id')::uuid;
    v_notes := 'Repair order '||coalesce(to_jsonb(new)->>'repair_order_number','(unnumbered)')||' · '||coalesce(v_status,'status updated');
    v_source := 'auto:repair_orders:'||tg_op||':'||coalesce(v_old_status,'none')||'->'||coalesce(v_status,'none');

  elsif tg_table_name = 'rental_contracts' then
    v_vehicle := nullif(to_jsonb(new)->>'vehicle_id','')::uuid;
    if v_vehicle is null then return new; end if;
    v_event_type := case when v_status='completed' then 'rental_returned' when v_status='active' then 'rental_started' else 'status_update' end;
    v_stage := 'rental';
    v_event_date := case when v_event_type='rental_returned' then coalesce((to_jsonb(new)->>'returned_at')::timestamptz::date,current_date) else coalesce((to_jsonb(new)->>'start_at')::timestamptz::date,current_date) end;
    v_odometer := case when v_event_type='rental_returned' then nullif(to_jsonb(new)->>'odometer_in','')::integer else nullif(to_jsonb(new)->>'odometer_out','')::integer end;
    v_counterparty := to_jsonb(new)->>'customer_name';
    v_link_type := 'rental_contract'; v_link_id := (to_jsonb(new)->>'id')::uuid;
    v_notes := 'Rental '||coalesce(v_status,'status updated')||' for '||coalesce(v_counterparty,'customer')||'.';
    v_source := 'auto:rental_contracts:'||tg_op||':'||coalesce(v_old_status,'none')||'->'||coalesce(v_status,'none');

  elsif tg_table_name = 'vehicle_maintenance' then
    v_vehicle := nullif(to_jsonb(new)->>'vehicle_id','')::uuid;
    if v_vehicle is null then return new; end if;
    v_event_type := case when v_status='completed' then 'service_completed' when tg_op='INSERT' then 'service_opened' else 'status_update' end;
    v_stage := 'service';
    v_event_date := coalesce((to_jsonb(new)->>'service_date')::date,current_date);
    v_odometer := nullif(to_jsonb(new)->>'mileage','')::integer;
    v_counterparty := to_jsonb(new)->>'vendor';
    if v_status='completed' then v_amount := nullif(to_jsonb(new)->>'cost','')::numeric; v_amount_kind := 'operating_expense'; end if;
    v_link_type := 'maintenance'; v_link_id := (to_jsonb(new)->>'id')::uuid;
    v_notes := coalesce(to_jsonb(new)->>'category','Service')||': '||coalesce(to_jsonb(new)->>'description','');
    v_source := 'auto:vehicle_maintenance:'||tg_op||':'||coalesce(v_old_status,'none')||'->'||coalesce(v_status,'none');

  elsif tg_table_name = 'tow_jobs' then
    if nullif(to_jsonb(new)->>'vehicle_vin','') is null then return new; end if;
    select count(*) into v_match_count from public.vehicles x where x.organization_id=v_org and upper(x.vin)=upper(to_jsonb(new)->>'vehicle_vin');
    if v_match_count <> 1 then return new; end if;
    select x.id,x.status into v_vehicle,v_vehicle_status from public.vehicles x where x.organization_id=v_org and upper(x.vin)=upper(to_jsonb(new)->>'vehicle_vin') limit 1;
    if v_vehicle is null then return new; end if;
    v_stage := case v_vehicle_status when 'in_stock' then 'inventory' when 'in_repair' then 'service' when 'sold' then 'retail' when 'rented' then 'rental' when 'archived' then 'disposed' else 'inventory' end;
    v_event_type := case when tg_op='INSERT' then 'tow_requested' when v_status='completed' then 'tow_completed' else 'tow_status_update' end;
    v_event_date := coalesce((to_jsonb(new)->>'scheduled_at')::timestamptz::date,(to_jsonb(new)->>'created_at')::timestamptz::date,current_date);
    v_counterparty := to_jsonb(new)->>'customer_name';
    v_link_type := 'tow_job'; v_link_id := (to_jsonb(new)->>'id')::uuid;
    v_notes := 'Tow job '||coalesce(to_jsonb(new)->>'job_number','(unnumbered)')||' · '||coalesce(v_status,'status updated')||' · Pickup: '||coalesce(to_jsonb(new)->>'pickup_address','not recorded')||' · Delivery: '||coalesce(to_jsonb(new)->>'delivery_address','not recorded');
    v_source := 'auto:tow_jobs:'||tg_op||':'||coalesce(v_old_status,'none')||'->'||coalesce(v_status,'none');
  else
    return new;
  end if;

  if v_vehicle is null then return new; end if;
  insert into public.vehicle_lifecycle_events (
    organization_id,vehicle_id,event_type,lifecycle_stage,event_date,odometer,counterparty,
    amount,amount_kind,linked_entity_type,linked_entity_id,source,notes,created_by
  ) values (
    v_org,v_vehicle,v_event_type,v_stage,v_event_date,v_odometer,v_counterparty,
    v_amount,v_amount_kind,v_link_type,v_link_id,v_source,v_notes,v_actor
  ) on conflict do nothing;

  return new;
end;
$function$;


-- Migration 20261202081332 vehicle_estimate_lifecycle_handoffs


alter table public.vehicle_lifecycle_events drop constraint if exists vehicle_lifecycle_events_event_type_check;
alter table public.vehicle_lifecycle_events add constraint vehicle_lifecycle_events_event_type_check
 check(event_type in ('auction_acquired','inventory_received','recon_started','recon_completed','retail_listed','retail_sold','service_opened','service_completed','rental_started','rental_returned','wholesale_sold','disposed','transported','status_update','tow_requested','tow_completed','tow_status_update','estimate_created','estimate_status_update'));

create or replace function private.sync_vehicle_estimate_lifecycle_event()
returns trigger language plpgsql security invoker set search_path=''
as $function$
declare
 v_actor uuid := (select auth.uid());
 v_org uuid := new.organization_id;
 v_vehicle uuid := new.vehicle_id;
 v_count integer;
 v_event_type text;
 v_notes text;
 v_source text;
begin
 if v_actor is null then return new; end if;
 if tg_op='UPDATE' and new.status is not distinct from old.status then return new; end if;

 if v_vehicle is null and tg_table_name='repair_estimates' and new.repair_order_id is not null then
  select ro.vehicle_id into v_vehicle from public.repair_orders ro
  where ro.id=new.repair_order_id and ro.organization_id=v_org;
 end if;

 if v_vehicle is null and tg_table_name='collision_estimates' and nullif(new.vin,'') is not null then
  select count(*) into v_count from public.vehicles v
  where v.organization_id=v_org and upper(v.vin)=upper(new.vin);
  if v_count=1 then
   select v.id into v_vehicle from public.vehicles v
   where v.organization_id=v_org and upper(v.vin)=upper(new.vin) limit 1;
  end if;
 end if;

 if v_vehicle is null then return new; end if;
 v_event_type := case when tg_op='INSERT' then 'estimate_created' else 'estimate_status_update' end;
 v_notes := case when tg_table_name='collision_estimates' then
   'Collision estimate '||coalesce(new.estimate_number,'(unnumbered)')||' · '||coalesce(new.estimate_type,'estimate')||' · '||coalesce(new.status,'status unknown')
  else
   'Repair estimate '||coalesce(new.estimate_number,'(unnumbered)')||' · '||coalesce(new.status,'status unknown')
  end;
 v_source := 'auto:'||tg_table_name||':'||tg_op||':'||coalesce(old.status,'none')||'->'||coalesce(new.status,'none');

 insert into public.vehicle_lifecycle_events(
  organization_id,vehicle_id,event_type,lifecycle_stage,event_date,
  linked_entity_type,linked_entity_id,source,notes,created_by
 ) values(
  v_org,v_vehicle,v_event_type,'service',coalesce(new.created_at::date,current_date),
  'estimate',new.id,v_source,v_notes,v_actor
 ) on conflict do nothing;
 return new;
end;
$function$;

drop trigger if exists repair_estimate_lifecycle_sync on public.repair_estimates;
create trigger repair_estimate_lifecycle_sync after insert or update of status on public.repair_estimates
for each row execute function private.sync_vehicle_estimate_lifecycle_event();

drop trigger if exists collision_estimate_lifecycle_sync on public.collision_estimates;
create trigger collision_estimate_lifecycle_sync after insert or update of status on public.collision_estimates
for each row execute function private.sync_vehicle_estimate_lifecycle_event();

revoke all on function private.sync_vehicle_estimate_lifecycle_event() from public,anon;


-- Migration 20261202081428 fix_vehicle_estimate_lifecycle_trigger


create or replace function private.sync_vehicle_estimate_lifecycle_event()
returns trigger language plpgsql security invoker set search_path=''
as $function$
declare
 v_new jsonb := to_jsonb(new);
 v_old jsonb;
 v_actor uuid := (select auth.uid());
 v_org uuid;
 v_vehicle uuid;
 v_count integer;
 v_event_type text;
 v_notes text;
 v_source text;
begin
 if v_actor is null then return new; end if;
 v_org := (v_new->>'organization_id')::uuid;
 if tg_op='UPDATE' then
  v_old := to_jsonb(old);
  if v_new->>'status' is not distinct from v_old->>'status' then return new; end if;
 end if;
 v_vehicle := nullif(v_new->>'vehicle_id','')::uuid;
 if v_vehicle is null and tg_table_name='repair_estimates' and nullif(v_new->>'repair_order_id','') is not null then
  select ro.vehicle_id into v_vehicle from public.repair_orders ro
  where ro.id=(v_new->>'repair_order_id')::uuid and ro.organization_id=v_org;
 end if;
 if v_vehicle is null and tg_table_name='collision_estimates' and nullif(v_new->>'vin','') is not null then
  select count(*) into v_count from public.vehicles v where v.organization_id=v_org and upper(v.vin)=upper(v_new->>'vin');
  if v_count=1 then
   select v.id into v_vehicle from public.vehicles v where v.organization_id=v_org and upper(v.vin)=upper(v_new->>'vin') limit 1;
  end if;
 end if;
 if v_vehicle is null then return new; end if;
 v_event_type := case when tg_op='INSERT' then 'estimate_created' else 'estimate_status_update' end;
 v_notes := case when tg_table_name='collision_estimates'
  then 'Collision estimate '||coalesce(v_new->>'estimate_number','(unnumbered)')||' · '||coalesce(v_new->>'estimate_type','estimate')||' · '||coalesce(v_new->>'status','status unknown')
  else 'Repair estimate '||coalesce(v_new->>'estimate_number','(unnumbered)')||' · '||coalesce(v_new->>'status','status unknown') end;
 v_source := 'auto:'||tg_table_name||':'||tg_op||':'||coalesce(v_old->>'status','none')||'->'||coalesce(v_new->>'status','none');
 insert into public.vehicle_lifecycle_events(organization_id,vehicle_id,event_type,lifecycle_stage,event_date,linked_entity_type,linked_entity_id,source,notes,created_by)
 values(v_org,v_vehicle,v_event_type,'service',coalesce((v_new->>'created_at')::timestamptz::date,current_date),'estimate',(v_new->>'id')::uuid,v_source,v_notes,v_actor)
 on conflict do nothing;
 return new;
end;
$function$;


-- Migration 20261202081921 vehicle_acquisition_sales_center


create table if not exists public.vehicle_deal_records (
 id uuid primary key default gen_random_uuid(),
 organization_id uuid not null references public.organizations(id) on delete cascade,
 vehicle_id uuid not null,
 acquisition_method text not null default 'auction' check (acquisition_method in ('auction','dealer','private','trade_in','other')),
 auction_name text,
 auction_lot_number text,
 seller_name text,
 purchased_at date,
 purchase_odometer integer check (purchase_odometer is null or purchase_odometer >= 0),
 sale_channel text check (sale_channel is null or sale_channel in ('retail','wholesale','auction','private','other')),
 buyer_name text,
 sold_at date,
 sale_odometer integer check (sale_odometer is null or sale_odometer >= 0),
 notes text,
 created_by uuid not null default auth.uid() references auth.users(id),
 updated_by uuid not null default auth.uid() references auth.users(id),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 constraint vehicle_deal_records_vehicle_org_fk foreign key (vehicle_id,organization_id) references public.vehicles(id,organization_id) on delete restrict,
 constraint vehicle_deal_records_org_vehicle_unique unique (organization_id,vehicle_id),
 constraint vehicle_deal_records_purchase_sale_date_check check (sold_at is null or purchased_at is null or sold_at >= purchased_at)
);

alter table public.financial_transactions
 add constraint financial_transactions_vehicle_org_fk
 foreign key (vehicle_id,organization_id) references public.vehicles(id,organization_id) on delete restrict;

alter table public.vehicle_lifecycle_events drop constraint if exists vehicle_lifecycle_events_event_type_check;
alter table public.vehicle_lifecycle_events add constraint vehicle_lifecycle_events_event_type_check
 check (event_type in ('auction_acquired','inventory_received','recon_started','recon_completed','retail_listed','retail_sold','service_opened','service_completed','rental_started','rental_returned','wholesale_sold','disposed','transported','status_update','tow_requested','tow_completed','tow_status_update','estimate_created','estimate_status_update','financial_transaction_posted'));
alter table public.vehicle_lifecycle_events drop constraint if exists vehicle_lifecycle_events_linked_entity_type_check;
alter table public.vehicle_lifecycle_events add constraint vehicle_lifecycle_events_linked_entity_type_check
 check (linked_entity_type is null or linked_entity_type in ('vehicle','repair_order','rental_contract','tow_job','maintenance','estimate','sale','purchase_order','financial_transaction','other'));

create index if not exists vehicle_deal_records_org_purchase_idx on public.vehicle_deal_records(organization_id,purchased_at desc);
create index if not exists vehicle_deal_records_org_sale_idx on public.vehicle_deal_records(organization_id,sold_at desc);

alter table public.vehicle_deal_records enable row level security;
drop policy if exists "Organization members view vehicle deal records" on public.vehicle_deal_records;
create policy "Organization members view vehicle deal records" on public.vehicle_deal_records
 for select to authenticated using (exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_deal_records.organization_id and m.user_id=(select auth.uid())));
drop policy if exists "Owners and admins create vehicle deal records" on public.vehicle_deal_records;
create policy "Owners and admins create vehicle deal records" on public.vehicle_deal_records
 for insert to authenticated with check (
  created_by=(select auth.uid()) and updated_by=(select auth.uid())
  and exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_deal_records.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin'))
 );
drop policy if exists "Owners and admins update vehicle deal records" on public.vehicle_deal_records;
create policy "Owners and admins update vehicle deal records" on public.vehicle_deal_records
 for update to authenticated using (
  exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_deal_records.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin'))
 ) with check (
  updated_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_deal_records.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin'))
 );
grant select,insert,update on public.vehicle_deal_records to authenticated;
revoke delete on public.vehicle_deal_records from anon,authenticated;

create or replace function private.sync_vehicle_deal_record_lifecycle_event()
returns trigger language plpgsql security invoker set search_path=''
as $function$
declare
 v_actor uuid := (select auth.uid());
 v_event text;
 v_stage text;
 v_date date;
 v_source text;
 v_notes text;
begin
 if v_actor is null then return new; end if;
 if new.purchased_at is not null and (tg_op='INSERT' or new.purchased_at is distinct from old.purchased_at or new.acquisition_method is distinct from old.acquisition_method) then
  v_event := case when new.acquisition_method='auction' then 'auction_acquired' else 'inventory_received' end;
  v_source := 'auto:vehicle_deal_records:purchase:'||new.id::text||':'||new.purchased_at::text;
  v_notes := 'Acquisition details recorded · Method: '||replace(new.acquisition_method,'_',' ')||coalesce(' · Seller: '||new.seller_name,'')||coalesce(' · Auction: '||new.auction_name,'')||coalesce(' · Lot: '||new.auction_lot_number,'');
  insert into public.vehicle_lifecycle_events(organization_id,vehicle_id,event_type,lifecycle_stage,event_date,odometer,counterparty,linked_entity_type,linked_entity_id,source,notes,created_by)
  values(new.organization_id,new.vehicle_id,v_event,'acquisition',new.purchased_at,new.purchase_odometer,new.seller_name,'other',new.id,v_source,v_notes,v_actor)
  on conflict do nothing;
 end if;
 if new.sold_at is not null and (tg_op='INSERT' or new.sold_at is distinct from old.sold_at or new.sale_channel is distinct from old.sale_channel) then
  v_event := case when new.sale_channel in ('wholesale','auction') then 'wholesale_sold' else 'retail_sold' end;
  v_stage := case when v_event='wholesale_sold' then 'wholesale' else 'retail' end;
  v_source := 'auto:vehicle_deal_records:sale:'||new.id::text||':'||new.sold_at::text;
  v_notes := 'Disposition details recorded · Channel: '||coalesce(replace(new.sale_channel,'_',' '),'not specified')||coalesce(' · Buyer: '||new.buyer_name,'');
  insert into public.vehicle_lifecycle_events(organization_id,vehicle_id,event_type,lifecycle_stage,event_date,odometer,counterparty,linked_entity_type,linked_entity_id,source,notes,created_by)
  values(new.organization_id,new.vehicle_id,v_event,v_stage,new.sold_at,new.sale_odometer,new.buyer_name,'other',new.id,v_source,v_notes,v_actor)
  on conflict do nothing;
 end if;
 return new;
end;
$function$;

create or replace function private.sync_vehicle_financial_transaction_lifecycle_event()
returns trigger language plpgsql security invoker set search_path=''
as $function$
declare
 v_actor uuid := (select auth.uid());
 v_stage text;
 v_notes text;
begin
 if v_actor is null or new.status<>'posted' or new.vehicle_id is null then return new; end if;
 v_stage := case
  when new.category in ('vehicle_purchase_price','auction_buyer_fee','auction_service_fee','transportation') then 'acquisition'
  when new.category in ('reconditioning','parts','inspection','detailing','repair') then 'reconditioning'
  when new.direction='income' then 'retail'
  else 'inventory' end;
 v_notes := initcap(replace(new.direction,'_',' '))||' posted · '||new.category||' · '||new.description||' · $'||to_char(new.amount,'FM999,999,990.00');
 insert into public.vehicle_lifecycle_events(organization_id,vehicle_id,event_type,lifecycle_stage,event_date,linked_entity_type,linked_entity_id,source,notes,created_by)
 values(new.organization_id,new.vehicle_id,'financial_transaction_posted',v_stage,new.transaction_date,'financial_transaction',new.id,'auto:financial_transactions:posted:'||new.id::text,v_notes,v_actor)
 on conflict do nothing;
 return new;
end;
$function$;

drop trigger if exists vehicle_deal_record_lifecycle_sync on public.vehicle_deal_records;
create trigger vehicle_deal_record_lifecycle_sync after insert or update of purchased_at,acquisition_method,sold_at,sale_channel on public.vehicle_deal_records
 for each row execute function private.sync_vehicle_deal_record_lifecycle_event();
drop trigger if exists financial_transaction_vehicle_lifecycle_sync on public.financial_transactions;
create trigger financial_transaction_vehicle_lifecycle_sync after insert on public.financial_transactions
 for each row execute function private.sync_vehicle_financial_transaction_lifecycle_event();

revoke all on function private.sync_vehicle_deal_record_lifecycle_event() from public,anon;
revoke all on function private.sync_vehicle_financial_transaction_lifecycle_event() from public,anon;

