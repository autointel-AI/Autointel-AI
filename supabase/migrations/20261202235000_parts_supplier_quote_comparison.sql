-- Supplier quote capture and comparison for AutoIntel Parts & Purchasing.
-- Manual quote records only; no live supplier feed is implied by this schema.
create unique index if not exists organization_branches_id_org_uidx
  on public.organization_branches(id,organization_id);
create table public.parts_supplier_quotes (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete restrict,
  branch_id uuid,
  inventory_item_id uuid not null,
  vendor_name text not null check(length(btrim(vendor_name)) > 0),
  vendor_part_number text,
  unit_price numeric(12,2) not null check(unit_price >= 0),
  availability text not null default 'unknown' check(availability in ('in_stock','limited','backorder','unavailable','unknown')),
  delivery_days integer check(delivery_days is null or delivery_days >= 0),
  return_policy text,
  quoted_at timestamptz not null default now(),
  expires_at date,
  source text not null default 'manual' check(source in ('manual','provider_api')),
  external_quote_reference text,
  notes text,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  constraint parts_supplier_quotes_item_org_fk foreign key(inventory_item_id,organization_id)
    references public.parts_inventory(id,organization_id) on delete restrict,
  constraint parts_supplier_quotes_branch_org_fk foreign key(branch_id,organization_id)
    references public.organization_branches(id,organization_id) on delete restrict
);
create index parts_supplier_quotes_compare_idx
  on public.parts_supplier_quotes(organization_id,inventory_item_id,unit_price,delivery_days);
create index parts_supplier_quotes_branch_idx
  on public.parts_supplier_quotes(organization_id,branch_id,quoted_at desc);
alter table public.parts_supplier_quotes enable row level security;
grant select,insert,update on public.parts_supplier_quotes to authenticated;
revoke delete on public.parts_supplier_quotes from authenticated;
create policy parts_supplier_quotes_owner_admin_select on public.parts_supplier_quotes
  for select to authenticated using (exists (
    select 1 from public.organization_memberships m
    where m.organization_id=parts_supplier_quotes.organization_id
      and m.user_id=(select auth.uid()) and m.role in ('owner','admin')
  ));
create policy parts_supplier_quotes_owner_admin_insert on public.parts_supplier_quotes
  for insert to authenticated with check (
    created_by=(select auth.uid()) and exists (
      select 1 from public.organization_memberships m
      where m.organization_id=parts_supplier_quotes.organization_id
        and m.user_id=(select auth.uid()) and m.role in ('owner','admin')
    )
  );
create policy parts_supplier_quotes_owner_admin_update on public.parts_supplier_quotes
  for update to authenticated using (exists (
    select 1 from public.organization_memberships m
    where m.organization_id=parts_supplier_quotes.organization_id
      and m.user_id=(select auth.uid()) and m.role in ('owner','admin')
  )) with check (exists (
    select 1 from public.organization_memberships m
    where m.organization_id=parts_supplier_quotes.organization_id
      and m.user_id=(select auth.uid()) and m.role in ('owner','admin')
  ));
