-- Preserve operator notes on PO receipts while the existing trigger posts stock once.
create or replace function public.apply_po_receipt_to_inventory()
returns trigger language plpgsql set search_path=public as $$
declare delta numeric(12,2); v_notes text;
begin
  delta := new.received_quantity - old.received_quantity;
  if delta > 0 and new.inventory_item_id is not null then
    update public.parts_inventory set on_hand=on_hand+delta,updated_at=now()
      where id=new.inventory_item_id and organization_id=new.organization_id;
    v_notes:=nullif(current_setting('app.parts_receipt_notes',true),'');
    insert into public.parts_inventory_movements(organization_id,inventory_item_id,purchase_order_line_id,movement_type,quantity_delta,unit_cost,notes,created_by)
    values(new.organization_id,new.inventory_item_id,new.id,'purchase_receipt',delta,new.unit_cost,coalesce(v_notes,'Received against purchase order'),auth.uid());
  end if;
  return new;
end; $$;
create or replace function public.receive_purchase_order_line(
  p_purchase_order_line_id uuid,
  p_quantity_received numeric,
  p_notes text default null
) returns uuid language plpgsql security invoker set search_path=public,private,pg_temp as $$
declare v_user uuid:=auth.uid(); v_org uuid; v_po uuid; v_item uuid; v_status text;
  v_order_qty numeric; v_received numeric; v_on_hand numeric; v_movement uuid;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if p_quantity_received is null or p_quantity_received<=0 then raise exception 'Received quantity must be greater than zero'; end if;
  select l.organization_id,l.purchase_order_id,l.inventory_item_id,l.quantity,l.received_quantity,o.status
    into v_org,v_po,v_item,v_order_qty,v_received,v_status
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
  perform set_config('app.parts_receipt_notes',coalesce(nullif(btrim(p_notes),''),'Received against purchase order'),true);
  update public.purchase_order_lines set received_quantity=received_quantity+p_quantity_received where id=p_purchase_order_line_id;
  select id into v_movement from public.parts_inventory_movements
    where purchase_order_line_id=p_purchase_order_line_id and organization_id=v_org
    order by created_at desc limit 1;
  update public.purchase_orders o set status=case
    when not exists(select 1 from public.purchase_order_lines l where l.purchase_order_id=v_po and l.organization_id=v_org and l.received_quantity<l.quantity) then 'received'
    else 'partially_received' end,
    updated_at=now()
  where o.id=v_po and o.organization_id=v_org;
  return v_movement;
end; $$;
