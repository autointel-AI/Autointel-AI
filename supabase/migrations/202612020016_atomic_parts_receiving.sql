-- Atomic stock movement and purchase-order receiving workflows.
create or replace function public.record_parts_inventory_movement(
  p_inventory_item_id uuid,
  p_quantity_delta numeric,
  p_movement_type text,
  p_unit_cost numeric default 0,
  p_notes text default null
) returns uuid language plpgsql security invoker set search_path=public,private,pg_temp as $$
declare v_user uuid:=auth.uid(); v_org uuid; v_on_hand numeric; v_id uuid;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if p_quantity_delta is null or p_quantity_delta=0 then raise exception 'Quantity change cannot be zero'; end if;
  if p_movement_type not in ('purchase_receipt','adjustment','usage','return') then raise exception 'Invalid inventory movement type'; end if;
  if p_unit_cost is null or p_unit_cost<0 then raise exception 'Unit cost cannot be negative'; end if;
  if p_movement_type in ('purchase_receipt','return') and p_quantity_delta<0 then raise exception 'This movement type requires a positive quantity'; end if;
  if p_movement_type='usage' and p_quantity_delta>0 then raise exception 'Usage requires a negative quantity'; end if;
  select organization_id,on_hand into v_org,v_on_hand from public.parts_inventory where id=p_inventory_item_id and is_active for update;
  if v_org is null then raise exception 'Active inventory item not found'; end if;
  if not exists(select 1 from public.organization_memberships m where m.organization_id=v_org and m.user_id=v_user and m.role in ('owner','admin')) then
    raise exception 'Only workspace owners and admins can change stock quantities';
  end if;
  if v_on_hand+p_quantity_delta<0 then raise exception 'Movement would make on-hand quantity negative'; end if;
  update public.parts_inventory set on_hand=on_hand+p_quantity_delta,updated_at=now() where id=p_inventory_item_id;
  insert into public.parts_inventory_movements(organization_id,inventory_item_id,movement_type,quantity_delta,unit_cost,notes,created_by)
  values(v_org,p_inventory_item_id,p_movement_type,p_quantity_delta,p_unit_cost,nullif(btrim(p_notes),''),v_user)
  returning id into v_id;
  return v_id;
end; $$;

create or replace function public.receive_purchase_order_line(
  p_purchase_order_line_id uuid,
  p_quantity_received numeric,
  p_notes text default null
) returns uuid language plpgsql security invoker set search_path=public,private,pg_temp as $$
declare v_user uuid:=auth.uid(); v_org uuid; v_po uuid; v_item uuid; v_status text;
  v_order_qty numeric; v_received numeric; v_cost numeric; v_on_hand numeric; v_movement uuid;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if p_quantity_received is null or p_quantity_received<=0 then raise exception 'Received quantity must be greater than zero'; end if;
  select l.organization_id,l.purchase_order_id,l.inventory_item_id,l.quantity,l.received_quantity,l.unit_cost,o.status
    into v_org,v_po,v_item,v_order_qty,v_received,v_cost,v_status
    from public.purchase_order_lines l join public.purchase_orders o
      on o.id=l.purchase_order_id and o.organization_id=l.organization_id
    where l.id=p_purchase_order_line_id for update of l,o;
  if v_org is null then raise exception 'Purchase order line not found'; end if;
  if not exists(select 1 from public.organization_memberships m where m.organization_id=v_org and m.user_id=v_user and m.role in ('owner','admin')) then
    raise exception 'Only workspace owners and admins can receive purchase orders';
  end if;
  if v_status not in ('ordered','partially_received') then raise exception 'Purchase order must be approved and marked ordered before receiving'; end if;
  if v_item is null then raise exception 'Link this PO line to an inventory item before receiving stock'; end if;
  if p_quantity_received>v_order_qty-v_received then raise exception 'Received quantity exceeds the outstanding order quantity'; end if;
  select on_hand into v_on_hand from public.parts_inventory where id=v_item and organization_id=v_org and is_active for update;
  if v_on_hand is null then raise exception 'Linked inventory item is missing or inactive'; end if;
  update public.purchase_order_lines set received_quantity=received_quantity+p_quantity_received where id=p_purchase_order_line_id;
  update public.parts_inventory set on_hand=on_hand+p_quantity_received,updated_at=now() where id=v_item;
  insert into public.parts_inventory_movements(organization_id,inventory_item_id,purchase_order_line_id,movement_type,quantity_delta,unit_cost,notes,created_by)
  values(v_org,v_item,p_purchase_order_line_id,'purchase_receipt',p_quantity_received,v_cost,nullif(btrim(p_notes),''),v_user)
  returning id into v_movement;
  update public.purchase_orders o set status=case
    when not exists(select 1 from public.purchase_order_lines l where l.purchase_order_id=v_po and l.organization_id=v_org and l.received_quantity<l.quantity) then 'received'
    else 'partially_received' end,
    updated_at=now()
  where o.id=v_po and o.organization_id=v_org;
  return v_movement;
end; $$;

revoke all on function public.record_parts_inventory_movement(uuid,numeric,text,numeric,text) from public,anon;
revoke all on function public.receive_purchase_order_line(uuid,numeric,text) from public,anon;
grant execute on function public.record_parts_inventory_movement(uuid,numeric,text,numeric,text) to authenticated;
grant execute on function public.receive_purchase_order_line(uuid,numeric,text) to authenticated;
