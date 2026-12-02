insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('vehicle-inspection-media','vehicle-inspection-media',false,12582912,array['image/jpeg','image/png','image/webp','image/heic'])
on conflict(id) do nothing;
create table if not exists public.vehicle_inspections (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete cascade, vehicle_id uuid not null,
 inspection_type text not null default 'intake' check(inspection_type in ('intake','pre_purchase','delivery','rental_return','service','collision','other')),
 inspection_date date not null default current_date, odometer integer check(odometer is null or odometer>=0),
 overall_condition text not null default 'unknown' check(overall_condition in ('excellent','good','fair','poor','unsafe','unknown')),
 status text not null default 'draft' check(status in ('draft','completed','cancelled')),
 checklist jsonb not null default '{}'::jsonb check(jsonb_typeof(checklist)='object'), damage_summary text, notes text, completed_at timestamptz,
 completed_by uuid references auth.users(id), created_by uuid not null default auth.uid() references auth.users(id),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
 constraint vehicle_inspections_vehicle_org_fk foreign key(vehicle_id,organization_id) references public.vehicles(id,organization_id) on delete restrict,
 constraint vehicle_inspections_id_org_vehicle_unique unique(id,organization_id,vehicle_id)
);
create index if not exists vehicle_inspections_org_vehicle_date_idx on public.vehicle_inspections(organization_id,vehicle_id,inspection_date desc,created_at desc);
alter table public.vehicle_inspections enable row level security;
drop policy if exists "Organization members view vehicle inspections" on public.vehicle_inspections;
create policy "Organization members view vehicle inspections" on public.vehicle_inspections for select to authenticated using(exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_inspections.organization_id and m.user_id=(select auth.uid())));
drop policy if exists "Organization members create vehicle inspections" on public.vehicle_inspections;
create policy "Organization members create vehicle inspections" on public.vehicle_inspections for insert to authenticated with check(created_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_inspections.organization_id and m.user_id=(select auth.uid())));
drop policy if exists "Organization members update vehicle inspections" on public.vehicle_inspections;
create policy "Organization members update vehicle inspections" on public.vehicle_inspections for update to authenticated using(exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_inspections.organization_id and m.user_id=(select auth.uid()))) with check(exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_inspections.organization_id and m.user_id=(select auth.uid())));
grant select,insert,update on public.vehicle_inspections to authenticated;
revoke delete on public.vehicle_inspections from anon,authenticated;
revoke update on public.vehicle_inspections from authenticated;
grant update(inspection_type,inspection_date,odometer,overall_condition,status,checklist,damage_summary,notes,completed_at,completed_by,updated_at) on public.vehicle_inspections to authenticated;
create table if not exists public.vehicle_inspection_photos (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null, vehicle_id uuid not null, inspection_id uuid not null,
 storage_path text not null unique, photo_category text not null default 'other' check(photo_category in ('front','rear','driver_side','passenger_side','interior','odometer','damage','documents','other')),
 caption text, captured_at timestamptz not null default now(), created_by uuid not null default auth.uid() references auth.users(id), created_at timestamptz not null default now(),
 constraint vehicle_inspection_photos_inspection_fk foreign key(inspection_id,organization_id,vehicle_id) references public.vehicle_inspections(id,organization_id,vehicle_id) on delete restrict,
 constraint vehicle_inspection_photos_path_check check(storage_path like organization_id::text||'/'||vehicle_id::text||'/'||inspection_id::text||'/%')
);
create index if not exists vehicle_inspection_photos_org_inspection_idx on public.vehicle_inspection_photos(organization_id,inspection_id,created_at);
alter table public.vehicle_inspection_photos enable row level security;
drop policy if exists "Organization members view inspection photos" on public.vehicle_inspection_photos;
create policy "Organization members view inspection photos" on public.vehicle_inspection_photos for select to authenticated using(exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_inspection_photos.organization_id and m.user_id=(select auth.uid())));
drop policy if exists "Organization members add inspection photos" on public.vehicle_inspection_photos;
create policy "Organization members add inspection photos" on public.vehicle_inspection_photos for insert to authenticated with check(created_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m join public.vehicle_inspections i on i.organization_id=m.organization_id where m.organization_id=vehicle_inspection_photos.organization_id and m.user_id=(select auth.uid()) and i.id=vehicle_inspection_photos.inspection_id and i.vehicle_id=vehicle_inspection_photos.vehicle_id and i.status='draft'));
grant select,insert on public.vehicle_inspection_photos to authenticated;
revoke update,delete on public.vehicle_inspection_photos from anon,authenticated;
drop policy if exists "Organization members view vehicle inspection media" on storage.objects;
create policy "Organization members view vehicle inspection media" on storage.objects for select to authenticated using(
 bucket_id='vehicle-inspection-media' and case when (storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' and (storage.foldername(name))[2] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' and (storage.foldername(name))[3] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
 then exists(select 1 from public.vehicle_inspections i join public.organization_memberships m on m.organization_id=i.organization_id where i.organization_id=(storage.foldername(name))[1]::uuid and i.vehicle_id=(storage.foldername(name))[2]::uuid and i.id=(storage.foldername(name))[3]::uuid and m.user_id=(select auth.uid())) else false end
);
drop policy if exists "Organization members upload vehicle inspection media" on storage.objects;
create policy "Organization members upload vehicle inspection media" on storage.objects for insert to authenticated with check(
 bucket_id='vehicle-inspection-media' and case when (storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' and (storage.foldername(name))[2] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' and (storage.foldername(name))[3] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
 then exists(select 1 from public.vehicle_inspections i join public.organization_memberships m on m.organization_id=i.organization_id where i.organization_id=(storage.foldername(name))[1]::uuid and i.vehicle_id=(storage.foldername(name))[2]::uuid and i.id=(storage.foldername(name))[3]::uuid and i.status='draft' and m.user_id=(select auth.uid())) else false end
);
alter table public.vehicle_lifecycle_events drop constraint if exists vehicle_lifecycle_events_event_type_check;
alter table public.vehicle_lifecycle_events add constraint vehicle_lifecycle_events_event_type_check check(event_type in ('auction_acquired','inventory_received','recon_started','recon_completed','retail_listed','retail_sold','service_opened','service_completed','rental_started','rental_returned','wholesale_sold','disposed','transported','status_update','tow_requested','tow_completed','tow_status_update','estimate_created','estimate_status_update','financial_transaction_posted','appraisal_created','inspection_created','inspection_completed'));
alter table public.vehicle_lifecycle_events drop constraint if exists vehicle_lifecycle_events_linked_entity_type_check;
alter table public.vehicle_lifecycle_events add constraint vehicle_lifecycle_events_linked_entity_type_check check(linked_entity_type is null or linked_entity_type in ('vehicle','repair_order','rental_contract','tow_job','maintenance','estimate','sale','purchase_order','financial_transaction','vehicle_appraisal','vehicle_inspection','other'));
create or replace function private.sync_vehicle_inspection_lifecycle_event() returns trigger language plpgsql security invoker set search_path='' as $function$
declare v_actor uuid := (select auth.uid()); v_event text; v_date date;
begin
 if v_actor is null then return new; end if;
 if tg_op='INSERT' then v_event:=case when new.status='completed' then 'inspection_completed' else 'inspection_created' end;v_date:=coalesce(new.completed_at::date,new.inspection_date);
 elsif old.status is distinct from new.status and new.status='completed' then v_event:='inspection_completed';v_date:=coalesce(new.completed_at::date,new.inspection_date);
 else return new;end if;
 insert into public.vehicle_lifecycle_events(organization_id,vehicle_id,event_type,lifecycle_stage,event_date,odometer,linked_entity_type,linked_entity_id,source,notes,created_by)
 values(new.organization_id,new.vehicle_id,v_event,'service',v_date,new.odometer,'vehicle_inspection',new.id,'auto:vehicle_inspections:'||new.id::text||':'||v_event,'Vehicle inspection · Type: '||replace(new.inspection_type,'_',' ')||' · Condition: '||new.overall_condition||coalesce(' · Damage: '||new.damage_summary,''),v_actor) on conflict do nothing;
 return new;
end;$function$;
drop trigger if exists vehicle_inspection_lifecycle_sync on public.vehicle_inspections;
create trigger vehicle_inspection_lifecycle_sync after insert or update of status on public.vehicle_inspections for each row execute function private.sync_vehicle_inspection_lifecycle_event();
revoke all on function private.sync_vehicle_inspection_lifecycle_event() from public,anon;
