-- Performance-only RLS optimization: evaluate auth.uid() once per statement.
-- Authorization predicates and row scope are intentionally unchanged.

drop policy if exists "Members view own auction connections" on public.dealer_auction_connections;
create policy "Members view own auction connections"
on public.dealer_auction_connections
for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = dealer_auction_connections.organization_id
      and m.user_id = (select auth.uid())
  )
);

drop policy if exists "Owners insert auction connections" on public.dealer_auction_connections;
create policy "Owners insert auction connections"
on public.dealer_auction_connections
for insert to authenticated
with check (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = dealer_auction_connections.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text, 'admin'::text])
  )
);

drop policy if exists "Owners update auction connections" on public.dealer_auction_connections;
create policy "Owners update auction connections"
on public.dealer_auction_connections
for update to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = dealer_auction_connections.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text, 'admin'::text])
  )
)
with check (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = dealer_auction_connections.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text, 'admin'::text])
  )
);

drop policy if exists "Members view own auction inventory" on public.dealer_auction_inventory;
create policy "Members view own auction inventory"
on public.dealer_auction_inventory
for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = dealer_auction_inventory.organization_id
      and m.user_id = (select auth.uid())
  )
);

drop policy if exists "Owners link purchased auction vehicles" on public.dealer_auction_inventory;
create policy "Owners link purchased auction vehicles"
on public.dealer_auction_inventory
for update to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = dealer_auction_inventory.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text, 'admin'::text])
  )
)
with check (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = dealer_auction_inventory.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text, 'admin'::text])
  )
);
