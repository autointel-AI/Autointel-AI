-- Private collision damage intake, photos and AI assessment workflow.
create table if not exists public.collision_damage_cases (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  created_by uuid not null references auth.users(id),
  branch_id uuid references public.organization_branches(id) on delete set null,
  customer_id uuid references public.customers(id) on delete set null,
  customer_name text not null,
  customer_phone text,
  vehicle_id uuid references public.vehicles(id) on delete set null,
  vin text,
  vehicle_year integer,
  vehicle_make text,
  vehicle_model text,
  vehicle_trim text,
  mileage integer,
  status text not null default 'intake'
    check (status in ('intake','photos_uploaded','analysed','estimate_created','closed')),
  ai_assessment jsonb not null default '{}'::jsonb,
  ai_assessment_model text,
  collision_estimate_id uuid references public.collision_estimates(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists collision_damage_cases_org_idx
  on public.collision_damage_cases (organization_id, created_at desc);
create index if not exists collision_damage_cases_vin_idx
  on public.collision_damage_cases (organization_id, vin);

create table if not exists public.collision_damage_photos (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  damage_case_id uuid not null references public.collision_damage_cases(id) on delete cascade,
  storage_path text not null unique,
  original_filename text not null,
  content_type text not null check (content_type in ('image/jpeg','image/png','image/webp')),
  size_bytes bigint not null check (size_bytes > 0 and size_bytes <= 15728640),
  view_label text,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);

create index if not exists collision_damage_photos_case_idx
  on public.collision_damage_photos (organization_id, damage_case_id, created_at);

alter table public.collision_estimates
  add column if not exists damage_case_id uuid references public.collision_damage_cases(id) on delete set null;

create index if not exists collision_estimates_damage_case_idx
  on public.collision_estimates (organization_id, damage_case_id);

alter table public.collision_damage_cases enable row level security;
alter table public.collision_damage_photos enable row level security;
revoke all on public.collision_damage_cases from anon;
revoke all on public.collision_damage_photos from anon;
revoke all on public.collision_damage_cases from authenticated;
revoke all on public.collision_damage_photos from authenticated;
grant select, insert, update on public.collision_damage_cases to authenticated;
grant select, insert on public.collision_damage_photos to authenticated;

drop policy if exists "Collision damage members view cases" on public.collision_damage_cases;
create policy "Collision damage members view cases"
on public.collision_damage_cases for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = collision_damage_cases.organization_id
      and m.user_id = (select auth.uid())
  )
  and private.has_org_module_access(organization_id, array['collision_suite']::text[])
  and (
    branch_id is null
    or private.is_org_admin(organization_id)
    or exists (
      select 1 from public.organization_branch_memberships bm
      where bm.organization_id = collision_damage_cases.organization_id
        and bm.branch_id = collision_damage_cases.branch_id
        and bm.user_id = (select auth.uid())
        and coalesce(bm.department,'general') = any(array['general','collision','body_shop']::text[])
    )
  )
);

drop policy if exists "Collision damage members create cases" on public.collision_damage_cases;
create policy "Collision damage members create cases"
on public.collision_damage_cases for insert to authenticated
with check (
  created_by = (select auth.uid())
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = collision_damage_cases.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any(array['owner','admin','body_shop','technician']::text[])
  )
  and private.has_org_module_access(organization_id, array['collision_suite']::text[])
  and (
    branch_id is null
    or private.is_org_admin(organization_id)
    or exists (
      select 1 from public.organization_branch_memberships bm
      where bm.organization_id = collision_damage_cases.organization_id
        and bm.branch_id = collision_damage_cases.branch_id
        and bm.user_id = (select auth.uid())
        and coalesce(bm.department,'general') = any(array['general','collision','body_shop']::text[])
    )
  )
);

drop policy if exists "Collision damage authorized roles update cases" on public.collision_damage_cases;
create policy "Collision damage authorized roles update cases"
on public.collision_damage_cases for update to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = collision_damage_cases.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any(array['owner','admin','body_shop','technician']::text[])
  )
  and private.has_org_module_access(organization_id, array['collision_suite']::text[])
)
with check (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = collision_damage_cases.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any(array['owner','admin','body_shop','technician']::text[])
  )
  and private.has_org_module_access(organization_id, array['collision_suite']::text[])
);

drop policy if exists "Collision damage members view photos" on public.collision_damage_photos;
create policy "Collision damage members view photos"
on public.collision_damage_photos for select to authenticated
using (
  exists (
    select 1 from public.collision_damage_cases c
    join public.organization_memberships m on m.organization_id = c.organization_id
    where c.id = collision_damage_photos.damage_case_id
      and c.organization_id = collision_damage_photos.organization_id
      and m.user_id = (select auth.uid())
  )
  and private.has_org_module_access(organization_id, array['collision_suite']::text[])
);

drop policy if exists "Collision damage members add photos" on public.collision_damage_photos;
create policy "Collision damage members add photos"
on public.collision_damage_photos for insert to authenticated
with check (
  created_by = (select auth.uid())
  and exists (
    select 1 from public.collision_damage_cases c
    join public.organization_memberships m on m.organization_id = c.organization_id
    where c.id = collision_damage_photos.damage_case_id
      and c.organization_id = collision_damage_photos.organization_id
      and m.user_id = (select auth.uid())
  )
  and private.has_org_module_access(organization_id, array['collision_suite']::text[])
);

insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('collision-damage','collision-damage',false,15728640,array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set public=false,file_size_limit=excluded.file_size_limit,allowed_mime_types=excluded.allowed_mime_types;

drop policy if exists "Collision members read damage photos" on storage.objects;
create policy "Collision members read damage photos"
on storage.objects for select to authenticated
using (
  bucket_id='collision-damage'
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id::text = split_part(name,'/',1)
      and m.user_id = (select auth.uid())
  )
);

drop policy if exists "Collision members upload damage photos" on storage.objects;
create policy "Collision members upload damage photos"
on storage.objects for insert to authenticated
with check (
  bucket_id='collision-damage'
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id::text = split_part(name,'/',1)
      and m.user_id = (select auth.uid())
      and m.role = any(array['owner','admin','body_shop','technician']::text[])
  )
);

