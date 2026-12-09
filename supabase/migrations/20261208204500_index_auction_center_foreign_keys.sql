-- Cover the foreign keys used by Auction Center row maintenance.
create index if not exists dealer_auction_connections_requested_by_idx
  on public.dealer_auction_connections (requested_by);
create index if not exists dealer_auction_inventory_imported_vehicle_idx
  on public.dealer_auction_inventory (imported_vehicle_id);
