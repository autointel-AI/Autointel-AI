-- Extend the branch boundary to vehicle-linked records that do not carry
-- branch_id themselves; the owning vehicle is the source of branch ownership.
do $$
declare item record;
begin
  for item in select * from (values
    ('vehicle_recall_records','vehicles'),
    ('vehicle_service_reminders','vehicles'),
    ('vehicle_reports','vehicles'),
    ('vehicle_lifecycle_events','vehicles'),
    ('vehicle_maintenance','service'),
    ('vehicle_ownership_events','vehicles'),
    ('vehicle_inspection_photos','vehicles'),
    ('dealer_vehicle_media','vehicles'),
    ('vehicle_appraisals','sales'),
    ('vehicle_deal_records','sales'),
    ('vehicle_listing_profiles','vehicles')
  ) as x(table_name,permission_key)
  loop
    if to_regclass('public.'||item.table_name) is not null
       and exists(select 1 from information_schema.columns c where c.table_schema='public' and c.table_name=item.table_name and c.column_name='vehicle_id') then
      execute format('drop policy if exists employee_branch_scope_vehicle_parent_%I on public.%I',item.table_name,item.table_name);
      execute format(
        'create policy %I on public.%I as restrictive for all to authenticated using (exists (select 1 from public.vehicles v where v.id=%I.vehicle_id and v.organization_id=%I.organization_id and private.has_org_branch_access(v.organization_id,v.branch_id,null))) with check (exists (select 1 from public.vehicles v where v.id=%I.vehicle_id and v.organization_id=%I.organization_id and private.has_org_branch_access(v.organization_id,v.branch_id,null)))',
        'employee_branch_scope_vehicle_parent_'||item.table_name,item.table_name,item.table_name,item.table_name,item.table_name,item.table_name
      );
    end if;
  end loop;
end $$;
