-- Force all stock quantity changes through audited RPCs or the PO receipt trigger.
create or replace function private.enforce_parts_inventory_on_hand_change()
returns trigger language plpgsql set search_path=public,private,pg_temp as $$
begin
  if old.on_hand is distinct from new.on_hand
    and current_setting('app.stock_movement_operation',true) not in ('movement','po_receipt') then
    raise exception 'Stock quantities must be changed through the audited inventory movement workflow';
  end if;
  return new;
end; $$;
revoke all on function private.enforce_parts_inventory_on_hand_change() from public,anon,authenticated;
drop trigger if exists parts_inventory_on_hand_guard on public.parts_inventory;
create trigger parts_inventory_on_hand_guard before update on public.parts_inventory
for each row execute function private.enforce_parts_inventory_on_hand_change();

create or replace function public.record_parts_inventory_movement(
  p_inventory_item_id uuid,
  p_quantity_delta numeric,
  p_movement_type text,
  p_unit_cost numeric default 0,
  p_notes text default null
) returns uuid language plpgsql security invoker set search_path=public,private,pg_temp as $$
declare v_user uuid:=auth.uid(); v_org uuid; v_on_hand numeric; v_branch uuid; v_item_cost numeric; v_id uuid; v_admin boolean;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if p_quantity_delta is null or p_quantity_delta=0 or p_quantity_delta::text in ('NaN','Infinity','-Infinity') then raise exception 'Enter a finite, nonzero quantity change'; end if;
  if p_movement_type not in ('purchase_receipt','adjustment','usage','return') then raise exception 'Invalid inventory movement type'; end if;
  if p_unit_cost is null or p_unit_cost<0 or p_unit_cost::text in ('NaN','Infinity','-Infinity') then raise exception 'Unit cost cannot be negative or non-finite'; end if;
  if p_movement_type in ('purchase_receipt','return') and p_quantity_delta<0 then raise exception 'This movement type requires a positive quantity'; end if;
  if p_movement_type='usage' and p_quantity_delta>0 then raise exception 'Usage requires a negative quantity'; end if;
  select organization_id,on_hand,branch_id,unit_cost into v_org,v_on_hand,v_branch,v_item_cost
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
  values(v_org,p_inventory_item_id,p_movement_type,p_quantity_delta,case when v_admin then p_unit_cost else v_item_cost end,nullif(btrim(p_notes),''),v_user)
  returning id into v_id;
  return v_id;
end; $$;
create or replace function public.apply_po_receipt_to_inventory()
returns trigger language plpgsql set search_path=public as $$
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
end; $$;
