-- Dealer-owned website inventory syndication. Tokens are stored only as SHA-256 digests.
create table if not exists public.vehicle_website_connections (
 id uuid primary key default gen_random_uuid(),
 organization_id uuid not null references public.organizations(id) on delete cascade,
 connection_name text not null default 'Dealer website feed',
 feed_token_hash text not null unique check(feed_token_hash ~ '^[0-9a-f]{64}$'),
 status text not null default 'active' check(status in ('active','paused','revoked')),
 created_by uuid not null default auth.uid() references auth.users(id),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 last_accessed_at timestamptz
);
create index if not exists vehicle_website_connections_org_idx on public.vehicle_website_connections(organization_id);
alter table public.vehicle_website_connections enable row level security;
revoke all on public.vehicle_website_connections from anon, authenticated;
grant select (id,organization_id,connection_name,status,created_by,created_at,updated_at,last_accessed_at) on public.vehicle_website_connections to authenticated;
grant insert (organization_id,connection_name,feed_token_hash,created_by) on public.vehicle_website_connections to authenticated;
grant update (connection_name,status,feed_token_hash,updated_at) on public.vehicle_website_connections to authenticated;
create policy "Owners and admins view website connections" on public.vehicle_website_connections for select to authenticated
 using(exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_website_connections.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
create policy "Owners and admins create website connections" on public.vehicle_website_connections for insert to authenticated
 with check(created_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_website_connections.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
create policy "Owners and admins update website connections" on public.vehicle_website_connections for update to authenticated
 using(exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_website_connections.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')))
 with check(exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_website_connections.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
create table if not exists public.vehicle_listing_profiles (
 id uuid primary key default gen_random_uuid(),
 organization_id uuid not null references public.organizations(id) on delete cascade,
 vehicle_id uuid not null,
 asking_price numeric(12,2) check(asking_price is null or asking_price>=0),
 listing_description text not null default '',
 published_to_website boolean not null default false,
 approved_by uuid references auth.users(id),
 approved_at timestamptz,
 created_by uuid not null default auth.uid() references auth.users(id),
 updated_by uuid not null default auth.uid() references auth.users(id),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 constraint vehicle_listing_profiles_vehicle_org_fk foreign key(vehicle_id,organization_id) references public.vehicles(id,organization_id) on delete cascade,
 constraint vehicle_listing_profiles_org_vehicle_unique unique(organization_id,vehicle_id)
);
create index if not exists vehicle_listing_profiles_published_idx on public.vehicle_listing_profiles(organization_id,published_to_website,updated_at desc);
alter table public.vehicle_listing_profiles enable row level security;
create policy "Organization members view listing profiles" on public.vehicle_listing_profiles for select to authenticated
 using(exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_listing_profiles.organization_id and m.user_id=(select auth.uid())));
create policy "Owners and admins create listing profiles" on public.vehicle_listing_profiles for insert to authenticated
 with check(created_by=(select auth.uid()) and updated_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_listing_profiles.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
create policy "Owners and admins update listing profiles" on public.vehicle_listing_profiles for update to authenticated
 using(exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_listing_profiles.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')))
 with check(updated_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_listing_profiles.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
grant select on public.vehicle_listing_profiles to authenticated;
grant insert (organization_id,vehicle_id,asking_price,listing_description,published_to_website,approved_by,approved_at,created_by,updated_by) on public.vehicle_listing_profiles to authenticated;
grant update (asking_price,listing_description,published_to_website,approved_by,approved_at,updated_by,updated_at) on public.vehicle_listing_profiles to authenticated;
