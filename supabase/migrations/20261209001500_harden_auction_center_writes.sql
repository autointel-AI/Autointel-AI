-- Tighten Auction Center write privileges.
-- Browser clients may request a connection, but provider state and sync metadata remain server-owned.
revoke all privileges on table public.dealer_auction_connections from anon, authenticated;
grant select on table public.dealer_auction_connections to authenticated;
grant insert (organization_id, auction_key, auction_name, requested_by, account_label)
  on public.dealer_auction_connections to authenticated;
grant update (account_label, enabled_for_search, updated_at)
  on public.dealer_auction_connections to authenticated;

-- Auction listings are provider-managed. Authenticated users can only read
-- listings belonging to an organization where they are members.
revoke all privileges on table public.dealer_auction_inventory from anon, authenticated;
grant select on table public.dealer_auction_inventory to authenticated;
