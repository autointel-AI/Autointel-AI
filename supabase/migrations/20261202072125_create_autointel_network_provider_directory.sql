create table public.network_provider_profiles (
  organization_id uuid primary key references public.organizations(id) on delete cascade,
  company_name text not null check (length(trim(company_name)) between 2 and 160),
  categories text[] not null default '{}'::text[],
  description text,
  contact_phone text,
  contact_email text,
  website_url text,
  street_address text,
  city text,
  state text,
  postal_code text,
  service_radius_miles integer not null default 25 check (service_radius_miles between 1 and 1000),
  accepts_referrals boolean not null default false,
  verification_status text not null default 'pending' check (verification_status in ('pending','verified','rejected','suspended')),
  is_listed boolean not null default false,
  verified_at timestamptz,
  verified_by uuid references auth.users(id),
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint network_provider_categories_valid check (
    cardinality(categories) > 0
    and categories <@ array[
      'dealership','body_shop','mechanic','parts_supplier','towing',
      'rental','transport','insurance_support','finance_provider'
    ]::text[]
  )
);

create index network_provider_categories_gin_idx
  on public.network_provider_profiles using gin(categories);
create index network_provider_location_idx
  on public.network_provider_profiles(state, city);
create index network_provider_listing_idx
  on public.network_provider_profiles(is_listed, verification_status);

alter table public.network_provider_profiles enable row level security;

revoke all on public.network_provider_profiles from anon;
revoke all on public.network_provider_profiles from authenticated;
grant select, insert on public.network_provider_profiles to authenticated;
grant update (
  company_name, categories, description, contact_phone, contact_email,
  website_url, street_address, city, state, postal_code,
  service_radius_miles, accepts_referrals, updated_at
) on public.network_provider_profiles to authenticated;
grant all on public.network_provider_profiles to service_role;

create policy "Network providers are visible to members or verified listings"
on public.network_provider_profiles
for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = network_provider_profiles.organization_id
      and m.user_id = (select auth.uid())
  )
  or (is_listed = true and verification_status = 'verified')
);

create policy "Organization owners and admins register network providers"
on public.network_provider_profiles
for insert to authenticated
with check (
  created_by = (select auth.uid())
  and verification_status = 'pending'
  and is_listed = false
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = network_provider_profiles.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
);

create policy "Organization owners and admins update their network provider profile"
on public.network_provider_profiles
for update to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = network_provider_profiles.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
)
with check (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = network_provider_profiles.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
);
