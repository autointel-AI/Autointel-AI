-- Cover every new service-scheduling foreign key. Keep the branch/time indexes used by the schedule UI.
create index if not exists service_appointments_branch_org_fk_idx
  on public.service_appointments(branch_id, organization_id);
create index if not exists service_appointments_vehicle_org_fk_idx
  on public.service_appointments(vehicle_id, organization_id)
  where vehicle_id is not null;
create index if not exists service_appointments_customer_org_fk_idx
  on public.service_appointments(customer_id, organization_id)
  where customer_id is not null;
create index if not exists service_appointments_repair_order_org_fk_idx
  on public.service_appointments(repair_order_id, organization_id)
  where repair_order_id is not null;
create index if not exists service_appointments_technician_branch_fk_idx
  on public.service_appointments(organization_id, branch_id, assigned_technician_id)
  where assigned_technician_id is not null;
create index if not exists service_appointments_advisor_branch_fk_idx
  on public.service_appointments(organization_id, branch_id, assigned_advisor_id)
  where assigned_advisor_id is not null;
create index if not exists service_appointments_created_by_fk_idx
  on public.service_appointments(created_by);
create index if not exists service_appointment_events_appointment_fk_idx
  on public.service_appointment_events(appointment_id, organization_id);
create index if not exists service_appointment_events_actor_fk_idx
  on public.service_appointment_events(actor_user_id)
  where actor_user_id is not null;
