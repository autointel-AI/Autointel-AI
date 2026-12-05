-- Legacy inspections without an explicit branch inherit the vehicle's branch for RLS.
drop policy if exists "Vehicle inspection branch scope select" on public.vehicle_inspections;
create policy "Vehicle inspection branch scope select"
  on public.vehicle_inspections as restrictive for select to authenticated
  using (
    coalesce(branch_id, (select v.branch_id from public.vehicles v
      where v.id = vehicle_inspections.vehicle_id and v.organization_id = vehicle_inspections.organization_id)) is null
    or private.is_org_admin(organization_id)
    or exists (
      select 1 from public.organization_branch_memberships bm
      where bm.organization_id = vehicle_inspections.organization_id
        and bm.branch_id = coalesce(vehicle_inspections.branch_id, (select v.branch_id from public.vehicles v
          where v.id = vehicle_inspections.vehicle_id and v.organization_id = vehicle_inspections.organization_id))
        and bm.user_id = (select auth.uid())
        and (bm.is_branch_manager or coalesce(bm.department,'general') in ('general','service','collision','management'))
    )
  );

drop policy if exists "Vehicle inspection branch scope insert" on public.vehicle_inspections;
create policy "Vehicle inspection branch scope insert"
  on public.vehicle_inspections as restrictive for insert to authenticated
  with check (
    branch_id is null
    or private.is_org_admin(organization_id)
    or exists (
      select 1 from public.organization_branch_memberships bm
      where bm.organization_id = vehicle_inspections.organization_id
        and bm.branch_id = vehicle_inspections.branch_id
        and bm.user_id = (select auth.uid())
        and (bm.is_branch_manager or coalesce(bm.department,'general') in ('general','service','collision','management'))
    )
  );

drop policy if exists "Vehicle inspection branch scope update" on public.vehicle_inspections;
create policy "Vehicle inspection branch scope update"
  on public.vehicle_inspections as restrictive for update to authenticated
  using (
    coalesce(branch_id, (select v.branch_id from public.vehicles v
      where v.id = vehicle_inspections.vehicle_id and v.organization_id = vehicle_inspections.organization_id)) is null
    or private.is_org_admin(organization_id)
    or exists (
      select 1 from public.organization_branch_memberships bm
      where bm.organization_id = vehicle_inspections.organization_id
        and bm.branch_id = coalesce(vehicle_inspections.branch_id, (select v.branch_id from public.vehicles v
          where v.id = vehicle_inspections.vehicle_id and v.organization_id = vehicle_inspections.organization_id))
        and bm.user_id = (select auth.uid())
        and (bm.is_branch_manager or coalesce(bm.department,'general') in ('general','service','collision','management'))
    )
  )
  with check (
    branch_id is null
    or private.is_org_admin(organization_id)
    or exists (
      select 1 from public.organization_branch_memberships bm
      where bm.organization_id = vehicle_inspections.organization_id
        and bm.branch_id = vehicle_inspections.branch_id
        and bm.user_id = (select auth.uid())
        and (bm.is_branch_manager or coalesce(bm.department,'general') in ('general','service','collision','management'))
    )
  );

drop policy if exists "Vehicle inspection photo branch scope select" on public.vehicle_inspection_photos;
create policy "Vehicle inspection photo branch scope select"
  on public.vehicle_inspection_photos as restrictive for select to authenticated
  using (
    exists (
      select 1 from public.vehicle_inspections i
      join public.vehicles v on v.id = i.vehicle_id and v.organization_id = i.organization_id
      where i.id = vehicle_inspection_photos.inspection_id
        and i.organization_id = vehicle_inspection_photos.organization_id
        and i.vehicle_id = vehicle_inspection_photos.vehicle_id
        and (
          coalesce(i.branch_id,v.branch_id) is null
          or private.is_org_admin(i.organization_id)
          or exists (
            select 1 from public.organization_branch_memberships bm
            where bm.organization_id = i.organization_id
              and bm.branch_id = coalesce(i.branch_id,v.branch_id)
              and bm.user_id = (select auth.uid())
              and (bm.is_branch_manager or coalesce(bm.department,'general') in ('general','service','collision','management'))
          )
        )
    )
  );

drop policy if exists "Vehicle inspection photo branch scope insert" on public.vehicle_inspection_photos;
create policy "Vehicle inspection photo branch scope insert"
  on public.vehicle_inspection_photos as restrictive for insert to authenticated
  with check (
    exists (
      select 1 from public.vehicle_inspections i
      join public.vehicles v on v.id = i.vehicle_id and v.organization_id = i.organization_id
      where i.id = vehicle_inspection_photos.inspection_id
        and i.organization_id = vehicle_inspection_photos.organization_id
        and i.vehicle_id = vehicle_inspection_photos.vehicle_id
        and i.status = 'draft'
        and (
          coalesce(i.branch_id,v.branch_id) is null
          or private.is_org_admin(i.organization_id)
          or exists (
            select 1 from public.organization_branch_memberships bm
            where bm.organization_id = i.organization_id
              and bm.branch_id = coalesce(i.branch_id,v.branch_id)
              and bm.user_id = (select auth.uid())
              and (bm.is_branch_manager or coalesce(bm.department,'general') in ('general','service','collision','management'))
          )
        )
    )
  );

drop policy if exists "Vehicle inspection media branch scope select" on storage.objects;
create policy "Vehicle inspection media branch scope select"
  on storage.objects as restrictive for select to authenticated
  using (
    bucket_id = 'vehicle-inspection-media'
    and case
      when (storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
       and (storage.foldername(name))[2] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
       and (storage.foldername(name))[3] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
      then exists (
        select 1 from public.vehicle_inspections i
        join public.vehicles v on v.id = i.vehicle_id and v.organization_id = i.organization_id
        where i.organization_id = (storage.foldername(name))[1]::uuid
          and i.vehicle_id = (storage.foldername(name))[2]::uuid
          and i.id = (storage.foldername(name))[3]::uuid
          and (
            coalesce(i.branch_id,v.branch_id) is null
            or private.is_org_admin(i.organization_id)
            or exists (
              select 1 from public.organization_branch_memberships bm
              where bm.organization_id = i.organization_id
                and bm.branch_id = coalesce(i.branch_id,v.branch_id)
                and bm.user_id = (select auth.uid())
                and (bm.is_branch_manager or coalesce(bm.department,'general') in ('general','service','collision','management'))
            )
          )
      )
      else false
    end
  );

drop policy if exists "Vehicle inspection media branch scope insert" on storage.objects;
create policy "Vehicle inspection media branch scope insert"
  on storage.objects as restrictive for insert to authenticated
  with check (
    bucket_id = 'vehicle-inspection-media'
    and case
      when (storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
       and (storage.foldername(name))[2] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
       and (storage.foldername(name))[3] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
      then exists (
        select 1 from public.vehicle_inspections i
        join public.vehicles v on v.id = i.vehicle_id and v.organization_id = i.organization_id
        where i.organization_id = (storage.foldername(name))[1]::uuid
          and i.vehicle_id = (storage.foldername(name))[2]::uuid
          and i.id = (storage.foldername(name))[3]::uuid
          and i.status = 'draft'
          and (
            coalesce(i.branch_id,v.branch_id) is null
            or private.is_org_admin(i.organization_id)
            or exists (
              select 1 from public.organization_branch_memberships bm
              where bm.organization_id = i.organization_id
                and bm.branch_id = coalesce(i.branch_id,v.branch_id)
                and bm.user_id = (select auth.uid())
                and (bm.is_branch_manager or coalesce(bm.department,'general') in ('general','service','collision','management'))
            )
          )
      )
      else false
    end
  );
