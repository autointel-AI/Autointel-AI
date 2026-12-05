-- The general module helper deliberately returns true for non-members so
-- customer-portal policies can use it. Privileged parts RPCs must separately
-- require an actual organization membership.
create or replace function public.create_parts_purchase_order(
  p_organization_id uuid,
  p_po_number text,
  p_vendor_name text,
  p_expected_date date,
  p_branch_id uuid,
  p_tax_amount numeric,
  p_notes text,
  p_lines jsonb
)
returns uuid
language plpgsql
set search_path to 'public','private','pg_temp'
as $function$
declare
  v_user uuid:=auth.uid();
  v_org uuid:=p_organization_id;
  v_po uuid;
  v_subtotal numeric;
  v_line jsonb;
  v_item record;
  v_qty numeric;
  v_cost numeric;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if not exists(select 1 from public.organization_memberships m where m.organization_id=v_org and m.user_id=v_user) then
    raise exception 'Workspace membership required';
  end if;
  if length(btrim(coalesce(p_po_number,'')))=0 or length(btrim(coalesce(p_vendor_name,'')))=0 then raise exception 'PO number and vendor are required'; end if;
  if p_tax_amount is null or p_tax_amount<0 or p_tax_amount::text in ('NaN','Infinity','-Infinity') then raise exception 'Tax amount must be finite and nonnegative'; end if;
  if jsonb_typeof(p_lines)<>'array' or jsonb_array_length(p_lines)=0 then raise exception 'At least one purchase order line is required'; end if;
  if not private.has_org_permission(v_org,'parts') then raise exception 'Your employee profile does not include parts purchasing access'; end if;
  if not private.has_org_branch_access(v_org,p_branch_id,'parts') then raise exception 'Assign this employee to the selected branch Parts department first'; end if;
  if p_branch_id is not null and not exists(select 1 from public.organization_branches b where b.id=p_branch_id and b.organization_id=v_org and b.is_active) then raise exception 'Select an active branch in this workspace'; end if;
  v_subtotal:=0;
  for v_line in select * from jsonb_array_elements(p_lines) loop
    v_qty:=nullif(v_line->>'quantity','')::numeric;
    v_cost:=nullif(v_line->>'unit_cost','')::numeric;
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
end;
$function$;

create or replace function public.record_parts_inventory_movement(
  p_inventory_item_id uuid,
  p_quantity_delta numeric,
  p_movement_type text,
  p_unit_cost numeric default 0,
  p_notes text default null
)
returns uuid
language plpgsql
set search_path to 'public','private','pg_temp'
as $function$
declare
  v_user uuid:=auth.uid();
  v_org uuid;
  v_on_hand numeric;
  v_branch uuid;
  v_id uuid;
  v_admin boolean;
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
  if not exists(select 1 from public.organization_memberships m where m.organization_id=v_org and m.user_id=v_user) then
    raise exception 'Workspace membership required';
  end if;
  select exists(select 1 from public.organization_memberships m where m.organization_id=v_org and m.user_id=v_user and m.role in ('owner','admin')) into v_admin;
  if not v_admin then
    if not private.has_org_permission(v_org,'parts') or not private.has_org_branch_access(v_org,v_branch,'parts') then
      raise exception 'Parts permission and assignment to this branch are required to change stock';
    end if;
    if p_movement_type='purchase_receipt' then raise exception 'Use owner/admin purchase-order receiving for purchase receipts'; end if;
  end if;
  if v_on_hand+p_quantity_delta<0 then raise exception 'Movement would make on-hand quantity negative'; end if;
  perform set_config('app.stock_movement_operation','movement',true);
  update public.parts_inventory set on_hand=on_hand+p_quantity_delta,updated_at=now() where id=p_inventory_item_id;
  insert into public.parts_inventory_movements(organization_id,inventory_item_id,movement_type,quantity_delta,unit_cost,notes,created_by)
  values(v_org,p_inventory_item_id,p_movement_type,p_quantity_delta,case when v_admin then p_unit_cost else 0 end,nullif(btrim(p_notes),''),v_user)
  returning id into v_id;
  return v_id;
end;
$function$;

create or replace function public.submit_parts_purchase_order(p_purchase_order_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_user uuid := (select auth.uid());
  v_org uuid;
  v_branch uuid;
  v_status text;
  v_requested_by uuid;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  select po.organization_id,po.branch_id,po.status,po.requested_by
    into v_org,v_branch,v_status,v_requested_by
    from public.purchase_orders po
    where po.id=p_purchase_order_id
    for update;
  if v_org is null then raise exception 'Purchase request not found'; end if;
  if not exists(select 1 from public.organization_memberships m where m.organization_id=v_org and m.user_id=v_user) then
    raise exception 'Workspace membership required';
  end if;
  if not private.has_org_permission(v_org,'parts')
     or not private.has_org_branch_access(v_org,v_branch,'parts') then
    raise exception 'Parts purchasing permission and assigned branch are required';
  end if;
  if v_requested_by is distinct from v_user then
    raise exception 'Only the employee who created this draft can submit it';
  end if;
  if v_status <> 'draft' then raise exception 'Only a draft purchase request can be submitted'; end if;
  update public.purchase_orders
    set status='pending_approval',updated_at=now()
    where id=p_purchase_order_id and organization_id=v_org and requested_by=v_user and status='draft';
end;
$function$;
revoke all on function public.submit_parts_purchase_order(uuid) from public;
grant execute on function public.submit_parts_purchase_order(uuid) to authenticated;
