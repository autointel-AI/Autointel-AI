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