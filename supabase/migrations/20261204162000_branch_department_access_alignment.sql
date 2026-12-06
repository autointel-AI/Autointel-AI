-- Align branch-scoped tables with the employee's assigned department.
-- Module permissions and branch assignment are both required.
do $$
declare item record;
begin
  for item in select * from (values
    ('repair_orders','service'),
    ('collision_damage_cases','collision'),
    ('collision_estimates','collision'),
    ('rental_contracts','rental'),
    ('tow_jobs','towing'),
    ('service_appointments','service'),
    ('parts_inventory','parts'),
    ('parts_supplier_quotes','parts'),
    ('purchase_orders','parts'),
    ('ar_ap_documents','finance'),
    ('ar_ap_recurring_bills','finance'),
    ('financial_transactions','finance'),
    ('vehicles',null),
    ('vehicle_inspections',null)
  ) as x(table_name,department)
  loop
    if to_regclass('public.'||item.table_name) is not null
       and exists(select 1 from information_schema.columns c where c.table_schema='public' and c.table_name=item.table_name and c.column_name='branch_id') then
      execute format('drop policy if exists employee_branch_scope_gate_%I on public.%I',item.table_name,item.table_name);
      execute format(
        'create policy %I on public.%I as restrictive for all to authenticated using (private.has_org_branch_access(organization_id,branch_id,%L)) with check (private.has_org_branch_access(organization_id,branch_id,%L))',
        'employee_branch_scope_gate_'||item.table_name,item.table_name,item.department,item.department
      );
    end if;
  end loop;
end $$;

-- Vehicle-linked child rows inherit both the vehicle branch and, where
-- appropriate, the owning department.
drop policy if exists employee_branch_scope_vehicle_parent_vehicle_maintenance on public.vehicle_maintenance;
create policy employee_branch_scope_vehicle_parent_vehicle_maintenance on public.vehicle_maintenance
as restrictive for all to authenticated using (
  exists(select 1 from public.vehicles v where v.id=vehicle_maintenance.vehicle_id
    and v.organization_id=vehicle_maintenance.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,'service'))
) with check (
  exists(select 1 from public.vehicles v where v.id=vehicle_maintenance.vehicle_id
    and v.organization_id=vehicle_maintenance.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,'service'))
);

drop policy if exists employee_branch_scope_vehicle_parent_vehicle_appraisals on public.vehicle_appraisals;
create policy employee_branch_scope_vehicle_parent_vehicle_appraisals on public.vehicle_appraisals
as restrictive for all to authenticated using (
  exists(select 1 from public.vehicles v where v.id=vehicle_appraisals.vehicle_id
    and v.organization_id=vehicle_appraisals.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,'sales'))
) with check (
  exists(select 1 from public.vehicles v where v.id=vehicle_appraisals.vehicle_id
    and v.organization_id=vehicle_appraisals.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,'sales'))
);

drop policy if exists employee_branch_scope_vehicle_parent_vehicle_deal_records on public.vehicle_deal_records;
create policy employee_branch_scope_vehicle_parent_vehicle_deal_records on public.vehicle_deal_records
as restrictive for all to authenticated using (
  exists(select 1 from public.vehicles v where v.id=vehicle_deal_records.vehicle_id
    and v.organization_id=vehicle_deal_records.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,'sales'))
) with check (
  exists(select 1 from public.vehicles v where v.id=vehicle_deal_records.vehicle_id
    and v.organization_id=vehicle_deal_records.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,'sales'))
);

drop policy if exists employee_branch_scope_vehicle_parent_vehicle_reports on public.vehicle_reports;
create policy employee_branch_scope_vehicle_parent_vehicle_reports on public.vehicle_reports
as restrictive for all to authenticated using (
  exists(select 1 from public.vehicles v where v.id=vehicle_reports.vehicle_id
    and v.organization_id=vehicle_reports.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
) with check (
  exists(select 1 from public.vehicles v where v.id=vehicle_reports.vehicle_id
    and v.organization_id=vehicle_reports.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
);

drop policy if exists employee_branch_scope_vehicle_parent_vehicle_recall_records on public.vehicle_recall_records;
create policy employee_branch_scope_vehicle_parent_vehicle_recall_records on public.vehicle_recall_records
as restrictive for all to authenticated using (
  exists(select 1 from public.vehicles v where v.id=vehicle_recall_records.vehicle_id
    and v.organization_id=vehicle_recall_records.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
) with check (
  exists(select 1 from public.vehicles v where v.id=vehicle_recall_records.vehicle_id
    and v.organization_id=vehicle_recall_records.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
);

drop policy if exists employee_branch_scope_vehicle_parent_vehicle_service_reminders on public.vehicle_service_reminders;
create policy employee_branch_scope_vehicle_parent_vehicle_service_reminders on public.vehicle_service_reminders
as restrictive for all to authenticated using (
  exists(select 1 from public.vehicles v where v.id=vehicle_service_reminders.vehicle_id
    and v.organization_id=vehicle_service_reminders.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,'service'))
) with check (
  exists(select 1 from public.vehicles v where v.id=vehicle_service_reminders.vehicle_id
    and v.organization_id=vehicle_service_reminders.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,'service'))
);

drop policy if exists employee_branch_scope_vehicle_parent_vehicle_lifecycle_events on public.vehicle_lifecycle_events;
create policy employee_branch_scope_vehicle_parent_vehicle_lifecycle_events on public.vehicle_lifecycle_events
as restrictive for all to authenticated using (
  exists(select 1 from public.vehicles v where v.id=vehicle_lifecycle_events.vehicle_id
    and v.organization_id=vehicle_lifecycle_events.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
) with check (
  exists(select 1 from public.vehicles v where v.id=vehicle_lifecycle_events.vehicle_id
    and v.organization_id=vehicle_lifecycle_events.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
);

drop policy if exists employee_branch_scope_vehicle_parent_vehicle_ownership_events on public.vehicle_ownership_events;
create policy employee_branch_scope_vehicle_parent_vehicle_ownership_events on public.vehicle_ownership_events
as restrictive for all to authenticated using (
  exists(select 1 from public.vehicles v where v.id=vehicle_ownership_events.vehicle_id
    and v.organization_id=vehicle_ownership_events.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
) with check (
  exists(select 1 from public.vehicles v where v.id=vehicle_ownership_events.vehicle_id
    and v.organization_id=vehicle_ownership_events.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
);

drop policy if exists employee_branch_scope_vehicle_parent_vehicle_inspection_photos on public.vehicle_inspection_photos;
create policy employee_branch_scope_vehicle_parent_vehicle_inspection_photos on public.vehicle_inspection_photos
as restrictive for all to authenticated using (
  exists(select 1 from public.vehicles v where v.id=vehicle_inspection_photos.vehicle_id
    and v.organization_id=vehicle_inspection_photos.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
) with check (
  exists(select 1 from public.vehicles v where v.id=vehicle_inspection_photos.vehicle_id
    and v.organization_id=vehicle_inspection_photos.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
);

drop policy if exists employee_branch_scope_vehicle_parent_dealer_vehicle_media on public.dealer_vehicle_media;
create policy employee_branch_scope_vehicle_parent_dealer_vehicle_media on public.dealer_vehicle_media
as restrictive for all to authenticated using (
  exists(select 1 from public.vehicles v where v.id=dealer_vehicle_media.vehicle_id
    and v.organization_id=dealer_vehicle_media.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
) with check (
  exists(select 1 from public.vehicles v where v.id=dealer_vehicle_media.vehicle_id
    and v.organization_id=dealer_vehicle_media.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
);

drop policy if exists employee_branch_scope_vehicle_parent_vehicle_listing_profiles on public.vehicle_listing_profiles;
create policy employee_branch_scope_vehicle_parent_vehicle_listing_profiles on public.vehicle_listing_profiles
as restrictive for all to authenticated using (
  exists(select 1 from public.vehicles v where v.id=vehicle_listing_profiles.vehicle_id
    and v.organization_id=vehicle_listing_profiles.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
) with check (
  exists(select 1 from public.vehicles v where v.id=vehicle_listing_profiles.vehicle_id
    and v.organization_id=vehicle_listing_profiles.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
);

-- Collision photos and estimates inherit the collision department; service
-- estimates can use either the service or collision assignment.
drop policy if exists employee_branch_scope_gate_repair_estimates on public.repair_estimates;
create policy employee_branch_scope_gate_repair_estimates on public.repair_estimates
as restrictive for all to authenticated using (
  (repair_order_id is not null and exists(select 1 from public.repair_orders ro
    where ro.id=repair_estimates.repair_order_id and ro.organization_id=repair_estimates.organization_id
      and private.has_org_branch_access(ro.organization_id,ro.branch_id,'service')))
  or (repair_order_id is null and vehicle_id is not null and exists(select 1 from public.vehicles v
    where v.id=repair_estimates.vehicle_id and v.organization_id=repair_estimates.organization_id
      and (private.has_org_branch_access(v.organization_id,v.branch_id,'service')
        or private.has_org_branch_access(v.organization_id,v.branch_id,'collision'))))
  or (repair_order_id is null and vehicle_id is null and private.has_org_branch_access(organization_id,null,null))
) with check (
  (repair_order_id is not null and exists(select 1 from public.repair_orders ro
    where ro.id=repair_estimates.repair_order_id and ro.organization_id=repair_estimates.organization_id
      and private.has_org_branch_access(ro.organization_id,ro.branch_id,'service')))
  or (repair_order_id is null and vehicle_id is not null and exists(select 1 from public.vehicles v
    where v.id=repair_estimates.vehicle_id and v.organization_id=repair_estimates.organization_id
      and (private.has_org_branch_access(v.organization_id,v.branch_id,'service')
        or private.has_org_branch_access(v.organization_id,v.branch_id,'collision'))))
  or (repair_order_id is null and vehicle_id is null and private.has_org_branch_access(organization_id,null,null))
);

drop policy if exists employee_branch_scope_gate_collision_damage_photos on public.collision_damage_photos;
create policy employee_branch_scope_gate_collision_damage_photos on public.collision_damage_photos
as restrictive for all to authenticated using (
  exists(select 1 from public.collision_damage_cases c where c.id=collision_damage_photos.damage_case_id
    and c.organization_id=collision_damage_photos.organization_id
    and private.has_org_branch_access(c.organization_id,c.branch_id,'collision'))
) with check (
  exists(select 1 from public.collision_damage_cases c where c.id=collision_damage_photos.damage_case_id
    and c.organization_id=collision_damage_photos.organization_id
    and private.has_org_branch_access(c.organization_id,c.branch_id,'collision'))
);

drop policy if exists employee_branch_scope_gate_service_appointment_events on public.service_appointment_events;
create policy employee_branch_scope_gate_service_appointment_events on public.service_appointment_events
as restrictive for all to authenticated using (
  exists(select 1 from public.service_appointments a where a.id=service_appointment_events.appointment_id
    and a.organization_id=service_appointment_events.organization_id
    and private.has_org_branch_access(a.organization_id,a.branch_id,'service'))
) with check (
  exists(select 1 from public.service_appointments a where a.id=service_appointment_events.appointment_id
    and a.organization_id=service_appointment_events.organization_id
    and private.has_org_branch_access(a.organization_id,a.branch_id,'service'))
);

drop policy if exists employee_branch_scope_gate_ar_ap_payments on public.ar_ap_payments;
create policy employee_branch_scope_gate_ar_ap_payments on public.ar_ap_payments
as restrictive for all to authenticated using (
  exists(select 1 from public.ar_ap_documents d where d.id=ar_ap_payments.document_id
    and d.organization_id=ar_ap_payments.organization_id
    and private.has_org_branch_access(d.organization_id,d.branch_id,'finance'))
) with check (
  exists(select 1 from public.ar_ap_documents d where d.id=ar_ap_payments.document_id
    and d.organization_id=ar_ap_payments.organization_id
    and private.has_org_branch_access(d.organization_id,d.branch_id,'finance'))
);

drop policy if exists employee_branch_scope_gate_ar_ap_payment_links on public.ar_ap_payment_links;
create policy employee_branch_scope_gate_ar_ap_payment_links on public.ar_ap_payment_links
as restrictive for all to authenticated using (
  exists(select 1 from public.ar_ap_documents d where d.id=ar_ap_payment_links.document_id
    and d.organization_id=ar_ap_payment_links.organization_id
    and private.has_org_branch_access(d.organization_id,d.branch_id,'finance'))
) with check (
  exists(select 1 from public.ar_ap_documents d where d.id=ar_ap_payment_links.document_id
    and d.organization_id=ar_ap_payment_links.organization_id
    and private.has_org_branch_access(d.organization_id,d.branch_id,'finance'))
);

drop policy if exists employee_branch_scope_gate_purchase_order_lines on public.purchase_order_lines;
create policy employee_branch_scope_gate_purchase_order_lines on public.purchase_order_lines
as restrictive for all to authenticated using (
  exists(select 1 from public.purchase_orders po where po.id=purchase_order_lines.purchase_order_id
    and po.organization_id=purchase_order_lines.organization_id
    and private.has_org_branch_access(po.organization_id,po.branch_id,'parts'))
) with check (
  exists(select 1 from public.purchase_orders po where po.id=purchase_order_lines.purchase_order_id
    and po.organization_id=purchase_order_lines.organization_id
    and private.has_org_branch_access(po.organization_id,po.branch_id,'parts'))
);
