-- Keep the composite unique index referenced by vehicle foreign keys; remove only the redundant duplicate constraint.
alter table public.vehicles drop constraint if exists vehicles_id_org_unique;
