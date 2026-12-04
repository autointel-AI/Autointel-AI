-- Parts employees can submit their own draft requests into the owner approval
-- queue without gaining direct UPDATE access to purchase_orders.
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
