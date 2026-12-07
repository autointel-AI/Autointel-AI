-- Branch scoping is a restrictive layer: existing permissive organization
-- policies cannot accidentally expose another branch's records to employees.
create or replace function private.has_org_branch_access(
  p_organization_id uuid,
  p_branch_id uuid,
  p_department text default null
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when not exists (
      select 1 from public.organization_memberships m
      where m.organization_id=p_organization_id and m.user_id=(select auth.uid())
    ) then true
    when private.is_org_owner(p_organization_id) or private.is_org_admin(p_organization_id) then true
    when p_branch_id is null then not exists (
      select 1 from public.organization_branches b where b.organization_id=p_organization_id
    )
    else exists (
      select 1 from public.organization_branch_memberships bm
      where bm.organization_id=p_organization_id
        and bm.branch_id=p_branch_id
        and bm.user_id=(select auth.uid())
        and (
          coalesce(bm.is_branch_manager,false)
          or coalesce(bm.department,'general')='general'
          or p_department is null
          or bm.department=p_department
        )
    )
  end;
$$;
revoke all on function private.has_org_branch_access(uuid,uuid,text) from public;
grant execute on function private.has_org_branch_access(uuid,uuid,text) to authenticated;

-- Restrict branch-bearing business records to the employee's assigned branch.
do $$
declare item record;
begin
  for item in select * from (values
    ('vehicles'),
    ('repair_orders'),
    ('collision_damage_cases'),
    ('collision_estimates'),
    ('rental_contracts'),
    ('tow_jobs'),
    ('service_appointments'),
    ('vehicle_inspections'),
    ('parts_inventory'),
    ('parts_supplier_quotes'),
    ('purchase_orders'),
    ('ar_ap_documents'),
    ('ar_ap_recurring_bills'),
    ('financial_transactions')
  ) as x(table_name)
  loop
    if to_regclass('public.'||item.table_name) is not null
       and exists(select 1 from information_schema.columns c where c.table_schema='public' and c.table_name=item.table_name and c.column_name='branch_id') then
      execute format('drop policy if exists employee_branch_scope_gate_%I on public.%I',item.table_name,item.table_name);
      execute format(
        'create policy %I on public.%I as restrictive for all to authenticated using (private.has_org_branch_access(organization_id,branch_id,null)) with check (private.has_org_branch_access(organization_id,branch_id,null))',
        'employee_branch_scope_gate_'||item.table_name,item.table_name
      );
    end if;
  end loop;
end $$;

-- Tasks are scoped to both the assigned branch and the employee's assigned
-- department unless they are a general or branch manager.
drop policy if exists employee_branch_scope_gate_business_tasks on public.business_tasks;
create policy employee_branch_scope_gate_business_tasks on public.business_tasks
as restrictive for all to authenticated
using (private.has_org_branch_access(organization_id,branch_id,department))
with check (private.has_org_branch_access(organization_id,branch_id,department));

-- Child records inherit the branch boundary from their parent vehicle, repair
-- order, appointment, collision case or payable document.
drop policy if exists employee_branch_scope_gate_vehicle_maintenance on public.vehicle_maintenance;
create policy employee_branch_scope_gate_vehicle_maintenance on public.vehicle_maintenance
as restrictive for all to authenticated using (
  exists(select 1 from public.vehicles v where v.id=vehicle_maintenance.vehicle_id
    and v.organization_id=vehicle_maintenance.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
) with check (
  exists(select 1 from public.vehicles v where v.id=vehicle_maintenance.vehicle_id
    and v.organization_id=vehicle_maintenance.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
);

drop policy if exists employee_branch_scope_gate_vehicle_ownership_events on public.vehicle_ownership_events;
create policy employee_branch_scope_gate_vehicle_ownership_events on public.vehicle_ownership_events
as restrictive for all to authenticated using (
  exists(select 1 from public.vehicles v where v.id=vehicle_ownership_events.vehicle_id
    and v.organization_id=vehicle_ownership_events.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
) with check (
  exists(select 1 from public.vehicles v where v.id=vehicle_ownership_events.vehicle_id
    and v.organization_id=vehicle_ownership_events.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
);

drop policy if exists employee_branch_scope_gate_vehicle_lifecycle_events on public.vehicle_lifecycle_events;
create policy employee_branch_scope_gate_vehicle_lifecycle_events on public.vehicle_lifecycle_events
as restrictive for all to authenticated using (
  exists(select 1 from public.vehicles v where v.id=vehicle_lifecycle_events.vehicle_id
    and v.organization_id=vehicle_lifecycle_events.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
) with check (
  exists(select 1 from public.vehicles v where v.id=vehicle_lifecycle_events.vehicle_id
    and v.organization_id=vehicle_lifecycle_events.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
);

drop policy if exists employee_branch_scope_gate_vehicle_reports on public.vehicle_reports;
create policy employee_branch_scope_gate_vehicle_reports on public.vehicle_reports
as restrictive for all to authenticated using (
  exists(select 1 from public.vehicles v where v.id=vehicle_reports.vehicle_id
    and v.organization_id=vehicle_reports.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
) with check (
  exists(select 1 from public.vehicles v where v.id=vehicle_reports.vehicle_id
    and v.organization_id=vehicle_reports.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
);

drop policy if exists employee_branch_scope_gate_vehicle_inspection_photos on public.vehicle_inspection_photos;
create policy employee_branch_scope_gate_vehicle_inspection_photos on public.vehicle_inspection_photos
as restrictive for all to authenticated using (
  exists(select 1 from public.vehicles v where v.id=vehicle_inspection_photos.vehicle_id
    and v.organization_id=vehicle_inspection_photos.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
) with check (
  exists(select 1 from public.vehicles v where v.id=vehicle_inspection_photos.vehicle_id
    and v.organization_id=vehicle_inspection_photos.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
);

drop policy if exists employee_branch_scope_gate_repair_estimates on public.repair_estimates;
create policy employee_branch_scope_gate_repair_estimates on public.repair_estimates
as restrictive for all to authenticated using (
  (repair_order_id is not null and exists(select 1 from public.repair_orders ro
    where ro.id=repair_estimates.repair_order_id and ro.organization_id=repair_estimates.organization_id
      and private.has_org_branch_access(ro.organization_id,ro.branch_id,null)))
  or (repair_order_id is null and vehicle_id is not null and exists(select 1 from public.vehicles v
    where v.id=repair_estimates.vehicle_id and v.organization_id=repair_estimates.organization_id
      and private.has_org_branch_access(v.organization_id,v.branch_id,null)))
  or (repair_order_id is null and vehicle_id is null and private.has_org_branch_access(organization_id,null,null))
) with check (
  (repair_order_id is not null and exists(select 1 from public.repair_orders ro
    where ro.id=repair_estimates.repair_order_id and ro.organization_id=repair_estimates.organization_id
      and private.has_org_branch_access(ro.organization_id,ro.branch_id,null)))
  or (repair_order_id is null and vehicle_id is not null and exists(select 1 from public.vehicles v
    where v.id=repair_estimates.vehicle_id and v.organization_id=repair_estimates.organization_id
      and private.has_org_branch_access(v.organization_id,v.branch_id,null)))
  or (repair_order_id is null and vehicle_id is null and private.has_org_branch_access(organization_id,null,null))
);

do $$
begin
  if to_regclass('public.collision_damage_photos') is not null then
    execute 'drop policy if exists employee_branch_scope_gate_collision_damage_photos on public.collision_damage_photos';
    execute $policy$
create policy employee_branch_scope_gate_collision_damage_photos on public.collision_damage_photos
as restrictive for all to authenticated using (
  exists(select 1 from public.collision_damage_cases c where c.id=collision_damage_photos.damage_case_id
    and c.organization_id=collision_damage_photos.organization_id
    and private.has_org_branch_access(c.organization_id,c.branch_id,null))
) with check (
  exists(select 1 from public.collision_damage_cases c where c.id=collision_damage_photos.damage_case_id
    and c.organization_id=collision_damage_photos.organization_id
    and private.has_org_branch_access(c.organization_id,c.branch_id,null))
);
    $policy$;
  end if;
end $$;

do $$
begin
  if to_regclass('public.service_appointment_events') is not null then
    execute 'drop policy if exists employee_branch_scope_gate_service_appointment_events on public.service_appointment_events';
    execute $policy$
create policy employee_branch_scope_gate_service_appointment_events on public.service_appointment_events
as restrictive for all to authenticated using (
  exists(select 1 from public.service_appointments a where a.id=service_appointment_events.appointment_id
    and a.organization_id=service_appointment_events.organization_id
    and private.has_org_branch_access(a.organization_id,a.branch_id,null))
) with check (
  exists(select 1 from public.service_appointments a where a.id=service_appointment_events.appointment_id
    and a.organization_id=service_appointment_events.organization_id
    and private.has_org_branch_access(a.organization_id,a.branch_id,null))
);
    $policy$;
  end if;
end $$;

drop policy if exists employee_branch_scope_gate_ar_ap_payments on public.ar_ap_payments;
create policy employee_branch_scope_gate_ar_ap_payments on public.ar_ap_payments
as restrictive for all to authenticated using (
  exists(select 1 from public.ar_ap_documents d where d.id=ar_ap_payments.document_id
    and d.organization_id=ar_ap_payments.organization_id
    and private.has_org_branch_access(d.organization_id,d.branch_id,null))
) with check (
  exists(select 1 from public.ar_ap_documents d where d.id=ar_ap_payments.document_id
    and d.organization_id=ar_ap_payments.organization_id
    and private.has_org_branch_access(d.organization_id,d.branch_id,null))
);

drop policy if exists employee_branch_scope_gate_ar_ap_payment_links on public.ar_ap_payment_links;
create policy employee_branch_scope_gate_ar_ap_payment_links on public.ar_ap_payment_links
as restrictive for all to authenticated using (
  exists(select 1 from public.ar_ap_documents d where d.id=ar_ap_payment_links.document_id
    and d.organization_id=ar_ap_payment_links.organization_id
    and private.has_org_branch_access(d.organization_id,d.branch_id,null))
) with check (
  exists(select 1 from public.ar_ap_documents d where d.id=ar_ap_payment_links.document_id
    and d.organization_id=ar_ap_payment_links.organization_id
    and private.has_org_branch_access(d.organization_id,d.branch_id,null))
);

drop policy if exists employee_branch_scope_gate_purchase_order_lines on public.purchase_order_lines;
create policy employee_branch_scope_gate_purchase_order_lines on public.purchase_order_lines
as restrictive for all to authenticated using (
  exists(select 1 from public.purchase_orders po where po.id=purchase_order_lines.purchase_order_id
    and po.organization_id=purchase_order_lines.organization_id
    and private.has_org_branch_access(po.organization_id,po.branch_id,null))
) with check (
  exists(select 1 from public.purchase_orders po where po.id=purchase_order_lines.purchase_order_id
    and po.organization_id=purchase_order_lines.organization_id
    and private.has_org_branch_access(po.organization_id,po.branch_id,null))
);

-- Branch selectors and reports only reveal branches assigned to the current
-- employee; owners and company admins retain organization-wide visibility.
drop policy if exists "Workspace members view organization branches" on public.organization_branches;
create policy "Workspace members view organization branches"
on public.organization_branches for select to authenticated
using (
  private.is_org_owner(organization_id)
  or private.is_org_admin(organization_id)
  or exists(select 1 from public.organization_branch_memberships bm
    where bm.organization_id=organization_branches.organization_id
      and bm.branch_id=organization_branches.id and bm.user_id=(select auth.uid()))
);
