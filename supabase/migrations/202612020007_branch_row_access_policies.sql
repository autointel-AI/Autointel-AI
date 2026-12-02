-- Branch-aware row visibility and writes. Keep customer-portal self policies intact.
do $$
declare t text;
begin
  foreach t in array array['vehicles','repair_orders','rental_contracts','business_tasks'] loop
    execute format('drop policy if exists %I on public.%I','Branch scope select',t);
    execute format('create policy %I on public.%I as restrictive for select to authenticated using (
      branch_id is null
      or private.is_org_admin(organization_id)
      or exists(select 1 from public.organization_branch_memberships bm
        where bm.organization_id=organization_id and bm.branch_id=branch_id and bm.user_id=(select auth.uid()))
      or not exists(select 1 from public.organization_memberships m
        where m.organization_id=organization_id and m.user_id=(select auth.uid()))
    )','Branch scope select',t);
    execute format('drop policy if exists %I on public.%I','Branch scope insert',t);
    execute format('create policy %I on public.%I as restrictive for insert to authenticated with check (
      branch_id is null
      or private.is_org_admin(organization_id)
      or exists(select 1 from public.organization_branch_memberships bm
        where bm.organization_id=organization_id and bm.branch_id=branch_id and bm.user_id=(select auth.uid()))
    )','Branch scope insert',t);
    execute format('drop policy if exists %I on public.%I','Branch scope update',t);
    execute format('create policy %I on public.%I as restrictive for update to authenticated
      using (branch_id is null or private.is_org_admin(organization_id)
        or exists(select 1 from public.organization_branch_memberships bm
          where bm.organization_id=organization_id and bm.branch_id=branch_id and bm.user_id=(select auth.uid())))
      with check (branch_id is null or private.is_org_admin(organization_id)
        or exists(select 1 from public.organization_branch_memberships bm
          where bm.organization_id=organization_id and bm.branch_id=branch_id and bm.user_id=(select auth.uid())))','Branch scope update',t);
    execute format('drop policy if exists %I on public.%I','Branch scope delete',t);
    execute format('create policy %I on public.%I as restrictive for delete to authenticated using (
      branch_id is null or private.is_org_admin(organization_id)
      or exists(select 1 from public.organization_branch_memberships bm
        where bm.organization_id=organization_id and bm.branch_id=branch_id and bm.user_id=(select auth.uid()))
    )','Branch scope delete',t);
  end loop;
end $$;
