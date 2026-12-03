-- READ-ONLY function definitions from production catalog.
-- Includes public/private function source. Review ownership, ACLs, and dependencies before applying.

-- private.sync_vehicle_financial_transaction_lifecycle_event()
CREATE OR REPLACE FUNCTION private.sync_vehicle_financial_transaction_lifecycle_event()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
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


-- private.sync_vehicle_inspection_lifecycle_event()
CREATE OR REPLACE FUNCTION private.sync_vehicle_inspection_lifecycle_event()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare v_actor uuid := (select auth.uid()); v_event text; v_date date;
begin
 if v_actor is null then return new; end if;
 if tg_op='INSERT' then
  v_event:=case when new.status='completed' then 'inspection_completed' else 'inspection_created' end;
  v_date:=coalesce(new.completed_at::date,new.inspection_date);
 elsif old.status is distinct from new.status and new.status='completed' then
  v_event:='inspection_completed'; v_date:=coalesce(new.completed_at::date,new.inspection_date);
 else return new;
 end if;
 insert into public.vehicle_lifecycle_events(organization_id,vehicle_id,event_type,lifecycle_stage,event_date,odometer,linked_entity_type,linked_entity_id,source,notes,created_by)
 values(new.organization_id,new.vehicle_id,v_event,'service',v_date,new.odometer,'vehicle_inspection',new.id,'auto:vehicle_inspections:'||new.id::text||':'||v_event,
 'Vehicle inspection · Type: '||replace(new.inspection_type,'_',' ')||' · Condition: '||new.overall_condition||coalesce(' · Damage: '||new.damage_summary,''),v_actor)
 on conflict do nothing;
 return new;
end;
$function$;


-- private.sync_vehicle_lifecycle_event()
CREATE OR REPLACE FUNCTION private.sync_vehicle_lifecycle_event()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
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


-- public.apply_po_receipt_to_inventory()
CREATE OR REPLACE FUNCTION public.apply_po_receipt_to_inventory()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
declare delta numeric(12,2); v_notes text;
begin
  delta := new.received_quantity - old.received_quantity;
  if delta > 0 and new.inventory_item_id is not null then
    perform set_config('app.stock_movement_operation','po_receipt',true);
    update public.parts_inventory set on_hand=on_hand+delta,updated_at=now()
      where id=new.inventory_item_id and organization_id=new.organization_id;
    v_notes:=nullif(current_setting('app.parts_receipt_notes',true),'');
    insert into public.parts_inventory_movements(organization_id,inventory_item_id,purchase_order_line_id,movement_type,quantity_delta,unit_cost,notes,created_by)
    values(new.organization_id,new.inventory_item_id,new.id,'purchase_receipt',delta,new.unit_cost,coalesce(v_notes,'Received against purchase order'),auth.uid());
  end if;
  return new;
end; $function$;


-- public.create_parts_purchase_order(p_organization_id uuid, p_po_number text, p_vendor_name text, p_expected_date date, p_branch_id uuid, p_tax_amount numeric, p_notes text, p_lines jsonb)
CREATE OR REPLACE FUNCTION public.create_parts_purchase_order(p_organization_id uuid, p_po_number text, p_vendor_name text, p_expected_date date, p_branch_id uuid, p_tax_amount numeric, p_notes text, p_lines jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
declare v_user uuid:=auth.uid(); v_org uuid:=p_organization_id; v_po uuid; v_subtotal numeric; v_line jsonb; v_item record;
  v_qty numeric; v_cost numeric;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if length(btrim(coalesce(p_po_number,'')))=0 or length(btrim(coalesce(p_vendor_name,'')))=0 then raise exception 'PO number and vendor are required'; end if;
  if p_tax_amount is null or p_tax_amount<0 or p_tax_amount::text in ('NaN','Infinity','-Infinity') then raise exception 'Tax amount must be finite and nonnegative'; end if;
  if jsonb_typeof(p_lines)<>'array' or jsonb_array_length(p_lines)=0 then raise exception 'At least one purchase order line is required'; end if;
  if not exists(select 1 from public.organization_memberships m where m.organization_id=v_org and m.user_id=v_user and m.role in ('owner','admin')) then raise exception 'Workspace owner or admin access required'; end if;
  if p_branch_id is not null and not exists(select 1 from public.organization_branches b where b.id=p_branch_id and b.organization_id=v_org and b.is_active) then raise exception 'Select an active branch in this workspace'; end if;
  v_subtotal:=0;
  for v_line in select * from jsonb_array_elements(p_lines) loop
    v_qty:=nullif(v_line->>'quantity','')::numeric; v_cost:=nullif(v_line->>'unit_cost','')::numeric;
    if v_qty is null or v_qty<=0 or v_qty::text in ('NaN','Infinity','-Infinity') or v_cost is null or v_cost<0 or v_cost::text in ('NaN','Infinity','-Infinity') then
      raise exception 'Every PO line needs finite positive quantity and finite nonnegative unit cost';
    end if;
    select id,part_number,description,branch_id into v_item from public.parts_inventory
      where id=(v_line->>'inventory_item_id')::uuid and organization_id=v_org and is_active for share;
    if v_item.id is null then raise exception 'A selected inventory item is unavailable'; end if;
    if v_item.branch_id is distinct from p_branch_id then raise exception 'PO branch must match each linked inventory item branch'; end if;
    v_subtotal:=v_subtotal+(v_qty*v_cost);
  end loop;
  insert into public.purchase_orders(organization_id,branch_id,po_number,vendor_name,order_date,expected_date,status,subtotal,tax_amount,notes,requested_by,created_by)
  values(v_org,p_branch_id,btrim(p_po_number),btrim(p_vendor_name),current_date,p_expected_date,'draft',v_subtotal,p_tax_amount,nullif(btrim(p_notes),''),v_user,v_user)
  returning id into v_po;
  for v_line in select * from jsonb_array_elements(p_lines) loop
    select id,part_number,description into v_item from public.parts_inventory
      where id=(v_line->>'inventory_item_id')::uuid and organization_id=v_org and is_active;
    insert into public.purchase_order_lines(organization_id,purchase_order_id,inventory_item_id,part_number,description,quantity,unit_cost,created_by)
    values(v_org,v_po,v_item.id,v_item.part_number,coalesce(nullif(btrim(v_line->>'description'),''),v_item.description),
      (v_line->>'quantity')::numeric,(v_line->>'unit_cost')::numeric,v_user);
  end loop;
  return v_po;
end; $function$;


-- public.employee_clock_in(p_organization_id uuid, p_branch_id uuid, p_department text)
CREATE OR REPLACE FUNCTION public.employee_clock_in(p_organization_id uuid, p_branch_id uuid DEFAULT NULL::uuid, p_department text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
declare v_user uuid := auth.uid(); v_id uuid;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if not exists(select 1 from public.organization_memberships m where m.organization_id=p_organization_id and m.user_id=v_user) then
    raise exception 'You are not a member of this workspace';
  end if;
  if p_branch_id is not null and not exists(
    select 1 from public.organization_branches b
    where b.id=p_branch_id and b.organization_id=p_organization_id and b.is_active
      and exists(select 1 from public.organization_branch_memberships bm
        where bm.organization_id=p_organization_id and bm.branch_id=p_branch_id and bm.user_id=v_user
          and (coalesce(bm.department,'general')='general'
            or bm.department=nullif(btrim(p_department),'')
            or (bm.department='towing' and p_department='tow')
            or (bm.department='transportation' and p_department='transport')))
  ) and not exists(select 1 from public.organization_memberships m
      where m.organization_id=p_organization_id and m.user_id=v_user and m.role in ('owner','admin')) then
    raise exception 'You are not assigned to this active branch and department';
  end if;
  insert into public.employee_time_entries(organization_id,user_id,branch_id,department)
  values(p_organization_id,v_user,p_branch_id,nullif(btrim(p_department),''))
  returning id into v_id;
  return v_id;
end; $function$;


-- public.employee_clock_out(p_time_entry_id uuid)
CREATE OR REPLACE FUNCTION public.employee_clock_out(p_time_entry_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
declare v_user uuid := auth.uid(); v_org uuid;
begin
  select organization_id into v_org from public.employee_time_entries
    where id=p_time_entry_id and user_id=v_user and clocked_out_at is null for update;
  if v_org is null then raise exception 'No active shift found'; end if;
  perform set_config('app.time_operation','clock_out',true);
  update public.employee_time_breaks set ended_at=clock_timestamp()
    where time_entry_id=p_time_entry_id and ended_at is null;
  update public.employee_time_entries set clocked_out_at=clock_timestamp() where id=p_time_entry_id;
end; $function$;


-- public.employee_end_break(p_time_entry_id uuid)
CREATE OR REPLACE FUNCTION public.employee_end_break(p_time_entry_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
declare v_user uuid := auth.uid(); v_org uuid; v_break uuid;
begin
  select organization_id into v_org from public.employee_time_entries
    where id=p_time_entry_id and user_id=v_user and clocked_out_at is null for update;
  if v_org is null then raise exception 'No active shift found'; end if;
  update public.employee_time_breaks set ended_at=clock_timestamp()
    where time_entry_id=p_time_entry_id and ended_at is null returning id into v_break;
  if v_break is null then raise exception 'No active break found'; end if;
end; $function$;

