-- READ-ONLY function definitions from production catalog.
-- Includes public/private function source. Review ownership, ACLs, and dependencies before applying.

-- public.receive_purchase_order_stock(p_line_id uuid, p_quantity numeric)
CREATE OR REPLACE FUNCTION public.receive_purchase_order_stock(p_line_id uuid, p_quantity numeric)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_user_id uuid := auth.uid();
  v_line public.purchase_order_lines%rowtype;
  v_order public.purchase_orders%rowtype;
  v_item public.parts_inventory%rowtype;
  v_new_received numeric;
  v_new_on_hand numeric;
  v_all_received boolean;
begin
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;

  if p_quantity is null or p_quantity <= 0 then
    raise exception 'Received quantity must be greater than zero';
  end if;

  select *
    into v_line
    from public.purchase_order_lines
   where id = p_line_id
   for update;

  if not found then
    raise exception 'Purchase-order line not found';
  end if;

  if not exists (
    select 1
      from public.organization_memberships m
     where m.organization_id = v_line.organization_id
       and m.user_id = v_user_id
       and m.role in ('owner', 'admin')
  ) then
    raise exception 'Owner or admin access is required';
  end if;

  select *
    into v_order
    from public.purchase_orders
   where id = v_line.purchase_order_id
     and organization_id = v_line.organization_id
   for update;

  if not found then
    raise exception 'Purchase order not found';
  end if;

  if v_order.status not in ('ordered', 'partially_received') then
    raise exception 'Purchase order must be ordered before stock can be received';
  end if;

  if v_line.inventory_item_id is null then
    raise exception 'This purchase-order line is not linked to an inventory item';
  end if;

  if p_quantity > (v_line.quantity - v_line.received_quantity) then
    raise exception 'Received quantity exceeds the remaining ordered quantity';
  end if;

  select *
    into v_item
    from public.parts_inventory
   where id = v_line.inventory_item_id
     and organization_id = v_line.organization_id
   for update;

  if not found then
    raise exception 'Linked inventory item not found';
  end if;

  v_new_received := v_line.received_quantity + p_quantity;
  v_new_on_hand := v_item.on_hand + p_quantity;

  update public.purchase_order_lines
     set received_quantity = v_new_received
   where id = v_line.id
     and organization_id = v_line.organization_id;

  update public.parts_inventory
     set on_hand = v_new_on_hand,
         updated_at = now()
   where id = v_item.id
     and organization_id = v_line.organization_id;

  insert into public.parts_inventory_movements (
    organization_id,
    inventory_item_id,
    purchase_order_line_id,
    movement_type,
    quantity_delta,
    unit_cost,
    notes,
    created_by
  ) values (
    v_line.organization_id,
    v_item.id,
    v_line.id,
    'purchase_receipt',
    p_quantity,
    v_line.unit_cost,
    'Received against purchase order ' || v_order.po_number,
    v_user_id
  );

  select coalesce(bool_and(l.received_quantity >= l.quantity), false)
    into v_all_received
    from public.purchase_order_lines l
   where l.purchase_order_id = v_order.id
     and l.organization_id = v_order.organization_id;

  update public.purchase_orders
     set status = case when v_all_received then 'received' else 'partially_received' end,
         updated_at = now()
   where id = v_order.id
     and organization_id = v_order.organization_id;

  return jsonb_build_object(
    'purchase_order_line_id', v_line.id,
    'inventory_item_id', v_item.id,
    'received_quantity', v_new_received,
    'quantity_delta', p_quantity,
    'on_hand', v_new_on_hand,
    'purchase_order_status', case when v_all_received then 'received' else 'partially_received' end
  );
end;
$function$;


-- public.record_parts_inventory_movement(p_inventory_item_id uuid, p_quantity_delta numeric, p_movement_type text, p_unit_cost numeric, p_notes text)
CREATE OR REPLACE FUNCTION public.record_parts_inventory_movement(p_inventory_item_id uuid, p_quantity_delta numeric, p_movement_type text, p_unit_cost numeric DEFAULT 0, p_notes text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
declare v_user uuid:=auth.uid(); v_org uuid; v_on_hand numeric; v_branch uuid; v_id uuid; v_admin boolean;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if p_quantity_delta is null or p_quantity_delta=0 or p_quantity_delta::text in ('NaN','Infinity','-Infinity') then raise exception 'Enter a finite, nonzero quantity change'; end if;
  if p_movement_type not in ('purchase_receipt','adjustment','usage','return') then raise exception 'Invalid inventory movement type'; end if;
  if p_unit_cost is null or p_unit_cost<0 or p_unit_cost::text in ('NaN','Infinity','-Infinity') then raise exception 'Unit cost cannot be negative or non-finite'; end if;
  if p_movement_type in ('purchase_receipt','return') and p_quantity_delta<0 then raise exception 'This movement type requires a positive quantity'; end if;
  if p_movement_type='usage' and p_quantity_delta>0 then raise exception 'Usage requires a negative quantity'; end if;
  select organization_id,on_hand,branch_id into v_org,v_on_hand,v_branch
    from public.parts_inventory where id=p_inventory_item_id and is_active for update;
  if v_org is null then raise exception 'Active inventory item not found'; end if;
  select exists(select 1 from public.organization_memberships m where m.organization_id=v_org and m.user_id=v_user and m.role in ('owner','admin')) into v_admin;
  if not v_admin then
    if v_branch is null or not exists(select 1 from public.organization_branch_memberships bm
      where bm.organization_id=v_org and bm.branch_id=v_branch and bm.user_id=v_user and bm.department='parts') then
      raise exception 'Only owners/admins or employees assigned to this branch Parts department can change stock';
    end if;
    if p_movement_type='purchase_receipt' then raise exception 'Use purchase-order receiving for purchase receipts'; end if;
  end if;
  if v_on_hand+p_quantity_delta<0 then raise exception 'Movement would make on-hand quantity negative'; end if;
  perform set_config('app.stock_movement_operation','movement',true);
  update public.parts_inventory set on_hand=on_hand+p_quantity_delta,updated_at=now() where id=p_inventory_item_id;
  insert into public.parts_inventory_movements(organization_id,inventory_item_id,movement_type,quantity_delta,unit_cost,notes,created_by)
  values(v_org,p_inventory_item_id,p_movement_type,p_quantity_delta,case when v_admin then p_unit_cost else 0 end,nullif(btrim(p_notes),''),v_user)
  returning id into v_id;
  return v_id;
end; $function$;


-- public.rls_auto_enable()
CREATE OR REPLACE FUNCTION public.rls_auto_enable()
 RETURNS event_trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog'
AS $function$
DECLARE
  cmd record;
  tbl name;
BEGIN
  FOR cmd IN
    SELECT *
    FROM pg_event_trigger_ddl_commands()
    WHERE command_tag IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO')
      AND object_type IN ('table','partitioned table')
  LOOP
     IF cmd.schema_name IS NOT NULL AND cmd.schema_name IN ('public') AND cmd.schema_name NOT IN ('pg_catalog','information_schema') AND cmd.schema_name NOT LIKE 'pg_toast%' AND cmd.schema_name NOT LIKE 'pg_temp%' THEN
      BEGIN
        SELECT c.relname INTO tbl FROM pg_catalog.pg_class c WHERE c.oid = cmd.objid;
        EXECUTE format('alter table if exists %I.%I enable row level security', cmd.schema_name, tbl);
        RAISE LOG 'rls_auto_enable: enabled RLS on %', cmd.object_identity;
      EXCEPTION
        WHEN OTHERS THEN
          RAISE LOG 'rls_auto_enable: failed to enable RLS on %', cmd.object_identity;
      END;
     ELSE
        RAISE LOG 'rls_auto_enable: skip % (either system schema or not in enforced list: %.)', cmd.object_identity, cmd.schema_name;
     END IF;
  END LOOP;
END;
$function$;


-- public.run_autointel_daily_workflows()
CREATE OR REPLACE FUNCTION public.run_autointel_daily_workflows()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_schedule public.follow_up_schedules%rowtype;
  v_task public.business_tasks%rowtype;
  v_next_run_at timestamptz;
  v_task_id uuid;
  v_recipient uuid;
  v_now timestamptz := now();
  v_generated integer := 0;
  v_escalations integer := 0;
  v_iterations integer;
begin
  if auth.role() is distinct from 'service_role' then
    raise exception 'Service role access is required for the daily workflow runner.';
  end if;

  for v_schedule in
    select * from public.follow_up_schedules
    where is_active = true and next_run_at <= v_now
    order by next_run_at
    for update skip locked
  loop
    insert into public.business_tasks (
      organization_id,title,description,department,priority,status,
      due_at,assigned_to,source,created_by
    ) values (
      v_schedule.organization_id,v_schedule.title,v_schedule.description,
      v_schedule.department,v_schedule.priority,'open',v_now,
      v_schedule.assigned_to,'workflow',v_schedule.created_by
    ) returning id into v_task_id;

    v_next_run_at := v_schedule.next_run_at;
    v_iterations := 0;
    while v_next_run_at <= v_now and v_iterations < 100 loop
      v_next_run_at := case v_schedule.frequency
        when 'weekly' then v_next_run_at + interval '7 days'
        when 'monthly' then v_next_run_at + interval '1 month'
        when 'quarterly' then v_next_run_at + interval '3 months'
        else null end;
      if v_next_run_at is null then
        raise exception 'Unsupported follow-up frequency for schedule %.', v_schedule.id;
      end if;
      v_iterations := v_iterations + 1;
    end loop;
    if v_next_run_at <= v_now then
      raise exception 'Schedule % is too far behind to safely catch up.', v_schedule.id;
    end if;

    update public.follow_up_schedules
    set next_run_at = v_next_run_at,
        last_generated_at = v_now,
        updated_at = v_now
    where id = v_schedule.id;

    for v_recipient in
      select m.user_id
      from public.organization_memberships m
      where m.organization_id = v_schedule.organization_id
        and (m.role in ('owner','admin') or m.user_id = v_schedule.assigned_to)
    loop
      insert into public.user_notifications (
        organization_id,user_id,notification_type,title,message,
        entity_type,entity_id,dedupe_key
      ) values (
        v_schedule.organization_id,v_recipient,'task_created',
        'Recurring follow-up created',
        'A scheduled task is ready: ' || v_schedule.title,
        'business_task',v_task_id,
        'schedule-task:' || v_task_id::text || ':' || v_recipient::text
      ) on conflict (dedupe_key) do nothing;
    end loop;
    v_generated := v_generated + 1;
  end loop;

  for v_task in
    select * from public.business_tasks
    where due_at is not null
      and due_at <= v_now - interval '24 hours'
      and lower(status) not in ('completed','complete','cancelled','canceled','closed')
    order by due_at
    for update skip locked
  loop
    for v_recipient in
      select m.user_id
      from public.organization_memberships m
      where m.organization_id = v_task.organization_id
        and (m.role in ('owner','admin') or m.user_id = v_task.assigned_to)
    loop
      insert into public.user_notifications (
        organization_id,user_id,notification_type,title,message,
        entity_type,entity_id,dedupe_key
      ) values (
        v_task.organization_id,v_recipient,'task_escalation',
        'Overdue task needs attention',
        'Task "' || v_task.title || '" is more than 24 hours overdue. Please review its owner and next step.',
        'business_task',v_task.id,
        'task-escalation:' || v_task.id::text || ':' || v_recipient::text || ':' || (v_now::date)::text
      ) on conflict (dedupe_key) do nothing;
      if found then v_escalations := v_escalations + 1; end if;
    end loop;
  end loop;

  return jsonb_build_object(
    'ok',true,
    'generated_tasks',v_generated,
    'escalation_notifications',v_escalations,
    'ran_at',v_now
  );
end;
$function$;


-- public.set_updated_at()
CREATE OR REPLACE FUNCTION public.set_updated_at()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
  new.updated_at = now();
  return new;
end;
$function$;


-- public.validate_ar_ap_document()
CREATE OR REPLACE FUNCTION public.validate_ar_ap_document()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'public'
AS $function$
begin
 if new.organization_id is distinct from old.organization_id and tg_op='UPDATE' then raise exception 'Document organization cannot be changed'; end if;
 if new.created_by is distinct from old.created_by and tg_op='UPDATE' then raise exception 'Document creator cannot be changed'; end if;
 if new.customer_id is not null and not exists(select 1 from public.customers c where c.id=new.customer_id and c.organization_id=new.organization_id) then raise exception 'Customer must belong to the same organization'; end if;
 if new.vehicle_id is not null and not exists(select 1 from public.vehicles v where v.id=new.vehicle_id and v.organization_id=new.organization_id) then raise exception 'Vehicle must belong to the same organization'; end if;
 if new.repair_order_id is not null and not exists(select 1 from public.repair_orders r where r.id=new.repair_order_id and r.organization_id=new.organization_id) then raise exception 'Repair order must belong to the same organization'; end if;
 if new.rental_contract_id is not null and not exists(select 1 from public.rental_contracts r where r.id=new.rental_contract_id and r.organization_id=new.organization_id) then raise exception 'Rental contract must belong to the same organization'; end if;
 if new.tow_job_id is not null and not exists(select 1 from public.tow_jobs t where t.id=new.tow_job_id and t.organization_id=new.organization_id) then raise exception 'Tow job must belong to the same organization'; end if;
 if tg_op='UPDATE' then
   if old.document_status='void' and new.document_status<>'void' then raise exception 'Voided documents cannot be reopened'; end if;
   if exists(select 1 from public.ar_ap_payments p where p.document_id=old.id) and (to_jsonb(new)-'due_date'-'notes'-'updated_at') is distinct from (to_jsonb(old)-'due_date'-'notes'-'updated_at') then raise exception 'A document with recorded payments cannot have its financial details changed'; end if;
   if new.document_status='void' and exists(select 1 from public.ar_ap_payments p where p.document_id=old.id) then raise exception 'A document with recorded payments cannot be voided'; end if;
   new.updated_at=now();
 end if;
 return new;
end;
$function$;


-- public.validate_financial_transaction_links()
CREATE OR REPLACE FUNCTION public.validate_financial_transaction_links()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'public'
AS $function$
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
$function$;

