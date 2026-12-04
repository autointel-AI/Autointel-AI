-- Dealer-owned auction marketplace connections and source preferences.
-- Credentials are intentionally not stored in these tables; provider authorization
-- and secret storage must be completed through approved provider-specific flows.
create table if not exists public.dealer_auction_connections (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  auction_key text not null,
  auction_name text not null,
  status text not null default 'not_connected'
    check (status in ('not_connected','requested','approval_pending','sandbox_testing','connected','paused','rejected')),
  account_label text,
  connection_method text not null default 'provider_api'
    check (connection_method in ('provider_api','oauth','secure_feed','hosted_login')),
  enabled_for_search boolean not null default true,
  last_sync_at timestamptz,
  last_sync_status text,
  last_sync_message text,
  requested_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id, auction_key)
);

create index if not exists dealer_auction_connections_org_idx
  on public.dealer_auction_connections (organization_id, status);

alter table public.dealer_auction_connections enable row level security;
revoke all on public.dealer_auction_connections from anon;
revoke all on public.dealer_auction_connections from authenticated;
grant select, insert, update on public.dealer_auction_connections to authenticated;

drop policy if exists "Members view own auction connections" on public.dealer_auction_connections;
create policy "Members view own auction connections"
on public.dealer_auction_connections for select to authenticated
using (exists (
  select 1 from public.organization_memberships m
  where m.organization_id = dealer_auction_connections.organization_id
    and m.user_id = auth.uid()
));

drop policy if exists "Owners manage auction connections" on public.dealer_auction_connections;
drop policy if exists "Owners insert auction connections" on public.dealer_auction_connections;
drop policy if exists "Owners update auction connections" on public.dealer_auction_connections;
create policy "Owners insert auction connections"
on public.dealer_auction_connections for insert to authenticated
with check (exists (
  select 1 from public.organization_memberships m
  where m.organization_id = dealer_auction_connections.organization_id
    and m.user_id = auth.uid()
    and m.role in ('owner','admin')
));
create policy "Owners update auction connections"
on public.dealer_auction_connections for update to authenticated
using (exists (
  select 1 from public.organization_memberships m
  where m.organization_id = dealer_auction_connections.organization_id
    and m.user_id = auth.uid()
    and m.role in ('owner','admin')
))
with check (exists (
  select 1 from public.organization_memberships m
  where m.organization_id = dealer_auction_connections.organization_id
    and m.user_id = auth.uid()
    and m.role in ('owner','admin')
));

-- Auction inventory is populated only by server-side, provider-authorized sync jobs.
create table if not exists public.dealer_auction_inventory (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  auction_key text not null,
  external_listing_id text not null,
  auction_location text,
  sale_type text,
  vin text,
  year integer,
  make text,
  model text,
  trim text,
  mileage integer,
  announced_condition text,
  current_bid numeric(12,2),
  buy_now_price numeric(12,2),
  sale_end_at timestamptz,
  listing_url text,
  photo_urls jsonb not null default '[]'::jsonb,
  provider_payload jsonb not null default '{}'::jsonb,
  last_seen_at timestamptz not null default now(),
  imported_vehicle_id uuid,
  purchase_status text not null default 'listing'
    check (purchase_status in ('listing','won','paid','transporting','received','imported','cancelled')),
  purchase_price numeric(12,2),
  auction_fees numeric(12,2),
  transport_cost numeric(12,2),
  purchased_at timestamptz,
  title_status text,
  purchase_reference text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id, auction_key, external_listing_id)
);

create index if not exists dealer_auction_inventory_search_idx
  on public.dealer_auction_inventory (organization_id, year desc, make, model);
create index if not exists dealer_auction_inventory_vin_idx
  on public.dealer_auction_inventory (organization_id, vin);
create index if not exists dealer_auction_inventory_imported_vehicle_idx
  on public.dealer_auction_inventory (organization_id, imported_vehicle_id);

alter table public.dealer_auction_inventory enable row level security;
revoke all on public.dealer_auction_inventory from anon;
revoke all on public.dealer_auction_inventory from authenticated;
grant select on public.dealer_auction_inventory to authenticated;
grant select, insert, update on public.dealer_auction_inventory to service_role;

drop policy if exists "Members view own auction inventory" on public.dealer_auction_inventory;
create policy "Members view own auction inventory"
on public.dealer_auction_inventory for select to authenticated
using (exists (
  select 1 from public.organization_memberships m
  where m.organization_id = dealer_auction_inventory.organization_id
    and m.user_id = auth.uid()
));
