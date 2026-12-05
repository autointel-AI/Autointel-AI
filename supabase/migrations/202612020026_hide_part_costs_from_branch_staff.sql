-- Protect part costs from branch staff while preserving manager reporting.
create or replace view public.parts_inventory_manager_view
with (security_barrier=true) as
select i.*
from public.parts_inventory i
where exists(
  select 1 from public.organization_memberships m
  where m.organization_id=i.organization_id and m.user_id=auth.uid() and m.role in ('owner','admin')
);
revoke all on public.parts_inventory_manager_view from public,anon;
grant select on public.parts_inventory_manager_view to authenticated;

create or replace view public.parts_inventory_movements_manager_view
with (security_barrier=true) as
select x.*
from public.parts_inventory_movements x
where exists(
  select 1 from public.organization_memberships m
  where m.organization_id=x.organization_id and m.user_id=auth.uid() and m.role in ('owner','admin')
);
revoke all on public.parts_inventory_movements_manager_view from public,anon;
grant select on public.parts_inventory_movements_manager_view to authenticated;

revoke select on public.parts_inventory from authenticated;
grant select (id,organization_id,sku,part_number,description,category,on_hand,reorder_point,location,is_active,created_by,created_at,updated_at,branch_id)
  on public.parts_inventory to authenticated;
revoke select on public.parts_inventory_movements from authenticated;
grant select (id,organization_id,inventory_item_id,purchase_order_line_id,movement_type,quantity_delta,notes,created_by,created_at)
  on public.parts_inventory_movements to authenticated;

create or replace function private.fill_parts_inventory_movement_cost()
returns trigger language plpgsql security definer set search_path=public,private,pg_temp as $$
begin
  if not exists(select 1 from public.organization_memberships m
    where m.organization_id=new.organization_id and m.user_id=auth.uid() and m.role in ('owner','admin')) then
    select i.unit_cost into new.unit_cost from public.parts_inventory i
      where i.id=new.inventory_item_id and i.organization_id=new.organization_id;
  end if;
  return new;
end; $$;
revoke all on function private.fill_parts_inventory_movement_cost() from public,anon,authenticated;
drop trigger if exists parts_inventory_movement_cost_guard on public.parts_inventory_movements;
create trigger parts_inventory_movement_cost_guard before insert on public.parts_inventory_movements
for each row execute function private.fill_parts_inventory_movement_cost();

create or replace function public.record_parts_inventory_movement(
  p_inventory_item_id uuid,
  p_quantity_delta numeric,
  p_movement_type text,
  p_unit_cost numeric default 0,
  p_notes text default null
) returns uuid language plpgsql security invoker set search_path=public,private,pg_temp as $$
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
end; $$;

create or replace function public.create_parts_purchase_order(
  p_organization_id uuid,
  p_po_number text,
  p_vendor_name text,
  p_expected_date date,
  p_branch_id uuid,
  p_tax_amount numeric,
  p_notes text,
  p_lines jsonb
) returns uuid language plpgsql security invoker set search_path=public,private,pg_temp as $$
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
end; $$;
revoke all on function public.record_parts_inventory_movement(uuid,numeric,text,numeric,text) from public,anon;
grant execute on function public.record_parts_inventory_movement(uuid,numeric,text,numeric,text) to authenticated;
revoke all on function public.create_parts_purchase_order(uuid,text,text,date,uuid,numeric,text,jsonb) from public,anon;
grant execute on function public.create_parts_purchase_order(uuid,text,text,date,uuid,numeric,text,jsonb) to authenticated;
