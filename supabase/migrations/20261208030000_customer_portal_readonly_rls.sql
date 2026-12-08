-- Customer portal accounts are external customer identities, not organization employees.
-- Keep employee permission, branch, and subscription checks for writes; allow only
-- explicitly linked customers to read their own portal rows.
create or replace function private.is_customer_portal_customer(
  p_organization_id uuid,
  p_customer_id uuid
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select p_customer_id is not null and exists (
    select 1
    from public.customer_portal_access a
    where a.organization_id = p_organization_id
      and a.customer_id = p_customer_id
      and a.user_id = (select auth.uid())
      and a.is_active
  );
$$;

create or replace function private.is_customer_portal_document(
  p_organization_id uuid,
  p_document_id uuid
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select p_document_id is not null and exists (
    select 1
    from public.ar_ap_documents d
    join public.customer_portal_access a
      on a.organization_id = d.organization_id
     and a.customer_id = d.customer_id
    where d.id = p_document_id
      and d.organization_id = p_organization_id
      and d.direction = 'receivable'
      and a.user_id = (select auth.uid())
      and a.is_active
  );
$$;

revoke all on function private.is_customer_portal_customer(uuid,uuid) from public;
revoke all on function private.is_customer_portal_document(uuid,uuid) from public;
grant execute on function private.is_customer_portal_customer(uuid,uuid) to authenticated;
grant execute on function private.is_customer_portal_document(uuid,uuid) to authenticated;

-- Customers: a linked customer may read their own profile; employee mutations
-- still require the customer module permission.
drop policy if exists member_permission_gate_customers on public.customers;
create policy member_permission_gate_customers_select
  on public.customers as restrictive for select to authenticated
  using (
    private.has_org_permission(organization_id, 'customers')
    or private.is_customer_portal_customer(organization_id, id)
  );
create policy member_permission_gate_customers_insert
  on public.customers as restrictive for insert to authenticated
  with check (private.has_org_permission(organization_id, 'customers'));
create policy member_permission_gate_customers_update
  on public.customers as restrictive for update to authenticated
  using (private.has_org_permission(organization_id, 'customers'))
  with check (private.has_org_permission(organization_id, 'customers'));
create policy member_permission_gate_customers_delete
  on public.customers as restrictive for delete to authenticated
  using (private.has_org_permission(organization_id, 'customers'));

-- Vehicles: retain both employee module and branch boundaries. The separate
-- release guards continue to enforce created_by and employee write constraints.
drop policy if exists employee_branch_scope_gate_vehicles on public.vehicles;
create policy employee_branch_scope_gate_vehicles_select
  on public.vehicles as restrictive for select to authenticated
  using (
    private.has_org_branch_access(organization_id, branch_id, null)
    or private.is_customer_portal_customer(organization_id, customer_id)
  );
create policy employee_branch_scope_gate_vehicles_insert
  on public.vehicles as restrictive for insert to authenticated
  with check (private.has_org_branch_access(organization_id, branch_id, null));
create policy employee_branch_scope_gate_vehicles_update
  on public.vehicles as restrictive for update to authenticated
  using (private.has_org_branch_access(organization_id, branch_id, null))
  with check (private.has_org_branch_access(organization_id, branch_id, null));
create policy employee_branch_scope_gate_vehicles_delete
  on public.vehicles as restrictive for delete to authenticated
  using (private.has_org_branch_access(organization_id, branch_id, null));

drop policy if exists member_permission_gate_vehicles on public.vehicles;
create policy member_permission_gate_vehicles_select
  on public.vehicles as restrictive for select to authenticated
  using (
    private.has_org_permission(organization_id, 'vehicles')
    or private.is_customer_portal_customer(organization_id, customer_id)
  );
create policy member_permission_gate_vehicles_insert
  on public.vehicles as restrictive for insert to authenticated
  with check (private.has_org_permission(organization_id, 'vehicles'));
create policy member_permission_gate_vehicles_update
  on public.vehicles as restrictive for update to authenticated
  using (private.has_org_permission(organization_id, 'vehicles'))
  with check (private.has_org_permission(organization_id, 'vehicles'));
create policy member_permission_gate_vehicles_delete
  on public.vehicles as restrictive for delete to authenticated
  using (private.has_org_permission(organization_id, 'vehicles'));

-- Repair orders: customer portal access is read-only and scoped by customer id.
drop policy if exists employee_branch_scope_gate_repair_orders on public.repair_orders;
create policy employee_branch_scope_gate_repair_orders_select
  on public.repair_orders as restrictive for select to authenticated
  using (
    private.has_org_branch_access(organization_id, branch_id, null)
    or private.is_customer_portal_customer(organization_id, customer_id)
  );
create policy employee_branch_scope_gate_repair_orders_insert
  on public.repair_orders as restrictive for insert to authenticated
  with check (private.has_org_branch_access(organization_id, branch_id, null));
create policy employee_branch_scope_gate_repair_orders_update
  on public.repair_orders as restrictive for update to authenticated
  using (private.has_org_branch_access(organization_id, branch_id, null))
  with check (private.has_org_branch_access(organization_id, branch_id, null));
create policy employee_branch_scope_gate_repair_orders_delete
  on public.repair_orders as restrictive for delete to authenticated
  using (private.has_org_branch_access(organization_id, branch_id, null));

drop policy if exists member_permission_gate_repair_orders on public.repair_orders;
create policy member_permission_gate_repair_orders_select
  on public.repair_orders as restrictive for select to authenticated
  using (
    private.has_org_permission(organization_id, 'service')
    or private.is_customer_portal_customer(organization_id, customer_id)
  );
create policy member_permission_gate_repair_orders_insert
  on public.repair_orders as restrictive for insert to authenticated
  with check (private.has_org_permission(organization_id, 'service'));
create policy member_permission_gate_repair_orders_update
  on public.repair_orders as restrictive for update to authenticated
  using (private.has_org_permission(organization_id, 'service'))
  with check (private.has_org_permission(organization_id, 'service'));
create policy member_permission_gate_repair_orders_delete
  on public.repair_orders as restrictive for delete to authenticated
  using (private.has_org_permission(organization_id, 'service'));

drop policy if exists module_entitlement_gate_repair_orders on public.repair_orders;
create policy module_entitlement_gate_repair_orders_select
  on public.repair_orders as restrictive for select to authenticated
  using (
    private.has_org_module_access(organization_id, ARRAY['service_management','mechanical_suite'])
    or private.is_customer_portal_customer(organization_id, customer_id)
  );
create policy module_entitlement_gate_repair_orders_insert
  on public.repair_orders as restrictive for insert to authenticated
  with check (private.has_org_module_access(organization_id, ARRAY['service_management','mechanical_suite']));
create policy module_entitlement_gate_repair_orders_update
  on public.repair_orders as restrictive for update to authenticated
  using (private.has_org_module_access(organization_id, ARRAY['service_management','mechanical_suite']))
  with check (private.has_org_module_access(organization_id, ARRAY['service_management','mechanical_suite']));
create policy module_entitlement_gate_repair_orders_delete
  on public.repair_orders as restrictive for delete to authenticated
  using (private.has_org_module_access(organization_id, ARRAY['service_management','mechanical_suite']));

-- Repair estimates: preserve parent vehicle/order branch checks for staff.
drop policy if exists employee_branch_scope_gate_repair_estimates on public.repair_estimates;
create policy employee_branch_scope_gate_repair_estimates_select
  on public.repair_estimates as restrictive for select to authenticated
  using (
    (
      (repair_order_id is not null and exists (
        select 1 from public.repair_orders ro
        where ro.id = repair_estimates.repair_order_id
          and ro.organization_id = repair_estimates.organization_id
          and private.has_org_branch_access(ro.organization_id, ro.branch_id, null)
      ))
      or (repair_order_id is null and vehicle_id is not null and exists (
        select 1 from public.vehicles v
        where v.id = repair_estimates.vehicle_id
          and v.organization_id = repair_estimates.organization_id
          and private.has_org_branch_access(v.organization_id, v.branch_id, null)
      ))
      or (repair_order_id is null and vehicle_id is null
          and private.has_org_branch_access(organization_id, null, null))
    )
    or private.is_customer_portal_customer(organization_id, customer_id)
  );
create policy employee_branch_scope_gate_repair_estimates_insert
  on public.repair_estimates as restrictive for insert to authenticated
  with check (
    (repair_order_id is not null and exists (
      select 1 from public.repair_orders ro
      where ro.id = repair_estimates.repair_order_id
        and ro.organization_id = repair_estimates.organization_id
        and private.has_org_branch_access(ro.organization_id, ro.branch_id, null)
    ))
    or (repair_order_id is null and vehicle_id is not null and exists (
      select 1 from public.vehicles v
      where v.id = repair_estimates.vehicle_id
        and v.organization_id = repair_estimates.organization_id
        and private.has_org_branch_access(v.organization_id, v.branch_id, null)
    ))
    or (repair_order_id is null and vehicle_id is null
        and private.has_org_branch_access(organization_id, null, null))
  );
create policy employee_branch_scope_gate_repair_estimates_update
  on public.repair_estimates as restrictive for update to authenticated
  using (
    (repair_order_id is not null and exists (
      select 1 from public.repair_orders ro
      where ro.id = repair_estimates.repair_order_id
        and ro.organization_id = repair_estimates.organization_id
        and private.has_org_branch_access(ro.organization_id, ro.branch_id, null)
    ))
    or (repair_order_id is null and vehicle_id is not null and exists (
      select 1 from public.vehicles v
      where v.id = repair_estimates.vehicle_id
        and v.organization_id = repair_estimates.organization_id
        and private.has_org_branch_access(v.organization_id, v.branch_id, null)
    ))
    or (repair_order_id is null and vehicle_id is null
        and private.has_org_branch_access(organization_id, null, null))
  )
  with check (
    (repair_order_id is not null and exists (
      select 1 from public.repair_orders ro
      where ro.id = repair_estimates.repair_order_id
        and ro.organization_id = repair_estimates.organization_id
        and private.has_org_branch_access(ro.organization_id, ro.branch_id, null)
    ))
    or (repair_order_id is null and vehicle_id is not null and exists (
      select 1 from public.vehicles v
      where v.id = repair_estimates.vehicle_id
        and v.organization_id = repair_estimates.organization_id
        and private.has_org_branch_access(v.organization_id, v.branch_id, null)
    ))
    or (repair_order_id is null and vehicle_id is null
        and private.has_org_branch_access(organization_id, null, null))
  );
create policy employee_branch_scope_gate_repair_estimates_delete
  on public.repair_estimates as restrictive for delete to authenticated
  using (
    (repair_order_id is not null and exists (
      select 1 from public.repair_orders ro
      where ro.id = repair_estimates.repair_order_id
        and ro.organization_id = repair_estimates.organization_id
        and private.has_org_branch_access(ro.organization_id, ro.branch_id, null)
    ))
    or (repair_order_id is null and vehicle_id is not null and exists (
      select 1 from public.vehicles v
      where v.id = repair_estimates.vehicle_id
        and v.organization_id = repair_estimates.organization_id
        and private.has_org_branch_access(v.organization_id, v.branch_id, null)
    ))
    or (repair_order_id is null and vehicle_id is null
        and private.has_org_branch_access(organization_id, null, null))
  );

drop policy if exists member_permission_gate_repair_estimates on public.repair_estimates;
create policy member_permission_gate_repair_estimates_select
  on public.repair_estimates as restrictive for select to authenticated
  using (
    private.has_org_permission(organization_id, 'service')
    or private.is_customer_portal_customer(organization_id, customer_id)
  );
create policy member_permission_gate_repair_estimates_insert
  on public.repair_estimates as restrictive for insert to authenticated
  with check (private.has_org_permission(organization_id, 'service'));
create policy member_permission_gate_repair_estimates_update
  on public.repair_estimates as restrictive for update to authenticated
  using (private.has_org_permission(organization_id, 'service'))
  with check (private.has_org_permission(organization_id, 'service'));
create policy member_permission_gate_repair_estimates_delete
  on public.repair_estimates as restrictive for delete to authenticated
  using (private.has_org_permission(organization_id, 'service'));

drop policy if exists module_entitlement_gate_repair_estimates on public.repair_estimates;
create policy module_entitlement_gate_repair_estimates_select
  on public.repair_estimates as restrictive for select to authenticated
  using (
    private.has_org_module_access(organization_id, ARRAY['service_management','mechanical_suite','collision_suite'])
    or private.is_customer_portal_customer(organization_id, customer_id)
  );
create policy module_entitlement_gate_repair_estimates_insert
  on public.repair_estimates as restrictive for insert to authenticated
  with check (private.has_org_module_access(organization_id, ARRAY['service_management','mechanical_suite','collision_suite']));
create policy module_entitlement_gate_repair_estimates_update
  on public.repair_estimates as restrictive for update to authenticated
  using (private.has_org_module_access(organization_id, ARRAY['service_management','mechanical_suite','collision_suite']))
  with check (private.has_org_module_access(organization_id, ARRAY['service_management','mechanical_suite','collision_suite']));
create policy module_entitlement_gate_repair_estimates_delete
  on public.repair_estimates as restrictive for delete to authenticated
  using (private.has_org_module_access(organization_id, ARRAY['service_management','mechanical_suite','collision_suite']));

-- Rental contracts: linked customers can read their own agreement only.
drop policy if exists employee_branch_scope_gate_rental_contracts on public.rental_contracts;
create policy employee_branch_scope_gate_rental_contracts_select
  on public.rental_contracts as restrictive for select to authenticated
  using (
    private.has_org_branch_access(organization_id, branch_id, null)
    or private.is_customer_portal_customer(organization_id, customer_id)
  );
create policy employee_branch_scope_gate_rental_contracts_insert
  on public.rental_contracts as restrictive for insert to authenticated
  with check (private.has_org_branch_access(organization_id, branch_id, null));
create policy employee_branch_scope_gate_rental_contracts_update
  on public.rental_contracts as restrictive for update to authenticated
  using (private.has_org_branch_access(organization_id, branch_id, null))
  with check (private.has_org_branch_access(organization_id, branch_id, null));
create policy employee_branch_scope_gate_rental_contracts_delete
  on public.rental_contracts as restrictive for delete to authenticated
  using (private.has_org_branch_access(organization_id, branch_id, null));

drop policy if exists member_permission_gate_rental_contracts on public.rental_contracts;
create policy member_permission_gate_rental_contracts_select
  on public.rental_contracts as restrictive for select to authenticated
  using (
    private.has_org_permission(organization_id, 'rentals')
    or private.is_customer_portal_customer(organization_id, customer_id)
  );
create policy member_permission_gate_rental_contracts_insert
  on public.rental_contracts as restrictive for insert to authenticated
  with check (private.has_org_permission(organization_id, 'rentals'));
create policy member_permission_gate_rental_contracts_update
  on public.rental_contracts as restrictive for update to authenticated
  using (private.has_org_permission(organization_id, 'rentals'))
  with check (private.has_org_permission(organization_id, 'rentals'));
create policy member_permission_gate_rental_contracts_delete
  on public.rental_contracts as restrictive for delete to authenticated
  using (private.has_org_permission(organization_id, 'rentals'));

drop policy if exists module_entitlement_gate_rental_contracts on public.rental_contracts;
create policy module_entitlement_gate_rental_contracts_select
  on public.rental_contracts as restrictive for select to authenticated
  using (
    private.has_org_module_access(organization_id, ARRAY['rental_fleet','loaner_management'])
    or private.is_customer_portal_customer(organization_id, customer_id)
  );
create policy module_entitlement_gate_rental_contracts_insert
  on public.rental_contracts as restrictive for insert to authenticated
  with check (private.has_org_module_access(organization_id, ARRAY['rental_fleet','loaner_management']));
create policy module_entitlement_gate_rental_contracts_update
  on public.rental_contracts as restrictive for update to authenticated
  using (private.has_org_module_access(organization_id, ARRAY['rental_fleet','loaner_management']))
  with check (private.has_org_module_access(organization_id, ARRAY['rental_fleet','loaner_management']));
create policy module_entitlement_gate_rental_contracts_delete
  on public.rental_contracts as restrictive for delete to authenticated
  using (private.has_org_module_access(organization_id, ARRAY['rental_fleet','loaner_management']));

-- Receivables: allow the linked customer to read the invoice; never permit
-- portal writes or access to vendor/payable documents.
drop policy if exists employee_branch_scope_gate_ar_ap_documents on public.ar_ap_documents;
create policy employee_branch_scope_gate_ar_ap_documents_select
  on public.ar_ap_documents as restrictive for select to authenticated
  using (
    private.has_org_branch_access(organization_id, branch_id, null)
    or (direction = 'receivable' and private.is_customer_portal_customer(organization_id, customer_id))
  );
create policy employee_branch_scope_gate_ar_ap_documents_insert
  on public.ar_ap_documents as restrictive for insert to authenticated
  with check (private.has_org_branch_access(organization_id, branch_id, null));
create policy employee_branch_scope_gate_ar_ap_documents_update
  on public.ar_ap_documents as restrictive for update to authenticated
  using (private.has_org_branch_access(organization_id, branch_id, null))
  with check (private.has_org_branch_access(organization_id, branch_id, null));
create policy employee_branch_scope_gate_ar_ap_documents_delete
  on public.ar_ap_documents as restrictive for delete to authenticated
  using (private.has_org_branch_access(organization_id, branch_id, null));

-- Payments and active payment links are visible only when their parent is a
-- receivable document owned by the authenticated customer.
drop policy if exists employee_branch_scope_gate_ar_ap_payments on public.ar_ap_payments;
create policy employee_branch_scope_gate_ar_ap_payments_select
  on public.ar_ap_payments as restrictive for select to authenticated
  using (
    exists (
      select 1 from public.ar_ap_documents d
      where d.id = ar_ap_payments.document_id
        and d.organization_id = ar_ap_payments.organization_id
        and private.has_org_branch_access(d.organization_id, d.branch_id, null)
    )
    or private.is_customer_portal_document(organization_id, document_id)
  );
create policy employee_branch_scope_gate_ar_ap_payments_insert
  on public.ar_ap_payments as restrictive for insert to authenticated
  with check (exists (
    select 1 from public.ar_ap_documents d
    where d.id = ar_ap_payments.document_id
      and d.organization_id = ar_ap_payments.organization_id
      and private.has_org_branch_access(d.organization_id, d.branch_id, null)
  ));
create policy employee_branch_scope_gate_ar_ap_payments_update
  on public.ar_ap_payments as restrictive for update to authenticated
  using (exists (
    select 1 from public.ar_ap_documents d
    where d.id = ar_ap_payments.document_id
      and d.organization_id = ar_ap_payments.organization_id
      and private.has_org_branch_access(d.organization_id, d.branch_id, null)
  ))
  with check (exists (
    select 1 from public.ar_ap_documents d
    where d.id = ar_ap_payments.document_id
      and d.organization_id = ar_ap_payments.organization_id
      and private.has_org_branch_access(d.organization_id, d.branch_id, null)
  ));
create policy employee_branch_scope_gate_ar_ap_payments_delete
  on public.ar_ap_payments as restrictive for delete to authenticated
  using (exists (
    select 1 from public.ar_ap_documents d
    where d.id = ar_ap_payments.document_id
      and d.organization_id = ar_ap_payments.organization_id
      and private.has_org_branch_access(d.organization_id, d.branch_id, null)
  ));

drop policy if exists member_permission_gate_ar_ap_payments on public.ar_ap_payments;
create policy member_permission_gate_ar_ap_payments_select
  on public.ar_ap_payments as restrictive for select to authenticated
  using (
    private.has_org_permission(organization_id, 'financials')
    or private.is_customer_portal_document(organization_id, document_id)
  );
create policy member_permission_gate_ar_ap_payments_insert
  on public.ar_ap_payments as restrictive for insert to authenticated
  with check (private.has_org_permission(organization_id, 'financials'));
create policy member_permission_gate_ar_ap_payments_update
  on public.ar_ap_payments as restrictive for update to authenticated
  using (private.has_org_permission(organization_id, 'financials'))
  with check (private.has_org_permission(organization_id, 'financials'));
create policy member_permission_gate_ar_ap_payments_delete
  on public.ar_ap_payments as restrictive for delete to authenticated
  using (private.has_org_permission(organization_id, 'financials'));

drop policy if exists employee_branch_scope_gate_ar_ap_payment_links on public.ar_ap_payment_links;
create policy employee_branch_scope_gate_ar_ap_payment_links_select
  on public.ar_ap_payment_links as restrictive for select to authenticated
  using (
    exists (
      select 1 from public.ar_ap_documents d
      where d.id = ar_ap_payment_links.document_id
        and d.organization_id = ar_ap_payment_links.organization_id
        and private.has_org_branch_access(d.organization_id, d.branch_id, null)
    )
    or private.is_customer_portal_document(organization_id, document_id)
  );
create policy employee_branch_scope_gate_ar_ap_payment_links_insert
  on public.ar_ap_payment_links as restrictive for insert to authenticated
  with check (exists (
    select 1 from public.ar_ap_documents d
    where d.id = ar_ap_payment_links.document_id
      and d.organization_id = ar_ap_payment_links.organization_id
      and private.has_org_branch_access(d.organization_id, d.branch_id, null)
  ));
create policy employee_branch_scope_gate_ar_ap_payment_links_update
  on public.ar_ap_payment_links as restrictive for update to authenticated
  using (exists (
    select 1 from public.ar_ap_documents d
    where d.id = ar_ap_payment_links.document_id
      and d.organization_id = ar_ap_payment_links.organization_id
      and private.has_org_branch_access(d.organization_id, d.branch_id, null)
  ))
  with check (exists (
    select 1 from public.ar_ap_documents d
    where d.id = ar_ap_payment_links.document_id
      and d.organization_id = ar_ap_payment_links.organization_id
      and private.has_org_branch_access(d.organization_id, d.branch_id, null)
  ));
create policy employee_branch_scope_gate_ar_ap_payment_links_delete
  on public.ar_ap_payment_links as restrictive for delete to authenticated
  using (exists (
    select 1 from public.ar_ap_documents d
    where d.id = ar_ap_payment_links.document_id
      and d.organization_id = ar_ap_payment_links.organization_id
      and private.has_org_branch_access(d.organization_id, d.branch_id, null)
  ));
