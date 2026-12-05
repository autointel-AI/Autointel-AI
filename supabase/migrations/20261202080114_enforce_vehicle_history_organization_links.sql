create unique index if not exists vehicles_organization_id_id_unique
  on public.vehicles(organization_id,id);

alter table public.vehicle_ownership_events
  add constraint vehicle_ownership_events_org_vehicle_fk
  foreign key (organization_id,vehicle_id)
  references public.vehicles(organization_id,id) on delete cascade;

alter table public.vehicle_recall_records
  add constraint vehicle_recall_records_org_vehicle_fk
  foreign key (organization_id,vehicle_id)
  references public.vehicles(organization_id,id) on delete cascade;

alter table public.vehicle_service_reminders
  add constraint vehicle_service_reminders_org_vehicle_fk
  foreign key (organization_id,vehicle_id)
  references public.vehicles(organization_id,id) on delete cascade;

alter table public.vehicle_reports
  add constraint vehicle_reports_org_vehicle_fk
  foreign key (organization_id,vehicle_id)
  references public.vehicles(organization_id,id) on delete cascade;
