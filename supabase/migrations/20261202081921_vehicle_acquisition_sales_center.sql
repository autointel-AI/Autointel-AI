
create table if not exists public.vehicle_deal_records (
 id uuid primary key default gen_random_uuid(),
 organization_id uuid not null references public.organizations(id) on delete cascade,
 vehicle_id uuid not null,
 acquisition_method text not null default 'auction' check (acquisition_method in ('auction','dealer','private','trade_in','other')),
 auction_name text, auction_lot_number text, seller_name text, purchased_at date,
 purchase_odometer integer check (purchase_odometer is null or purchase_odometer >= 0),
 sale_channel text check (sale_channel is null or sale_channel in ('retail','wholesale','auction','private','other')),
 buyer_name text, sold_at date,
 sale_odometer integer check (sale_odometer is null or sale_odometer >= 0),
 notes text, created_by uuid not null default auth.uid() references auth.users(id),
 updated_by uuid not null default auth.uid() references auth.users(id),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
 constraint vehicle_deal_records_vehicle_org_fk foreign key(vehicle_id,organization_id) references public.vehicles(id,organization_id) on delete restrict,
 constraint vehicle_deal_records_org_vehicle_unique unique(organization_id,vehicle_id),
 constraint vehicle_deal_records_purchase_sale_date_check check(sold_at is null or purchased_at is null or sold_at>=purchased_at)
);
alter table public.financial_transactions add constraint financial_transactions_vehicle_org_fk
 foreign key(vehicle_id,organization_id) references public.vehicles(id,organization_id) on delete restrict;
alter table public.vehicle_lifecycle_events drop constraint if exists vehicle_lifecycle_events_event_type_check;
alter table public.vehicle_lifecycle_events add constraint vehicle_lifecycle_events_event_type_check
 check(event_type in ('auction_acquired','inventory_received','recon_started','recon_completed','retail_listed','retail_sold','service_opened','service_completed','rental_started','rental_returned','wholesale_sold','disposed','transported','status_update','tow_requested','tow_completed','tow_status_update','estimate_created','estimate_status_update','financial_transaction_posted'));
alter table public.vehicle_lifecycle_events drop constraint if exists vehicle_lifecycle_events_linked_entity_type_check;
alter table public.vehicle_lifecycle_events add constraint vehicle_lifecycle_events_linked_entity_type_check
 check(linked_entity_type is null or linked_entity_type in ('vehicle','repair_order','rental_contract','tow_job','maintenance','estimate','sale','purchase_order','financial_transaction','other'));
create index if not exists vehicle_deal_records_org_purchase_idx on public.vehicle_deal_records(organization_id,purchased_at desc);
create index if not exists vehicle_deal_records_org_sale_idx on public.vehicle_deal_records(organization_id,sold_at desc);
alter table public.vehicle_deal_records enable row level security;
create policy "Organization members view vehicle deal records" on public.vehicle_deal_records for select to authenticated
 using(exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_deal_records.organization_id and m.user_id=(select auth.uid())));
create policy "Owners and admins create vehicle deal records" on public.vehicle_deal_records for insert to authenticated
 with check(created_by=(select auth.uid()) and updated_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_deal_records.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
create policy "Owners and admins update vehicle deal records" on public.vehicle_deal_records for update to authenticated
 using(exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_deal_records.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')))
 with check(updated_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_deal_records.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
grant select,insert on public.vehicle_deal_records to authenticated;
revoke update,delete on public.vehicle_deal_records from anon,authenticated;
grant update(acquisition_method,auction_name,auction_lot_number,seller_name,purchased_at,purchase_odometer,sale_channel,buyer_name,sold_at,sale_odometer,notes,updated_by,updated_at) on public.vehicle_deal_records to authenticated;
create or replace function private.sync_vehicle_deal_record_lifecycle_event()
returns trigger language plpgsql security invoker set search_path=''
as $function$
declare v_actor uuid := (select auth.uid()); v_event text; v_stage text; v_source text; v_notes text;
begin
 if v_actor is null then return new; end if;
 if new.purchased_at is not null and (tg_op='INSERT' or new.purchased_at is distinct from old.purchased_at or new.acquisition_method is distinct from old.acquisition_method) then
  v_event:=case when new.acquisition_method='auction' then 'auction_acquired' else 'inventory_received' end;
  v_source:='auto:vehicle_deal_records:purchase:'||new.id::text||':'||new.purchased_at::text;
  v_notes:='Acquisition details recorded · Method: '||replace(new.acquisition_method,'_',' ')||coalesce(' · Seller: '||new.seller_name,'')||coalesce(' · Auction: '||new.auction_name,'')||coalesce(' · Lot: '||new.auction_lot_number,'');
  insert into public.vehicle_lifecycle_events(organization_id,vehicle_id,event_type,lifecycle_stage,event_date,odometer,counterparty,linked_entity_type,linked_entity_id,source,notes,created_by)
  values(new.organization_id,new.vehicle_id,v_event,'acquisition',new.purchased_at,new.purchase_odometer,new.seller_name,'other',new.id,v_source,v_notes,v_actor) on conflict do nothing;
 end if;
 if new.sold_at is not null and (tg_op='INSERT' or new.sold_at is distinct from old.sold_at or new.sale_channel is distinct from old.sale_channel) then
  v_event:=case when new.sale_channel in ('wholesale','auction') then 'wholesale_sold' else 'retail_sold' end;
  v_stage:=case when v_event='wholesale_sold' then 'wholesale' else 'retail' end;
  v_source:='auto:vehicle_deal_records:sale:'||new.id::text||':'||new.sold_at::text;
  v_notes:='Disposition details recorded · Channel: '||coalesce(replace(new.sale_channel,'_',' '),'not specified')||coalesce(' · Buyer: '||new.buyer_name,'');
  insert into public.vehicle_lifecycle_events(organization_id,vehicle_id,event_type,lifecycle_stage,event_date,odometer,counterparty,linked_entity_type,linked_entity_id,source,notes,created_by)
  values(new.organization_id,new.vehicle_id,v_event,v_stage,new.sold_at,new.sale_odometer,new.buyer_name,'other',new.id,v_source,v_notes,v_actor) on conflict do nothing;
 end if;
 return new;
end;
$function$;
create or replace function private.sync_vehicle_financial_transaction_lifecycle_event()
returns trigger language plpgsql security invoker set search_path=''
as $function$
declare v_actor uuid := (select auth.uid()); v_stage text; v_notes text;
begin
 if v_actor is null or new.status<>'posted' or new.vehicle_id is null then return new; end if;
 v_stage:=case when new.category in ('vehicle_purchase_price','auction_buyer_fee','auction_service_fee','transportation') then 'acquisition'
  when new.category in ('reconditioning','parts','inspection','detailing','repair') then 'reconditioning'
  when new.direction='income' then 'retail' else 'inventory' end;
 v_notes:=initcap(replace(new.direction,'_',' '))||' posted · '||new.category||' · '||new.description||' · $'||to_char(new.amount,'FM999,999,990.00');
 insert into public.vehicle_lifecycle_events(organization_id,vehicle_id,event_type,lifecycle_stage,event_date,linked_entity_type,linked_entity_id,source,notes,created_by)
 values(new.organization_id,new.vehicle_id,'financial_transaction_posted',v_stage,new.transaction_date,'financial_transaction',new.id,'auto:financial_transactions:posted:'||new.id::text,v_notes,v_actor) on conflict do nothing;
 return new;
end;
$function$;
drop trigger if exists vehicle_deal_record_lifecycle_sync on public.vehicle_deal_records;
create trigger vehicle_deal_record_lifecycle_sync after insert or update of purchased_at,acquisition_method,sold_at,sale_channel on public.vehicle_deal_records for each row execute function private.sync_vehicle_deal_record_lifecycle_event();
drop trigger if exists financial_transaction_vehicle_lifecycle_sync on public.financial_transactions;
create trigger financial_transaction_vehicle_lifecycle_sync after insert on public.financial_transactions for each row execute function private.sync_vehicle_financial_transaction_lifecycle_event();
revoke all on function private.sync_vehicle_deal_record_lifecycle_event() from public,anon;
revoke all on function private.sync_vehicle_financial_transaction_lifecycle_event() from public,anon;
