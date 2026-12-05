-- The branch-manager flag is only for branch-scoped time review/correction.
-- It must not override the employee's department assignment for task records.
create or replace function private.has_org_branch_access(
  p_organization_id uuid,
  p_branch_id uuid,
  p_department text default null
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when not exists (
      select 1 from public.organization_memberships m
      where m.organization_id=p_organization_id and m.user_id=(select auth.uid())
    ) then true
    when private.is_org_owner(p_organization_id) or private.is_org_admin(p_organization_id) then true
    when p_branch_id is null then not exists (
      select 1 from public.organization_branches b where b.organization_id=p_organization_id
    )
    else exists (
      select 1 from public.organization_branch_memberships bm
      where bm.organization_id=p_organization_id
        and bm.branch_id=p_branch_id
        and bm.user_id=(select auth.uid())
        and (
          coalesce(bm.department,'general')='general'
          or p_department is null
          or bm.department=p_department
        )
    )
  end;
$$;
revoke all on function private.has_org_branch_access(uuid,uuid,text) from public;
grant execute on function private.has_org_branch_access(uuid,uuid,text) to authenticated;
