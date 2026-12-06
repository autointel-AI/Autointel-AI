-- Consolidate stock SELECT access into one permissive policy.
drop policy if exists "Parts department can view assigned branch stock" on public.parts_inventory;
drop policy if exists parts_inventory_owner_admin_select on public.parts_inventory;
create policy parts_inventory_owner_admin_select on public.parts_inventory
for select to authenticated using (
  exists(select 1 from public.organization_memberships m
    where m.organization_id=parts_inventory.organization_id and m.user_id=(select auth.uid())
      and m.role in ('owner','admin'))
  or (branch_id is not null and exists(select 1 from public.organization_branch_memberships bm
    where bm.organization_id=parts_inventory.organization_id and bm.branch_id=parts_inventory.branch_id
      and bm.user_id=(select auth.uid()) and coalesce(bm.department,'general') in ('general','parts')))
);
