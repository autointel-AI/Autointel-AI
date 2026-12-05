-- Enforce tenant consistency between a supplier connection and its audit events.
-- The service-role endpoint already writes matching IDs; this FK makes the invariant
-- database-enforced so future server code cannot attach an event to another tenant.
alter table public.supplier_provider_connections
  add constraint supplier_provider_connections_id_org_uidx
  unique (id, organization_id);

alter table public.supplier_provider_connection_events
  add constraint supplier_provider_connection_events_connection_org_fk
  foreign key (connection_id, organization_id)
  references public.supplier_provider_connections (id, organization_id)
  on delete restrict
  not valid;

alter table public.supplier_provider_connection_events
  validate constraint supplier_provider_connection_events_connection_org_fk;
