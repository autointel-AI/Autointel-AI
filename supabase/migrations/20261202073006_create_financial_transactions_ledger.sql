create table if not exists public.financial_transactions (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  transaction_date date not null default current_date,
  direction text not null check (direction in ('income','expense')),
  department text not null check (department in ('dealership','service','collision','rental','towing','transport','parts','general')),
  category text not null,
  amount numeric(14,2) not null check (amount > 0),
  currency text not null default 'USD' check (currency = 'USD'),
  description text not null,
  reference_number text,
  counterparty text,
  payment_method text,
  vehicle_id uuid references public.vehicles(id) on delete set null,
  repair_order_id uuid references public.repair_orders(id) on delete set null,
  rental_contract_id uuid references public.rental_contracts(id) on delete set null,
  tow_job_id uuid references public.tow_jobs(id) on delete set null,
  status text not null default 'posted' check (status in ('posted','void')),
  notes text,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint financial_transaction_description_nonempty check (length(trim(description)) > 0),
  constraint financial_transaction_category_nonempty check (length(trim(category)) > 0)
);
create index if not exists financial_transactions_org_date_idx on public.financial_transactions (organization_id, transaction_date desc);
create index if not exists financial_transactions_org_department_date_idx on public.financial_transactions (organization_id, department, transaction_date desc);
create index if not exists financial_transactions_org_vehicle_idx on public.financial_transactions (organization_id, vehicle_id) where vehicle_id is not null;
create index if not exists financial_transactions_org_repair_idx on public.financial_transactions (organization_id, repair_order_id) where repair_order_id is not null;
create index if not exists financial_transactions_org_rental_idx on public.financial_transactions (organization_id, rental_contract_id) where rental_contract_id is not null;
create index if not exists financial_transactions_org_tow_idx on public.financial_transactions (organization_id, tow_job_id) where tow_job_id is not null;
alter table public.financial_transactions enable row level security;
create policy "Owners and admins can view organization financial transactions" on public.financial_transactions for select to authenticated using (exists (select 1 from public.organization_memberships m where m.organization_id = financial_transactions.organization_id and m.user_id = (select auth.uid()) and m.role in ('owner','admin')));
create policy "Owners and admins can create organization financial transactions" on public.financial_transactions for insert to authenticated with check (created_by = (select auth.uid()) and exists (select 1 from public.organization_memberships m where m.organization_id = financial_transactions.organization_id and m.user_id = (select auth.uid()) and m.role in ('owner','admin')));
create policy "Owners and admins can update organization financial transactions" on public.financial_transactions for update to authenticated using (exists (select 1 from public.organization_memberships m where m.organization_id = financial_transactions.organization_id and m.user_id = (select auth.uid()) and m.role in ('owner','admin'))) with check (created_by = (select auth.uid()) and exists (select 1 from public.organization_memberships m where m.organization_id = financial_transactions.organization_id and m.user_id = (select auth.uid()) and m.role in ('owner','admin')));
create policy "Owners and admins can delete organization financial transactions" on public.financial_transactions for delete to authenticated using (exists (select 1 from public.organization_memberships m where m.organization_id = financial_transactions.organization_id and m.user_id = (select auth.uid()) and m.role in ('owner','admin')));
grant select, insert, update, delete on public.financial_transactions to authenticated;
