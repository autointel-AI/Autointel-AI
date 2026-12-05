alter table public.vehicle_inspections add constraint vehicle_inspections_completed_fields_check check(status<>'completed' or (completed_at is not null and completed_by is not null));
create or replace function private.guard_vehicle_inspection_update() returns trigger language plpgsql security invoker set search_path='' as $function$
begin
 if old.status in ('completed','cancelled') then raise exception 'Completed or cancelled inspections are locked. Create a follow-up inspection instead.';end if;
 if new.organization_id is distinct from old.organization_id or new.vehicle_id is distinct from old.vehicle_id or new.created_by is distinct from old.created_by then raise exception 'Inspection organization, vehicle and creator cannot be changed.';end if;
 return new;
end;$function$;
drop trigger if exists vehicle_inspection_immutable_after_completion on public.vehicle_inspections;
create trigger vehicle_inspection_immutable_after_completion before update on public.vehicle_inspections for each row execute function private.guard_vehicle_inspection_update();
revoke all on function private.guard_vehicle_inspection_update() from public,anon;
drop policy if exists "Organization members add inspection photos" on public.vehicle_inspection_photos;
create policy "Organization members add inspection photos" on public.vehicle_inspection_photos for insert to authenticated with check(created_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m join public.vehicle_inspections i on i.organization_id=m.organization_id where m.organization_id=vehicle_inspection_photos.organization_id and m.user_id=(select auth.uid()) and i.id=vehicle_inspection_photos.inspection_id and i.vehicle_id=vehicle_inspection_photos.vehicle_id and i.status='draft'));
drop policy if exists "Organization members upload vehicle inspection media" on storage.objects;
create policy "Organization members upload vehicle inspection media" on storage.objects for insert to authenticated with check(
 bucket_id='vehicle-inspection-media' and case when (storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' and (storage.foldername(name))[2] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' and (storage.foldername(name))[3] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
 then exists(select 1 from public.vehicle_inspections i join public.organization_memberships m on m.organization_id=i.organization_id where i.organization_id=(storage.foldername(name))[1]::uuid and i.vehicle_id=(storage.foldername(name))[2]::uuid and i.id=(storage.foldername(name))[3]::uuid and i.status='draft' and m.user_id=(select auth.uid())) else false end
);