-- READ-ONLY function definitions from production catalog.
-- Includes public/private function source. Review ownership, ACLs, and dependencies before applying.

-- private.is_org_admin(p_organization_id uuid)
CREATE OR REPLACE FUNCTION private.is_org_admin(p_organization_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$ select exists(select 1 from public.organization_memberships m where m.organization_id=p_organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')); $function$;


-- private.is_org_creator_for_membership(p_organization_id uuid)
CREATE OR REPLACE FUNCTION private.is_org_creator_for_membership(p_organization_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (
    select 1 from public.organizations o
    where o.id = p_organization_id
      and o.created_by = (select auth.uid())
  );
$function$;


-- private.is_org_owner(p_organization_id uuid)
CREATE OR REPLACE FUNCTION private.is_org_owner(p_organization_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$ select exists(select 1 from public.organization_memberships m where m.organization_id=p_organization_id and m.user_id=(select auth.uid()) and m.role='owner'); $function$;


-- private.is_platform_admin()
CREATE OR REPLACE FUNCTION private.is_platform_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$ select exists(select 1 from public.platform_admins p where p.user_id=(select auth.uid())); $function$;


-- private.record_activity_event()
CREATE OR REPLACE FUNCTION private.record_activity_event()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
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
$function$;


-- private.sync_vehicle_appraisal_lifecycle_event()
CREATE OR REPLACE FUNCTION private.sync_vehicle_appraisal_lifecycle_event()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare v_actor uuid := (select auth.uid());
begin
 if v_actor is null then return new; end if;
 insert into public.vehicle_lifecycle_events(organization_id,vehicle_id,event_type,lifecycle_stage,event_date,odometer,linked_entity_type,linked_entity_id,source,notes,created_by)
 values(new.organization_id,new.vehicle_id,'appraisal_created','acquisition',new.appraisal_date,new.odometer,'vehicle_appraisal',new.id,'auto:vehicle_appraisals:'||new.id::text,
 'Appraisal recorded · Source: '||replace(new.valuation_source,'_',' ')||' · Exit channel: '||new.exit_channel,new.created_by)
 on conflict do nothing;
 return new;
end;
$function$;


-- private.sync_vehicle_deal_record_lifecycle_event()
CREATE OR REPLACE FUNCTION private.sync_vehicle_deal_record_lifecycle_event()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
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


-- private.sync_vehicle_estimate_lifecycle_event()
CREATE OR REPLACE FUNCTION private.sync_vehicle_estimate_lifecycle_event()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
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

