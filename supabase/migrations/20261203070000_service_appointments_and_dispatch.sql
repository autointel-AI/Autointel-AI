-- AutoIntel service scheduling foundation. Staging-first; additive and organization/branch scoped.
create table if not exists public.service_appointments (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  branch_id uuid not null,
  vehicle_id uuid,
  customer_id uuid,
  repair_order_id uuid,
  customer_name text not null check (length(btrim(customer_name)) between 1 and 160),
  customer_phone text,
  customer_email text,
  appointment_type text not null default 'maintenance'
    check (appointment_type in ('maintenance','diagnostic','repair','collision','inspection','tires','other')),
  status text not null default 'scheduled'
    check (status in ('scheduled','confirmed','checked_in','in_progress','completed','cancelled','no_show')),
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  promised_at timestamptz,
  service_bay text check (service_bay is null or length(btrim(service_bay)) between 1 and 80),
  assigned_technician_id uuid,
  assigned_advisor_id uuid,
  customer_concern text,
  internal_notes text,
  source text not null default 'staff' check (source in ('staff','customer_portal','phone','website','import')),
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint service_appointments_id_org_unique unique (id, organization_id),
  constraint service_appointments_time_check check (ends_at > starts_at),
  constraint service_appointments_branch_fk foreign key (branch_id, organization_id)
    references public.organization_branches(id, organization_id) on delete restrict,
  constraint service_appointments_vehicle_fk foreign key (vehicle_id, organization_id)
    references public.vehicles(id, organization_id) on delete restrict,
  constraint service_appointments_customer_fk foreign key (customer_id, organization_id)
    references public.customers(id, organization_id) on delete restrict,
  constraint service_appointments_repair_order_fk foreign key (repair_order_id, organization_id)
    references public.repair_orders(id, organization_id) on delete restrict,
  constraint service_appointments_technician_branch_fk foreign key (organization_id, branch_id, assigned_technician_id)
    references public.organization_branch_memberships(organization_id, branch_id, user_id) on delete restrict,
  constraint service_appointments_advisor_branch_fk foreign key (organization_id, branch_id, assigned_advisor_id)
    references public.organization_branch_memberships(organization_id, branch_id, user_id) on delete restrict
);

create index if not exists service_appointments_org_branch_start_idx
  on public.service_appointments(organization_id, branch_id, starts_at);
create index if not exists service_appointments_org_vehicle_start_idx
  on public.service_appointments(organization_id, vehicle_id, starts_at desc)
  where vehicle_id is not null;
create index if not exists service_appointments_org_repair_order_idx
  on public.service_appointments(organization_id, repair_order_id)
  where repair_order_id is not null;
create index if not exists service_appointments_org_technician_start_idx
  on public.service_appointments(organization_id, assigned_technician_id, starts_at)
  where assigned_technician_id is not null;
create index if not exists service_appointments_org_advisor_start_idx
  on public.service_appointments(organization_id, assigned_advisor_id, starts_at)
  where assigned_advisor_id is not null;

alter table public.service_appointments enable row level security;

drop policy if exists "Organization members view service appointments" on public.service_appointments;
create policy "Organization members view service appointments"
  on public.service_appointments for select to authenticated
  using (exists (
    select 1 from public.organization_memberships m
    where m.organization_id = service_appointments.organization_id
      and m.user_id = (select auth.uid())
  ));

drop policy if exists "Organization members create service appointments" on public.service_appointments;
create policy "Organization members create service appointments"
  on public.service_appointments for insert to authenticated
  with check (
    created_by = (select auth.uid())
    and exists (
      select 1 from public.organization_memberships m
      where m.organization_id = service_appointments.organization_id
        and m.user_id = (select auth.uid())
    )
  );

drop policy if exists "Organization members update service appointments" on public.service_appointments;
create policy "Organization members update service appointments"
  on public.service_appointments for update to authenticated
  using (exists (
    select 1 from public.organization_memberships m
    where m.organization_id = service_appointments.organization_id
      and m.user_id = (select auth.uid())
  ))
  with check (exists (
    select 1 from public.organization_memberships m
    where m.organization_id = service_appointments.organization_id
      and m.user_id = (select auth.uid())
  ));

-- Branch restriction is restrictive so it ANDs with the organization membership policies above.
drop policy if exists "Service appointment branch scope select" on public.service_appointments;
create policy "Service appointment branch scope select"
  on public.service_appointments as restrictive for select to authenticated
  using (
    private.is_org_admin(organization_id)
    or exists (
      select 1 from public.organization_branch_memberships bm
      where bm.organization_id = service_appointments.organization_id
        and bm.branch_id = service_appointments.branch_id
        and bm.user_id = (select auth.uid())
        and (bm.is_branch_manager or coalesce(bm.department,'general') in ('general','service','collision','management'))
    )
  );

drop policy if exists "Service appointment branch scope insert" on public.service_appointments;
create policy "Service appointment branch scope insert"
  on public.service_appointments as restrictive for insert to authenticated
  with check (
    private.is_org_admin(organization_id)
    or exists (
      select 1 from public.organization_branch_memberships bm
      where bm.organization_id = service_appointments.organization_id
        and bm.branch_id = service_appointments.branch_id
        and bm.user_id = (select auth.uid())
        and (bm.is_branch_manager or coalesce(bm.department,'general') in ('general','service','collision','management'))
    )
  );

drop policy if exists "Service appointment branch scope update" on public.service_appointments;
create policy "Service appointment branch scope update"
  on public.service_appointments as restrictive for update to authenticated
  using (
    private.is_org_admin(organization_id)
    or exists (
      select 1 from public.organization_branch_memberships bm
      where bm.organization_id = service_appointments.organization_id
        and bm.branch_id = service_appointments.branch_id
        and bm.user_id = (select auth.uid())
        and (bm.is_branch_manager or coalesce(bm.department,'general') in ('general','service','collision','management'))
    )
  )
  with check (
    private.is_org_admin(organization_id)
    or exists (
      select 1 from public.organization_branch_memberships bm
      where bm.organization_id = service_appointments.organization_id
        and bm.branch_id = service_appointments.branch_id
        and bm.user_id = (select auth.uid())
        and (bm.is_branch_manager or coalesce(bm.department,'general') in ('general','service','collision','management'))
    )
  );

grant select, insert, update on public.service_appointments to authenticated;
revoke delete on public.service_appointments from anon, authenticated;
revoke all on public.service_appointments from anon;

create or replace function private.guard_service_appointment_write()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $function$
declare
  v_actor uuid := (select auth.uid());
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

drop trigger if exists service_appointments_guard_write on public.service_appointments;
create trigger service_appointments_guard_write
  before insert or update on public.service_appointments
  for each row execute function private.guard_service_appointment_write();

revoke all on function private.guard_service_appointment_write() from public, anon, authenticated;

-- Appointment events are append-only and visible only to members of the owning organization.
create table if not exists public.service_appointment_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  appointment_id uuid not null,
  event_type text not null check (event_type in ('created','rescheduled','assigned','status_changed','details_updated')),
  from_status text,
  to_status text,
  actor_user_id uuid references auth.users(id) on delete set null,
  details jsonb not null default '{}'::jsonb check (jsonb_typeof(details) = 'object'),
  created_at timestamptz not null default now(),
  constraint service_appointment_events_appointment_fk foreign key (appointment_id, organization_id)
    references public.service_appointments(id, organization_id) on delete cascade
);
create index if not exists service_appointment_events_org_appointment_idx
  on public.service_appointment_events(organization_id, appointment_id, created_at desc);
alter table public.service_appointment_events enable row level security;
drop policy if exists "Organization members view service appointment events" on public.service_appointment_events;
create policy "Organization members view service appointment events"
  on public.service_appointment_events for select to authenticated
  using (exists (
    select 1 from public.organization_memberships m
    where m.organization_id = service_appointment_events.organization_id
      and m.user_id = (select auth.uid())
  ));
revoke all on public.service_appointment_events from anon, authenticated;

create or replace function private.log_service_appointment_event()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_event text;
  v_from text;
  v_to text;
  v_details jsonb := '{}'::jsonb;
begin
  if tg_op = 'INSERT' then
    v_event := 'created';
    v_to := new.status;
    v_details := jsonb_build_object(
      'starts_at', new.starts_at,
      'ends_at', new.ends_at,
      'branch_id', new.branch_id,
      'assigned_technician_id', new.assigned_technician_id,
      'assigned_advisor_id', new.assigned_advisor_id,
      'service_bay', new.service_bay
    );
  else
    v_from := old.status;
    v_to := new.status;
    if old.status is distinct from new.status then
      v_event := 'status_changed';
    elsif old.starts_at is distinct from new.starts_at or old.ends_at is distinct from new.ends_at then
      v_event := 'rescheduled';
    elsif old.assigned_technician_id is distinct from new.assigned_technician_id
      or old.assigned_advisor_id is distinct from new.assigned_advisor_id
      or old.service_bay is distinct from new.service_bay then
      v_event := 'assigned';
    else
      v_event := 'details_updated';
    end if;
    v_details := jsonb_build_object(
      'starts_at', new.starts_at,
      'ends_at', new.ends_at,
      'assigned_technician_id', new.assigned_technician_id,
      'assigned_advisor_id', new.assigned_advisor_id,
      'service_bay', new.service_bay
    );
  end if;

  insert into public.service_appointment_events(
    organization_id, appointment_id, event_type, from_status, to_status, actor_user_id, details
  ) values (
    new.organization_id, new.id, v_event, v_from, v_to, auth.uid(), v_details
  );
  return new;
end;
$function$;

drop trigger if exists service_appointments_event_log on public.service_appointments;
create trigger service_appointments_event_log
  after insert or update on public.service_appointments
  for each row execute function private.log_service_appointment_event();

revoke all on function private.log_service_appointment_event() from public, anon, authenticated;
grant select on public.service_appointment_events to authenticated;
