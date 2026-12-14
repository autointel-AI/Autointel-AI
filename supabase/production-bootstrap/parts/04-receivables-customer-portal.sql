-- AutoIntel clean-install bootstrap, ordered migration group 04.
-- Review and test before production use.

-- Migration 20261202073715 create_accounts_receivable_payable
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

drop policy if exists "Owners and admins can view AR AP documents" on public.ar_ap_documents;
create policy "Owners and admins can view AR AP documents"
on public.ar_ap_documents for select to authenticated
using (exists(select 1 from public.organization_memberships m
 where m.organization_id=ar_ap_documents.organization_id
 and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
drop policy if exists "Owners and admins can create AR AP documents" on public.ar_ap_documents;
create policy "Owners and admins can create AR AP documents"
on public.ar_ap_documents for insert to authenticated
with check (created_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m
 where m.organization_id=ar_ap_documents.organization_id
 and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
drop policy if exists "Owners and admins can update AR AP documents" on public.ar_ap_documents;
create policy "Owners and admins can update AR AP documents"
on public.ar_ap_documents for update to authenticated
using (exists(select 1 from public.organization_memberships m
 where m.organization_id=ar_ap_documents.organization_id
 and m.user_id=(select auth.uid()) and m.role in ('owner','admin')))
with check (exists(select 1 from public.organization_memberships m
 where m.organization_id=ar_ap_documents.organization_id
 and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));

drop policy if exists "Owners and admins can view AR AP payments" on public.ar_ap_payments;
create policy "Owners and admins can view AR AP payments"
on public.ar_ap_payments for select to authenticated
using (exists(select 1 from public.organization_memberships m
 where m.organization_id=ar_ap_payments.organization_id
 and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
drop policy if exists "Owners and admins can record AR AP payments" on public.ar_ap_payments;
create policy "Owners and admins can record AR AP payments"
on public.ar_ap_payments for insert to authenticated
with check (created_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m
 where m.organization_id=ar_ap_payments.organization_id
 and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));

create or replace function public.validate_ar_ap_document()
returns trigger language plpgsql security invoker set search_path=pg_catalog,public
as $$
begin
 if new.customer_id is not null and not exists(select 1 from public.customers c where c.id=new.customer_id and c.organization_id=new.organization_id) then
   raise exception 'Customer must belong to the same organization';
 end if;
 if new.vehicle_id is not null and not exists(select 1 from public.vehicles v where v.id=new.vehicle_id and v.organization_id=new.organization_id) then
   raise exception 'Vehicle must belong to the same organization';
 end if;
 if new.repair_order_id is not null and not exists(select 1 from public.repair_orders r where r.id=new.repair_order_id and r.organization_id=new.organization_id) then
   raise exception 'Repair order must belong to the same organization';
 end if;
 if new.rental_contract_id is not null and not exists(select 1 from public.rental_contracts r where r.id=new.rental_contract_id and r.organization_id=new.organization_id) then
   raise exception 'Rental contract must belong to the same organization';
 end if;
 if new.tow_job_id is not null and not exists(select 1 from public.tow_jobs t where t.id=new.tow_job_id and t.organization_id=new.organization_id) then
   raise exception 'Tow job must belong to the same organization';
 end if;
 if tg_op='UPDATE' then
   if exists(select 1 from public.ar_ap_payments p where p.document_id=old.id) and
      (to_jsonb(new)-'due_date'-'notes'-'updated_at') is distinct from (to_jsonb(old)-'due_date'-'notes'-'updated_at') then
     raise exception 'A document with recorded payments cannot have its financial details changed';
   end if;
   if new.document_status='void' and exists(select 1 from public.ar_ap_payments p where p.document_id=old.id) then
     raise exception 'A document with recorded payments cannot be voided';
   end if;
   new.updated_at=now();
 end if;
 return new;
end;
$$;
revoke all on function public.validate_ar_ap_document() from public,anon,authenticated;
drop trigger if exists ar_ap_documents_validate on public.ar_ap_documents;
create trigger ar_ap_documents_validate before insert or update on public.ar_ap_documents
for each row execute function public.validate_ar_ap_document();

create or replace function public.post_ar_ap_payment_to_ledger()
returns trigger language plpgsql security invoker set search_path=pg_catalog,public
as $$
declare
 d public.ar_ap_documents%rowtype;
 paid numeric(12,2);
begin
 select * into d from public.ar_ap_documents
 where id=new.document_id and organization_id=new.organization_id
 for update;
 if not found then raise exception 'Document not found in this organization'; end if;
 if d.document_status <> 'open' then raise exception 'Only open documents can receive payments'; end if;
 select coalesce(sum(p.amount),0) into paid from public.ar_ap_payments p
 where p.document_id=d.id;
 if paid > d.total_amount then raise exception 'Payment exceeds the document balance'; end if;
 insert into public.financial_transactions(
   organization_id,transaction_date,direction,department,category,amount,currency,
   description,reference_number,counterparty,payment_method,vehicle_id,repair_order_id,
   rental_contract_id,tow_job_id,notes,created_by,status
 ) values (
   new.organization_id,new.payment_date,
   case when d.direction='receivable' then 'income' else 'expense' end,
   d.department,
   case when d.direction='receivable' then 'Customer invoice payment' else 'Vendor bill payment' end,
   new.amount,'USD',
   case when d.direction='receivable' then 'Payment received: ' else 'Vendor bill payment: ' end||coalesce(d.document_number,d.id::text)||' — '||d.description,
   coalesce(new.reference_number,'PAY-'||left(new.id::text,8)),
   d.party_name,new.payment_method,d.vehicle_id,d.repair_order_id,d.rental_contract_id,d.tow_job_id,
   new.notes,new.created_by,'posted'
 );
 return new;
end;
$$;
revoke all on function public.post_ar_ap_payment_to_ledger() from public,anon,authenticated;
drop trigger if exists ar_ap_payment_post_to_ledger on public.ar_ap_payments;
create trigger ar_ap_payment_post_to_ledger after insert on public.ar_ap_payments
for each row execute function public.post_ar_ap_payment_to_ledger();

create or replace function public.prevent_ar_ap_payment_mutation()
returns trigger language plpgsql security invoker set search_path=pg_catalog,public
as $$
begin
 raise exception 'Recorded payments are immutable; use a separate reversal entry to correct a payment';
end;
$$;
revoke all on function public.prevent_ar_ap_payment_mutation() from public,anon,authenticated;
drop trigger if exists ar_ap_payments_immutable on public.ar_ap_payments;
create trigger ar_ap_payments_immutable before update or delete on public.ar_ap_payments
for each row execute function public.prevent_ar_ap_payment_mutation();


-- Migration 20261202073830 tighten_ar_ap_document_and_payment_guards
create or replace function public.validate_ar_ap_document()
returns trigger language plpgsql security invoker set search_path=pg_catalog,public
as $$
begin
 if new.organization_id is distinct from old.organization_id and tg_op='UPDATE' then raise exception 'Document organization cannot be changed'; end if;
 if new.created_by is distinct from old.created_by and tg_op='UPDATE' then raise exception 'Document creator cannot be changed'; end if;
 if new.customer_id is not null and not exists(select 1 from public.customers c where c.id=new.customer_id and c.organization_id=new.organization_id) then raise exception 'Customer must belong to the same organization'; end if;
 if new.vehicle_id is not null and not exists(select 1 from public.vehicles v where v.id=new.vehicle_id and v.organization_id=new.organization_id) then raise exception 'Vehicle must belong to the same organization'; end if;
 if new.repair_order_id is not null and not exists(select 1 from public.repair_orders r where r.id=new.repair_order_id and r.organization_id=new.organization_id) then raise exception 'Repair order must belong to the same organization'; end if;
 if new.rental_contract_id is not null and not exists(select 1 from public.rental_contracts r where r.id=new.rental_contract_id and r.organization_id=new.organization_id) then raise exception 'Rental contract must belong to the same organization'; end if;
 if new.tow_job_id is not null and not exists(select 1 from public.tow_jobs t where t.id=new.tow_job_id and t.organization_id=new.organization_id) then raise exception 'Tow job must belong to the same organization'; end if;
 if tg_op='UPDATE' then
   if old.document_status='void' and new.document_status<>'void' then raise exception 'Voided documents cannot be reopened'; end if;
   if exists(select 1 from public.ar_ap_payments p where p.document_id=old.id) and (to_jsonb(new)-'due_date'-'notes'-'updated_at') is distinct from (to_jsonb(old)-'due_date'-'notes'-'updated_at') then raise exception 'A document with recorded payments cannot have its financial details changed'; end if;
   if new.document_status='void' and exists(select 1 from public.ar_ap_payments p where p.document_id=old.id) then raise exception 'A document with recorded payments cannot be voided'; end if;
   new.updated_at=now();
 end if;
 return new;
end;
$$;
create or replace function public.prevent_ar_ap_payment_mutation()
returns trigger language plpgsql security invoker set search_path=pg_catalog,public
as $$
begin raise exception 'Recorded payments are immutable; payment reversal and correction tools are not available yet'; end;
$$;
revoke all on function public.validate_ar_ap_document() from public,anon,authenticated;
revoke all on function public.prevent_ar_ap_payment_mutation() from public,anon,authenticated;


-- Migration 20261202074154 create_collections_payments_and_parts_purchasing

alter table public.ar_ap_payments add constraint ar_ap_payments_id_org_unique unique(id,organization_id);

create table if not exists public.ar_ap_reminder_events (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete restrict,
 document_id uuid not null, channel text not null check(channel in ('email','sms','phone','manual')),
 reminder_stage text not null check(reminder_stage in ('before_due','due_today','1_30_days','31_60_days','61_90_days','90_plus','custom')),
 scheduled_for timestamptz not null default now(), status text not null default 'queued' check(status in ('queued','sent','failed','cancelled')),
 recipient text, message_preview text, provider_reference text, sent_at timestamptz, error_message text,
 created_by uuid not null default auth.uid() references auth.users(id), created_at timestamptz not null default now(),
 constraint ar_ap_reminder_document_org_fk foreign key(document_id,organization_id) references public.ar_ap_documents(id,organization_id) on delete restrict
);
create index if not exists ar_ap_reminders_org_schedule_idx on public.ar_ap_reminder_events(organization_id,status,scheduled_for);
create index if not exists ar_ap_reminders_document_idx on public.ar_ap_reminder_events(document_id,created_at desc);

create table if not exists public.ar_ap_vendor_approvals (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete restrict,
 document_id uuid not null, requested_by uuid not null default auth.uid() references auth.users(id), requested_at timestamptz not null default now(),
 status text not null default 'pending' check(status in ('pending','approved','rejected','paid','cancelled')),
 approved_by uuid references auth.users(id), approved_at timestamptz, rejection_reason text, approval_notes text,
 created_by uuid not null default auth.uid() references auth.users(id),
 constraint ar_ap_approval_document_org_fk foreign key(document_id,organization_id) references public.ar_ap_documents(id,organization_id) on delete restrict,
 constraint ar_ap_vendor_approval_one_per_document unique(document_id)
);
create index if not exists ar_ap_vendor_approvals_org_status_idx on public.ar_ap_vendor_approvals(organization_id,status,requested_at desc);

create table if not exists public.ar_ap_recurring_bills (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete restrict,
 vendor_name text not null, description text not null, department text not null default 'general',
 subtotal numeric(12,2) not null check(subtotal >= 0), tax_amount numeric(12,2) not null default 0 check(tax_amount >= 0),
 interval text not null check(interval in ('weekly','monthly','quarterly','yearly')), next_issue_date date not null,
 payment_terms_days integer not null default 30 check(payment_terms_days between 0 and 365),
 reference_number text, notes text, is_active boolean not null default true, last_generated_at timestamptz,
 created_by uuid not null default auth.uid() references auth.users(id), created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create index if not exists ar_ap_recurring_bills_due_idx on public.ar_ap_recurring_bills(organization_id,is_active,next_issue_date);

create table if not exists public.ar_ap_payment_links (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete restrict,
 document_id uuid not null, provider text not null default 'unconfigured' check(provider in ('unconfigured','stripe','square','other')),
 provider_reference text, checkout_url text, status text not null default 'draft' check(status in ('draft','active','paid','expired','cancelled','failed')),
 amount numeric(12,2) not null check(amount > 0), currency text not null default 'USD' check(currency='USD'),
 expires_at timestamptz, created_by uuid not null default auth.uid() references auth.users(id), created_at timestamptz not null default now(),
 constraint ar_ap_payment_link_document_org_fk foreign key(document_id,organization_id) references public.ar_ap_documents(id,organization_id) on delete restrict
);
create index if not exists ar_ap_payment_links_org_status_idx on public.ar_ap_payment_links(organization_id,status,created_at desc);

create table if not exists public.ar_ap_adjustments (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete restrict,
 document_id uuid not null, payment_id uuid, adjustment_type text not null check(adjustment_type in ('credit_note','payment_reversal')),
 amount numeric(12,2) not null check(amount > 0), reason text not null, reference_number text,
 status text not null default 'pending' check(status in ('pending','applied','rejected')),
 approved_by uuid references auth.users(id), approved_at timestamptz, created_by uuid not null default auth.uid() references auth.users(id),
 created_at timestamptz not null default now(),
 constraint ar_ap_adjustment_document_org_fk foreign key(document_id,organization_id) references public.ar_ap_documents(id,organization_id) on delete restrict,
 constraint ar_ap_adjustment_payment_org_fk foreign key(payment_id,organization_id) references public.ar_ap_payments(id,organization_id) on delete restrict,
 constraint ar_ap_adjustment_payment_required check((adjustment_type='credit_note' and payment_id is null) or (adjustment_type='payment_reversal' and payment_id is not null))
);
create index if not exists ar_ap_adjustments_org_doc_idx on public.ar_ap_adjustments(organization_id,document_id,status);

create table if not exists public.parts_inventory (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete restrict,
 sku text not null, part_number text, description text not null, category text, unit_cost numeric(12,2) not null default 0 check(unit_cost >= 0),
 on_hand numeric(12,2) not null default 0 check(on_hand >= 0), reorder_point numeric(12,2) not null default 0 check(reorder_point >= 0),
 location text, is_active boolean not null default true, created_by uuid not null default auth.uid() references auth.users(id),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
 constraint parts_inventory_org_sku_unique unique(organization_id,sku), constraint parts_inventory_id_org_unique unique(id,organization_id)
);
create index if not exists parts_inventory_org_desc_idx on public.parts_inventory(organization_id,description);

create table if not exists public.purchase_orders (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete restrict,
 po_number text not null, vendor_name text not null, order_date date not null default current_date, expected_date date,
 status text not null default 'draft' check(status in ('draft','pending_approval','approved','ordered','partially_received','received','cancelled')),
 subtotal numeric(12,2) not null default 0 check(subtotal >= 0), tax_amount numeric(12,2) not null default 0 check(tax_amount >= 0),
 notes text, requested_by uuid not null default auth.uid() references auth.users(id), approved_by uuid references auth.users(id),
 approved_at timestamptz, created_by uuid not null default auth.uid() references auth.users(id),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
 constraint purchase_orders_org_number_unique unique(organization_id,po_number), constraint purchase_orders_id_org_unique unique(id,organization_id)
);
create index if not exists purchase_orders_org_status_idx on public.purchase_orders(organization_id,status,order_date desc);

create table if not exists public.purchase_order_lines (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete restrict,
 purchase_order_id uuid not null, inventory_item_id uuid, part_number text, description text not null,
 quantity numeric(12,2) not null check(quantity > 0), received_quantity numeric(12,2) not null default 0 check(received_quantity >= 0),
 unit_cost numeric(12,2) not null check(unit_cost >= 0), created_by uuid not null default auth.uid() references auth.users(id),
 created_at timestamptz not null default now(),
 constraint po_line_order_org_fk foreign key(purchase_order_id,organization_id) references public.purchase_orders(id,organization_id) on delete restrict,
 constraint po_line_inventory_org_fk foreign key(inventory_item_id,organization_id) references public.parts_inventory(id,organization_id) on delete restrict,
 constraint po_line_received_not_over_ordered check(received_quantity <= quantity), constraint po_line_id_org_unique unique(id,organization_id)
);
create index if not exists po_lines_order_idx on public.purchase_order_lines(purchase_order_id);

create table if not exists public.parts_inventory_movements (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete restrict,
 inventory_item_id uuid not null, purchase_order_line_id uuid, movement_type text not null check(movement_type in ('purchase_receipt','adjustment','usage','return')),
 quantity_delta numeric(12,2) not null check(quantity_delta <> 0), unit_cost numeric(12,2) not null default 0 check(unit_cost >= 0),
 notes text, created_by uuid not null default auth.uid() references auth.users(id), created_at timestamptz not null default now(),
 constraint parts_movement_inventory_org_fk foreign key(inventory_item_id,organization_id) references public.parts_inventory(id,organization_id) on delete restrict,
 constraint parts_movement_po_line_org_fk foreign key(purchase_order_line_id,organization_id) references public.purchase_order_lines(id,organization_id) on delete restrict
);
create index if not exists parts_movements_inventory_idx on public.parts_inventory_movements(organization_id,inventory_item_id,created_at desc);

create or replace function public.apply_po_receipt_to_inventory()
returns trigger language plpgsql set search_path = public as $$
declare delta numeric(12,2);
begin
 delta := new.received_quantity - old.received_quantity;
 if delta > 0 and new.inventory_item_id is not null then
   update public.parts_inventory set on_hand=on_hand+delta,updated_at=now()
    where id=new.inventory_item_id and organization_id=new.organization_id;
   insert into public.parts_inventory_movements(organization_id,inventory_item_id,purchase_order_line_id,movement_type,quantity_delta,unit_cost,notes,created_by)
   values(new.organization_id,new.inventory_item_id,new.id,'purchase_receipt',delta,new.unit_cost,'Received against purchase order',auth.uid());
 end if;
 return new;
end; $$;
create trigger trg_apply_po_receipt_to_inventory after update of received_quantity on public.purchase_order_lines
for each row execute function public.apply_po_receipt_to_inventory();

do $$
declare t text;
begin
 foreach t in array array['ar_ap_reminder_events','ar_ap_vendor_approvals','ar_ap_recurring_bills','ar_ap_payment_links','ar_ap_adjustments','parts_inventory','purchase_orders','purchase_order_lines','parts_inventory_movements'] loop
  execute format('alter table public.%I enable row level security',t);
  execute format('grant select, insert, update on public.%I to authenticated',t);
  execute format('revoke delete on public.%I from authenticated',t);
  execute format('create policy %I on public.%I for select to authenticated using (exists (select 1 from public.organization_memberships m where m.organization_id = %I.organization_id and m.user_id = (select auth.uid()) and m.role in (''owner'',''admin'')))',t||'_owner_admin_select',t,t);
  execute format('create policy %I on public.%I for insert to authenticated with check (created_by = (select auth.uid()) and exists (select 1 from public.organization_memberships m where m.organization_id = %I.organization_id and m.user_id = (select auth.uid()) and m.role in (''owner'',''admin'')))',t||'_owner_admin_insert',t,t);
  execute format('create policy %I on public.%I for update to authenticated using (exists (select 1 from public.organization_memberships m where m.organization_id = %I.organization_id and m.user_id = (select auth.uid()) and m.role in (''owner'',''admin''))) with check (exists (select 1 from public.organization_memberships m where m.organization_id = %I.organization_id and m.user_id = (select auth.uid()) and m.role in (''owner'',''admin'')))',t||'_owner_admin_update',t,t,t);
 end loop;
end $$;


-- Migration 20261202074319 guard_collections_server_managed_transitions

create or replace function public.guard_collections_client_transitions()
returns trigger language plpgsql set search_path=public as $$
begin
 if tg_table_name='ar_ap_vendor_approvals' then
   if new.status in ('approved','paid') then
     if auth.uid() is not null and new.approved_by is distinct from auth.uid() then
       raise exception 'Approver must match the signed-in user';
     end if;
     if auth.uid() is not null and new.requested_by=auth.uid() and new.status='approved' then
       raise exception 'A requester cannot approve their own vendor payment';
     end if;
   end if;
   if tg_op='INSERT' and new.status<>'pending' then
     raise exception 'Vendor approvals must be created as pending';
   end if;
 elsif tg_table_name='ar_ap_reminder_events' then
   if new.status in ('sent','failed') and auth.uid() is not null then
     raise exception 'Reminder delivery status is server-managed';
   end if;
 elsif tg_table_name='ar_ap_payment_links' then
   if new.status in ('active','paid','failed') and auth.uid() is not null then
     raise exception 'Payment-link activation and payment status are server-managed';
   end if;
 elsif tg_table_name='ar_ap_adjustments' then
   if new.status='applied' and auth.uid() is not null then
     raise exception 'Adjustment posting requires the server-side ledger workflow';
   end if;
   if tg_op='INSERT' and new.status<>'pending' then
     raise exception 'Adjustments must be created as pending';
   end if;
 end if;
 return new;
end;
$$;
create trigger trg_guard_vendor_approval_transitions before insert or update on public.ar_ap_vendor_approvals
for each row execute function public.guard_collections_client_transitions();
create trigger trg_guard_reminder_delivery_status before insert or update on public.ar_ap_reminder_events
for each row execute function public.guard_collections_client_transitions();
create trigger trg_guard_payment_link_status before insert or update on public.ar_ap_payment_links
for each row execute function public.guard_collections_client_transitions();
create trigger trg_guard_adjustment_posting before insert or update on public.ar_ap_adjustments
for each row execute function public.guard_collections_client_transitions();


-- Migration 20261202074527 create_customer_portal_access_and_policies
alter table public.repair_estimates add constraint repair_estimates_id_org_unique unique(id,organization_id);
create table public.customer_portal_access (
 id uuid primary key default gen_random_uuid(),
 organization_id uuid not null references public.organizations(id) on delete restrict,
 customer_id uuid not null,
 user_id uuid not null references auth.users(id) on delete cascade,
 is_active boolean not null default true,
 granted_by uuid not null default auth.uid() references auth.users(id),
 granted_at timestamptz not null default now(),
 created_at timestamptz not null default now(),
 constraint customer_portal_access_customer_org_fk foreign key(customer_id,organization_id) references public.customers(id,organization_id) on delete restrict,
 constraint customer_portal_access_one_user_per_customer unique(organization_id,customer_id,user_id)
);
create index customer_portal_access_user_idx on public.customer_portal_access(user_id,is_active);
create index customer_portal_access_customer_idx on public.customer_portal_access(organization_id,customer_id);
alter table public.customer_portal_access enable row level security;
grant select,insert,update on public.customer_portal_access to authenticated;
revoke delete on public.customer_portal_access from authenticated;
create policy customer_portal_access_customer_select on public.customer_portal_access for select to authenticated
using (user_id=(select auth.uid()) or exists(select 1 from public.organization_memberships m where m.organization_id=customer_portal_access.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
create policy customer_portal_access_admin_insert on public.customer_portal_access for insert to authenticated
with check (granted_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m where m.organization_id=customer_portal_access.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
create policy customer_portal_access_admin_update on public.customer_portal_access for update to authenticated
using (exists(select 1 from public.organization_memberships m where m.organization_id=customer_portal_access.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')))
with check (exists(select 1 from public.organization_memberships m where m.organization_id=customer_portal_access.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
create table public.customer_portal_actions (
 id uuid primary key default gen_random_uuid(),
 organization_id uuid not null references public.organizations(id) on delete restrict,
 customer_id uuid not null,
 estimate_id uuid,
 vehicle_id uuid,
 action_type text not null check(action_type in ('estimate_approval','estimate_question','appointment_request','general_message')),
 message text,
 preferred_at timestamptz,
 status text not null default 'submitted' check(status in ('submitted','reviewing','accepted','declined','completed','cancelled')),
 business_response text,
 responded_by uuid references auth.users(id),
 responded_at timestamptz,
 created_by uuid not null default auth.uid() references auth.users(id),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 constraint customer_portal_actions_customer_org_fk foreign key(customer_id,organization_id) references public.customers(id,organization_id) on delete restrict,
 constraint customer_portal_actions_vehicle_org_fk foreign key(vehicle_id,organization_id) references public.vehicles(id,organization_id) on delete restrict,
 constraint customer_portal_actions_estimate_org_fk foreign key(estimate_id,organization_id) references public.repair_estimates(id,organization_id) on delete restrict,
 constraint customer_portal_actions_estimate_type_check check((action_type in ('estimate_approval','estimate_question') and estimate_id is not null) or (action_type in ('appointment_request','general_message')))
);
create index customer_portal_actions_org_status_idx on public.customer_portal_actions(organization_id,status,created_at desc);
create index customer_portal_actions_customer_idx on public.customer_portal_actions(organization_id,customer_id,created_at desc);
alter table public.customer_portal_actions enable row level security;
grant select,insert,update on public.customer_portal_actions to authenticated;
revoke delete on public.customer_portal_actions from authenticated;
create policy customer_portal_actions_customer_select on public.customer_portal_actions for select to authenticated
using (exists(select 1 from public.customer_portal_access a where a.organization_id=customer_portal_actions.organization_id and a.customer_id=customer_portal_actions.customer_id and a.user_id=(select auth.uid()) and a.is_active));
create policy customer_portal_actions_customer_insert on public.customer_portal_actions for insert to authenticated
with check (created_by=(select auth.uid()) and exists(select 1 from public.customer_portal_access a where a.organization_id=customer_portal_actions.organization_id and a.customer_id=customer_portal_actions.customer_id and a.user_id=(select auth.uid()) and a.is_active)
and (estimate_id is null or exists(select 1 from public.repair_estimates e where e.id=customer_portal_actions.estimate_id and e.organization_id=customer_portal_actions.organization_id and e.customer_id=customer_portal_actions.customer_id))
and (vehicle_id is null or exists(select 1 from public.vehicles v where v.id=customer_portal_actions.vehicle_id and v.organization_id=customer_portal_actions.organization_id and v.customer_id=customer_portal_actions.customer_id)));
create policy customer_portal_actions_admin_select on public.customer_portal_actions for select to authenticated
using (exists(select 1 from public.organization_memberships m where m.organization_id=customer_portal_actions.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
create policy customer_portal_actions_admin_update on public.customer_portal_actions for update to authenticated
using (exists(select 1 from public.organization_memberships m where m.organization_id=customer_portal_actions.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')))
with check (exists(select 1 from public.organization_memberships m where m.organization_id=customer_portal_actions.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
create policy customers_portal_self_select on public.customers for select to authenticated
using (exists(select 1 from public.customer_portal_access a where a.organization_id=customers.organization_id and a.customer_id=customers.id and a.user_id=(select auth.uid()) and a.is_active));
create policy vehicles_portal_self_select on public.vehicles for select to authenticated
using (customer_id is not null and exists(select 1 from public.customer_portal_access a where a.organization_id=vehicles.organization_id and a.customer_id=vehicles.customer_id and a.user_id=(select auth.uid()) and a.is_active));
create policy repair_orders_portal_self_select on public.repair_orders for select to authenticated
using (customer_id is not null and exists(select 1 from public.customer_portal_access a where a.organization_id=repair_orders.organization_id and a.customer_id=repair_orders.customer_id and a.user_id=(select auth.uid()) and a.is_active));
create policy repair_estimates_portal_self_select on public.repair_estimates for select to authenticated
using (customer_id is not null and exists(select 1 from public.customer_portal_access a where a.organization_id=repair_estimates.organization_id and a.customer_id=repair_estimates.customer_id and a.user_id=(select auth.uid()) and a.is_active));
create policy rental_contracts_portal_self_select on public.rental_contracts for select to authenticated
using (customer_id is not null and exists(select 1 from public.customer_portal_access a where a.organization_id=rental_contracts.organization_id and a.customer_id= rental_contracts.customer_id and a.user_id=(select auth.uid()) and a.is_active));
create policy ar_ap_documents_portal_self_select on public.ar_ap_documents for select to authenticated
using (direction='receivable' and customer_id is not null and exists(select 1 from public.customer_portal_access a where a.organization_id=ar_ap_documents.organization_id and a.customer_id=ar_ap_documents.customer_id and a.user_id=(select auth.uid()) and a.is_active));
create policy ar_ap_payments_portal_self_select on public.ar_ap_payments for select to authenticated
using (exists(select 1 from public.ar_ap_documents d join public.customer_portal_access a on a.organization_id=d.organization_id and a.customer_id=d.customer_id where d.id=ar_ap_payments.document_id and d.organization_id=ar_ap_payments.organization_id and d.direction='receivable' and a.user_id=(select auth.uid()) and a.is_active));
create policy ar_ap_payment_links_portal_self_select on public.ar_ap_payment_links for select to authenticated
using (status='active' and exists(select 1 from public.ar_ap_documents d join public.customer_portal_access a on a.organization_id=d.organization_id and a.customer_id=d.customer_id where d.id=ar_ap_payment_links.document_id and d.organization_id=ar_ap_payment_links.organization_id and d.direction='receivable' and a.user_id=(select auth.uid()) and a.is_active));


-- Migration 20261202074700 secure_customer_portal_views_and_actions
-- Customer-facing views expose only approved fields; customer accounts cannot read staff tables directly.
drop policy if exists customers_portal_self_select on public.customers;
drop policy if exists vehicles_portal_self_select on public.vehicles;
drop policy if exists repair_orders_portal_self_select on public.repair_orders;
drop policy if exists repair_estimates_portal_self_select on public.repair_estimates;
drop policy if exists rental_contracts_portal_self_select on public.rental_contracts;
drop policy if exists ar_ap_documents_portal_self_select on public.ar_ap_documents;
drop policy if exists ar_ap_payments_portal_self_select on public.ar_ap_payments;
drop policy if exists ar_ap_payment_links_portal_self_select on public.ar_ap_payment_links;
drop policy if exists customer_portal_actions_customer_select on public.customer_portal_actions;
create view public.customer_portal_profile with (security_barrier=true) as
select c.id customer_id,c.organization_id,c.display_name,c.email,c.phone
from public.customers c join public.customer_portal_access a on a.organization_id=c.organization_id and a.customer_id=c.id
where a.user_id=(select auth.uid()) and a.is_active;
create view public.customer_portal_vehicles with (security_barrier=true) as
select v.id,v.organization_id,v.customer_id,v.year,v.make,v.model,v.vin,v.status,v.mileage
from public.vehicles v join public.customer_portal_access a on a.organization_id=v.organization_id and a.customer_id=v.customer_id
where a.user_id=(select auth.uid()) and a.is_active;
create view public.customer_portal_repairs with (security_barrier=true) as
select r.id,r.organization_id,r.customer_id,r.repair_order_number,r.status,r.opened_at,r.completed_at,r.vehicle_id
from public.repair_orders r join public.customer_portal_access a on a.organization_id=r.organization_id and a.customer_id=r.customer_id
where a.user_id=(select auth.uid()) and a.is_active;
create view public.customer_portal_estimates with (security_barrier=true) as
select e.id,e.organization_id,e.customer_id,e.estimate_number,e.status,e.labor_total,e.parts_total,e.materials_total,e.tax_total,e.grand_total,e.created_at,e.vehicle_id,e.repair_order_id
from public.repair_estimates e join public.customer_portal_access a on a.organization_id=e.organization_id and a.customer_id=e.customer_id
where a.user_id=(select auth.uid()) and a.is_active;
create view public.customer_portal_rentals with (security_barrier=true) as
select r.id,r.organization_id,r.customer_id,r.status,r.start_at,r.due_at,r.returned_at,r.daily_rate,r.deposit_amount,r.total_amount,r.vehicle_id
from public.rental_contracts r join public.customer_portal_access a on a.organization_id=r.organization_id and a.customer_id=r.customer_id
where a.user_id=(select auth.uid()) and a.is_active;
create view public.customer_portal_invoices with (security_barrier=true) as
select d.id,d.organization_id,d.customer_id,d.document_number,d.description,d.issue_date,d.due_date,d.total_amount,d.document_status,d.vehicle_id,d.repair_order_id,d.rental_contract_id
from public.ar_ap_documents d join public.customer_portal_access a on a.organization_id=d.organization_id and a.customer_id=d.customer_id
where a.user_id=(select auth.uid()) and a.is_active and d.direction='receivable';
create view public.customer_portal_payments with (security_barrier=true) as
select p.id,p.organization_id,p.document_id,p.payment_date,p.amount,p.payment_method,p.reference_number
from public.ar_ap_payments p join public.ar_ap_documents d on d.id=p.document_id and d.organization_id=p.organization_id
join public.customer_portal_access a on a.organization_id=d.organization_id and a.customer_id=d.customer_id
where a.user_id=(select auth.uid()) and a.is_active and d.direction='receivable';
create view public.customer_portal_payment_links with (security_barrier=true) as
select l.id,l.organization_id,l.document_id,l.checkout_url,l.amount,l.currency,l.expires_at,l.status
from public.ar_ap_payment_links l join public.ar_ap_documents d on d.id=l.document_id and d.organization_id=l.organization_id
join public.customer_portal_access a on a.organization_id=d.organization_id and a.customer_id=d.customer_id
where a.user_id=(select auth.uid()) and a.is_active and d.direction='receivable' and l.status='active';
create view public.customer_portal_requests with (security_barrier=true) as
select r.id,r.organization_id,r.customer_id,r.estimate_id,r.vehicle_id,r.action_type,r.message,r.preferred_at,r.status,r.business_response,r.created_at
from public.customer_portal_actions r join public.customer_portal_access a on a.organization_id=r.organization_id and a.customer_id=r.customer_id
where a.user_id=(select auth.uid()) and a.is_active;
revoke all on public.customer_portal_profile,public.customer_portal_vehicles,public.customer_portal_repairs,public.customer_portal_estimates,public.customer_portal_rentals,public.customer_portal_invoices,public.customer_portal_payments,public.customer_portal_payment_links,public.customer_portal_requests from public,anon;
grant select on public.customer_portal_profile,public.customer_portal_vehicles,public.customer_portal_repairs,public.customer_portal_estimates,public.customer_portal_rentals,public.customer_portal_invoices,public.customer_portal_payments,public.customer_portal_payment_links,public.customer_portal_requests to authenticated;
create or replace function private.guard_customer_portal_action_insert()
returns trigger language plpgsql set search_path=public,private as $$
begin
 if tg_op='INSERT' and auth.uid() is not null and (new.status<>'submitted' or new.responded_by is not null or new.responded_at is not null or new.business_response is not null) then
  raise exception 'Customer portal requests must be submitted for business review';
 end if;
 return new;
end; $$;
create trigger trg_guard_customer_portal_action_insert before insert on public.customer_portal_actions
for each row execute function private.guard_customer_portal_action_insert();


-- Migration 20261202074731 set_customer_portal_views_security_invoker
alter view public.customer_portal_profile set (security_invoker=true);
alter view public.customer_portal_vehicles set (security_invoker=true);
alter view public.customer_portal_repairs set (security_invoker=true);
alter view public.customer_portal_estimates set (security_invoker=true);
alter view public.customer_portal_rentals set (security_invoker=true);
alter view public.customer_portal_invoices set (security_invoker=true);
alter view public.customer_portal_payments set (security_invoker=true);
alter view public.customer_portal_payment_links set (security_invoker=true);
alter view public.customer_portal_requests set (security_invoker=true);
create policy customers_portal_self_select on public.customers for select to authenticated
using (exists(select 1 from public.customer_portal_access a where a.organization_id=customers.organization_id and a.customer_id=customers.id and a.user_id=(select auth.uid()) and a.is_active));
create policy vehicles_portal_self_select on public.vehicles for select to authenticated
using (customer_id is not null and exists(select 1 from public.customer_portal_access a where a.organization_id=vehicles.organization_id and a.customer_id=vehicles.customer_id and a.user_id=(select auth.uid()) and a.is_active));
create policy repair_orders_portal_self_select on public.repair_orders for select to authenticated
using (customer_id is not null and exists(select 1 from public.customer_portal_access a where a.organization_id=repair_orders.organization_id and a.customer_id=repair_orders.customer_id and a.user_id=(select auth.uid()) and a.is_active));
create policy repair_estimates_portal_self_select on public.repair_estimates for select to authenticated
using (customer_id is not null and exists(select 1 from public.customer_portal_access a where a.organization_id=repair_estimates.organization_id and a.customer_id=repair_estimates.customer_id and a.user_id=(select auth.uid()) and a.is_active));
create policy rental_contracts_portal_self_select on public.rental_contracts for select to authenticated
using (customer_id is not null and exists(select 1 from public.customer_portal_access a where a.organization_id=rental_contracts.organization_id and a.customer_id=rental_contracts.customer_id and a.user_id=(select auth.uid()) and a.is_active));
create policy ar_ap_documents_portal_self_select on public.ar_ap_documents for select to authenticated
using (direction='receivable' and customer_id is not null and exists(select 1 from public.customer_portal_access a where a.organization_id=ar_ap_documents.organization_id and a.customer_id=ar_ap_documents.customer_id and a.user_id=(select auth.uid()) and a.is_active));
create policy ar_ap_payments_portal_self_select on public.ar_ap_payments for select to authenticated
using (exists(select 1 from public.ar_ap_documents d join public.customer_portal_access a on a.organization_id=d.organization_id and a.customer_id=d.customer_id where d.id=ar_ap_payments.document_id and d.organization_id=ar_ap_payments.organization_id and d.direction='receivable' and a.user_id=(select auth.uid()) and a.is_active));
create policy ar_ap_payment_links_portal_self_select on public.ar_ap_payment_links for select to authenticated
using (status='active' and exists(select 1 from public.ar_ap_documents d join public.customer_portal_access a on a.organization_id=d.organization_id and a.customer_id=d.customer_id where d.id=ar_ap_payment_links.document_id and d.organization_id=ar_ap_payment_links.organization_id and d.direction='receivable' and a.user_id=(select auth.uid()) and a.is_active));
create policy customer_portal_actions_customer_select on public.customer_portal_actions for select to authenticated
using (exists(select 1 from public.customer_portal_access a where a.organization_id=customer_portal_actions.organization_id and a.customer_id=customer_portal_actions.customer_id and a.user_id=(select auth.uid()) and a.is_active));


-- Migration 20261202074830 tighten_customer_portal_api_grants
revoke all on public.customer_portal_access,public.customer_portal_actions from public,anon,authenticated;
grant select,insert,update on public.customer_portal_access,public.customer_portal_actions to authenticated;
revoke all on public.customer_portal_profile,public.customer_portal_vehicles,public.customer_portal_repairs,public.customer_portal_estimates,public.customer_portal_rentals,public.customer_portal_invoices,public.customer_portal_payments,public.customer_portal_payment_links,public.customer_portal_requests from public,anon,authenticated;
grant select on public.customer_portal_profile,public.customer_portal_vehicles,public.customer_portal_repairs,public.customer_portal_estimates,public.customer_portal_rentals,public.customer_portal_invoices,public.customer_portal_payments,public.customer_portal_payment_links,public.customer_portal_requests to authenticated;
revoke all on function private.guard_customer_portal_action_insert() from public,anon,authenticated;

-- Migration 20261202074909 apply_customer_estimate_approval
create or replace function private.apply_customer_estimate_approval()
returns trigger language plpgsql set search_path=public,private as $$
begin
 if tg_op='UPDATE' and new.action_type='estimate_approval' and new.status='accepted' and old.status is distinct from 'accepted' then
  update public.repair_estimates
    set status='approved',updated_at=now()
    where id=new.estimate_id and organization_id=new.organization_id and customer_id=new.customer_id;
  if not found then raise exception 'Linked estimate could not be approved'; end if;
 end if;
 return new;
end; $$;
create trigger trg_apply_customer_estimate_approval
before update of status on public.customer_portal_actions
for each row execute function private.apply_customer_estimate_approval();
revoke all on function private.apply_customer_estimate_approval() from public,anon,authenticated;
