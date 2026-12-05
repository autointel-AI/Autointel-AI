-- Connect digital inspections to service work and enforce the same branch boundary on records and media.
alter table public.vehicle_inspections
  add column if not exists branch_id uuid,
  add column if not exists repair_order_id uuid;

alter table public.vehicle_inspections
  add constraint vehicle_inspections_branch_org_fk
    foreign key (branch_id, organization_id)
    references public.organization_branches(id, organization_id) on delete restrict,
  add constraint vehicle_inspections_repair_order_org_fk
    foreign key (repair_order_id, organization_id)
    references public.repair_orders(id, organization_id) on delete restrict;

create index if not exists vehicle_inspections_branch_org_idx
  on public.vehicle_inspections(branch_id, organization_id, inspection_date desc)
  where branch_id is not null;
create index if not exists vehicle_inspections_repair_order_org_idx
  on public.vehicle_inspections(repair_order_id, organization_id)
  where repair_order_id is not null;
create index if not exists vehicle_inspections_vehicle_org_fk_idx
  on public.vehicle_inspections(vehicle_id, organization_id);
create index if not exists vehicle_inspection_photos_inspection_fk_idx
  on public.vehicle_inspection_photos(inspection_id, organization_id, vehicle_id);
create index if not exists vehicle_inspection_photos_created_by_fk_idx
  on public.vehicle_inspection_photos(created_by);
create index if not exists vehicle_inspections_created_by_fk_idx
  on public.vehicle_inspections(created_by);
create index if not exists vehicle_inspections_completed_by_fk_idx
  on public.vehicle_inspections(completed_by)
  where completed_by is not null;

create or replace function private.guard_vehicle_inspection_links()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_vehicle_branch uuid;
  v_order_branch uuid;
  v_order_vehicle uuid;
begin
  select v.branch_id into v_vehicle_branch
  from public.vehicles v
  where v.id = new.vehicle_id and v.organization_id = new.organization_id;
  if not found then
    raise exception 'The inspection vehicle was not found in this organization.';
  end if;

  if new.repair_order_id is not null then
    select ro.branch_id, ro.vehicle_id
      into v_order_branch, v_order_vehicle
    from public.repair_orders ro
    where ro.id = new.repair_order_id
      and ro.organization_id = new.organization_id;
    if not found then
      raise exception 'The linked repair order was not found in this organization.';
    end if;
    if v_order_vehicle is distinct from new.vehicle_id then
      raise exception 'The inspection and repair order must reference the same vehicle.';
    end if;
    if new.branch_id is null then
      new.branch_id := coalesce(v_order_branch, v_vehicle_branch);
    elsif v_order_branch is not null and new.branch_id is distinct from v_order_branch then
      raise exception 'The inspection and repair order must belong to the same branch.';
    end if;
  elsif new.branch_id is null then
    new.branch_id := v_vehicle_branch;
  end if;

  if v_vehicle_branch is not null and new.branch_id is distinct from v_vehicle_branch then
    raise exception 'The inspection must remain in the vehicle assigned branch.';
  end if;
  return new;
end;
$function$;
drop trigger if exists vehicle_inspections_link_guard on public.vehicle_inspections;
create trigger vehicle_inspections_link_guard
  before insert or update of organization_id, vehicle_id, branch_id, repair_order_id
  on public.vehicle_inspections
  for each row execute function private.guard_vehicle_inspection_links();
revoke all on function private.guard_vehicle_inspection_links() from public, anon, authenticated;

create or replace function private.guard_vehicle_inspection_update()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $function$
begin
  if old.status in ('completed','cancelled') then
    raise exception 'Completed or cancelled inspections are locked. Create a follow-up inspection instead.';
  end if;
  if new.organization_id is distinct from old.organization_id
    or new.vehicle_id is distinct from old.vehicle_id
    or (old.branch_id is not null and new.branch_id is distinct from old.branch_id)
    or new.created_by is distinct from old.created_by then
    raise exception 'Inspection organization, assigned branch, vehicle and creator cannot be changed.';
  end if;
  return new;
end;
$function$;
revoke all on function private.guard_vehicle_inspection_update() from public, anon, authenticated;

-- Restrictive policies AND with the existing organization membership policies.
drop policy if exists "Vehicle inspection branch scope select" on public.vehicle_inspections;
create policy "Vehicle inspection branch scope select"
  on public.vehicle_inspections as restrictive for select to authenticated
  using (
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
    branch_id is null
    or private.is_org_admin(organization_id)
    or exists (
      select 1 from public.organization_branch_memberships bm
      where bm.organization_id = vehicle_inspections.organization_id
        and bm.branch_id = vehicle_inspections.branch_id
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
      where i.id = vehicle_inspection_photos.inspection_id
        and i.organization_id = vehicle_inspection_photos.organization_id
        and i.vehicle_id = vehicle_inspection_photos.vehicle_id
        and (
          i.branch_id is null
          or private.is_org_admin(i.organization_id)
          or exists (
            select 1 from public.organization_branch_memberships bm
            where bm.organization_id = i.organization_id
              and bm.branch_id = i.branch_id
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
      where i.id = vehicle_inspection_photos.inspection_id
        and i.organization_id = vehicle_inspection_photos.organization_id
        and i.vehicle_id = vehicle_inspection_photos.vehicle_id
        and i.status = 'draft'
        and (
          i.branch_id is null
          or private.is_org_admin(i.organization_id)
          or exists (
            select 1 from public.organization_branch_memberships bm
            where bm.organization_id = i.organization_id
              and bm.branch_id = i.branch_id
              and bm.user_id = (select auth.uid())
              and (bm.is_branch_manager or coalesce(bm.department,'general') in ('general','service','collision','management'))
          )
        )
    )
  );

-- Storage access is additionally constrained by the parent inspection's branch.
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
        where i.organization_id = (storage.foldername(name))[1]::uuid
          and i.vehicle_id = (storage.foldername(name))[2]::uuid
          and i.id = (storage.foldername(name))[3]::uuid
          and (
            i.branch_id is null
            or private.is_org_admin(i.organization_id)
            or exists (
              select 1 from public.organization_branch_memberships bm
              where bm.organization_id = i.organization_id
                and bm.branch_id = i.branch_id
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
        where i.organization_id = (storage.foldername(name))[1]::uuid
          and i.vehicle_id = (storage.foldername(name))[2]::uuid
          and i.id = (storage.foldername(name))[3]::uuid
          and i.status = 'draft'
          and (
            i.branch_id is null
            or private.is_org_admin(i.organization_id)
            or exists (
              select 1 from public.organization_branch_memberships bm
              where bm.organization_id = i.organization_id
                and bm.branch_id = i.branch_id
                and bm.user_id = (select auth.uid())
                and (bm.is_branch_manager or coalesce(bm.department,'general') in ('general','service','collision','management'))
            )
          )
      )
      else false
    end
  );

grant update (branch_id, repair_order_id) on public.vehicle_inspections to authenticated;
