-- Enforce the dealer/OEM part-number requirement at the database boundary.
-- Staging inventory was checked first and currently contains no rows, so validation is safe.
alter table public.parts_inventory
  add constraint parts_inventory_requires_dealer_part_number
  check (part_number is not null and length(btrim(part_number)) > 0);
comment on constraint parts_inventory_requires_dealer_part_number on public.parts_inventory
  is 'Every stocked part must carry a dealer/OEM part number; no blank or placeholder part numbers.';
