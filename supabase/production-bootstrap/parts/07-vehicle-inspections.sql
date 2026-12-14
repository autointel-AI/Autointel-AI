-- AutoIntel clean-install bootstrap, ordered migration group 07-vehicle-inspections.
-- Review and test before production use.

-- Migration 20261202082021 restrict_vehicle_deal_record_update_columns

revoke update,delete on public.vehicle_deal_records from anon,authenticated;
grant update(acquisition_method,auction_name,auction_lot_number,seller_name,purchased_at,purchase_odometer,sale_channel,buyer_name,sold_at,sale_odometer,notes,updated_by,updated_at) on public.vehicle_deal_records to authenticated;

-- Migration 20261202082339 vehicle_appraisal_pricing_intelligence


create table if not exists public.vehicle_appraisals (
 id uuid primary key default gen_random_uuid(),
 organization_id uuid not null references public.organizations(id) on delete cascade,
 vehicle_id uuid not null,
 appraisal_date date not null default current_date,
 valuation_source text not null default 'manual' check (valuation_source in ('manual','market_comparables','external_report','auction_estimate','trade_in_offer')),
 condition_grade text not null default 'unknown' check (condition_grade in ('excellent','good','fair','poor','unknown')),
 odometer integer check (odometer is null or odometer >= 0),
 retail_market_value numeric(12,2) check (retail_market_value is null or retail_market_value >= 0),
 wholesale_market_value numeric(12,2) check (wholesale_market_value is null or wholesale_market_value >= 0),
 trade_in_value numeric(12,2) check (trade_in_value is null or trade_in_value >= 0),
 exit_channel text not null default 'retail' check (exit_channel in ('retail','wholesale')),
 buyer_fee_percent numeric(6,3) not null default 0 check (buyer_fee_percent between 0 and 100),
 buyer_fee_fixed numeric(12,2) not null default 0 check (buyer_fee_fixed >= 0),
 transportation_cost numeric(12,2) not null default 0 check (transportation_cost >= 0),
 reconditioning_cost numeric(12,2) not null default 0 check (reconditioning_cost >= 0),
 title_registration_cost numeric(12,2) not null default 0 check (title_registration_cost >= 0),
 other_costs numeric(12,2) not null default 0 check (other_costs >= 0),
 contingency_reserve numeric(12,2) not null default 0 check (contingency_reserve >= 0),
 target_gross_profit numeric(12,2) not null default 0 check (target_gross_profit >= 0),
 estimated_max_bid numeric(12,2) check (estimated_max_bid is null or estimated_max_bid >= 0),
 source_notes text,
 comparables jsonb not null default '[]'::jsonb check (jsonb_typeof(comparables) = 'array'),
 created_by uuid not null default auth.uid() references auth.users(id),
 created_at timestamptz not null default now(),
 constraint vehicle_appraisals_vehicle_org_fk foreign key(vehicle_id,organization_id) references public.vehicles(id,organization_id) on delete restrict,
 constraint vehicle_appraisals_has_value check (retail_market_value is not null or wholesale_market_value is not null or trade_in_value is not null)
);
create index if not exists vehicle_appraisals_org_vehicle_date_idx on public.vehicle_appraisals(organization_id,vehicle_id,appraisal_date desc,created_at desc);
alter table public.vehicle_appraisals enable row level security;
drop policy if exists "Organization members view vehicle appraisals" on public.vehicle_appraisals;
create policy "Organization members view vehicle appraisals" on public.vehicle_appraisals
 for select to authenticated using (exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_appraisals.organization_id and m.user_id=(select auth.uid())));
drop policy if exists "Owners and admins create vehicle appraisals" on public.vehicle_appraisals;
create policy "Owners and admins create vehicle appraisals" on public.vehicle_appraisals
 for insert to authenticated with check (created_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_appraisals.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
grant select,insert on public.vehicle_appraisals to authenticated;
revoke update,delete on public.vehicle_appraisals from anon,authenticated;
alter table public.vehicle_lifecycle_events drop constraint if exists vehicle_lifecycle_events_event_type_check;
alter table public.vehicle_lifecycle_events add constraint vehicle_lifecycle_events_event_type_check
 check(event_type in ('auction_acquired','inventory_received','recon_started','recon_completed','retail_listed','retail_sold','service_opened','service_completed','rental_started','rental_returned','wholesale_sold','disposed','transported','status_update','tow_requested','tow_completed','tow_status_update','estimate_created','estimate_status_update','financial_transaction_posted','appraisal_created'));
alter table public.vehicle_lifecycle_events drop constraint if exists vehicle_lifecycle_events_linked_entity_type_check;
alter table public.vehicle_lifecycle_events add constraint vehicle_lifecycle_events_linked_entity_type_check
 check(linked_entity_type is null or linked_entity_type in ('vehicle','repair_order','rental_contract','tow_job','maintenance','estimate','sale','purchase_order','financial_transaction','vehicle_appraisal','other'));
create or replace function private.sync_vehicle_appraisal_lifecycle_event()
returns trigger language plpgsql security invoker set search_path=''
as $function$
declare v_actor uuid := (select auth.uid());
begin
 if v_actor is null then return new; end if;
 insert into public.vehicle_lifecycle_events(organization_id,vehicle_id,event_type,lifecycle_stage,event_date,odometer,linked_entity_type,linked_entity_id,source,notes,created_by)
 values(new.organization_id,new.vehicle_id,'appraisal_created','acquisition',new.appraisal_date,new.odometer,'vehicle_appraisal',new.id,'auto:vehicle_appraisals:'||new.id::text,
 'Appraisal recorded · Source: '||replace(new.valuation_source,'_',' ')||' · Exit channel: '||new.exit_channel,new.created_by)
 on conflict do nothing;
 return new;
end;
$function$;
drop trigger if exists vehicle_appraisal_lifecycle_sync on public.vehicle_appraisals;
create trigger vehicle_appraisal_lifecycle_sync after insert on public.vehicle_appraisals
 for each row execute function private.sync_vehicle_appraisal_lifecycle_event();
revoke all on function private.sync_vehicle_appraisal_lifecycle_event() from public,anon;


-- Migration 20261202082641 vehicle_condition_inspections_and_media


insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('vehicle-inspection-media','vehicle-inspection-media',false,12582912,array['image/jpeg','image/png','image/webp','image/heic'])
on conflict(id) do nothing;

create table if not exists public.vehicle_inspections (
 id uuid primary key default gen_random_uuid(),
 organization_id uuid not null references public.organizations(id) on delete cascade,
 vehicle_id uuid not null,
 inspection_type text not null default 'intake' check(inspection_type in ('intake','pre_purchase','delivery','rental_return','service','collision','other')),
 inspection_date date not null default current_date,
 odometer integer check(odometer is null or odometer>=0),
 overall_condition text not null default 'unknown' check(overall_condition in ('excellent','good','fair','poor','unsafe','unknown')),
 status text not null default 'draft' check(status in ('draft','completed','cancelled')),
 checklist jsonb not null default '{}'::jsonb check(jsonb_typeof(checklist)='object'),
 damage_summary text,
 notes text,
 completed_at timestamptz,
 completed_by uuid references auth.users(id),
 created_by uuid not null default auth.uid() references auth.users(id),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 constraint vehicle_inspections_vehicle_org_fk foreign key(vehicle_id,organization_id) references public.vehicles(id,organization_id) on delete restrict,
 constraint vehicle_inspections_id_org_vehicle_unique unique(id,organization_id,vehicle_id)
);
create index if not exists vehicle_inspections_org_vehicle_date_idx on public.vehicle_inspections(organization_id,vehicle_id,inspection_date desc,created_at desc);
alter table public.vehicle_inspections enable row level security;
drop policy if exists "Organization members view vehicle inspections" on public.vehicle_inspections;
create policy "Organization members view vehicle inspections" on public.vehicle_inspections for select to authenticated
 using(exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_inspections.organization_id and m.user_id=(select auth.uid())));
drop policy if exists "Organization members create vehicle inspections" on public.vehicle_inspections;
create policy "Organization members create vehicle inspections" on public.vehicle_inspections for insert to authenticated
 with check(created_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_inspections.organization_id and m.user_id=(select auth.uid())));
drop policy if exists "Organization members update vehicle inspections" on public.vehicle_inspections;
create policy "Organization members update vehicle inspections" on public.vehicle_inspections for update to authenticated
 using(exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_inspections.organization_id and m.user_id=(select auth.uid())))
 with check(exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_inspections.organization_id and m.user_id=(select auth.uid())));
grant select,insert,update on public.vehicle_inspections to authenticated;
revoke delete on public.vehicle_inspections from anon,authenticated;
revoke update on public.vehicle_inspections from authenticated;
grant update(inspection_type,inspection_date,odometer,overall_condition,status,checklist,damage_summary,notes,completed_at,completed_by,updated_at) on public.vehicle_inspections to authenticated;

create table if not exists public.vehicle_inspection_photos (
 id uuid primary key default gen_random_uuid(),
 organization_id uuid not null,
 vehicle_id uuid not null,
 inspection_id uuid not null,
 storage_path text not null unique,
 photo_category text not null default 'other' check(photo_category in ('front','rear','driver_side','passenger_side','interior','odometer','damage','documents','other')),
 caption text,
 captured_at timestamptz not null default now(),
 created_by uuid not null default auth.uid() references auth.users(id),
 created_at timestamptz not null default now(),
 constraint vehicle_inspection_photos_inspection_fk foreign key(inspection_id,organization_id,vehicle_id) references public.vehicle_inspections(id,organization_id,vehicle_id) on delete restrict,
 constraint vehicle_inspection_photos_path_check check(storage_path like organization_id::text||'/'||vehicle_id::text||'/'||inspection_id::text||'/%')
);
create index if not exists vehicle_inspection_photos_org_inspection_idx on public.vehicle_inspection_photos(organization_id,inspection_id,created_at);
alter table public.vehicle_inspection_photos enable row level security;
drop policy if exists "Organization members view inspection photos" on public.vehicle_inspection_photos;
create policy "Organization members view inspection photos" on public.vehicle_inspection_photos for select to authenticated
 using(exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_inspection_photos.organization_id and m.user_id=(select auth.uid())));
drop policy if exists "Organization members add inspection photos" on public.vehicle_inspection_photos;
create policy "Organization members add inspection photos" on public.vehicle_inspection_photos for insert to authenticated
 with check(created_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_inspection_photos.organization_id and m.user_id=(select auth.uid())));
grant select,insert on public.vehicle_inspection_photos to authenticated;
revoke update,delete on public.vehicle_inspection_photos from anon,authenticated;

drop policy if exists "Organization members view vehicle inspection media" on storage.objects;
create policy "Organization members view vehicle inspection media" on storage.objects for select to authenticated using(
 bucket_id='vehicle-inspection-media' and
 case when (storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
  and (storage.foldername(name))[2] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
  and (storage.foldername(name))[3] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
 then exists(select 1 from public.vehicle_inspections i join public.organization_memberships m on m.organization_id=i.organization_id
  where i.organization_id=(storage.foldername(name))[1]::uuid and i.vehicle_id=(storage.foldername(name))[2]::uuid and i.id=(storage.foldername(name))[3]::uuid and m.user_id=(select auth.uid()))
 else false end
);
drop policy if exists "Organization members upload vehicle inspection media" on storage.objects;
create policy "Organization members upload vehicle inspection media" on storage.objects for insert to authenticated with check(
 bucket_id='vehicle-inspection-media' and
 case when (storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
  and (storage.foldername(name))[2] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
  and (storage.foldername(name))[3] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
 then exists(select 1 from public.vehicle_inspections i join public.organization_memberships m on m.organization_id=i.organization_id
  where i.organization_id=(storage.foldername(name))[1]::uuid and i.vehicle_id=(storage.foldername(name))[2]::uuid and i.id=(storage.foldername(name))[3]::uuid and m.user_id=(select auth.uid()))
 else false end
);

alter table public.vehicle_lifecycle_events drop constraint if exists vehicle_lifecycle_events_event_type_check;
alter table public.vehicle_lifecycle_events add constraint vehicle_lifecycle_events_event_type_check check(event_type in ('auction_acquired','inventory_received','recon_started','recon_completed','retail_listed','retail_sold','service_opened','service_completed','rental_started','rental_returned','wholesale_sold','disposed','transported','status_update','tow_requested','tow_completed','tow_status_update','estimate_created','estimate_status_update','financial_transaction_posted','appraisal_created','inspection_created','inspection_completed'));
alter table public.vehicle_lifecycle_events drop constraint if exists vehicle_lifecycle_events_linked_entity_type_check;
alter table public.vehicle_lifecycle_events add constraint vehicle_lifecycle_events_linked_entity_type_check check(linked_entity_type is null or linked_entity_type in ('vehicle','repair_order','rental_contract','tow_job','maintenance','estimate','sale','purchase_order','financial_transaction','vehicle_appraisal','vehicle_inspection','other'));

create or replace function private.sync_vehicle_inspection_lifecycle_event()
returns trigger language plpgsql security invoker set search_path=''
as $function$
declare v_actor uuid := (select auth.uid()); v_event text; v_date date;
begin
 if v_actor is null then return new; end if;
 if tg_op='INSERT' then
  v_event:=case when new.status='completed' then 'inspection_completed' else 'inspection_created' end;
  v_date:=coalesce(new.completed_at::date,new.inspection_date);
 elsif old.status is distinct from new.status and new.status='completed' then
  v_event:='inspection_completed'; v_date:=coalesce(new.completed_at::date,new.inspection_date);
 else return new;
 end if;
 insert into public.vehicle_lifecycle_events(organization_id,vehicle_id,event_type,lifecycle_stage,event_date,odometer,linked_entity_type,linked_entity_id,source,notes,created_by)
 values(new.organization_id,new.vehicle_id,v_event,'service',v_date,new.odometer,'vehicle_inspection',new.id,'auto:vehicle_inspections:'||new.id::text||':'||v_event,
 'Vehicle inspection · Type: '||replace(new.inspection_type,'_',' ')||' · Condition: '||new.overall_condition||coalesce(' · Damage: '||new.damage_summary,''),v_actor)
 on conflict do nothing;
 return new;
end;
$function$;
drop trigger if exists vehicle_inspection_lifecycle_sync on public.vehicle_inspections;
create trigger vehicle_inspection_lifecycle_sync after insert or update of status on public.vehicle_inspections for each row execute function private.sync_vehicle_inspection_lifecycle_event();
revoke all on function private.sync_vehicle_inspection_lifecycle_event() from public,anon;


-- Migration 20261202082719 lock_completed_vehicle_inspections_and_photo_uploads


alter table public.vehicle_inspections add constraint vehicle_inspections_completed_fields_check
 check(status<>'completed' or (completed_at is not null and completed_by is not null));

create or replace function private.guard_vehicle_inspection_update()
returns trigger language plpgsql security invoker set search_path=''
as $function$
begin
 if old.status in ('completed','cancelled') then
  raise exception 'Completed or cancelled inspections are locked. Create a follow-up inspection instead.';
 end if;
 if new.organization_id is distinct from old.organization_id or new.vehicle_id is distinct from old.vehicle_id or new.created_by is distinct from old.created_by then
  raise exception 'Inspection organization, vehicle and creator cannot be changed.';
 end if;
 return new;
end;
$function$;
drop trigger if exists vehicle_inspection_immutable_after_completion on public.vehicle_inspections;
create trigger vehicle_inspection_immutable_after_completion before update on public.vehicle_inspections
 for each row execute function private.guard_vehicle_inspection_update();
revoke all on function private.guard_vehicle_inspection_update() from public,anon;

drop policy if exists "Organization members add inspection photos" on public.vehicle_inspection_photos;
create policy "Organization members add inspection photos" on public.vehicle_inspection_photos for insert to authenticated
 with check(created_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m join public.vehicle_inspections i on i.organization_id=m.organization_id
  where m.organization_id=vehicle_inspection_photos.organization_id and m.user_id=(select auth.uid()) and i.id=vehicle_inspection_photos.inspection_id and i.vehicle_id=vehicle_inspection_photos.vehicle_id and i.status='draft'));

drop policy if exists "Organization members upload vehicle inspection media" on storage.objects;
create policy "Organization members upload vehicle inspection media" on storage.objects for insert to authenticated with check(
 bucket_id='vehicle-inspection-media' and
 case when (storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
  and (storage.foldername(name))[2] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
  and (storage.foldername(name))[3] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
 then exists(select 1 from public.vehicle_inspections i join public.organization_memberships m on m.organization_id=i.organization_id
  where i.organization_id=(storage.foldername(name))[1]::uuid and i.vehicle_id=(storage.foldername(name))[2]::uuid and i.id=(storage.foldername(name))[3]::uuid and i.status='draft' and m.user_id=(select auth.uid()))
 else false end
);


-- Migration 20261202164349 atomic_purchase_order_stock_receipts

-- Atomically receive purchase-order stock into parts inventory.
-- This migration is committed to the development branch; apply it to the
-- development Supabase project before testing the RPC from the app.

create or replace function public.receive_purchase_order_stock(
  p_line_id uuid,
  p_quantity numeric
)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_user_id uuid := auth.uid();
  v_line public.purchase_order_lines%rowtype;
  v_order public.purchase_orders%rowtype;
  v_item public.parts_inventory%rowtype;
  v_new_received numeric;
  v_new_on_hand numeric;
  v_all_received boolean;
begin
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;

  if p_quantity is null or p_quantity <= 0 then
    raise exception 'Received quantity must be greater than zero';
  end if;

  select *
    into v_line
    from public.purchase_order_lines
   where id = p_line_id
   for update;

  if not found then
    raise exception 'Purchase-order line not found';
  end if;

  if not exists (
    select 1
      from public.organization_memberships m
     where m.organization_id = v_line.organization_id
       and m.user_id = v_user_id
       and m.role in ('owner', 'admin')
  ) then
    raise exception 'Owner or admin access is required';
  end if;

  select *
    into v_order
    from public.purchase_orders
   where id = v_line.purchase_order_id
     and organization_id = v_line.organization_id
   for update;

  if not found then
    raise exception 'Purchase order not found';
  end if;

  if v_order.status not in ('ordered', 'partially_received') then
    raise exception 'Purchase order must be ordered before stock can be received';
  end if;

  if v_line.inventory_item_id is null then
    raise exception 'This purchase-order line is not linked to an inventory item';
  end if;

  if p_quantity > (v_line.quantity - v_line.received_quantity) then
    raise exception 'Received quantity exceeds the remaining ordered quantity';
  end if;

  select *
    into v_item
    from public.parts_inventory
   where id = v_line.inventory_item_id
     and organization_id = v_line.organization_id
   for update;

  if not found then
    raise exception 'Linked inventory item not found';
  end if;

  v_new_received := v_line.received_quantity + p_quantity;
  v_new_on_hand := v_item.on_hand + p_quantity;

  update public.purchase_order_lines
     set received_quantity = v_new_received
   where id = v_line.id
     and organization_id = v_line.organization_id;

  update public.parts_inventory
     set on_hand = v_new_on_hand,
         updated_at = now()
   where id = v_item.id
     and organization_id = v_line.organization_id;

  insert into public.parts_inventory_movements (
    organization_id,
    inventory_item_id,
    purchase_order_line_id,
    movement_type,
    quantity_delta,
    unit_cost,
    notes,
    created_by
  ) values (
    v_line.organization_id,
    v_item.id,
    v_line.id,
    'purchase_receipt',
    p_quantity,
    v_line.unit_cost,
    'Received against purchase order ' || v_order.po_number,
    v_user_id
  );

  select coalesce(bool_and(l.received_quantity >= l.quantity), false)
    into v_all_received
    from public.purchase_order_lines l
   where l.purchase_order_id = v_order.id
     and l.organization_id = v_order.organization_id;

  update public.purchase_orders
     set status = case when v_all_received then 'received' else 'partially_received' end,
         updated_at = now()
   where id = v_order.id
     and organization_id = v_order.organization_id;

  return jsonb_build_object(
    'purchase_order_line_id', v_line.id,
    'inventory_item_id', v_item.id,
    'received_quantity', v_new_received,
    'quantity_delta', p_quantity,
    'on_hand', v_new_on_hand,
    'purchase_order_status', case when v_all_received then 'received' else 'partially_received' end
  );
end;
$$;

revoke all on function public.receive_purchase_order_stock(uuid, numeric) from public;
grant execute on function public.receive_purchase_order_stock(uuid, numeric) to authenticated;

-- Migration 20261202164407 restrict_purchase_receipt_rpc_to_authenticated

revoke all on function public.receive_purchase_order_stock(uuid, numeric) from public, anon;
grant execute on function public.receive_purchase_order_stock(uuid, numeric) to authenticated;
