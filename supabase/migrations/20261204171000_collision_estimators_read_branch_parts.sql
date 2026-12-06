-- Collision estimators may read part descriptions, part numbers, stock and
-- recorded cost for their assigned branch. They cannot create or change stock.
drop policy if exists member_permission_gate_parts_inventory on public.parts_inventory;
create policy member_permission_gate_parts_inventory on public.parts_inventory
as restrictive for all to authenticated
using (
  private.has_org_permission(organization_id,'parts')
  or private.has_org_permission(organization_id,'collision')
)
with check (
  private.has_org_permission(organization_id,'parts')
);

drop policy if exists employee_branch_scope_gate_parts_inventory on public.parts_inventory;
create policy employee_branch_scope_gate_parts_inventory on public.parts_inventory
as restrictive for all to authenticated
using (
  private.has_org_branch_access(organization_id,branch_id,'parts')
  or private.has_org_branch_access(organization_id,branch_id,'collision')
)
with check (
  private.has_org_branch_access(organization_id,branch_id,'parts')
);

drop policy if exists employee_permission_collision_inventory_select on public.parts_inventory;
create policy employee_permission_collision_inventory_select on public.parts_inventory
for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id=parts_inventory.organization_id
      and m.user_id=(select auth.uid())
  )
  and private.has_org_permission(organization_id,'collision')
  and private.has_org_branch_access(organization_id,branch_id,'collision')
);
