-- Require any branch chosen for a clock-in to be active, even for admins.
drop policy if exists "Employees clock in for themselves" on public.employee_time_entries;
create policy "Employees clock in for themselves" on public.employee_time_entries
for insert to authenticated with check (
  user_id=(select auth.uid())
  and exists(select 1 from public.organization_memberships m where m.organization_id=employee_time_entries.organization_id and m.user_id=(select auth.uid()))
  and (branch_id is null or (
    exists(select 1 from public.organization_branches b where b.id=employee_time_entries.branch_id
      and b.organization_id=employee_time_entries.organization_id and b.is_active)
    and (private.is_org_admin(organization_id)
      or exists(select 1 from public.organization_branch_memberships bm
        where bm.organization_id=employee_time_entries.organization_id
          and bm.branch_id=employee_time_entries.branch_id and bm.user_id=(select auth.uid())))
  ))
);
