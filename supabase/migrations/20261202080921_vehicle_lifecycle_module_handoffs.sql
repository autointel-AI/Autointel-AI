
alter table public.vehicle_lifecycle_events drop constraint if exists vehicle_lifecycle_events_event_type_check;
alter table public.vehicle_lifecycle_events add constraint vehicle_lifecycle_events_event_type_check
  check (event_type in ('auction_acquired','inventory_received','recon_started','recon_completed','retail_listed','retail_sold','service_opened','service_completed','rental_started','rental_returned','wholesale_sold','disposed','transported','status_update','tow_requested','tow_completed','tow_status_update'));
alter table public.vehicle_lifecycle_events drop constraint if exists vehicle_lifecycle_events_linked_entity_type_check;
alter table public.vehicle_lifecycle_events add constraint vehicle_lifecycle_events_linked_entity_type_check
  check (linked_entity_type is null or linked_entity_type in ('vehicle','repair_order','rental_contract','tow_job','maintenance','estimate','sale','purchase_order','other'));
drop policy if exists "Authorized staff add vehicle lifecycle events" on public.vehicle_lifecycle_events;
create policy "Organization members add vehicle lifecycle events" on public.vehicle_lifecycle_events for insert to authenticated
with check (created_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_lifecycle_events.organization_id and m.user_id=(select auth.uid())));
create unique index if not exists vehicle_lifecycle_auto_event_dedupe_idx on public.vehicle_lifecycle_events(linked_entity_type,linked_entity_id,event_type,event_date,source) where linked_entity_id is not null and source like 'auto:%';
-- Trigger function and triggers are installed by this migration. It records only source workflow events; it never posts accounting transactions.
create or replace function private.sync_vehicle_lifecycle_event()
returns trigger language plpgsql security invoker set search_path=''
as $function$
declare
 v_org uuid; v_vehicle uuid; v_actor uuid := (select auth.uid()); v_event_type text; v_stage text;
 v_event_date date := current_date; v_odometer integer; v_counterparty text; v_amount numeric;
 v_amount_kind text; v_link_type text; v_link_id uuid; v_notes text; v_source text;
 v_status text; v_old_status text; v_vehicle_status text; v_match_count integer;
begin
 if v_actor is null then return new; end if;
 v_org := (to_jsonb(new)->>'organization_id')::uuid;
 v_status := coalesce(to_jsonb(new)->>'status',to_jsonb(new)->>'job_status');
 if tg_op='UPDATE' then
  v_old_status := coalesce(to_jsonb(old)->>'status',to_jsonb(old)->>'job_status');
  if v_status is not distinct from v_old_status then return new; end if;
 end if;
 if tg_table_name='vehicles' then
  v_vehicle := (to_jsonb(new)->>'id')::uuid; v_vehicle_status := v_status;
  v_event_type := case when tg_op='INSERT' and v_vehicle_status='in_stock' then 'inventory_received' else 'status_update' end;
  v_stage := case v_vehicle_status when 'in_stock' then 'inventory' when 'in_repair' then 'service' when 'sold' then 'retail' when 'rented' then 'rental' when 'archived' then 'disposed' else 'inventory' end;
  v_event_date := coalesce((to_jsonb(new)->>'created_at')::timestamptz::date,current_date);
  v_odometer := nullif(to_jsonb(new)->>'mileage','')::integer; v_link_type := 'vehicle'; v_link_id := v_vehicle;
  v_notes := case when tg_op='INSERT' then 'Vehicle added to AutoIntel inventory.' else 'Vehicle status changed from '||coalesce(v_old_status,'unknown')||' to '||coalesce(v_status,'unknown')||'.' end;
  v_source := 'auto:vehicles:'||tg_op||':'||coalesce(v_old_status,'none')||'->'||coalesce(v_status,'none');
 elsif tg_table_name='repair_orders' then
  v_vehicle := nullif(to_jsonb(new)->>'vehicle_id','')::uuid; if v_vehicle is null then return new; end if;
  v_event_type := case when tg_op='INSERT' then 'service_opened' when v_status in ('completed','closed') then 'service_completed' else 'status_update' end;
  v_stage := 'service';
  v_event_date := case when v_event_type='service_completed' then coalesce((to_jsonb(new)->>'completed_at')::timestamptz::date,current_date) else coalesce((to_jsonb(new)->>'opened_at')::timestamptz::date,current_date) end;
  v_link_type := 'repair_order'; v_link_id := (to_jsonb(new)->>'id')::uuid;
  v_notes := 'Repair order '||coalesce(to_jsonb(new)->>'repair_order_number','(unnumbered)')||' · '||coalesce(v_status,'status updated');
  v_source := 'auto:repair_orders:'||tg_op||':'||coalesce(v_old_status,'none')||'->'||coalesce(v_status,'none');
 elsif tg_table_name='rental_contracts' then
  v_vehicle := nullif(to_jsonb(new)->>'vehicle_id','')::uuid; if v_vehicle is null then return new; end if;
  v_event_type := case when v_status='completed' then 'rental_returned' when v_status='active' then 'rental_started' else 'status_update' end;
  v_stage := 'rental';
  v_event_date := case when v_event_type='rental_returned' then coalesce((to_jsonb(new)->>'returned_at')::timestamptz::date,current_date) else coalesce((to_jsonb(new)->>'start_at')::timestamptz::date,current_date) end;
  v_odometer := case when v_event_type='rental_returned' then nullif(to_jsonb(new)->>'odometer_in','')::integer else nullif(to_jsonb(new)->>'odometer_out','')::integer end;
  v_counterparty := to_jsonb(new)->>'customer_name'; v_link_type := 'rental_contract'; v_link_id := (to_jsonb(new)->>'id')::uuid;
  v_notes := 'Rental '||coalesce(v_status,'status updated')||' for '||coalesce(v_counterparty,'customer')||'.';
  v_source := 'auto:rental_contracts:'||tg_op||':'||coalesce(v_old_status,'none')||'->'||coalesce(v_status,'none');
 elsif tg_table_name='vehicle_maintenance' then
  v_vehicle := nullif(to_jsonb(new)->>'vehicle_id','')::uuid; if v_vehicle is null then return new; end if;
  v_event_type := case when v_status='completed' then 'service_completed' when tg_op='INSERT' then 'service_opened' else 'status_update' end;
  v_stage := 'service'; v_event_date := coalesce((to_jsonb(new)->>'service_date')::date,current_date);
  v_odometer := nullif(to_jsonb(new)->>'mileage','')::integer; v_counterparty := to_jsonb(new)->>'vendor';
  if v_status='completed' then v_amount := nullif(to_jsonb(new)->>'cost','')::numeric; v_amount_kind := 'operating_expense'; end if;
  v_link_type := 'maintenance'; v_link_id := (to_jsonb(new)->>'id')::uuid;
  v_notes := coalesce(to_jsonb(new)->>'category','Service')||': '||coalesce(to_jsonb(new)->>'description','');
  v_source := 'auto:vehicle_maintenance:'||tg_op||':'||coalesce(v_old_status,'none')||'->'||coalesce(v_status,'none');
 elsif tg_table_name='tow_jobs' then
  if nullif(to_jsonb(new)->>'vehicle_vin','') is null then return new; end if;
  select count(*) into v_match_count from public.vehicles x where x.organization_id=v_org and upper(x.vin)=upper(to_jsonb(new)->>'vehicle_vin');
  if v_match_count<>1 then return new; end if;
  select x.id,x.status into v_vehicle,v_vehicle_status from public.vehicles x where x.organization_id=v_org and upper(x.vin)=upper(to_jsonb(new)->>'vehicle_vin') limit 1;
  if v_vehicle is null then return new; end if;
  v_stage := case v_vehicle_status when 'in_stock' then 'inventory' when 'in_repair' then 'service' when 'sold' then 'retail' when 'rented' then 'rental' when 'archived' then 'disposed' else 'inventory' end;
  v_event_type := case when tg_op='INSERT' then 'tow_requested' when v_status='completed' then 'tow_completed' else 'tow_status_update' end;
  v_event_date := coalesce((to_jsonb(new)->>'scheduled_at')::timestamptz::date,(to_jsonb(new)->>'created_at')::timestamptz::date,current_date);
  v_counterparty := to_jsonb(new)->>'customer_name'; v_link_type := 'tow_job'; v_link_id := (to_jsonb(new)->>'id')::uuid;
  v_notes := 'Tow job '||coalesce(to_jsonb(new)->>'job_number','(unnumbered)')||' · '||coalesce(v_status,'status updated')||' · Pickup: '||coalesce(to_jsonb(new)->>'pickup_address','not recorded')||' · Delivery: '||coalesce(to_jsonb(new)->>'delivery_address','not recorded');
  v_source := 'auto:tow_jobs:'||tg_op||':'||coalesce(v_old_status,'none')||'->'||coalesce(v_status,'none');
 else return new;
 end if;
 if v_vehicle is null then return new; end if;
 insert into public.vehicle_lifecycle_events(organization_id,vehicle_id,event_type,lifecycle_stage,event_date,odometer,counterparty,amount,amount_kind,linked_entity_type,linked_entity_id,source,notes,created_by)
 values(v_org,v_vehicle,v_event_type,v_stage,v_event_date,v_odometer,v_counterparty,v_amount,v_amount_kind,v_link_type,v_link_id,v_source,v_notes,v_actor)
 on conflict do nothing;
 return new;
end;
$function$;
drop trigger if exists vehicle_lifecycle_sync on public.vehicles;
create trigger vehicle_lifecycle_sync after insert or update of status on public.vehicles for each row execute function private.sync_vehicle_lifecycle_event();
drop trigger if exists repair_order_lifecycle_sync on public.repair_orders;
create trigger repair_order_lifecycle_sync after insert or update of status on public.repair_orders for each row execute function private.sync_vehicle_lifecycle_event();
drop trigger if exists rental_contract_lifecycle_sync on public.rental_contracts;
create trigger rental_contract_lifecycle_sync after insert or update of status on public.rental_contracts for each row execute function private.sync_vehicle_lifecycle_event();
drop trigger if exists vehicle_maintenance_lifecycle_sync on public.vehicle_maintenance;
create trigger vehicle_maintenance_lifecycle_sync after insert or update of status on public.vehicle_maintenance for each row execute function private.sync_vehicle_lifecycle_event();
drop trigger if exists tow_job_lifecycle_sync on public.tow_jobs;
create trigger tow_job_lifecycle_sync after insert or update of job_status on public.tow_jobs for each row execute function private.sync_vehicle_lifecycle_event();
revoke all on function private.sync_vehicle_lifecycle_event() from public,anon;
