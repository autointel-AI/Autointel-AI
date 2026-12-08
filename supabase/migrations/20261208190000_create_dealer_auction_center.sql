-- Auction Center storage. Provider sync writes inventory with the service role only.
create table if not exists public.dealer_auction_connections (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  auction_key text not null,
  auction_name text not null,
  status text not null default 'requested'
    check (status in ('requested','approval_pending','sandbox_testing','connected','paused','rejected')),
  connection_method text not null default 'provider_api',
  requested_by uuid references auth.users(id) on delete set null,
  account_label text,
  enabled_for_search boolean not null default true,
  last_sync_at timestamptz,
  last_sync_status text,
  last_sync_message text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id, auction_key)
);
create index if not exists dealer_auction_connections_org_idx
  on public.dealer_auction_connections (organization_id);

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
  photo_urls text[] not null default '{}',
  last_seen_at timestamptz not null default now(),
  purchase_status text not null default 'listing',
  purchase_price numeric(12,2),
  auction_fees numeric(12,2),
  transport_cost numeric(12,2),
  purchased_at timestamptz,
  title_status text,
  purchase_reference text,
  imported_vehicle_id uuid references public.vehicles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id, auction_key, external_listing_id)
);
create index if not exists dealer_auction_inventory_org_seen_idx
  on public.dealer_auction_inventory (organization_id, last_seen_at desc);
create index if not exists dealer_auction_inventory_org_vin_idx
  on public.dealer_auction_inventory (organization_id, vin);

alter table public.dealer_auction_connections enable row level security;
alter table public.dealer_auction_inventory enable row level security;

drop policy if exists "Auction connection members can view their organization" on public.dealer_auction_connections;
create policy "Auction connection members can view their organization"
on public.dealer_auction_connections for select to authenticated
using (exists (
  select 1 from public.organization_memberships m
  where m.organization_id = dealer_auction_connections.organization_id
    and m.user_id = (select auth.uid())
));

drop policy if exists "Auction owners and admins can request connections" on public.dealer_auction_connections;
create policy "Auction owners and admins can request connections"
on public.dealer_auction_connections for insert to authenticated
with check (
  status = 'requested'
  and requested_by = (select auth.uid())
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = dealer_auction_connections.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
);

drop policy if exists "Auction owners and admins can update pending requests" on public.dealer_auction_connections;
create policy "Auction owners and admins can update pending requests"
on public.dealer_auction_connections for update to authenticated
using (
  status = 'requested'
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = dealer_auction_connections.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
)
with check (
  status = 'requested'
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = dealer_auction_connections.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
);

drop policy if exists "Auction inventory members can view their organization" on public.dealer_auction_inventory;
create policy "Auction inventory members can view their organization"
on public.dealer_auction_inventory for select to authenticated
using (exists (
  select 1 from public.organization_memberships m
  where m.organization_id = dealer_auction_inventory.organization_id
    and m.user_id = (select auth.uid())
));

grant select, insert, update on public.dealer_auction_connections to authenticated;
grant select on public.dealer_auction_inventory to authenticated;
