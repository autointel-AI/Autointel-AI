-- Department boundaries for operational records within each branch.
create policy "Repair department scope select" on public.repair_orders as restrictive
for select to authenticated using (
  branch_id is null or private.is_org_admin(organization_id)
  or exists(select 1 from public.organization_branch_memberships bm
    where bm.organization_id=repair_orders.organization_id and bm.branch_id=repair_orders.branch_id
      and bm.user_id=(select auth.uid()) and coalesce(bm.department,'general') in ('general','service','collision','parts'))
);
create policy "Repair department scope insert" on public.repair_orders as restrictive
for insert to authenticated with check (
  branch_id is null or private.is_org_admin(organization_id)
  or exists(select 1 from public.organization_branch_memberships bm
    where bm.organization_id=repair_orders.organization_id and bm.branch_id=repair_orders.branch_id
      and bm.user_id=(select auth.uid()) and coalesce(bm.department,'general') in ('general','service','collision'))
);
create policy "Repair department scope update" on public.repair_orders as restrictive
for update to authenticated using (
  branch_id is null or private.is_org_admin(organization_id)
  or exists(select 1 from public.organization_branch_memberships bm
    where bm.organization_id=repair_orders.organization_id and bm.branch_id=repair_orders.branch_id
      and bm.user_id=(select auth.uid()) and coalesce(bm.department,'general') in ('general','service','collision'))
) with check (
  branch_id is null or private.is_org_admin(organization_id)
  or exists(select 1 from public.organization_branch_memberships bm
    where bm.organization_id=repair_orders.organization_id and bm.branch_id=repair_orders.branch_id
      and bm.user_id=(select auth.uid()) and coalesce(bm.department,'general') in ('general','service','collision'))
);

create policy "Rental department scope select" on public.rental_contracts as restrictive
for select to authenticated using (
  branch_id is null or private.is_org_admin(organization_id)
  or exists(select 1 from public.organization_branch_memberships bm
    where bm.organization_id=rental_contracts.organization_id and bm.branch_id=rental_contracts.branch_id
      and bm.user_id=(select auth.uid()) and coalesce(bm.department,'general') in ('general','rental'))
);
create policy "Rental department scope insert" on public.rental_contracts as restrictive
for insert to authenticated with check (
  branch_id is null or private.is_org_admin(organization_id)
  or exists(select 1 from public.organization_branch_memberships bm
    where bm.organization_id=rental_contracts.organization_id and bm.branch_id=rental_contracts.branch_id
      and bm.user_id=(select auth.uid()) and coalesce(bm.department,'general') in ('general','rental'))
);
create policy "Rental department scope update" on public.rental_contracts as restrictive
for update to authenticated using (
  branch_id is null or private.is_org_admin(organization_id)
  or exists(select 1 from public.organization_branch_memberships bm
    where bm.organization_id=rental_contracts.organization_id and bm.branch_id=rental_contracts.branch_id
      and bm.user_id=(select auth.uid()) and coalesce(bm.department,'general') in ('general','rental'))
) with check (
  branch_id is null or private.is_org_admin(organization_id)
  or exists(select 1 from public.organization_branch_memberships bm
    where bm.organization_id=rental_contracts.organization_id and bm.branch_id=rental_contracts.branch_id
      and bm.user_id=(select auth.uid()) and coalesce(bm.department,'general') in ('general','rental'))
);

create policy "Tow department scope" on public.tow_jobs as restrictive
for all to authenticated using (
  branch_id is null or private.is_org_admin(organization_id)
  or exists(select 1 from public.organization_branch_memberships bm
    where bm.organization_id=tow_jobs.organization_id and bm.branch_id=tow_jobs.branch_id
      and bm.user_id=(select auth.uid()) and coalesce(bm.department,'general') in ('general','towing','transportation'))
) with check (
  branch_id is null or private.is_org_admin(organization_id)
  or exists(select 1 from public.organization_branch_memberships bm
    where bm.organization_id=tow_jobs.organization_id and bm.branch_id=tow_jobs.branch_id
      and bm.user_id=(select auth.uid()) and coalesce(bm.department,'general') in ('general','towing','transportation'))
);

create policy "Parts department branch scope" on public.parts_inventory as restrictive
for select to authenticated using (
  branch_id is null or private.is_org_admin(organization_id)
  or exists(select 1 from public.organization_branch_memberships bm
    where bm.organization_id=parts_inventory.organization_id and bm.branch_id=parts_inventory.branch_id
      and bm.user_id=(select auth.uid()) and coalesce(bm.department,'general') in ('general','parts'))
);
create policy "Parts department can view assigned branch stock" on public.parts_inventory
for select to authenticated using (
  branch_id is not null and exists(select 1 from public.organization_branch_memberships bm
    where bm.organization_id=parts_inventory.organization_id and bm.branch_id=parts_inventory.branch_id
      and bm.user_id=(select auth.uid()) and coalesce(bm.department,'general') in ('general','parts'))
);
