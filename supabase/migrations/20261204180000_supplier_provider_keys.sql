-- Add RepairLink as its own provider key; do not overload the generic "other" value.
alter table public.supplier_provider_requests
 drop constraint if exists supplier_provider_requests_provider_key_check;
alter table public.supplier_provider_requests
 add constraint supplier_provider_requests_provider_key_check
 check (provider_key in ('repairlink','partstech','nexpart','other'));
