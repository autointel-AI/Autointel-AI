-- Shared, provenance-aware catalog for verified dealer/OEM part numbers.
-- Catalog rows are globally readable by signed-in AutoIntel users, but only trusted
-- server-side ingestion (service_role) may write them. Never seed unlicensed dumps.

create table if not exists public.parts_catalog_entries (
  id uuid primary key default gen_random_uuid(),
  manufacturer_name text not null check (length(btrim(manufacturer_name)) between 1 and 120),
  dealer_part_number text not null check (length(btrim(dealer_part_number)) between 1 and 100),
  normalized_part_number text generated always as (upper(regexp_replace(btrim(dealer_part_number), '[^A-Za-z0-9]', '', 'g'))) stored,
  part_name text not null check (length(btrim(part_name)) between 1 and 240),
  category text,
  description text,
  supersedes_entry_id uuid references public.parts_catalog_entries(id) on delete set null,
  verification_status text not null default 'unverified'
    check (verification_status in ('unverified','verified','disputed','retired')),
  verified_at timestamptz,
  source_name text,
  source_reference text,
  source_url text,
  source_rights_status text not null default 'unknown'
    check (source_rights_status in ('open_commercial','customer_owned','permission_granted','restricted','unknown')),
  source_license text,
  commercial_reuse_allowed boolean not null default false,
  attribution_text text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (manufacturer_name, normalized_part_number)
);

create table if not exists public.parts_catalog_fitments (
  id uuid primary key default gen_random_uuid(),
  catalog_entry_id uuid not null references public.parts_catalog_entries(id) on delete cascade,
  year_from smallint not null check (year_from between 1886 and 2200),
  year_to smallint not null check (year_to between 1886 and 2200),
  make text not null check (length(btrim(make)) between 1 and 100),
  model text not null check (length(btrim(model)) between 1 and 120),
  trim_name text,
  engine text,
  submodel text,
  position text,
  fitment_notes text,
  verification_status text not null default 'unverified'
    check (verification_status in ('unverified','verified','disputed','retired')),
  source_name text,
  source_reference text,
  source_rights_status text not null default 'unknown'
    check (source_rights_status in ('open_commercial','customer_owned','permission_granted','restricted','unknown')),
  commercial_reuse_allowed boolean not null default false,
  created_at timestamptz not null default now(),
  check (year_to >= year_from)
);
create unique index if not exists parts_catalog_fitments_identity_idx
  on public.parts_catalog_fitments
  (catalog_entry_id, year_from, year_to, make, model,
   coalesce(trim_name, ''), coalesce(engine, ''), coalesce(submodel, ''), coalesce(position, ''));

create table if not exists public.parts_catalog_diagrams (
  id uuid primary key default gen_random_uuid(),
  title text not null check (length(btrim(title)) between 1 and 200),
  assembly_name text not null check (length(btrim(assembly_name)) between 1 and 160),
  make text,
  model text,
  year_from smallint check (year_from is null or year_from between 1886 and 2200),
  year_to smallint check (year_to is null or year_to between 1886 and 2200),
  engine text,
  diagram_format text not null default 'svg' check (diagram_format in ('svg','png','jpg','webp','pdf')),
  asset_url text not null,
  source_name text,
  source_reference text,
  source_rights_status text not null default 'unknown'
    check (source_rights_status in ('open_commercial','customer_owned','permission_granted','restricted','unknown')),
  source_license text,
  commercial_reuse_allowed boolean not null default false,
  attribution_text text,
  verification_status text not null default 'unverified'
    check (verification_status in ('unverified','verified','disputed','retired')),
  created_at timestamptz not null default now(),
  check (year_from is null or year_to is null or year_to >= year_from)
);

create table if not exists public.parts_catalog_diagram_callouts (
  id uuid primary key default gen_random_uuid(),
  diagram_id uuid not null references public.parts_catalog_diagrams(id) on delete cascade,
  catalog_entry_id uuid not null references public.parts_catalog_entries(id) on delete restrict,
  callout_number text not null check (length(btrim(callout_number)) between 1 and 20),
  x numeric(8,7) not null check (x between 0 and 1),
  y numeric(8,7) not null check (y between 0 and 1),
  label text,
  created_at timestamptz not null default now(),
  unique (diagram_id, callout_number)
);

create index if not exists parts_catalog_entries_number_idx
  on public.parts_catalog_entries (normalized_part_number);
create index if not exists parts_catalog_entries_name_idx
  on public.parts_catalog_entries using gin (to_tsvector('simple', part_name));
create index if not exists parts_catalog_fitments_vehicle_idx
  on public.parts_catalog_fitments (make, model, year_from, year_to);
create index if not exists parts_catalog_diagrams_vehicle_idx
  on public.parts_catalog_diagrams (make, model, year_from, year_to);
create index if not exists parts_catalog_callouts_entry_idx
  on public.parts_catalog_diagram_callouts (catalog_entry_id);

alter table public.parts_catalog_entries enable row level security;
alter table public.parts_catalog_fitments enable row level security;
alter table public.parts_catalog_diagrams enable row level security;
alter table public.parts_catalog_diagram_callouts enable row level security;

drop policy if exists "Authenticated users can read parts catalog entries" on public.parts_catalog_entries;
create policy "Authenticated users can read parts catalog entries"
  on public.parts_catalog_entries for select to authenticated using (true);
drop policy if exists "Authenticated users can read parts catalog fitments" on public.parts_catalog_fitments;
create policy "Authenticated users can read parts catalog fitments"
  on public.parts_catalog_fitments for select to authenticated using (true);
drop policy if exists "Authenticated users can read parts catalog diagrams" on public.parts_catalog_diagrams;
create policy "Authenticated users can read parts catalog diagrams"
  on public.parts_catalog_diagrams for select to authenticated using (true);
drop policy if exists "Authenticated users can read parts catalog callouts" on public.parts_catalog_diagram_callouts;
create policy "Authenticated users can read parts catalog callouts"
  on public.parts_catalog_diagram_callouts for select to authenticated using (true);

revoke all on public.parts_catalog_entries, public.parts_catalog_fitments,
  public.parts_catalog_diagrams, public.parts_catalog_diagram_callouts from anon;
revoke insert, update, delete on public.parts_catalog_entries, public.parts_catalog_fitments,
  public.parts_catalog_diagrams, public.parts_catalog_diagram_callouts from authenticated;
grant select on public.parts_catalog_entries, public.parts_catalog_fitments,
  public.parts_catalog_diagrams, public.parts_catalog_diagram_callouts to authenticated;
grant all on public.parts_catalog_entries, public.parts_catalog_fitments,
  public.parts_catalog_diagrams, public.parts_catalog_diagram_callouts to service_role;

comment on table public.parts_catalog_entries is 'Shared parts catalog. Dealer/OEM part numbers must be sourced and verified; no inferred numbers.';
comment on column public.parts_catalog_entries.commercial_reuse_allowed is 'Must be true only when source terms explicitly permit commercial reuse.';
comment on table public.parts_catalog_fitments is 'Vehicle fitment claims with independent verification and source-rights provenance.';
comment on table public.parts_catalog_diagrams is 'Exploded assembly diagrams with source rights and verification metadata.';
comment on table public.parts_catalog_diagram_callouts is 'Clickable diagram hotspots linked to catalog entries and their dealer/OEM numbers.';
