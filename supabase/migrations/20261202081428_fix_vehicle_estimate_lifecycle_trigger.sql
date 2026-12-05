
create or replace function private.sync_vehicle_estimate_lifecycle_event()
returns trigger language plpgsql security invoker set search_path=''
as $function$
declare
 v_new jsonb := to_jsonb(new); v_old jsonb; v_actor uuid := (select auth.uid());
 v_org uuid; v_vehicle uuid; v_count integer; v_event_type text; v_notes text; v_source text;
begin
 if v_actor is null then return new; end if;
 v_org := (v_new->>'organization_id')::uuid;
 if tg_op='UPDATE' then
  v_old := to_jsonb(old);
  if v_new->>'status' is not distinct from v_old->>'status' then return new; end if;
 end if;
 v_vehicle := nullif(v_new->>'vehicle_id','')::uuid;
 if v_vehicle is null and tg_table_name='repair_estimates' and nullif(v_new->>'repair_order_id','') is not null then
  select ro.vehicle_id into v_vehicle from public.repair_orders ro where ro.id=(v_new->>'repair_order_id')::uuid and ro.organization_id=v_org;
 end if;
 if v_vehicle is null and tg_table_name='collision_estimates' and nullif(v_new->>'vin','') is not null then
  select count(*) into v_count from public.vehicles v where v.organization_id=v_org and upper(v.vin)=upper(v_new->>'vin');
  if v_count=1 then select v.id into v_vehicle from public.vehicles v where v.organization_id=v_org and upper(v.vin)=upper(v_new->>'vin') limit 1; end if;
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
