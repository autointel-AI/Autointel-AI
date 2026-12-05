create table if not exists public.ar_ap_documents (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete restrict,
  direction text not null check (direction in ('receivable','payable')),
  document_number text,
  party_name text not null check (length(trim(party_name)) between 1 and 200),
  customer_id uuid references public.customers(id) on delete restrict,
  issue_date date not null default current_date,
  due_date date not null,
  department text not null default 'general' check (department in ('dealership','service','collision','rental','towing','transport','parts','general')),
  description text not null check (length(trim(description)) > 0),
  subtotal numeric(12,2) not null check (subtotal >= 0),
  tax_amount numeric(12,2) not null default 0 check (tax_amount >= 0),
  total_amount numeric(12,2) not null check (total_amount > 0 and total_amount = subtotal + tax_amount),
  document_status text not null default 'open' check (document_status in ('open','void')),
  vehicle_id uuid references public.vehicles(id) on delete restrict,
  repair_order_id uuid references public.repair_orders(id) on delete restrict,
  rental_contract_id uuid references public.rental_contracts(id) on delete restrict,
  tow_job_id uuid references public.tow_jobs(id) on delete restrict,
  reference_number text,
  notes text,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint ar_ap_documents_id_org_unique unique(id, organization_id)
);
create unique index if not exists ar_ap_documents_org_direction_number_uidx
  on public.ar_ap_documents(organization_id,direction,document_number)
  where document_number is not null and length(trim(document_number)) > 0;
create index if not exists ar_ap_documents_org_due_idx
  on public.ar_ap_documents(organization_id,direction,due_date)
  where document_status = 'open';
create index if not exists ar_ap_documents_customer_idx
  on public.ar_ap_documents(customer_id) where customer_id is not null;

create table if not exists public.ar_ap_payments (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete restrict,
  document_id uuid not null,
  payment_date date not null default current_date,
  amount numeric(12,2) not null check (amount > 0),
  payment_method text check (payment_method is null or payment_method in ('cash','card','ach','check','wire','other')),
  reference_number text,
  notes text,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  constraint ar_ap_payments_document_org_fk
    foreign key(document_id,organization_id)
    references public.ar_ap_documents(id,organization_id) on delete restrict
);
create index if not exists ar_ap_payments_org_date_idx
  on public.ar_ap_payments(organization_id,payment_date desc);
create index if not exists ar_ap_payments_document_idx
  on public.ar_ap_payments(document_id);

alter table public.ar_ap_documents enable row level security;
alter table public.ar_ap_payments enable row level security;
revoke all on public.ar_ap_documents from anon, authenticated;
revoke all on public.ar_ap_payments from anon, authenticated;
grant select,insert,update on public.ar_ap_documents to authenticated;
grant select,insert on public.ar_ap_payments to authenticated;

create policy "Owners and admins can view AR AP documents"
on public.ar_ap_documents for select to authenticated
using (exists(select 1 from public.organization_memberships m where m.organization_id=ar_ap_documents.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
create policy "Owners and admins can create AR AP documents"
on public.ar_ap_documents for insert to authenticated
with check (created_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m where m.organization_id=ar_ap_documents.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
create policy "Owners and admins can update AR AP documents"
on public.ar_ap_documents for update to authenticated
using (exists(select 1 from public.organization_memberships m where m.organization_id=ar_ap_documents.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')))
with check (exists(select 1 from public.organization_memberships m where m.organization_id=ar_ap_documents.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
create policy "Owners and admins can view AR AP payments"
on public.ar_ap_payments for select to authenticated
using (exists(select 1 from public.organization_memberships m where m.organization_id=ar_ap_payments.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
create policy "Owners and admins can record AR AP payments"
on public.ar_ap_payments for insert to authenticated
with check (created_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m where m.organization_id=ar_ap_payments.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));

create or replace function public.validate_ar_ap_document()
returns trigger language plpgsql security invoker set search_path=pg_catalog,public
as $$
begin
 if new.customer_id is not null and not exists(select 1 from public.customers c where c.id=new.customer_id and c.organization_id=new.organization_id) then raise exception 'Customer must belong to the same organization'; end if;
 if new.vehicle_id is not null and not exists(select 1 from public.vehicles v where v.id=new.vehicle_id and v.organization_id=new.organization_id) then raise exception 'Vehicle must belong to the same organization'; end if;
 if new.repair_order_id is not null and not exists(select 1 from public.repair_orders r where r.id=new.repair_order_id and r.organization_id=new.organization_id) then raise exception 'Repair order must belong to the same organization'; end if;
 if new.rental_contract_id is not null and not exists(select 1 from public.rental_contracts r where r.id=new.rental_contract_id and r.organization_id=new.organization_id) then raise exception 'Rental contract must belong to the same organization'; end if;
 if new.tow_job_id is not null and not exists(select 1 from public.tow_jobs t where t.id=new.tow_job_id and t.organization_id=new.organization_id) then raise exception 'Tow job must belong to the same organization'; end if;
 if tg_op='UPDATE' then
   if exists(select 1 from public.ar_ap_payments p where p.document_id=old.id) and (to_jsonb(new)-'due_date'-'notes'-'updated_at') is distinct from (to_jsonb(old)-'due_date'-'notes'-'updated_at') then raise exception 'A document with recorded payments cannot have its financial details changed'; end if;
   if new.document_status='void' and exists(select 1 from public.ar_ap_payments p where p.document_id=old.id) then raise exception 'A document with recorded payments cannot be voided'; end if;
   new.updated_at=now();
 end if;
 return new;
end;
$$;
revoke all on function public.validate_ar_ap_document() from public,anon,authenticated;
create trigger ar_ap_documents_validate before insert or update on public.ar_ap_documents for each row execute function public.validate_ar_ap_document();

create or replace function public.post_ar_ap_payment_to_ledger()
returns trigger language plpgsql security invoker set search_path=pg_catalog,public
as $$
declare d public.ar_ap_documents%rowtype; paid numeric(12,2);
begin
 select * into d from public.ar_ap_documents where id=new.document_id and organization_id=new.organization_id for update;
 if not found then raise exception 'Document not found in this organization'; end if;
 if d.document_status <> 'open' then raise exception 'Only open documents can receive payments'; end if;
 select coalesce(sum(p.amount),0) into paid from public.ar_ap_payments p where p.document_id=d.id;
 if paid > d.total_amount then raise exception 'Payment exceeds the document balance'; end if;
 insert into public.financial_transactions(organization_id,transaction_date,direction,department,category,amount,currency,description,reference_number,counterparty,payment_method,vehicle_id,repair_order_id,rental_contract_id,tow_job_id,notes,created_by,status)
 values(new.organization_id,new.payment_date,case when d.direction='receivable' then 'income' else 'expense' end,d.department,case when d.direction='receivable' then 'Customer invoice payment' else 'Vendor bill payment' end,new.amount,'USD',case when d.direction='receivable' then 'Payment received: ' else 'Vendor bill payment: ' end||coalesce(d.document_number,d.id::text)||' — '||d.description,coalesce(new.reference_number,'PAY-'||left(new.id::text,8)),d.party_name,new.payment_method,d.vehicle_id,d.repair_order_id,d.rental_contract_id,d.tow_job_id,new.notes,new.created_by,'posted');
 return new;
end;
$$;
revoke all on function public.post_ar_ap_payment_to_ledger() from public,anon,authenticated;
create trigger ar_ap_payment_post_to_ledger after insert on public.ar_ap_payments for each row execute function public.post_ar_ap_payment_to_ledger();

create or replace function public.prevent_ar_ap_payment_mutation()
returns trigger language plpgsql security invoker set search_path=pg_catalog,public
as $$
begin raise exception 'Recorded payments are immutable; use a separate reversal entry to correct a payment'; end;
$$;
revoke all on function public.prevent_ar_ap_payment_mutation() from public,anon,authenticated;
create trigger ar_ap_payments_immutable before update or delete on public.ar_ap_payments for each row execute function public.prevent_ar_ap_payment_mutation();
