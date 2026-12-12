-- AutoIntel clean-install bootstrap, ordered migration group 11-customer-portal.
-- Review and test before production use.

-- Migration 20261208040610 customer_portal_readonly_rls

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


-- Migration 20261208040940 customer_portal_adjustments_readonly

-- Customer portal users may read only applied adjustments on their own receivable invoices.
-- Vendor/payable adjustments and all writes remain restricted to workspace staff.
drop policy if exists ar_ap_adjustments_portal_self_select on public.ar_ap_adjustments;
create policy ar_ap_adjustments_portal_self_select
  on public.ar_ap_adjustments
  for select
  to authenticated
  using (
    status = 'applied'
    and private.is_customer_portal_document(organization_id, document_id)
  );


-- Migration 20261208041218 customer_repair_updates_and_portal_admin_select

-- Customer Hub and Customer Portal both use a shared, customer-scoped repair progress timeline.
create table if not exists public.customer_repair_updates (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  customer_id uuid not null,
  repair_order_id uuid not null,
  stage text not null,
  message text not null,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  constraint customer_repair_updates_customer_org_fk
    foreign key (customer_id, organization_id)
    references public.customers(id, organization_id) on delete cascade,
  constraint customer_repair_updates_repair_org_fk
    foreign key (repair_order_id, organization_id)
    references public.repair_orders(id, organization_id) on delete cascade,
  constraint customer_repair_updates_stage_check
    check (stage = any (array[
      'checked_in','diagnosis','estimate_pending','waiting_customer_approval',
      'waiting_insurance_approval','waiting_for_parts','repairs_in_progress',
      'quality_check','ready_for_pickup','completed','on_hold'
    ])),
  constraint customer_repair_updates_message_check
    check (length(trim(message)) between 1 and 2000)
);

create index if not exists customer_repair_updates_org_customer_created_idx
  on public.customer_repair_updates(organization_id, customer_id, created_at desc);
create index if not exists customer_repair_updates_org_repair_created_idx
  on public.customer_repair_updates(organization_id, repair_order_id, created_at desc);

alter table public.customer_repair_updates enable row level security;
revoke all on public.customer_repair_updates from anon, authenticated;
grant select, insert on public.customer_repair_updates to authenticated;

drop policy if exists customer_repair_updates_scoped_select on public.customer_repair_updates;
create policy customer_repair_updates_scoped_select
  on public.customer_repair_updates
  for select
  to authenticated
  using (
    private.is_org_admin(organization_id)
    or (
      private.is_customer_portal_customer(organization_id, customer_id)
      and exists (
        select 1
        from public.repair_orders ro
        where ro.id = customer_repair_updates.repair_order_id
          and ro.organization_id = customer_repair_updates.organization_id
          and ro.customer_id = customer_repair_updates.customer_id
      )
    )
  );

drop policy if exists customer_repair_updates_admin_insert on public.customer_repair_updates;
create policy customer_repair_updates_admin_insert
  on public.customer_repair_updates
  for insert
  to authenticated
  with check (
    private.is_org_admin(organization_id)
    and created_by = (select auth.uid())
    and exists (
      select 1
      from public.repair_orders ro
      where ro.id = customer_repair_updates.repair_order_id
        and ro.organization_id = customer_repair_updates.organization_id
        and ro.customer_id = customer_repair_updates.customer_id
    )
  );

-- Customer Hub must be able to list and disable/re-enable the access links
-- that its owner/admin just granted. Customers can still see only their own link.
drop policy if exists customer_portal_access_admin_select on public.customer_portal_access;
create policy customer_portal_access_admin_select
  on public.customer_portal_access
  for select
  to authenticated
  using (private.is_org_admin(organization_id));


-- Migration 20261208041420 founding_owner_module_rls_bypass

-- Founding owners receive every first-party AutoIntel module without a paid subscription.
-- Keep this rule in the database permission helper as well as the frontend gate.
create or replace function private.has_org_module_access(
  p_organization_id uuid,
  p_product_codes text[]
)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  enforcement_enabled boolean;
  founding_owner boolean;
begin
  select o.subscription_enforcement_enabled, o.is_founding_owner
    into enforcement_enabled, founding_owner
  from public.organizations o
  where o.id = p_organization_id;

  if not found then
    return false;
  end if;

  if coalesce(founding_owner, false) then
    return true;
  end if;

  if not enforcement_enabled then
    return true;
  end if;

  if not exists (
    select 1
    from public.organization_plan_subscriptions ps
    where ps.organization_id = p_organization_id
      and ps.status in ('active', 'trialing')
      and (ps.starts_at is null or ps.starts_at <= now())
      and (ps.ends_at is null or ps.ends_at > now())
  ) then
    return false;
  end if;

  return exists (
    select 1
    from public.organization_subscriptions os
    join public.subscription_catalog sc on sc.id = os.catalog_product_id
    where os.organization_id = p_organization_id
      and os.status in ('active', 'trialing')
      and sc.product_code = any(p_product_codes)
      and (os.starts_at is null or os.starts_at <= now())
      and (os.ends_at is null or os.ends_at > now())
  );
end;
$$;

