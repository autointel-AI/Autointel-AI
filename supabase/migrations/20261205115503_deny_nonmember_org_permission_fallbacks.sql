-- Require explicit organization membership before granting permission or branch access.
-- This closes permissive RLS fallback paths for users with no membership.

create or replace function private.has_org_permission(p_organization_id uuid, p_permission text)
returns boolean
language sql
stable
security definer
set search_path to ''
as $function$
  select case
    when p_organization_id is null or p_permission is null or p_permission = '' then false
    when not exists (
      select 1
      from public.organization_memberships m
      where m.organization_id = p_organization_id
        and m.user_id = (select auth.uid())
    ) then false
    when private.is_org_owner(p_organization_id) then true
    when private.is_org_admin(p_organization_id)
      then p_permission not in ('financials','subscriptions','manage_roles','delete_records')
    else coalesce((
      select (p.permissions ->> p_permission)::boolean
      from public.organization_member_permissions p
      where p.organization_id = p_organization_id
        and p.user_id = (select auth.uid())
    ), false)
  end;
$function$;

create or replace function private.has_org_branch_access(
  p_organization_id uuid,
  p_branch_id uuid,
  p_department text default null
)
returns boolean
language sql
stable
security definer
set search_path to ''
as $function$
  select case
    when p_organization_id is null then false
    when not exists (
      select 1
      from public.organization_memberships m
      where m.organization_id = p_organization_id
        and m.user_id = (select auth.uid())
    ) then false
    when private.is_org_owner(p_organization_id)
      or private.is_org_admin(p_organization_id) then true
    when p_branch_id is null then not exists (
      select 1
      from public.organization_branches b
      where b.organization_id = p_organization_id
    )
    else exists (
      select 1
      from public.organization_branch_memberships bm
      where bm.organization_id = p_organization_id
        and bm.branch_id = p_branch_id
        and bm.user_id = (select auth.uid())
        and (
          coalesce(bm.department, 'general') = 'general'
          or p_department is null
          or bm.department = p_department
        )
    )
  end;
$function$;
