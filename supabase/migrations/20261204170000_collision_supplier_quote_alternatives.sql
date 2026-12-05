-- Classify manually recorded supplier alternatives and allow authorized
-- collision estimators to view branch-scoped quote data alongside parts staff.
alter table public.parts_supplier_quotes
  add column if not exists part_type text not null default 'unknown';

alter table public.parts_supplier_quotes
  drop constraint if exists parts_supplier_quotes_part_type_check;
alter table public.parts_supplier_quotes
  add constraint parts_supplier_quotes_part_type_check
  check (part_type = any(array['oem','aftermarket','recycled','unknown']::text[]));

drop policy if exists member_permission_gate_parts_supplier_quotes on public.parts_supplier_quotes;
create policy member_permission_gate_parts_supplier_quotes on public.parts_supplier_quotes
as restrictive for all to authenticated
using (
  private.has_org_permission(organization_id,'parts')
  or private.has_org_permission(organization_id,'collision')
)
with check (
  private.has_org_permission(organization_id,'parts')
  or private.has_org_permission(organization_id,'collision')
);

drop policy if exists employee_branch_scope_gate_parts_supplier_quotes on public.parts_supplier_quotes;
create policy employee_branch_scope_gate_parts_supplier_quotes on public.parts_supplier_quotes
as restrictive for all to authenticated
using (
  private.has_org_branch_access(organization_id,branch_id,'parts')
  or private.has_org_branch_access(organization_id,branch_id,'collision')
)
with check (
  private.has_org_branch_access(organization_id,branch_id,'parts')
  or private.has_org_branch_access(organization_id,branch_id,'collision')
);

drop policy if exists employee_permission_parts_quotes_select on public.parts_supplier_quotes;
create policy employee_permission_parts_quotes_select on public.parts_supplier_quotes
for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id=parts_supplier_quotes.organization_id
      and m.user_id=(select auth.uid())
  )
  and (
    private.has_org_permission(organization_id,'parts')
    or private.has_org_permission(organization_id,'collision')
  )
);
