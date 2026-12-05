-- Replace SECURITY DEFINER views with tightly scoped authenticated RPCs.
drop view if exists public.parts_inventory_manager_view;
drop view if exists public.parts_inventory_movements_manager_view;

create or replace function public.get_manager_parts_inventory(p_organization_id uuid)
returns setof public.parts_inventory
language plpgsql
security definer
set search_path=public,pg_temp
as $$
begin
  if auth.uid() is null or not exists(
    select 1 from public.organization_memberships m
    where m.organization_id=p_organization_id and m.user_id=auth.uid() and m.role in ('owner','admin')
  ) then raise exception 'Workspace owner or admin access required'; end if;
  return query select i.* from public.parts_inventory i where i.organization_id=p_organization_id order by i.description;
end; $$;

create or replace function public.get_manager_parts_movements(p_organization_id uuid)
returns setof public.parts_inventory_movements
language plpgsql
security definer
set search_path=public,pg_temp
as $$
begin
  if auth.uid() is null or not exists(
    select 1 from public.organization_memberships m
    where m.organization_id=p_organization_id and m.user_id=auth.uid() and m.role in ('owner','admin')
  ) then raise exception 'Workspace owner or admin access required'; end if;
  return query select x.* from public.parts_inventory_movements x
    where x.organization_id=p_organization_id order by x.created_at desc limit 100;
end; $$;
revoke all on function public.get_manager_parts_inventory(uuid) from public,anon;
revoke all on function public.get_manager_parts_movements(uuid) from public,anon;
grant execute on function public.get_manager_parts_inventory(uuid) to authenticated;
grant execute on function public.get_manager_parts_movements(uuid) to authenticated;
