grant update (imported_vehicle_id, purchase_status, purchased_at, updated_at)
  on public.dealer_auction_inventory to authenticated;

drop policy if exists "Owners link purchased auction vehicles" on public.dealer_auction_inventory;
create policy "Owners link purchased auction vehicles"
on public.dealer_auction_inventory for update to authenticated
using (exists (
  select 1 from public.organization_memberships m
  where m.organization_id = dealer_auction_inventory.organization_id
    and m.user_id = auth.uid()
    and m.role in ('owner','admin')
))
with check (exists (
  select 1 from public.organization_memberships m
  where m.organization_id = dealer_auction_inventory.organization_id
    and m.user_id = auth.uid()
    and m.role in ('owner','admin')
));