-- The shared catalog is global across organizations. Customer-owned/private data must
-- use an organization-scoped store and must never be exposed through these shared tables.
alter table public.parts_catalog_entries drop constraint if exists parts_catalog_entries_source_rights_status_check;
alter table public.parts_catalog_entries add constraint parts_catalog_entries_source_rights_status_check
  check (source_rights_status in ('open_commercial','permission_granted','restricted','unknown'));
alter table public.parts_catalog_fitments drop constraint if exists parts_catalog_fitments_source_rights_status_check;
alter table public.parts_catalog_fitments add constraint parts_catalog_fitments_source_rights_status_check
  check (source_rights_status in ('open_commercial','permission_granted','restricted','unknown'));
alter table public.parts_catalog_diagrams drop constraint if exists parts_catalog_diagrams_source_rights_status_check;
alter table public.parts_catalog_diagrams add constraint parts_catalog_diagrams_source_rights_status_check
  check (source_rights_status in ('open_commercial','permission_granted','restricted','unknown'));
comment on table public.parts_catalog_entries is 'Shared cross-organization catalog. Only open-commercial or explicitly permission-granted data belongs here; private/customer-owned records require a separate organization-scoped store.';
