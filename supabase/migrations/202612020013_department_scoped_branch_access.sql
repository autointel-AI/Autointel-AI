-- Enforce the assigned department as well as branch for branch-scoped tasks and clock-ins.
do $$
declare op text; policy_name text;
begin
  foreach op in array array['select','insert','update','delete'] loop
    policy_name := 'Branch department scope '||op;
    execute format('drop policy if exists %I on public.business_tasks',policy_name);
  end loop;
end $$;
create policy "Branch department scope select" on public.business_tasks as restrictive
for select to authenticated using (
  branch_id is null or private.is_org_admin(organization_id)
  or exists(select 1 from public.organization_branch_memberships bm
    where bm.organization_id=business_tasks.organization_id and bm.branch_id=business_tasks.branch_id
      and bm.user_id=(select auth.uid())
      and (coalesce(bm.department,'general')='general'
        or bm.department=business_tasks.department
        or (bm.department='towing' and business_tasks.department='tow')
        or (bm.department='transportation' and business_tasks.department='transport')))
);
create policy "Branch department scope insert" on public.business_tasks as restrictive
for insert to authenticated with check (
  branch_id is null or private.is_org_admin(organization_id)
  or exists(select 1 from public.organization_branch_memberships bm
    where bm.organization_id=business_tasks.organization_id and bm.branch_id=business_tasks.branch_id
      and bm.user_id=(select auth.uid())
      and (coalesce(bm.department,'general')='general'
        or bm.department=business_tasks.department
        or (bm.department='towing' and business_tasks.department='tow')
        or (bm.department='transportation' and business_tasks.department='transport')))
);
create policy "Branch department scope update" on public.business_tasks as restrictive
for update to authenticated using (
  branch_id is null or private.is_org_admin(organization_id)
  or exists(select 1 from public.organization_branch_memberships bm
    where bm.organization_id=business_tasks.organization_id and bm.branch_id=business_tasks.branch_id
      and bm.user_id=(select auth.uid())
      and (coalesce(bm.department,'general')='general'
        or bm.department=business_tasks.department
        or (bm.department='towing' and business_tasks.department='tow')
        or (bm.department='transportation' and business_tasks.department='transport')))
) with check (
  branch_id is null or private.is_org_admin(organization_id)
  or exists(select 1 from public.organization_branch_memberships bm
    where bm.organization_id=business_tasks.organization_id and bm.branch_id=business_tasks.branch_id
      and bm.user_id=(select auth.uid())
      and (coalesce(bm.department,'general')='general'
        or bm.department=business_tasks.department
        or (bm.department='towing' and business_tasks.department='tow')
        or (bm.department='transportation' and business_tasks.department='transport')))
);
create policy "Branch department scope delete" on public.business_tasks as restrictive
for delete to authenticated using (
  branch_id is null or private.is_org_admin(organization_id)
  or exists(select 1 from public.organization_branch_memberships bm
    where bm.organization_id=business_tasks.organization_id and bm.branch_id=business_tasks.branch_id
      and bm.user_id=(select auth.uid())
      and (coalesce(bm.department,'general')='general'
        or bm.department=business_tasks.department
        or (bm.department='towing' and business_tasks.department='tow')
        or (bm.department='transportation' and business_tasks.department='transport')))
);

create or replace function public.employee_clock_in(p_organization_id uuid, p_branch_id uuid default null, p_department text default null)
returns uuid language plpgsql security invoker set search_path = public, private, pg_temp as $$
declare v_user uuid := auth.uid(); v_id uuid;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if not exists(select 1 from public.organization_memberships m where m.organization_id=p_organization_id and m.user_id=v_user) then
    raise exception 'You are not a member of this workspace';
  end if;
  if p_branch_id is not null and not exists(
    select 1 from public.organization_branches b
    where b.id=p_branch_id and b.organization_id=p_organization_id and b.is_active
      and exists(select 1 from public.organization_branch_memberships bm
        where bm.organization_id=p_organization_id and bm.branch_id=p_branch_id and bm.user_id=v_user
          and (coalesce(bm.department,'general')='general'
            or bm.department=nullif(btrim(p_department),'')
            or (bm.department='towing' and p_department='tow')
            or (bm.department='transportation' and p_department='transport')))
  ) and not exists(select 1 from public.organization_memberships m
      where m.organization_id=p_organization_id and m.user_id=v_user and m.role in ('owner','admin')) then
    raise exception 'You are not assigned to this active branch and department';
  end if;
  insert into public.employee_time_entries(organization_id,user_id,branch_id,department)
  values(p_organization_id,v_user,p_branch_id,nullif(btrim(p_department),''))
  returning id into v_id;
  return v_id;
end; $$;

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
          and bm.branch_id=employee_time_entries.branch_id and bm.user_id=(select auth.uid())
          and (coalesce(bm.department,'general')='general'
            or bm.department=employee_time_entries.department
            or (bm.department='towing' and employee_time_entries.department='tow')
            or (bm.department='transportation' and employee_time_entries.department='transport'))))
  ))
);
