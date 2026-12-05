drop policy if exists "Org admins view organization team" on public.organization_memberships;
drop policy if exists "users can view their own memberships" on public.organization_memberships;
create policy organization_memberships_authenticated_select
on public.organization_memberships
for select to authenticated
using (
  private.is_org_admin(organization_id)
  or user_id = (select auth.uid())
);