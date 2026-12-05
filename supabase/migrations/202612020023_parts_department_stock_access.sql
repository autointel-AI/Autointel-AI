-- Allow assigned parts-department employees to post stock movements without exposing costs or PO approvals.
drop policy if exists parts_inventory_owner_admin_update on public.parts_inventory;
create policy parts_inventory_owner_admin_update on public.parts_inventory
for update to authenticated using (
  exists(select 1 from public.organization_memberships m where m.organization_id=parts_inventory.organization_id
    and m.user_id=(select auth.uid()) and m.role in ('owner','admin'))
  or (branch_id is not null and exists(select 1 from public.organization_branch_memberships bm
    where bm.organization_id=parts_inventory.organization_id and bm.branch_id=parts_inventory.branch_id
      and bm.user_id=(select auth.uid()) and bm.department='parts'))
) with check (
  exists(select 1 from public.organization_memberships m where m.organization_id=parts_inventory.organization_id
    and m.user_id=(select auth.uid()) and m.role in ('owner','admin'))
  or (branch_id is not null and exists(select 1 from public.organization_branch_memberships bm
    where bm.organization_id=parts_inventory.organization_id and bm.branch_id=parts_inventory.branch_id
      and bm.user_id=(select auth.uid()) and bm.department='parts'))
);
revoke update on public.parts_inventory from authenticated;
grant update (on_hand,updated_at) on public.parts_inventory to authenticated;

drop policy if exists parts_inventory_movements_owner_admin_select on public.parts_inventory_movements;
create policy parts_inventory_movements_owner_admin_select on public.parts_inventory_movements
for select to authenticated using (
  exists(select 1 from public.organization_memberships m where m.organization_id=parts_inventory_movements.organization_id
    and m.user_id=(select auth.uid()) and m.role in ('owner','admin'))
  or exists(select 1 from public.organization_branch_memberships bm
    join public.parts_inventory i on i.id=parts_inventory_movements.inventory_item_id and i.organization_id=parts_inventory_movements.organization_id
    where bm.organization_id=parts_inventory_movements.organization_id and bm.branch_id=i.branch_id
      and bm.user_id=(select auth.uid()) and bm.department='parts')
);
drop policy if exists parts_inventory_movements_owner_admin_insert on public.parts_inventory_movements;
create policy parts_inventory_movements_owner_admin_insert on public.parts_inventory_movements
for insert to authenticated with check (
  created_by=(select auth.uid()) and (
    exists(select 1 from public.organization_memberships m where m.organization_id=parts_inventory_movements.organization_id
      and m.user_id=(select auth.uid()) and m.role in ('owner','admin'))
    or exists(select 1 from public.organization_branch_memberships bm
      join public.parts_inventory i on i.id=parts_inventory_movements.inventory_item_id and i.organization_id=parts_inventory_movements.organization_id
      where bm.organization_id=parts_inventory_movements.organization_id and bm.branch_id=i.branch_id
        and bm.user_id=(select auth.uid()) and bm.department='parts')
  )
);
drop policy if exists parts_inventory_movements_owner_admin_update on public.parts_inventory_movements;
revoke update,delete on public.parts_inventory_movements from authenticated;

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
  update public.parts_inventory set on_hand=on_hand+p_quantity_delta,updated_at=now() where id=p_inventory_item_id;
  insert into public.parts_inventory_movements(organization_id,inventory_item_id,movement_type,quantity_delta,unit_cost,notes,created_by)
  values(v_org,p_inventory_item_id,p_movement_type,p_quantity_delta,case when v_admin then p_unit_cost else v_item_cost end,nullif(btrim(p_notes),''),v_user)
  returning id into v_id;
  return v_id;
end; $$;
revoke all on function public.record_parts_inventory_movement(uuid,numeric,text,numeric,text) from public,anon;
grant execute on function public.record_parts_inventory_movement(uuid,numeric,text,numeric,text) to authenticated;
