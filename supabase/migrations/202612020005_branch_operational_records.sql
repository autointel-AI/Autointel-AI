-- Extend branch assignment to core operational records.
-- Nullable branch_id preserves all existing workspace-wide records.
alter table public.vehicles
  add column if not exists branch_id uuid;
alter table public.vehicles
  add constraint vehicles_branch_org_fk
  foreign key (branch_id, organization_id)
  references public.organization_branches (id, organization_id)
  on delete restrict;

alter table public.repair_orders
  add constraint repair_orders_id_org_unique unique (id, organization_id);
alter table public.repair_orders
  add column if not exists branch_id uuid;
alter table public.repair_orders
  add constraint repair_orders_branch_org_fk
  foreign key (branch_id, organization_id)
  references public.organization_branches (id, organization_id)
  on delete restrict;

alter table public.rental_contracts
  add constraint rental_contracts_id_org_unique unique (id, organization_id);
alter table public.rental_contracts
  add column if not exists branch_id uuid;
alter table public.rental_contracts
  add constraint rental_contracts_branch_org_fk
  foreign key (branch_id, organization_id)
  references public.organization_branches (id, organization_id)
  on delete restrict;

alter table public.parts_inventory
  add column if not exists branch_id uuid;
alter table public.parts_inventory
  add constraint parts_inventory_branch_org_fk
  foreign key (branch_id, organization_id)
  references public.organization_branches (id, organization_id)
  on delete restrict;

alter table public.purchase_orders
  add column if not exists branch_id uuid;
alter table public.purchase_orders
  add constraint purchase_orders_branch_org_fk
  foreign key (branch_id, organization_id)
  references public.organization_branches (id, organization_id)
  on delete restrict;

create index if not exists vehicles_org_branch_status_idx
  on public.vehicles (organization_id, branch_id, status);
create index if not exists repair_orders_org_branch_status_idx
  on public.repair_orders (organization_id, branch_id, status);
create index if not exists rental_contracts_org_branch_due_idx
  on public.rental_contracts (organization_id, branch_id, due_at);
create index if not exists parts_inventory_org_branch_active_idx
  on public.parts_inventory (organization_id, branch_id, is_active);
create index if not exists purchase_orders_org_branch_status_idx
  on public.purchase_orders (organization_id, branch_id, status);
