-- Enforce vehicle module permissions and branch scope even when legacy
-- permissive policies overlap. PostgreSQL permissive policies OR together;
-- these restrictive policies make the access requirements conjunctive.
-- Customer portal users retain read-only access to their own linked vehicles.

create policy vehicles_release_select_guard
  on public.vehicles
  as restrictive
  for select
  to authenticated
  using (
    (
      private.has_org_permission(organization_id, 'vehicles')
      and private.has_org_branch_access(organization_id, branch_id, null)
    )
    or (
      customer_id is not null
      and exists (
        select 1
        from public.customer_portal_access a
        where a.organization_id = vehicles.organization_id
          and a.customer_id = vehicles.customer_id
          and a.user_id = (select auth.uid())
          and a.is_active
      )
    )
  );

create policy vehicles_release_insert_guard
  on public.vehicles
  as restrictive
  for insert
  to authenticated
  with check (
    created_by = (select auth.uid())
    and private.has_org_permission(organization_id, 'vehicles')
    and private.has_org_branch_access(organization_id, branch_id, null)
  );

create policy vehicles_release_update_guard
  on public.vehicles
  as restrictive
  for update
  to authenticated
  using (
    private.has_org_permission(organization_id, 'vehicles')
    and private.has_org_branch_access(organization_id, branch_id, null)
  )
  with check (
    private.has_org_permission(organization_id, 'vehicles')
    and private.has_org_branch_access(organization_id, branch_id, null)
  );

create policy vehicles_release_delete_guard
  on public.vehicles
  as restrictive
  for delete
  to authenticated
  using (
    private.has_org_permission(organization_id, 'vehicles')
    and private.has_org_branch_access(organization_id, branch_id, null)
  );

-- Sales child records inherit the vehicle's organization and branch boundary.
create policy vehicle_appraisals_release_guard
  on public.vehicle_appraisals
  as restrictive
  for all
  to authenticated
  using (
    private.has_org_permission(organization_id, 'sales')
    and exists (
      select 1 from public.vehicles v
      where v.id = vehicle_appraisals.vehicle_id
        and v.organization_id = vehicle_appraisals.organization_id
        and private.has_org_branch_access(v.organization_id, v.branch_id, 'sales')
    )
  )
  with check (
    private.has_org_permission(organization_id, 'sales')
    and exists (
      select 1 from public.vehicles v
      where v.id = vehicle_appraisals.vehicle_id
        and v.organization_id = vehicle_appraisals.organization_id
        and private.has_org_branch_access(v.organization_id, v.branch_id, 'sales')
    )
  );

create policy vehicle_deal_records_release_guard
  on public.vehicle_deal_records
  as restrictive
  for all
  to authenticated
  using (
    private.has_org_permission(organization_id, 'sales')
    and exists (
      select 1 from public.vehicles v
      where v.id = vehicle_deal_records.vehicle_id
        and v.organization_id = vehicle_deal_records.organization_id
        and private.has_org_branch_access(v.organization_id, v.branch_id, 'sales')
    )
  )
  with check (
    private.has_org_permission(organization_id, 'sales')
    and exists (
      select 1 from public.vehicles v
      where v.id = vehicle_deal_records.vehicle_id
        and v.organization_id = vehicle_deal_records.organization_id
        and private.has_org_branch_access(v.organization_id, v.branch_id, 'sales')
    )
  );

create policy vehicle_reports_release_guard
  on public.vehicle_reports
  as restrictive
  for all
  to authenticated
  using (
    private.has_org_permission(organization_id, 'vehicles')
    and exists (
      select 1 from public.vehicles v
      where v.id = vehicle_reports.vehicle_id
        and v.organization_id = vehicle_reports.organization_id
        and private.has_org_branch_access(v.organization_id, v.branch_id, null)
    )
  )
  with check (
    private.has_org_permission(organization_id, 'vehicles')
    and exists (
      select 1 from public.vehicles v
      where v.id = vehicle_reports.vehicle_id
        and v.organization_id = vehicle_reports.organization_id
        and private.has_org_branch_access(v.organization_id, v.branch_id, null)
    )
  );
