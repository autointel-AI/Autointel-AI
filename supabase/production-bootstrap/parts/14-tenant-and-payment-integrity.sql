-- AutoIntel clean-install bootstrap, ordered migration group 14-tenant-and-payment-integrity.
-- Review and test before production use.

-- Migration 20261210060321 enforce_repair_order_vehicle_organization

alter table public.repair_orders add constraint repair_orders_vehicle_org_fk foreign key (vehicle_id, organization_id) references public.vehicles(id, organization_id) on delete set null (vehicle_id); alter table public.repair_orders drop constraint repair_orders_vehicle_id_fkey;

-- Migration 20261210060511 enforce_estimate_and_auction_tenant_links

alter table public.collision_estimates add constraint collision_estimates_vehicle_org_fk foreign key (vehicle_id,organization_id) references public.vehicles(id,organization_id) on delete set null (vehicle_id), drop constraint collision_estimates_vehicle_id_fkey; alter table public.repair_estimates add constraint repair_estimates_vehicle_org_fk foreign key (vehicle_id,organization_id) references public.vehicles(id,organization_id) on delete set null (vehicle_id), add constraint repair_estimates_order_org_fk foreign key (repair_order_id,organization_id) references public.repair_orders(id,organization_id) on delete set null (repair_order_id), drop constraint repair_estimates_vehicle_id_fkey, drop constraint repair_estimates_repair_order_id_fkey; alter table public.dealer_auction_inventory add constraint dealer_auction_inventory_vehicle_org_fk foreign key (imported_vehicle_id,organization_id) references public.vehicles(id,organization_id) on delete set null (imported_vehicle_id), drop constraint dealer_auction_inventory_imported_vehicle_id_fkey;

-- Migration 20261210060609 enforce_towing_assignment_tenant_links

alter table public.tow_drivers add constraint tow_drivers_id_org_unique unique (id,organization_id); alter table public.tow_trucks add constraint tow_trucks_id_org_unique unique (id,organization_id); alter table public.tow_jobs add constraint tow_jobs_driver_org_fk foreign key (assigned_driver_id,organization_id) references public.tow_drivers(id,organization_id) on delete set null (assigned_driver_id), add constraint tow_jobs_truck_org_fk foreign key (assigned_truck_id,organization_id) references public.tow_trucks(id,organization_id) on delete set null (assigned_truck_id), drop constraint tow_jobs_assigned_driver_id_fkey, drop constraint tow_jobs_assigned_truck_id_fkey;

-- Migration 20261210060700 enforce_financial_tenant_links

alter table public.tow_jobs add constraint tow_jobs_id_org_unique unique (id,organization_id);
alter table public.ar_ap_documents add constraint ar_ap_documents_customer_id_org_fk foreign key (customer_id,organization_id) references public.customers(id,organization_id) on delete restrict, drop constraint ar_ap_documents_customer_id_fkey;
alter table public.ar_ap_documents add constraint ar_ap_documents_vehicle_id_org_fk foreign key (vehicle_id,organization_id) references public.vehicles(id,organization_id) on delete restrict, drop constraint ar_ap_documents_vehicle_id_fkey;
alter table public.ar_ap_documents add constraint ar_ap_documents_repair_order_id_org_fk foreign key (repair_order_id,organization_id) references public.repair_orders(id,organization_id) on delete restrict, drop constraint ar_ap_documents_repair_order_id_fkey;
alter table public.ar_ap_documents add constraint ar_ap_documents_rental_contract_id_org_fk foreign key (rental_contract_id,organization_id) references public.rental_contracts(id,organization_id) on delete restrict, drop constraint ar_ap_documents_rental_contract_id_fkey;
alter table public.ar_ap_documents add constraint ar_ap_documents_tow_job_id_org_fk foreign key (tow_job_id,organization_id) references public.tow_jobs(id,organization_id) on delete restrict, drop constraint ar_ap_documents_tow_job_id_fkey;
alter table public.financial_transactions add constraint financial_transactions_vehicle_id_org_fk foreign key (vehicle_id,organization_id) references public.vehicles(id,organization_id) on delete restrict, drop constraint financial_transactions_vehicle_id_fkey;
alter table public.financial_transactions add constraint financial_transactions_repair_order_id_org_fk foreign key (repair_order_id,organization_id) references public.repair_orders(id,organization_id) on delete restrict, drop constraint financial_transactions_repair_order_id_fkey;
alter table public.financial_transactions add constraint financial_transactions_rental_contract_id_org_fk foreign key (rental_contract_id,organization_id) references public.rental_contracts(id,organization_id) on delete restrict, drop constraint financial_transactions_rental_contract_id_fkey;
alter table public.financial_transactions add constraint financial_transactions_tow_job_id_org_fk foreign key (tow_job_id,organization_id) references public.tow_jobs(id,organization_id) on delete restrict, drop constraint financial_transactions_tow_job_id_fkey;

-- Migration 20261210060754 enforce_ai_conversation_tenant_links

alter table public.ai_conversations add constraint ai_conversations_id_org_unique unique (id,organization_id);
alter table public.ai_messages add constraint ai_messages_conversation_org_fk foreign key (conversation_id,organization_id) references public.ai_conversations(id,organization_id) on delete cascade, drop constraint ai_messages_conversation_id_fkey;
alter table public.ai_usage_events add constraint ai_usage_events_conversation_org_fk foreign key (conversation_id,organization_id) references public.ai_conversations(id,organization_id) on delete set null (conversation_id), drop constraint ai_usage_events_conversation_id_fkey;
alter table public.ai_action_approvals add constraint ai_action_approvals_conversation_org_fk foreign key (conversation_id,organization_id) references public.ai_conversations(id,organization_id) on delete set null (conversation_id), drop constraint ai_action_approvals_conversation_id_fkey;

-- Migration 20261210060848 enforce_vehicle_history_and_privacy_tenant_links

alter table public.collision_estimates add constraint collision_estimates_id_org_unique unique (id,organization_id);
alter table public.vehicle_lifecycle_events add constraint vehicle_lifecycle_events_vehicle_id_org_fk foreign key (vehicle_id,organization_id) references public.vehicles(id,organization_id) on delete cascade, drop constraint vehicle_lifecycle_events_vehicle_id_fkey;
alter table public.vehicle_ownership_events add constraint vehicle_ownership_events_vehicle_id_org_fk foreign key (vehicle_id,organization_id) references public.vehicles(id,organization_id) on delete cascade, drop constraint vehicle_ownership_events_vehicle_id_fkey;
alter table public.vehicle_recall_records add constraint vehicle_recall_records_vehicle_id_org_fk foreign key (vehicle_id,organization_id) references public.vehicles(id,organization_id) on delete cascade, drop constraint vehicle_recall_records_vehicle_id_fkey;
alter table public.vehicle_reports add constraint vehicle_reports_vehicle_id_org_fk foreign key (vehicle_id,organization_id) references public.vehicles(id,organization_id) on delete set null (vehicle_id), drop constraint vehicle_reports_vehicle_id_fkey;
alter table public.vehicle_service_reminders add constraint vehicle_service_reminders_vehicle_id_org_fk foreign key (vehicle_id,organization_id) references public.vehicles(id,organization_id) on delete cascade, drop constraint vehicle_service_reminders_vehicle_id_fkey;
alter table public.customer_email_consent_events add constraint customer_email_consent_events_customer_id_org_fk foreign key (customer_id,organization_id) references public.customers(id,organization_id) on delete cascade, drop constraint customer_email_consent_events_customer_id_fkey;
alter table public.payment_receipt_deliveries add constraint payment_receipt_deliveries_payment_id_org_fk foreign key (payment_id,organization_id) references public.ar_ap_payments(id,organization_id) on delete cascade, drop constraint payment_receipt_deliveries_payment_id_fkey;
alter table public.collision_estimates add constraint collision_estimates_parent_estimate_id_org_fk foreign key (parent_estimate_id,organization_id) references public.collision_estimates(id,organization_id) on delete set null (parent_estimate_id), drop constraint collision_estimates_parent_estimate_id_fkey;

-- Migration 20261210061217 validate_adjusted_payment_balance

create function private.validate_adjusted_payment_balance() returns trigger language plpgsql security definer set search_path=pg_catalog,public as $$
declare total numeric; paid numeric; adjusted numeric;
begin
 select total_amount into total from public.ar_ap_documents where id=new.document_id and organization_id=new.organization_id for update;
 if not found then raise exception 'Document not found in this organization'; end if;
 select coalesce(sum(amount),0) into paid from public.ar_ap_payments where document_id=new.document_id and organization_id=new.organization_id;
 select coalesce(sum(case when adjustment_type='credit_note' then -amount when adjustment_type='payment_reversal' then amount else 0 end),0) into adjusted from public.ar_ap_adjustments where document_id=new.document_id and organization_id=new.organization_id and status='applied';
 if paid > total+adjusted then raise exception 'Payment exceeds adjusted document balance'; end if;
 return new;
end; $$;
revoke all on function private.validate_adjusted_payment_balance() from public,anon,authenticated;
create trigger ar_ap_payment_adjusted_balance after insert on public.ar_ap_payments for each row execute function private.validate_adjusted_payment_balance();

-- Migration 20261210061319 reconcile_payment_ledger_with_adjusted_balance

create or replace function public.post_ar_ap_payment_to_ledger() returns trigger language plpgsql set search_path to 'pg_catalog','public' as $function$
declare d public.ar_ap_documents%rowtype;
begin
 select * into d from public.ar_ap_documents where id=new.document_id and organization_id=new.organization_id for update;
 if not found then raise exception 'Document not found in this organization'; end if;
 if d.document_status <> 'open' then raise exception 'Only open documents can receive payments'; end if;
 insert into public.financial_transactions(organization_id,transaction_date,direction,department,category,amount,currency,description,reference_number,counterparty,payment_method,vehicle_id,repair_order_id,rental_contract_id,tow_job_id,notes,created_by,status)
 values(new.organization_id,new.payment_date,case when d.direction='receivable' then 'income' else 'expense' end,d.department,case when d.direction='receivable' then 'Customer invoice payment' else 'Vendor bill payment' end,new.amount,'USD',case when d.direction='receivable' then 'Payment received: ' else 'Vendor bill payment: ' end||coalesce(d.document_number,d.id::text)||' — '||d.description,coalesce(new.reference_number,'PAY-'||left(new.id::text,8)),d.party_name,new.payment_method,d.vehicle_id,d.repair_order_id,d.rental_contract_id,d.tow_job_id,new.notes,new.created_by,'posted');
 return new;
end;
$function$;

-- Migration 20261210061728 guard_payment_reversal_limits

alter table public.ar_ap_payments add constraint ar_ap_payments_id_document_org_unique unique(id,document_id,organization_id);
alter table public.ar_ap_adjustments add constraint ar_ap_adjustments_payment_document_org_fk foreign key(payment_id,document_id,organization_id) references public.ar_ap_payments(id,document_id,organization_id) on delete restrict;
create function private.guard_applied_reversal_total() returns trigger language plpgsql security definer set search_path=pg_catalog,public as $$
declare original numeric; reversed numeric;
begin
 if new.status <> 'applied' or new.adjustment_type <> 'payment_reversal' then return new; end if;
 select amount into original from public.ar_ap_payments where id=new.payment_id and document_id=new.document_id and organization_id=new.organization_id for update;
 if not found then raise exception 'Original payment not found'; end if;
 select coalesce(sum(amount),0) into reversed from public.ar_ap_adjustments where payment_id=new.payment_id and status='applied' and adjustment_type='payment_reversal' and id<>new.id;
 if reversed+new.amount>original then raise exception 'Reversal exceeds original payment'; end if;
 return new;
end; $$;
revoke all on function private.guard_applied_reversal_total() from public,anon,authenticated;
create trigger ar_ap_adjustment_reversal_limit before insert or update on public.ar_ap_adjustments for each row execute function private.guard_applied_reversal_total();

-- Migration 20261210061933 protect_applied_adjustment_history

create function private.prevent_applied_adjustment_mutation() returns trigger language plpgsql set search_path=pg_catalog,public as $$
begin
 if old.status='applied' then raise exception 'Applied adjustments are immutable'; end if;
 if tg_op='DELETE' then return old; end if;
 return new;
end; $$;
revoke all on function private.prevent_applied_adjustment_mutation() from public,anon,authenticated;
create trigger ar_ap_applied_adjustments_immutable before update or delete on public.ar_ap_adjustments for each row execute function private.prevent_applied_adjustment_mutation();

-- Migration 20261210063802 customer_progress_share_links

-- Customer progress share links: opaque tokens, strict server-only access.
create table if not exists public.customer_progress_links (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  customer_id uuid not null,
  repair_order_id uuid not null,
  branch_id uuid,
  token_hash text not null unique check (length(token_hash) = 64),
  expires_at timestamptz not null,
  revoked_at timestamptz,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  last_accessed_at timestamptz,
  constraint customer_progress_links_customer_org_fk
    foreign key (customer_id, organization_id)
    references public.customers(id, organization_id) on delete cascade,
  constraint customer_progress_links_repair_org_fk
    foreign key (repair_order_id, organization_id)
    references public.repair_orders(id, organization_id) on delete cascade,
  constraint customer_progress_links_expiry_check
    check (expires_at > created_at and expires_at <= created_at + interval '31 days')
);
create index if not exists customer_progress_links_org_repair_idx
  on public.customer_progress_links(organization_id, repair_order_id);
create index if not exists customer_progress_links_expiry_idx
  on public.customer_progress_links(expires_at) where revoked_at is null;

create table if not exists public.customer_progress_link_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  link_id uuid not null references public.customer_progress_links(id) on delete cascade,
  event_type text not null check (event_type in ('created','viewed','revoked','expired','rate_limited')),
  actor_user_id uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);
create index if not exists customer_progress_link_events_link_time_idx
  on public.customer_progress_link_events(link_id, created_at desc);

alter table public.customer_progress_links enable row level security;
alter table public.customer_progress_links force row level security;
alter table public.customer_progress_link_events enable row level security;
alter table public.customer_progress_link_events force row level security;

-- All reads/writes go through the audited Edge Function using service_role.
revoke all on public.customer_progress_links from anon, authenticated;
revoke all on public.customer_progress_link_events from anon, authenticated;
grant all on public.customer_progress_links to service_role;
grant all on public.customer_progress_link_events to service_role;

-- Serialize each link's rolling-window counter to prevent concurrent requests
-- from bypassing the public-view limit. Only service_role may execute this RPC.
create or replace function public.consume_customer_progress_view(
  p_link_id uuid,
  p_organization_id uuid,
  p_max_per_minute integer default 30
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_link public.customer_progress_links%rowtype;
  v_count integer;
begin
  select * into v_link
  from public.customer_progress_links
  where id = p_link_id
    and organization_id = p_organization_id
  for update;

  if not found or v_link.revoked_at is not null or v_link.expires_at <= pg_catalog.now() then
    return false;
  end if;

  select pg_catalog.count(*) into v_count
  from public.customer_progress_link_events
  where link_id = p_link_id
    and organization_id = p_organization_id
    and event_type = 'viewed'
    and created_at >= pg_catalog.now() - interval '1 minute';

  if v_count >= greatest(1, least(coalesce(p_max_per_minute, 30), 120)) then
    insert into public.customer_progress_link_events (organization_id, link_id, event_type)
    values (p_organization_id, p_link_id, 'rate_limited');
    return false;
  end if;

  insert into public.customer_progress_link_events (organization_id, link_id, event_type)
  values (p_organization_id, p_link_id, 'viewed');

  update public.customer_progress_links
  set last_accessed_at = pg_catalog.now()
  where id = p_link_id
    and organization_id = p_organization_id;

  return true;
end;
$$;

revoke all on function public.consume_customer_progress_view(uuid, uuid, integer) from public, anon, authenticated;
grant execute on function public.consume_customer_progress_view(uuid, uuid, integer) to service_role;

