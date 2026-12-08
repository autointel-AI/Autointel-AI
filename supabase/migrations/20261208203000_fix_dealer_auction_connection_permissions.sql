-- Keep provider-controlled connection status server-owned while allowing
-- dealership admins to maintain their account label and search preference.
drop policy if exists "Auction owners and admins can update pending requests" on public.dealer_auction_connections;
create policy "Auction owners and admins can update connection preferences"
on public.dealer_auction_connections for update to authenticated
using (
  status in ('requested','connected')
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = dealer_auction_connections.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
)
with check (
  status in ('requested','connected')
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = dealer_auction_connections.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
);

revoke update on public.dealer_auction_connections from authenticated;
grant update (account_label, enabled_for_search, updated_at)
  on public.dealer_auction_connections to authenticated;
