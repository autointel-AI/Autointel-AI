-- Let vehicle-module employees maintain recall, reminder and report records
-- without changing their broad organization membership role.
drop policy if exists employee_permission_vehicle_recalls_insert on public.vehicle_recall_records;
create policy employee_permission_vehicle_recalls_insert on public.vehicle_recall_records
for insert to authenticated with check (
  created_by=(select auth.uid())
  and exists (select 1 from public.organization_memberships m where m.organization_id=vehicle_recall_records.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'vehicles')
);
drop policy if exists employee_permission_vehicle_recalls_update on public.vehicle_recall_records;
create policy employee_permission_vehicle_recalls_update on public.vehicle_recall_records
for update to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=vehicle_recall_records.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'vehicles')
) with check (
  exists (select 1 from public.organization_memberships m where m.organization_id=vehicle_recall_records.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'vehicles')
);

drop policy if exists employee_permission_vehicle_reminders_insert on public.vehicle_service_reminders;
create policy employee_permission_vehicle_reminders_insert on public.vehicle_service_reminders
for insert to authenticated with check (
  created_by=(select auth.uid())
  and exists (select 1 from public.organization_memberships m where m.organization_id=vehicle_service_reminders.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'vehicles')
);
drop policy if exists employee_permission_vehicle_reminders_update on public.vehicle_service_reminders;
create policy employee_permission_vehicle_reminders_update on public.vehicle_service_reminders
for update to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=vehicle_service_reminders.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'vehicles')
) with check (
  exists (select 1 from public.organization_memberships m where m.organization_id=vehicle_service_reminders.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'vehicles')
);

drop policy if exists employee_permission_vehicle_reports_update on public.vehicle_reports;
create policy employee_permission_vehicle_reports_update on public.vehicle_reports
for update to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=vehicle_reports.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'vehicles')
) with check (
  exists (select 1 from public.organization_memberships m where m.organization_id=vehicle_reports.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'vehicles')
);
