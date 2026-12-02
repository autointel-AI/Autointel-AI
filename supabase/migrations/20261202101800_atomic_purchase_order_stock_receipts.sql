-- Atomically receive purchase-order stock into parts inventory.
-- This migration is committed to the development branch; apply it to the
-- development Supabase project before testing the RPC from the app.

create or replace function public.receive_purchase_order_stock(
  p_line_id uuid,
  p_quantity numeric
)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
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
$$;

revoke all on function public.receive_purchase_order_stock(uuid, numeric) from public;
grant execute on function public.receive_purchase_order_stock(uuid, numeric) to authenticated;
