drop function if exists public.create_parts_purchase_order(text,text,date,uuid,numeric,text,jsonb);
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
declare v_user uuid:=auth.uid(); v_org uuid:=p_organization_id; v_po uuid; v_subtotal numeric; v_line jsonb; v_item public.parts_inventory%rowtype;
  v_qty numeric; v_cost numeric;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if length(btrim(coalesce(p_po_number,'')))=0 or length(btrim(coalesce(p_vendor_name,'')))=0 then
    raise exception 'PO number and vendor are required';
  end if;
  if p_tax_amount is null or p_tax_amount<0 then raise exception 'Tax amount cannot be negative'; end if;
  if jsonb_typeof(p_lines)<>'array' or jsonb_array_length(p_lines)=0 then raise exception 'At least one purchase order line is required'; end if;
  if not exists(select 1 from public.organization_memberships m where m.organization_id=v_org and m.user_id=v_user and m.role in ('owner','admin')) then
    raise exception 'Workspace owner or admin access required';
  end if;
  if p_branch_id is not null and not exists(select 1 from public.organization_branches b where b.id=p_branch_id and b.organization_id=v_org and b.is_active) then
    raise exception 'Select an active branch in this workspace';
  end if;
  v_subtotal:=0;
  for v_line in select * from jsonb_array_elements(p_lines) loop
    v_qty:=nullif(v_line->>'quantity','')::numeric;
    v_cost:=nullif(v_line->>'unit_cost','')::numeric;
    if v_qty is null or v_qty<=0 or v_cost is null or v_cost<0 then raise exception 'Every PO line needs positive quantity and nonnegative unit cost'; end if;
    select * into v_item from public.parts_inventory where id=(v_line->>'inventory_item_id')::uuid and organization_id=v_org and is_active for share;
    if v_item.id is null then raise exception 'A selected inventory item is unavailable'; end if;
    if v_item.branch_id is distinct from p_branch_id then raise exception 'PO branch must match each linked inventory item branch'; end if;
    v_subtotal:=v_subtotal+(v_qty*v_cost);
  end loop;
  insert into public.purchase_orders(organization_id,branch_id,po_number,vendor_name,order_date,expected_date,status,subtotal,tax_amount,notes,requested_by,created_by)
  values(v_org,p_branch_id,btrim(p_po_number),btrim(p_vendor_name),current_date,p_expected_date,'draft',v_subtotal,p_tax_amount,nullif(btrim(p_notes),''),v_user,v_user)
  returning id into v_po;
  for v_line in select * from jsonb_array_elements(p_lines) loop
    select * into v_item from public.parts_inventory where id=(v_line->>'inventory_item_id')::uuid and organization_id=v_org and is_active;
    insert into public.purchase_order_lines(organization_id,purchase_order_id,inventory_item_id,part_number,description,quantity,unit_cost,created_by)
    values(v_org,v_po,v_item.id,v_item.part_number,coalesce(nullif(btrim(v_line->>'description'),''),v_item.description),
      (v_line->>'quantity')::numeric,(v_line->>'unit_cost')::numeric,v_user);
  end loop;
  return v_po;
end; $$;
revoke all on function public.create_parts_purchase_order(uuid,text,text,date,uuid,numeric,text,jsonb) from public,anon;
grant execute on function public.create_parts_purchase_order(uuid,text,text,date,uuid,numeric,text,jsonb) to authenticated;
