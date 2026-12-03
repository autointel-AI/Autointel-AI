-- READ-ONLY function definitions from production catalog.
-- Includes public/private function source. Review ownership, ACLs, and dependencies before applying.

-- private.apply_customer_estimate_approval()
CREATE OR REPLACE FUNCTION private.apply_customer_estimate_approval()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private'
AS $function$
begin
 if tg_op='UPDATE' and new.action_type='estimate_approval' and new.status='accepted' and old.status is distinct from 'accepted' then
  update public.repair_estimates
    set status='approved',updated_at=now()
    where id=new.estimate_id and organization_id=new.organization_id and customer_id=new.customer_id;
  if not found then raise exception 'Linked estimate could not be approved'; end if;
 end if;
 return new;
end; $function$;


-- private.audit_employee_time_change()
CREATE OR REPLACE FUNCTION private.audit_employee_time_change()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
declare v_action text; v_reason text;
begin
  if tg_table_name='employee_time_entries' then
    if tg_op='INSERT' then
      v_action:='clock_in';
      insert into public.employee_time_entry_audit(organization_id,time_entry_id,actor_user_id,action,after_data)
      values(new.organization_id,new.id,auth.uid(),v_action,jsonb_build_object('clocked_in_at',new.clocked_in_at,'branch_id',new.branch_id,'department',new.department));
      return new;
    end if;
    if old.clocked_in_at is distinct from new.clocked_in_at or old.clocked_out_at is distinct from new.clocked_out_at then
      v_reason:=nullif(current_setting('app.time_correction_reason',true),'');
      if v_reason is not null then
        v_action:='manager_correction';
      elsif old.clocked_out_at is null and new.clocked_out_at is not null then
        v_action:='clock_out';
      else
        raise exception 'Time changes must use the approved clock or manager correction workflow';
      end if;
      insert into public.employee_time_entry_audit(organization_id,time_entry_id,actor_user_id,action,before_data,after_data,reason)
      values(new.organization_id,new.id,auth.uid(),v_action,
        jsonb_build_object('clocked_in_at',old.clocked_in_at,'clocked_out_at',old.clocked_out_at),
        jsonb_build_object('clocked_in_at',new.clocked_in_at,'clocked_out_at',new.clocked_out_at),v_reason);
    end if;
    return new;
  end if;
  if tg_table_name='employee_time_breaks' then
    if tg_op='INSERT' then
      insert into public.employee_time_entry_audit(organization_id,time_entry_id,actor_user_id,action,after_data)
      values(new.organization_id,new.time_entry_id,auth.uid(),'break_start',jsonb_build_object('break_id',new.id,'break_type',new.break_type,'started_at',new.started_at));
    elsif old.ended_at is null and new.ended_at is not null then
      insert into public.employee_time_entry_audit(organization_id,time_entry_id,actor_user_id,action,before_data,after_data)
      values(new.organization_id,new.time_entry_id,auth.uid(),'break_end',jsonb_build_object('break_id',new.id,'break_type',old.break_type,'started_at',old.started_at),jsonb_build_object('ended_at',new.ended_at));
    end if;
    return new;
  end if;
  return coalesce(new,old);
end; $function$;


-- private.enforce_employee_time_changes()
CREATE OR REPLACE FUNCTION private.enforce_employee_time_changes()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
begin
  if tg_table_name='employee_time_entries' and tg_op='UPDATE' then
    new.updated_at:=clock_timestamp();
    if old.clocked_in_at is distinct from new.clocked_in_at or old.clocked_out_at is distinct from new.clocked_out_at then
      if coalesce(current_setting('app.time_operation',true),'') not in ('clock_out','manager_correction') then
        raise exception 'Use the time clock or audited manager correction workflow';
      end if;
      if current_setting('app.time_operation',true)='clock_out' then
        if old.clocked_out_at is not null or new.clocked_in_at is distinct from old.clocked_in_at then
          raise exception 'Invalid clock-out operation';
        end if;
        new.clocked_out_at:=clock_timestamp();
      end if;
      if current_setting('app.time_operation',true)='manager_correction'
        and nullif(current_setting('app.time_correction_reason',true),'') is null then
        raise exception 'Manager correction reason is required';
      end if;
    end if;
  elsif tg_table_name='employee_time_breaks' and tg_op='UPDATE' then
    if old.ended_at is distinct from new.ended_at then
      if old.ended_at is not null or new.ended_at is null then raise exception 'Invalid break end operation'; end if;
      new.ended_at:=clock_timestamp();
    end if;
  end if;
  return new;
end; $function$;


-- private.enforce_parts_inventory_on_hand_change()
CREATE OR REPLACE FUNCTION private.enforce_parts_inventory_on_hand_change()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
begin
  if old.on_hand is distinct from new.on_hand
    and coalesce(current_setting('app.stock_movement_operation',true),'') not in ('movement','po_receipt') then
    raise exception 'Stock quantities must be changed through the audited inventory movement workflow';
  end if;
  return new;
end; $function$;


-- private.fill_parts_inventory_movement_cost()
CREATE OR REPLACE FUNCTION private.fill_parts_inventory_movement_cost()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
begin
  if not exists(select 1 from public.organization_memberships m
    where m.organization_id=new.organization_id and m.user_id=auth.uid() and m.role in ('owner','admin')) then
    select i.unit_cost into new.unit_cost from public.parts_inventory i
      where i.id=new.inventory_item_id and i.organization_id=new.organization_id;
  end if;
  return new;
end; $function$;


-- private.guard_customer_portal_action_insert()
CREATE OR REPLACE FUNCTION private.guard_customer_portal_action_insert()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private'
AS $function$
begin
 if tg_op='INSERT' and auth.uid() is not null and (new.status<>'submitted' or new.responded_by is not null or new.responded_at is not null or new.business_response is not null) then
  raise exception 'Customer portal requests must be submitted for business review';
 end if;
 return new;
end; $function$;


-- private.guard_vehicle_inspection_update()
CREATE OR REPLACE FUNCTION private.guard_vehicle_inspection_update()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
 if old.status in ('completed','cancelled') then
  raise exception 'Completed or cancelled inspections are locked. Create a follow-up inspection instead.';
 end if;
 if new.organization_id is distinct from old.organization_id or new.vehicle_id is distinct from old.vehicle_id or new.created_by is distinct from old.created_by then
  raise exception 'Inspection organization, vehicle and creator cannot be changed.';
 end if;
 return new;
end;
$function$;


-- private.has_org_module_access(p_organization_id uuid, p_product_codes text[])
CREATE OR REPLACE FUNCTION private.has_org_module_access(p_organization_id uuid, p_product_codes text[])
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  enforcement_enabled boolean;
begin
  select o.subscription_enforcement_enabled into enforcement_enabled
  from public.organizations o where o.id=p_organization_id;
  if not found then return false; end if;
  if not enforcement_enabled then return true; end if;
  if not exists (
    select 1 from public.organization_plan_subscriptions ps
    where ps.organization_id=p_organization_id
      and ps.status in ('active','trialing')
      and (ps.starts_at is null or ps.starts_at<=now())
      and (ps.ends_at is null or ps.ends_at>now())
  ) then return false; end if;
  return exists (
    select 1
    from public.organization_subscriptions os
    join public.subscription_catalog sc on sc.id=os.catalog_product_id
    where os.organization_id=p_organization_id
      and os.status in ('active','trialing')
      and sc.product_code=any(p_product_codes)
      and (os.starts_at is null or os.starts_at<=now())
      and (os.ends_at is null or os.ends_at>now())
  );
end;
$function$;

