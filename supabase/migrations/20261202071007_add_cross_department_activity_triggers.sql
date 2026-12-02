-- Automatically append cross-department activity events when core records are created.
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
  if tg_table_name = 'customers' then v_customer := (v->>'id')::uuid;
  else v_customer := nullif(v->>'customer_id','')::uuid; end if;
  if tg_table_name = 'vehicles' then v_vehicle := (v->>'id')::uuid;
  else v_vehicle := nullif(v->>'vehicle_id','')::uuid; end if;
  if v_vehicle is null and tg_table_name = 'tow_jobs' and nullif(v->>'vehicle_vin','') is not null then
    select x.id into v_vehicle from public.vehicles x
    where x.organization_id=v_org and upper(x.vin)=upper(v->>'vehicle_vin') limit 1;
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
    'status',v->>'status','job_status',v->>'job_status',
    'estimate_number',v->>'estimate_number','repair_order_number',v->>'repair_order_number',
    'grand_total',v->>'grand_total','vin',coalesce(v->>'vin',v->>'vehicle_vin')
  ));
  insert into public.activity_events (
    organization_id,customer_id,vehicle_id,event_type,source_module,entity_type,entity_id,summary,details,actor_user_id
  ) values (
    v_org,v_customer,v_vehicle,tg_table_name || '_created',tg_argv[0],tg_table_name,(v->>'id')::uuid,
    v_summary,v_details,(select auth.uid())
  );
  return new;
end;
$$;
drop trigger if exists activity_customer_created on public.customers;
create trigger activity_customer_created after insert on public.customers for each row execute function private.record_activity_event('crm');
drop trigger if exists activity_vehicle_created on public.vehicles;
create trigger activity_vehicle_created after insert on public.vehicles for each row execute function private.record_activity_event('dealer');
drop trigger if exists activity_repair_order_created on public.repair_orders;
create trigger activity_repair_order_created after insert on public.repair_orders for each row execute function private.record_activity_event('service');
drop trigger if exists activity_repair_estimate_created on public.repair_estimates;
create trigger activity_repair_estimate_created after insert on public.repair_estimates for each row execute function private.record_activity_event('service');
drop trigger if exists activity_collision_estimate_created on public.collision_estimates;
create trigger activity_collision_estimate_created after insert on public.collision_estimates for each row execute function private.record_activity_event('collision');
drop trigger if exists activity_rental_contract_created on public.rental_contracts;
create trigger activity_rental_contract_created after insert on public.rental_contracts for each row execute function private.record_activity_event('rental');
drop trigger if exists activity_tow_job_created on public.tow_jobs;
create trigger activity_tow_job_created after insert on public.tow_jobs for each row execute function private.record_activity_event('tow');
