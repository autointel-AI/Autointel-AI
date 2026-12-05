-- Legacy inspections may have a NULL branch_id while their vehicle is branch-assigned.
-- Apply the same inherited branch scope to both the old-row check and the new-row check.
drop policy if exists "Vehicle inspection branch scope update" on public.vehicle_inspections;

create policy "Vehicle inspection branch scope update"
  on public.vehicle_inspections as restrictive for update to authenticated
  using (
    coalesce(
      branch_id,
      (select v.branch_id from public.vehicles v
       where v.id = vehicle_inspections.vehicle_id
         and v.organization_id = vehicle_inspections.organization_id)
    ) is null
    or private.is_org_admin(organization_id)
    or exists (
      select 1
      from public.organization_branch_memberships bm
      where bm.organization_id = vehicle_inspections.organization_id
        and bm.branch_id = coalesce(
          vehicle_inspections.branch_id,
          (select v.branch_id from public.vehicles v
           where v.id = vehicle_inspections.vehicle_id
             and v.organization_id = vehicle_inspections.organization_id)
        )
        and bm.user_id = (select auth.uid())
        and (bm.is_branch_manager or coalesce(bm.department, 'general') in ('general','service','collision','management'))
    )
  )
  with check (
    coalesce(
      branch_id,
      (select v.branch_id from public.vehicles v
       where v.id = vehicle_inspections.vehicle_id
         and v.organization_id = vehicle_inspections.organization_id)
    ) is null
    or private.is_org_admin(organization_id)
    or exists (
      select 1
      from public.organization_branch_memberships bm
      where bm.organization_id = vehicle_inspections.organization_id
        and bm.branch_id = coalesce(
          vehicle_inspections.branch_id,
          (select v.branch_id from public.vehicles v
           where v.id = vehicle_inspections.vehicle_id
             and v.organization_id = vehicle_inspections.organization_id)
        )
        and bm.user_id = (select auth.uid())
        and (bm.is_branch_manager or coalesce(bm.department, 'general') in ('general','service','collision','management'))
    )
  );
