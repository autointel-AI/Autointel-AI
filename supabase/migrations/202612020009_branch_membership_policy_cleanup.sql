-- Avoid overlapping permissive SELECT policies on branch membership assignments.
drop policy if exists "Admins manage branch assignments" on public.organization_branch_memberships;
create policy "Admins create branch assignments" on public.organization_branch_memberships
for insert to authenticated with check (private.is_org_admin(organization_id)
  and (assigned_by is null or assigned_by=(select auth.uid())));
create policy "Admins update branch assignments" on public.organization_branch_memberships
for update to authenticated using (private.is_org_admin(organization_id))
with check (private.is_org_admin(organization_id)
  and (assigned_by is null or assigned_by=(select auth.uid())));
create policy "Admins delete branch assignments" on public.organization_branch_memberships
for delete to authenticated using (private.is_org_admin(organization_id));
