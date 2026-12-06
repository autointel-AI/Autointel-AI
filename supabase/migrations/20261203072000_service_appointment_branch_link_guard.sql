-- Prevent cross-branch vehicle scheduling and bookings against inactive branches.
create or replace function private.guard_service_appointment_branch_links()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_vehicle_branch uuid;
  v_branch_active boolean;
begin
  select b.is_active into v_branch_active
  from public.organization_branches b
  where b.id = new.branch_id and b.organization_id = new.organization_id;
  if coalesce(v_branch_active,false) is not true then
    raise exception 'Appointments can only be scheduled at an active branch.';
  end if;

  if new.vehicle_id is not null then
    select v.branch_id into v_vehicle_branch
    from public.vehicles v
    where v.id = new.vehicle_id and v.organization_id = new.organization_id;
    if not found then
      raise exception 'The selected vehicle was not found in this organization.';
    end if;
    if v_vehicle_branch is not null and v_vehicle_branch is distinct from new.branch_id then
      raise exception 'The selected vehicle belongs to a different branch.';
    end if;
  end if;
  return new;
end;
$function$;
drop trigger if exists service_appointments_branch_links_guard on public.service_appointments;
create trigger service_appointments_branch_links_guard
  before insert or update of branch_id, organization_id, vehicle_id on public.service_appointments
  for each row execute function private.guard_service_appointment_branch_links();
revoke all on function private.guard_service_appointment_branch_links() from public, anon, authenticated;
