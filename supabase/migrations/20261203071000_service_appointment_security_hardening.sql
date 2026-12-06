-- Harden appointment dispatch checks and event-history branch isolation.
create or replace function private.guard_service_appointment_write()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_order_branch uuid;
  v_order_vehicle uuid;
  v_has_branch_capability boolean;
begin
  if tg_op = 'UPDATE' then
    if new.organization_id is distinct from old.organization_id
      or new.branch_id is distinct from old.branch_id
      or new.created_by is distinct from old.created_by then
      raise exception 'Appointment organization, branch and creator cannot be changed.';
    end if;

    if old.status in ('completed','cancelled','no_show') and new is distinct from old then
      raise exception 'This appointment is closed. Create a new appointment instead.';
    end if;

    if old.status is distinct from new.status and not (
      (old.status = 'scheduled' and new.status in ('confirmed','checked_in','cancelled','no_show'))
      or (old.status = 'confirmed' and new.status in ('scheduled','checked_in','cancelled','no_show'))
      or (old.status = 'checked_in' and new.status in ('in_progress','cancelled'))
      or (old.status = 'in_progress' and new.status in ('completed','cancelled'))
    ) then
      raise exception 'Invalid appointment status transition: % to %.', old.status, new.status;
    end if;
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
    if v_order_branch is distinct from new.branch_id then
      raise exception 'The appointment and repair order must belong to the same branch.';
    end if;
    if new.vehicle_id is not null and v_order_vehicle is not null
      and new.vehicle_id is distinct from v_order_vehicle then
      raise exception 'The appointment vehicle must match the linked repair order vehicle.';
    end if;
    if new.vehicle_id is null then
      new.vehicle_id := v_order_vehicle;
    end if;
  end if;

  if new.assigned_technician_id is not null then
    select (bm.is_branch_manager or coalesce(bm.department,'general') in ('general','service','collision','management'))
      into v_has_branch_capability
    from public.organization_branch_memberships bm
    where bm.organization_id = new.organization_id
      and bm.branch_id = new.branch_id
      and bm.user_id = new.assigned_technician_id;
    if coalesce(v_has_branch_capability,false) is not true then
      raise exception 'The assigned technician must have service-capable membership at this branch.';
    end if;
  end if;

  if new.assigned_advisor_id is not null then
    select (bm.is_branch_manager or coalesce(bm.department,'general') in ('general','service','collision','management'))
      into v_has_branch_capability
    from public.organization_branch_memberships bm
    where bm.organization_id = new.organization_id
      and bm.branch_id = new.branch_id
      and bm.user_id = new.assigned_advisor_id;
    if coalesce(v_has_branch_capability,false) is not true then
      raise exception 'The assigned advisor must have service-capable membership at this branch.';
    end if;
  end if;

  if new.status not in ('cancelled','no_show','completed') then
    if new.assigned_technician_id is not null then
      perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(
        'service-appointment-technician:' || new.organization_id::text || ':' ||
        new.branch_id::text || ':' || new.assigned_technician_id::text, 0
      ));
      if exists (
        select 1 from public.service_appointments a
        where a.organization_id = new.organization_id
          and a.branch_id = new.branch_id
          and a.assigned_technician_id = new.assigned_technician_id
          and a.id is distinct from new.id
          and a.status not in ('cancelled','no_show','completed')
          and a.starts_at < new.ends_at and a.ends_at > new.starts_at
      ) then
        raise exception 'The selected technician already has an overlapping appointment.';
      end if;
    end if;

    if new.service_bay is not null then
      perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(
        'service-appointment-bay:' || new.organization_id::text || ':' ||
        new.branch_id::text || ':' || lower(btrim(new.service_bay)), 0
      ));
      if exists (
        select 1 from public.service_appointments a
        where a.organization_id = new.organization_id
          and a.branch_id = new.branch_id
          and lower(btrim(a.service_bay)) = lower(btrim(new.service_bay))
          and a.id is distinct from new.id
          and a.status not in ('cancelled','no_show','completed')
          and a.starts_at < new.ends_at and a.ends_at > new.starts_at
      ) then
        raise exception 'The selected service bay already has an overlapping appointment.';
      end if;
    end if;
  end if;

  new.updated_at := pg_catalog.now();
  return new;
end;
$function$;
revoke all on function private.guard_service_appointment_write() from public, anon, authenticated;

drop policy if exists "Service appointment event branch scope select" on public.service_appointment_events;
create policy "Service appointment event branch scope select"
  on public.service_appointment_events as restrictive for select to authenticated
  using (
    private.is_org_admin(organization_id)
    or exists (
      select 1
      from public.service_appointments a
      join public.organization_branch_memberships bm
        on bm.organization_id = a.organization_id
       and bm.branch_id = a.branch_id
      where a.id = service_appointment_events.appointment_id
        and a.organization_id = service_appointment_events.organization_id
        and bm.user_id = (select auth.uid())
        and (bm.is_branch_manager or coalesce(bm.department,'general') in ('general','service','collision','management'))
    )
  );
