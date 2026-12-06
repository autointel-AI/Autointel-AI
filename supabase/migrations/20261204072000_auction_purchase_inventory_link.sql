alter table public.dealer_auction_inventory
  add column if not exists purchase_status text not null default 'listing'
    check (purchase_status in ('listing','won','paid','transporting','received','imported','cancelled')),
  add column if not exists purchase_price numeric(12,2),
  add column if not exists auction_fees numeric(12,2),
  add column if not exists transport_cost numeric(12,2),
  add column if not exists purchased_at timestamptz,
  add column if not exists title_status text,
  add column if not exists purchase_reference text;

create unique index if not exists vehicles_id_organization_id_uidx
  on public.vehicles (id, organization_id);

create index if not exists dealer_auction_inventory_imported_vehicle_idx
  on public.dealer_auction_inventory (organization_id, imported_vehicle_id);

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'dealer_auction_inventory_imported_vehicle_org_fk'
      and conrelid = 'public.dealer_auction_inventory'::regclass
  ) then
    alter table public.dealer_auction_inventory
      add constraint dealer_auction_inventory_imported_vehicle_org_fk
      foreign key (imported_vehicle_id, organization_id)
      references public.vehicles(id, organization_id);
  end if;
end $$;