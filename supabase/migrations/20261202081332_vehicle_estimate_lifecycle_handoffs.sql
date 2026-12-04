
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
