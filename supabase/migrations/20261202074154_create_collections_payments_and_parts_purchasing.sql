-- AutoIntel Collections & Payments and Parts Purchasing
-- Applied to Supabase as migration 20261202074154.
alter table public.ar_ap_payments add constraint ar_ap_payments_id_org_unique unique(id,organization_id);
create table public.ar_ap_reminder_events (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete restrict,
 document_id uuid not null, channel text not null check(channel in ('email','sms','phone','manual')),
 reminder_stage text not null check(reminder_stage in ('before_due','due_today','1_30_days','31_60_days','61_90_days','90_plus','custom')),
 scheduled_for timestamptz not null default now(), status text not null default 'queued' check(status in ('queued','sent','failed','cancelled')),
 recipient text, message_preview text, provider_reference text, sent_at timestamptz, error_message text,
 created_by uuid not null default auth.uid() references auth.users(id), created_at timestamptz not null default now(),
 constraint ar_ap_reminder_document_org_fk foreign key(document_id,organization_id) references public.ar_ap_documents(id,organization_id) on delete restrict
);
create index ar_ap_reminders_org_schedule_idx on public.ar_ap_reminder_events(organization_id,status,scheduled_for);
create index ar_ap_reminders_document_idx on public.ar_ap_reminder_events(document_id,created_at desc);
create table public.ar_ap_vendor_approvals (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete restrict,
 document_id uuid not null, requested_by uuid not null default auth.uid() references auth.users(id), requested_at timestamptz not null default now(),
 status text not null default 'pending' check(status in ('pending','approved','rejected','paid','cancelled')),
 approved_by uuid references auth.users(id), approved_at timestamptz, rejection_reason text, approval_notes text,
 created_by uuid not null default auth.uid() references auth.users(id),
 constraint ar_ap_approval_document_org_fk foreign key(document_id,organization_id) references public.ar_ap_documents(id,organization_id) on delete restrict,
 constraint ar_ap_vendor_approval_one_per_document unique(document_id)
);
create index ar_ap_vendor_approvals_org_status_idx on public.ar_ap_vendor_approvals(organization_id,status,requested_at desc);
create table public.ar_ap_recurring_bills (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete restrict,
 vendor_name text not null, description text not null, department text not null default 'general',
 subtotal numeric(12,2) not null check(subtotal >= 0), tax_amount numeric(12,2) not null default 0 check(tax_amount >= 0),
 interval text not null check(interval in ('weekly','monthly','quarterly','yearly')), next_issue_date date not null,
 payment_terms_days integer not null default 30 check(payment_terms_days between 0 and 365),
 reference_number text, notes text, is_active boolean not null default true, last_generated_at timestamptz,
 created_by uuid not null default auth.uid() references auth.users(id), created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create index ar_ap_recurring_bills_due_idx on public.ar_ap_recurring_bills(organization_id,is_active,next_issue_date);
create table public.ar_ap_payment_links (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete restrict,
 document_id uuid not null, provider text not null default 'unconfigured' check(provider in ('unconfigured','stripe','square','other')),
 provider_reference text, checkout_url text, status text not null default 'draft' check(status in ('draft','active','paid','expired','cancelled','failed')),
 amount numeric(12,2) not null check(amount > 0), currency text not null default 'USD' check(currency='USD'),
 expires_at timestamptz, created_by uuid not null default auth.uid() references auth.users(id), created_at timestamptz not null default now(),
 constraint ar_ap_payment_link_document_org_fk foreign key(document_id,organization_id) references public.ar_ap_documents(id,organization_id) on delete restrict
);
create index ar_ap_payment_links_org_status_idx on public.ar_ap_payment_links(organization_id,status,created_at desc);
create table public.ar_ap_adjustments (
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
create index ar_ap_adjustments_org_doc_idx on public.ar_ap_adjustments(organization_id,document_id,status);
create table public.parts_inventory (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete restrict,
 sku text not null, part_number text, description text not null, category text, unit_cost numeric(12,2) not null default 0 check(unit_cost >= 0),
 on_hand numeric(12,2) not null default 0 check(on_hand >= 0), reorder_point numeric(12,2) not null default 0 check(reorder_point >= 0),
 location text, is_active boolean not null default true, created_by uuid not null default auth.uid() references auth.users(id),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
 constraint parts_inventory_org_sku_unique unique(organization_id,sku), constraint parts_inventory_id_org_unique unique(id,organization_id)
);
create index parts_inventory_org_desc_idx on public.parts_inventory(organization_id,description);
create table public.purchase_orders (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete restrict,
 po_number text not null, vendor_name text not null, order_date date not null default current_date, expected_date date,
 status text not null default 'draft' check(status in ('draft','pending_approval','approved','ordered','partially_received','received','cancelled')),
 subtotal numeric(12,2) not null default 0 check(subtotal >= 0), tax_amount numeric(12,2) not null default 0 check(tax_amount >= 0),
 notes text, requested_by uuid not null default auth.uid() references auth.users(id), approved_by uuid references auth.users(id),
 approved_at timestamptz, created_by uuid not null default auth.uid() references auth.users(id),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
 constraint purchase_orders_org_number_unique unique(organization_id,po_number), constraint purchase_orders_id_org_unique unique(id,organization_id)
);
create index purchase_orders_org_status_idx on public.purchase_orders(organization_id,status,order_date desc);
create table public.purchase_order_lines (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete restrict,
 purchase_order_id uuid not null, inventory_item_id uuid, part_number text, description text not null,
 quantity numeric(12,2) not null check(quantity > 0), received_quantity numeric(12,2) not null default 0 check(received_quantity >= 0),
 unit_cost numeric(12,2) not null check(unit_cost >= 0), created_by uuid not null default auth.uid() references auth.users(id),
 created_at timestamptz not null default now(),
 constraint po_line_order_org_fk foreign key(purchase_order_id,organization_id) references public.purchase_orders(id,organization_id) on delete restrict,
 constraint po_line_inventory_org_fk foreign key(inventory_item_id,organization_id) references public.parts_inventory(id,organization_id) on delete restrict,
 constraint po_line_received_not_over_ordered check(received_quantity <= quantity), constraint po_line_id_org_unique unique(id,organization_id)
);
create index po_lines_order_idx on public.purchase_order_lines(purchase_order_id);
create table public.parts_inventory_movements (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete restrict,
 inventory_item_id uuid not null, purchase_order_line_id uuid, movement_type text not null check(movement_type in ('purchase_receipt','adjustment','usage','return')),
 quantity_delta numeric(12,2) not null check(quantity_delta <> 0), unit_cost numeric(12,2) not null default 0 check(unit_cost >= 0),
 notes text, created_by uuid not null default auth.uid() references auth.users(id), created_at timestamptz not null default now(),
 constraint parts_movement_inventory_org_fk foreign key(inventory_item_id,organization_id) references public.parts_inventory(id,organization_id) on delete restrict,
 constraint parts_movement_po_line_org_fk foreign key(purchase_order_line_id,organization_id) references public.purchase_order_lines(id,organization_id) on delete restrict
);
create index parts_movements_inventory_idx on public.parts_inventory_movements(organization_id,inventory_item_id,created_at desc);
create function public.apply_po_receipt_to_inventory() returns trigger language plpgsql set search_path=public as $$
declare delta numeric(12,2);
begin
 delta:=new.received_quantity-old.received_quantity;
 if delta>0 and new.inventory_item_id is not null then
  update public.parts_inventory set on_hand=on_hand+delta,updated_at=now() where id=new.inventory_item_id and organization_id=new.organization_id;
  insert into public.parts_inventory_movements(organization_id,inventory_item_id,purchase_order_line_id,movement_type,quantity_delta,unit_cost,notes,created_by)
  values(new.organization_id,new.inventory_item_id,new.id,'purchase_receipt',delta,new.unit_cost,'Received against purchase order',auth.uid());
 end if;
 return new;
end; $$;
create trigger trg_apply_po_receipt_to_inventory after update of received_quantity on public.purchase_order_lines for each row execute function public.apply_po_receipt_to_inventory();
do $$
declare t text;
begin
 foreach t in array array['ar_ap_reminder_events','ar_ap_vendor_approvals','ar_ap_recurring_bills','ar_ap_payment_links','ar_ap_adjustments','parts_inventory','purchase_orders','purchase_order_lines','parts_inventory_movements'] loop
  execute format('alter table public.%I enable row level security',t);
  execute format('grant select, insert, update on public.%I to authenticated',t);
  execute format('revoke delete on public.%I from authenticated',t);
  execute format('create policy %I on public.%I for select to authenticated using (exists (select 1 from public.organization_memberships m where m.organization_id=%I.organization_id and m.user_id=(select auth.uid()) and m.role in (''owner'',''admin'')))',t||'_owner_admin_select',t,t);
  execute format('create policy %I on public.%I for insert to authenticated with check (created_by=(select auth.uid()) and exists (select 1 from public.organization_memberships m where m.organization_id=%I.organization_id and m.user_id=(select auth.uid()) and m.role in (''owner'',''admin'')))',t||'_owner_admin_insert',t,t);
  execute format('create policy %I on public.%I for update to authenticated using (exists (select 1 from public.organization_memberships m where m.organization_id=%I.organization_id and m.user_id=(select auth.uid()) and m.role in (''owner'',''admin''))) with check (exists (select 1 from public.organization_memberships m where m.organization_id=%I.organization_id and m.user_id=(select auth.uid()) and m.role in (''owner'',''admin'')))',t||'_owner_admin_update',t,t,t);
 end loop;
end $$;
