-- Extend module-level database gates to supporting records used by each workspace.
do $$
declare item record;
begin
  for item in select * from (values
    ('parts_inventory_movements','parts'),
    ('parts_supplier_quotes','parts'),
    ('vehicle_inspections','vehicles'),
    ('vehicle_inspection_photos','vehicles'),
    ('vehicle_lifecycle_events','vehicles'),
    ('vehicle_recall_records','vehicles'),
    ('vehicle_reports','vehicles'),
    ('vehicle_service_reminders','vehicles'),
    ('tow_jobs','tow'),
    ('tow_drivers','tow'),
    ('tow_trucks','tow'),
    ('tow_company_profiles','tow')
  ) as x(table_name,permission_key)
  loop
    if to_regclass('public.'||item.table_name) is not null then
      execute format('drop policy if exists %I on public.%I','member_permission_gate_'||item.table_name,item.table_name);
      execute format(
        'create policy %I on public.%I as restrictive for all to authenticated using (private.has_org_permission(organization_id,%L)) with check (private.has_org_permission(organization_id,%L))',
        'member_permission_gate_'||item.table_name,item.table_name,item.permission_key,item.permission_key
      );
    end if;
  end loop;
end $$;

-- Allow permission-granted staff to perform normal department work even when
-- their broad membership role remains "staff". Existing branch and module
-- entitlement policies continue to apply as additional gates.
drop policy if exists employee_permission_vehicles_insert on public.vehicles;
create policy employee_permission_vehicles_insert on public.vehicles
for insert to authenticated with check (
  created_by = (select auth.uid())
  and exists (select 1 from public.organization_memberships m where m.organization_id=vehicles.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'vehicles')
  and (branch_id is null or private.is_org_admin(organization_id) or exists (
    select 1 from public.organization_branch_memberships bm
    where bm.organization_id=vehicles.organization_id and bm.branch_id=vehicles.branch_id and bm.user_id=(select auth.uid())
  ))
);
drop policy if exists employee_permission_vehicles_update on public.vehicles;
create policy employee_permission_vehicles_update on public.vehicles
for update to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=vehicles.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'vehicles')
  and (branch_id is null or private.is_org_admin(organization_id) or exists (
    select 1 from public.organization_branch_memberships bm
    where bm.organization_id=vehicles.organization_id and bm.branch_id=vehicles.branch_id and bm.user_id=(select auth.uid())
  ))
) with check (
  exists (select 1 from public.organization_memberships m where m.organization_id=vehicles.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'vehicles')
  and (branch_id is null or private.is_org_admin(organization_id) or exists (
    select 1 from public.organization_branch_memberships bm
    where bm.organization_id=vehicles.organization_id and bm.branch_id=vehicles.branch_id and bm.user_id=(select auth.uid())
  ))
);

drop policy if exists employee_permission_customers_insert on public.customers;
create policy employee_permission_customers_insert on public.customers
for insert to authenticated with check (
  created_by=(select auth.uid())
  and exists (select 1 from public.organization_memberships m where m.organization_id=customers.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'customers')
);
drop policy if exists employee_permission_customers_update on public.customers;
create policy employee_permission_customers_update on public.customers
for update to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=customers.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'customers')
) with check (
  exists (select 1 from public.organization_memberships m where m.organization_id=customers.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'customers')
);

drop policy if exists employee_permission_repair_orders_insert on public.repair_orders;
create policy employee_permission_repair_orders_insert on public.repair_orders
for insert to authenticated with check (
  created_by=(select auth.uid())
  and exists (select 1 from public.organization_memberships m where m.organization_id=repair_orders.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'service')
  and (branch_id is null or private.is_org_admin(organization_id) or exists (
    select 1 from public.organization_branch_memberships bm where bm.organization_id=repair_orders.organization_id
    and bm.branch_id=repair_orders.branch_id and bm.user_id=(select auth.uid())
    and coalesce(bm.department,'general')=any(array['general','service','collision'])
  ))
);
drop policy if exists employee_permission_repair_orders_update on public.repair_orders;
create policy employee_permission_repair_orders_update on public.repair_orders
for update to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=repair_orders.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'service')
  and (branch_id is null or private.is_org_admin(organization_id) or exists (
    select 1 from public.organization_branch_memberships bm where bm.organization_id=repair_orders.organization_id
    and bm.branch_id=repair_orders.branch_id and bm.user_id=(select auth.uid())
    and coalesce(bm.department,'general')=any(array['general','service','collision'])
  ))
) with check (
  exists (select 1 from public.organization_memberships m where m.organization_id=repair_orders.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'service')
  and (branch_id is null or private.is_org_admin(organization_id) or exists (
    select 1 from public.organization_branch_memberships bm where bm.organization_id=repair_orders.organization_id
    and bm.branch_id=repair_orders.branch_id and bm.user_id=(select auth.uid())
    and coalesce(bm.department,'general')=any(array['general','service','collision'])
  ))
);

drop policy if exists employee_permission_repair_estimates_insert on public.repair_estimates;
create policy employee_permission_repair_estimates_insert on public.repair_estimates
for insert to authenticated with check (
  created_by=(select auth.uid())
  and exists (select 1 from public.organization_memberships m where m.organization_id=repair_estimates.organization_id and m.user_id=(select auth.uid()))
  and (private.has_org_permission(organization_id,'service') or private.has_org_permission(organization_id,'collision'))
);
drop policy if exists employee_permission_repair_estimates_update on public.repair_estimates;
create policy employee_permission_repair_estimates_update on public.repair_estimates
for update to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=repair_estimates.organization_id and m.user_id=(select auth.uid()))
  and (private.has_org_permission(organization_id,'service') or private.has_org_permission(organization_id,'collision'))
) with check (
  exists (select 1 from public.organization_memberships m where m.organization_id=repair_estimates.organization_id and m.user_id=(select auth.uid()))
  and (private.has_org_permission(organization_id,'service') or private.has_org_permission(organization_id,'collision'))
);
drop policy if exists member_permission_gate_repair_estimates on public.repair_estimates;
create policy member_permission_gate_repair_estimates on public.repair_estimates as restrictive
for all to authenticated using (
  private.has_org_permission(organization_id,'service') or private.has_org_permission(organization_id,'collision')
) with check (
  private.has_org_permission(organization_id,'service') or private.has_org_permission(organization_id,'collision')
);

drop policy if exists employee_permission_collision_cases_insert on public.collision_damage_cases;
create policy employee_permission_collision_cases_insert on public.collision_damage_cases
for insert to authenticated with check (
  created_by=(select auth.uid())
  and exists (select 1 from public.organization_memberships m where m.organization_id=collision_damage_cases.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'collision')
  and (branch_id is null or private.is_org_admin(organization_id) or exists (
    select 1 from public.organization_branch_memberships bm where bm.organization_id=collision_damage_cases.organization_id
    and bm.branch_id=collision_damage_cases.branch_id and bm.user_id=(select auth.uid())
    and coalesce(bm.department,'general')=any(array['general','collision','body_shop'])
  ))
);
drop policy if exists employee_permission_collision_cases_update on public.collision_damage_cases;
create policy employee_permission_collision_cases_update on public.collision_damage_cases
for update to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=collision_damage_cases.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'collision')
  and (branch_id is null or private.is_org_admin(organization_id) or exists (
    select 1 from public.organization_branch_memberships bm where bm.organization_id=collision_damage_cases.organization_id
    and bm.branch_id=collision_damage_cases.branch_id and bm.user_id=(select auth.uid())
    and coalesce(bm.department,'general')=any(array['general','collision','body_shop'])
  ))
) with check (
  exists (select 1 from public.organization_memberships m where m.organization_id=collision_damage_cases.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'collision')
  and (branch_id is null or private.is_org_admin(organization_id) or exists (
    select 1 from public.organization_branch_memberships bm where bm.organization_id=collision_damage_cases.organization_id
    and bm.branch_id=collision_damage_cases.branch_id and bm.user_id=(select auth.uid())
    and coalesce(bm.department,'general')=any(array['general','collision','body_shop'])
  ))
);

drop policy if exists employee_permission_collision_estimates_insert on public.collision_estimates;
create policy employee_permission_collision_estimates_insert on public.collision_estimates
for insert to authenticated with check (
  created_by=(select auth.uid())
  and exists (select 1 from public.organization_memberships m where m.organization_id=collision_estimates.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'collision')
  and (branch_id is null or private.is_org_admin(organization_id) or exists (
    select 1 from public.organization_branch_memberships bm where bm.organization_id=collision_estimates.organization_id
    and bm.branch_id=collision_estimates.branch_id and bm.user_id=(select auth.uid())
    and coalesce(bm.department,'general')=any(array['general','collision','body_shop'])
  ))
);
drop policy if exists employee_permission_collision_estimates_update on public.collision_estimates;
create policy employee_permission_collision_estimates_update on public.collision_estimates
for update to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=collision_estimates.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'collision')
  and (branch_id is null or private.is_org_admin(organization_id) or exists (
    select 1 from public.organization_branch_memberships bm where bm.organization_id=collision_estimates.organization_id
    and bm.branch_id=collision_estimates.branch_id and bm.user_id=(select auth.uid())
    and coalesce(bm.department,'general')=any(array['general','collision','body_shop'])
  ))
) with check (
  exists (select 1 from public.organization_memberships m where m.organization_id=collision_estimates.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'collision')
  and (branch_id is null or private.is_org_admin(organization_id) or exists (
    select 1 from public.organization_branch_memberships bm where bm.organization_id=collision_estimates.organization_id
    and bm.branch_id=collision_estimates.branch_id and bm.user_id=(select auth.uid())
    and coalesce(bm.department,'general')=any(array['general','collision','body_shop'])
  ))
);

drop policy if exists employee_permission_parts_inventory_insert on public.parts_inventory;
create policy employee_permission_parts_inventory_insert on public.parts_inventory
for insert to authenticated with check (
  created_by=(select auth.uid())
  and exists (select 1 from public.organization_memberships m where m.organization_id=parts_inventory.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'parts')
  and (branch_id is null or private.is_org_admin(organization_id) or exists (
    select 1 from public.organization_branch_memberships bm where bm.organization_id=parts_inventory.organization_id
    and bm.branch_id=parts_inventory.branch_id and bm.user_id=(select auth.uid())
    and coalesce(bm.department,'general')=any(array['general','parts'])
  ))
);
drop policy if exists employee_permission_parts_inventory_update on public.parts_inventory;
create policy employee_permission_parts_inventory_update on public.parts_inventory
for update to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=parts_inventory.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'parts')
  and (branch_id is null or private.is_org_admin(organization_id) or exists (
    select 1 from public.organization_branch_memberships bm where bm.organization_id=parts_inventory.organization_id
    and bm.branch_id=parts_inventory.branch_id and bm.user_id=(select auth.uid())
    and coalesce(bm.department,'general')=any(array['general','parts'])
  ))
) with check (
  exists (select 1 from public.organization_memberships m where m.organization_id=parts_inventory.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'parts')
  and (branch_id is null or private.is_org_admin(organization_id) or exists (
    select 1 from public.organization_branch_memberships bm where bm.organization_id=parts_inventory.organization_id
    and bm.branch_id=parts_inventory.branch_id and bm.user_id=(select auth.uid())
    and coalesce(bm.department,'general')=any(array['general','parts'])
  ))
);

drop policy if exists employee_permission_parts_quotes_insert on public.parts_supplier_quotes;
create policy employee_permission_parts_quotes_insert on public.parts_supplier_quotes
for insert to authenticated with check (
  created_by=(select auth.uid())
  and exists (select 1 from public.organization_memberships m where m.organization_id=parts_supplier_quotes.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'parts')
  and (branch_id is null or private.is_org_admin(organization_id) or exists (
    select 1 from public.organization_branch_memberships bm where bm.organization_id=parts_supplier_quotes.organization_id
    and bm.branch_id=parts_supplier_quotes.branch_id and bm.user_id=(select auth.uid())
    and coalesce(bm.department,'general')=any(array['general','parts'])
  ))
);
drop policy if exists employee_permission_parts_quotes_update on public.parts_supplier_quotes;
create policy employee_permission_parts_quotes_update on public.parts_supplier_quotes
for update to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=parts_supplier_quotes.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'parts')
  and (branch_id is null or private.is_org_admin(organization_id) or exists (
    select 1 from public.organization_branch_memberships bm where bm.organization_id=parts_supplier_quotes.organization_id
    and bm.branch_id=parts_supplier_quotes.branch_id and bm.user_id=(select auth.uid())
    and coalesce(bm.department,'general')=any(array['general','parts'])
  ))
) with check (
  exists (select 1 from public.organization_memberships m where m.organization_id=parts_supplier_quotes.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'parts')
  and (branch_id is null or private.is_org_admin(organization_id) or exists (
    select 1 from public.organization_branch_memberships bm where bm.organization_id=parts_supplier_quotes.organization_id
    and bm.branch_id=parts_supplier_quotes.branch_id and bm.user_id=(select auth.uid())
    and coalesce(bm.department,'general')=any(array['general','parts'])
  ))
);

drop policy if exists employee_permission_rentals_insert on public.rental_contracts;
create policy employee_permission_rentals_insert on public.rental_contracts
for insert to authenticated with check (
  created_by=(select auth.uid())
  and exists (select 1 from public.organization_memberships m where m.organization_id=rental_contracts.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'rentals')
  and (branch_id is null or private.is_org_admin(organization_id) or exists (
    select 1 from public.organization_branch_memberships bm where bm.organization_id=rental_contracts.organization_id
    and bm.branch_id=rental_contracts.branch_id and bm.user_id=(select auth.uid())
    and coalesce(bm.department,'general')=any(array['general','rental'])
  ))
);
drop policy if exists employee_permission_rentals_update on public.rental_contracts;
create policy employee_permission_rentals_update on public.rental_contracts
for update to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=rental_contracts.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'rentals')
  and (branch_id is null or private.is_org_admin(organization_id) or exists (
    select 1 from public.organization_branch_memberships bm where bm.organization_id=rental_contracts.organization_id
    and bm.branch_id=rental_contracts.branch_id and bm.user_id=(select auth.uid())
    and coalesce(bm.department,'general')=any(array['general','rental'])
  ))
) with check (
  exists (select 1 from public.organization_memberships m where m.organization_id=rental_contracts.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'rentals')
  and (branch_id is null or private.is_org_admin(organization_id) or exists (
    select 1 from public.organization_branch_memberships bm where bm.organization_id=rental_contracts.organization_id
    and bm.branch_id=rental_contracts.branch_id and bm.user_id=(select auth.uid())
    and coalesce(bm.department,'general')=any(array['general','rental'])
  ))
);

-- Sales staff can work appraisals and deal records, but auction-account connections
-- remain owner/admin controlled.
drop policy if exists employee_permission_vehicle_appraisals_insert on public.vehicle_appraisals;
create policy employee_permission_vehicle_appraisals_insert on public.vehicle_appraisals
for insert to authenticated with check (
  created_by=(select auth.uid())
  and exists (select 1 from public.organization_memberships m where m.organization_id=vehicle_appraisals.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'sales')
);
drop policy if exists employee_permission_vehicle_deals_insert on public.vehicle_deal_records;
create policy employee_permission_vehicle_deals_insert on public.vehicle_deal_records
for insert to authenticated with check (
  created_by=(select auth.uid()) and updated_by=(select auth.uid())
  and exists (select 1 from public.organization_memberships m where m.organization_id=vehicle_deal_records.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'sales')
);
drop policy if exists employee_permission_vehicle_deals_update on public.vehicle_deal_records;
create policy employee_permission_vehicle_deals_update on public.vehicle_deal_records
for update to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=vehicle_deal_records.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'sales')
) with check (
  updated_by=(select auth.uid())
  and exists (select 1 from public.organization_memberships m where m.organization_id=vehicle_deal_records.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'sales')
);

-- Financial staff receive access only when the owner explicitly grants the financials module.
drop policy if exists employee_permission_ar_documents_select on public.ar_ap_documents;
create policy employee_permission_ar_documents_select on public.ar_ap_documents
for select to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=ar_ap_documents.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'financials')
  and (branch_id is null or private.is_org_admin(organization_id) or exists (
    select 1 from public.organization_branch_memberships bm where bm.organization_id=ar_ap_documents.organization_id
    and bm.branch_id=ar_ap_documents.branch_id and bm.user_id=(select auth.uid())
    and coalesce(bm.department,'general')=any(array['general','finance','management'])
  ))
);
drop policy if exists employee_permission_ar_documents_insert on public.ar_ap_documents;
create policy employee_permission_ar_documents_insert on public.ar_ap_documents
for insert to authenticated with check (
  created_by=(select auth.uid())
  and exists (select 1 from public.organization_memberships m where m.organization_id=ar_ap_documents.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'financials')
  and (branch_id is null or private.is_org_admin(organization_id) or exists (
    select 1 from public.organization_branch_memberships bm where bm.organization_id=ar_ap_documents.organization_id
    and bm.branch_id=ar_ap_documents.branch_id and bm.user_id=(select auth.uid())
    and coalesce(bm.department,'general')=any(array['general','finance','management'])
  ))
);
drop policy if exists employee_permission_ar_documents_update on public.ar_ap_documents;
create policy employee_permission_ar_documents_update on public.ar_ap_documents
for update to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=ar_ap_documents.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'financials')
) with check (
  exists (select 1 from public.organization_memberships m where m.organization_id=ar_ap_documents.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'financials')
);

drop policy if exists employee_permission_ar_payment_links_select on public.ar_ap_payment_links;
create policy employee_permission_ar_payment_links_select on public.ar_ap_payment_links
for select to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=ar_ap_payment_links.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'financials')
);
drop policy if exists employee_permission_ar_payment_links_insert on public.ar_ap_payment_links;
create policy employee_permission_ar_payment_links_insert on public.ar_ap_payment_links
for insert to authenticated with check (
  created_by=(select auth.uid())
  and exists (select 1 from public.organization_memberships m where m.organization_id=ar_ap_payment_links.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'financials')
);
drop policy if exists employee_permission_ar_payment_links_update on public.ar_ap_payment_links;
create policy employee_permission_ar_payment_links_update on public.ar_ap_payment_links
for update to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=ar_ap_payment_links.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'financials')
) with check (
  exists (select 1 from public.organization_memberships m where m.organization_id=ar_ap_payment_links.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'financials')
);

drop policy if exists employee_permission_ar_payments_select on public.ar_ap_payments;
create policy employee_permission_ar_payments_select on public.ar_ap_payments
for select to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=ar_ap_payments.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'financials')
);
drop policy if exists employee_permission_ar_payments_insert on public.ar_ap_payments;
create policy employee_permission_ar_payments_insert on public.ar_ap_payments
for insert to authenticated with check (
  created_by=(select auth.uid())
  and exists (select 1 from public.organization_memberships m where m.organization_id=ar_ap_payments.organization_id and m.user_id=(select auth.uid()))
  and private.has_org_permission(organization_id,'financials')
);
