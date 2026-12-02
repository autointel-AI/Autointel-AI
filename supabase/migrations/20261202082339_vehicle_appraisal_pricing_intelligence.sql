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
create policy "Organization members view vehicle appraisals" on public.vehicle_appraisals for select to authenticated using (exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_appraisals.organization_id and m.user_id=(select auth.uid())));
drop policy if exists "Owners and admins create vehicle appraisals" on public.vehicle_appraisals;
create policy "Owners and admins create vehicle appraisals" on public.vehicle_appraisals for insert to authenticated with check (created_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_appraisals.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
grant select,insert on public.vehicle_appraisals to authenticated;
revoke update,delete on public.vehicle_appraisals from anon,authenticated;
alter table public.vehicle_lifecycle_events drop constraint if exists vehicle_lifecycle_events_event_type_check;
alter table public.vehicle_lifecycle_events add constraint vehicle_lifecycle_events_event_type_check check(event_type in ('auction_acquired','inventory_received','recon_started','recon_completed','retail_listed','retail_sold','service_opened','service_completed','rental_started','rental_returned','wholesale_sold','disposed','transported','status_update','tow_requested','tow_completed','tow_status_update','estimate_created','estimate_status_update','financial_transaction_posted','appraisal_created'));
alter table public.vehicle_lifecycle_events drop constraint if exists vehicle_lifecycle_events_linked_entity_type_check;
alter table public.vehicle_lifecycle_events add constraint vehicle_lifecycle_events_linked_entity_type_check check(linked_entity_type is null or linked_entity_type in ('vehicle','repair_order','rental_contract','tow_job','maintenance','estimate','sale','purchase_order','financial_transaction','vehicle_appraisal','other'));
create or replace function private.sync_vehicle_appraisal_lifecycle_event() returns trigger language plpgsql security invoker set search_path='' as $function$
declare v_actor uuid := (select auth.uid());
begin
 if v_actor is null then return new; end if;
 insert into public.vehicle_lifecycle_events(organization_id,vehicle_id,event_type,lifecycle_stage,event_date,odometer,linked_entity_type,linked_entity_id,source,notes,created_by)
 values(new.organization_id,new.vehicle_id,'appraisal_created','acquisition',new.appraisal_date,new.odometer,'vehicle_appraisal',new.id,'auto:vehicle_appraisals:'||new.id::text,'Appraisal recorded · Source: '||replace(new.valuation_source,'_',' ')||' · Exit channel: '||new.exit_channel,new.created_by) on conflict do nothing;
 return new;
end;
$function$;
drop trigger if exists vehicle_appraisal_lifecycle_sync on public.vehicle_appraisals;
create trigger vehicle_appraisal_lifecycle_sync after insert on public.vehicle_appraisals for each row execute function private.sync_vehicle_appraisal_lifecycle_event();
revoke all on function private.sync_vehicle_appraisal_lifecycle_event() from public,anon;
