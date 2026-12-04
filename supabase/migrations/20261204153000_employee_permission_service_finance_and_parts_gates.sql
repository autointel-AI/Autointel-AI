-- Close module-permission gaps for operational tables and expose the approved
-- finance/parts workflows to employees explicitly granted those modules.
do $$
declare item record;
begin
  for item in select * from (values
    ('business_tasks','tasks'),
    ('service_appointments','service'),
    ('service_appointment_events','service'),
    ('vehicle_maintenance','service'),
    ('vehicle_ownership_events','vehicles'),
    ('purchase_orders','parts'),
    ('purchase_order_lines','parts'),
    ('ar_ap_recurring_bills','financials'),
    ('ar_ap_reminder_events','financials'),
    ('financial_transactions','financials')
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

-- Finance managers can work recurring bills and transaction records only
-- within branches to which they are assigned. Vendor approvals and adjustments
-- remain under the existing owner/admin approval policies.
drop policy if exists employee_permission_ar_ap_recurring_bills_select on public.ar_ap_recurring_bills;
create policy employee_permission_ar_ap_recurring_bills_select on public.ar_ap_recurring_bills
for select to authenticated using (
  private.has_org_permission(organization_id,'financials')
  and (private.is_org_owner(organization_id) or private.is_org_admin(organization_id) or (branch_id is not null and exists (
    select 1 from public.organization_branch_memberships bm
    where bm.organization_id=ar_ap_recurring_bills.organization_id
      and bm.branch_id=ar_ap_recurring_bills.branch_id and bm.user_id=(select auth.uid())
  )))
);
drop policy if exists employee_permission_ar_ap_recurring_bills_insert on public.ar_ap_recurring_bills;
create policy employee_permission_ar_ap_recurring_bills_insert on public.ar_ap_recurring_bills
for insert to authenticated with check (
  created_by=(select auth.uid())
  and private.has_org_permission(organization_id,'financials')
  and (private.is_org_owner(organization_id) or private.is_org_admin(organization_id) or (branch_id is not null and exists (
    select 1 from public.organization_branch_memberships bm
    where bm.organization_id=ar_ap_recurring_bills.organization_id
      and bm.branch_id=ar_ap_recurring_bills.branch_id and bm.user_id=(select auth.uid())
  )))
);
drop policy if exists employee_permission_ar_ap_recurring_bills_update on public.ar_ap_recurring_bills;
create policy employee_permission_ar_ap_recurring_bills_update on public.ar_ap_recurring_bills
for update to authenticated using (
  private.has_org_permission(organization_id,'financials')
  and (private.is_org_owner(organization_id) or private.is_org_admin(organization_id) or (branch_id is not null and exists (
    select 1 from public.organization_branch_memberships bm
    where bm.organization_id=ar_ap_recurring_bills.organization_id
      and bm.branch_id=ar_ap_recurring_bills.branch_id and bm.user_id=(select auth.uid())
  )))
) with check (
  private.has_org_permission(organization_id,'financials')
  and (private.is_org_owner(organization_id) or private.is_org_admin(organization_id) or (branch_id is not null and exists (
    select 1 from public.organization_branch_memberships bm
    where bm.organization_id=ar_ap_recurring_bills.organization_id
      and bm.branch_id=ar_ap_recurring_bills.branch_id and bm.user_id=(select auth.uid())
  )))
);

drop policy if exists employee_permission_financial_transactions_select on public.financial_transactions;
create policy employee_permission_financial_transactions_select on public.financial_transactions
for select to authenticated using (
  private.has_org_permission(organization_id,'financials')
  and (private.is_org_owner(organization_id) or private.is_org_admin(organization_id) or (branch_id is not null and exists (
    select 1 from public.organization_branch_memberships bm
    where bm.organization_id=financial_transactions.organization_id
      and bm.branch_id=financial_transactions.branch_id and bm.user_id=(select auth.uid())
  )))
);
drop policy if exists employee_permission_financial_transactions_insert on public.financial_transactions;
create policy employee_permission_financial_transactions_insert on public.financial_transactions
for insert to authenticated with check (
  created_by=(select auth.uid())
  and private.has_org_permission(organization_id,'financials')
  and (private.is_org_owner(organization_id) or private.is_org_admin(organization_id) or (branch_id is not null and exists (
    select 1 from public.organization_branch_memberships bm
    where bm.organization_id=financial_transactions.organization_id
      and bm.branch_id=financial_transactions.branch_id and bm.user_id=(select auth.uid())
  )))
);
drop policy if exists employee_permission_financial_transactions_update on public.financial_transactions;
create policy employee_permission_financial_transactions_update on public.financial_transactions
for update to authenticated using (
  private.has_org_permission(organization_id,'financials')
  and (private.is_org_owner(organization_id) or private.is_org_admin(organization_id) or (branch_id is not null and exists (
    select 1 from public.organization_branch_memberships bm
    where bm.organization_id=financial_transactions.organization_id
      and bm.branch_id=financial_transactions.branch_id and bm.user_id=(select auth.uid())
  )))
) with check (
  private.has_org_permission(organization_id,'financials')
  and (private.is_org_owner(organization_id) or private.is_org_admin(organization_id) or (branch_id is not null and exists (
    select 1 from public.organization_branch_memberships bm
    where bm.organization_id=financial_transactions.organization_id
      and bm.branch_id=financial_transactions.branch_id and bm.user_id=(select auth.uid())
  )))
);

-- Parts managers can request purchase orders and maintain their own order lines.
drop policy if exists employee_permission_purchase_orders_select on public.purchase_orders;
create policy employee_permission_purchase_orders_select on public.purchase_orders
for select to authenticated using (
  private.has_org_permission(organization_id,'parts')
  and (private.is_org_owner(organization_id) or private.is_org_admin(organization_id) or (branch_id is not null and exists (
    select 1 from public.organization_branch_memberships bm
    where bm.organization_id=purchase_orders.organization_id
      and bm.branch_id=purchase_orders.branch_id and bm.user_id=(select auth.uid())
  )))
);
drop policy if exists employee_permission_purchase_orders_insert on public.purchase_orders;
create policy employee_permission_purchase_orders_insert on public.purchase_orders
for insert to authenticated with check (
  created_by=(select auth.uid())
  and requested_by=(select auth.uid())
  and private.has_org_permission(organization_id,'parts')
  and (private.is_org_owner(organization_id) or private.is_org_admin(organization_id) or (branch_id is not null and exists (
    select 1 from public.organization_branch_memberships bm
    where bm.organization_id=purchase_orders.organization_id
      and bm.branch_id=purchase_orders.branch_id and bm.user_id=(select auth.uid())
  )))
);
drop policy if exists employee_permission_purchase_orders_update on public.purchase_orders;
create policy employee_permission_purchase_orders_update on public.purchase_orders
for update to authenticated using (
  private.has_org_permission(organization_id,'parts')
  and (private.is_org_owner(organization_id) or private.is_org_admin(organization_id) or (branch_id is not null and exists (
    select 1 from public.organization_branch_memberships bm
    where bm.organization_id=purchase_orders.organization_id
      and bm.branch_id=purchase_orders.branch_id and bm.user_id=(select auth.uid())
  )))
) with check (
  private.has_org_permission(organization_id,'parts')
  and (private.is_org_owner(organization_id) or private.is_org_admin(organization_id) or (branch_id is not null and exists (
    select 1 from public.organization_branch_memberships bm
    where bm.organization_id=purchase_orders.organization_id
      and bm.branch_id=purchase_orders.branch_id and bm.user_id=(select auth.uid())
  )))
);
drop policy if exists employee_permission_purchase_order_lines_select on public.purchase_order_lines;
create policy employee_permission_purchase_order_lines_select on public.purchase_order_lines
for select to authenticated using (
  private.has_org_permission(organization_id,'parts')
  and exists (
    select 1 from public.purchase_orders po
    where po.id=purchase_order_lines.purchase_order_id
      and po.organization_id=purchase_order_lines.organization_id
      and (po.branch_id is null or private.is_org_admin(po.organization_id) or exists (
        select 1 from public.organization_branch_memberships bm
        where bm.organization_id=po.organization_id and bm.branch_id=po.branch_id and bm.user_id=(select auth.uid())
      ))
  )
);
drop policy if exists employee_permission_purchase_order_lines_insert on public.purchase_order_lines;
create policy employee_permission_purchase_order_lines_insert on public.purchase_order_lines
for insert to authenticated with check (
  created_by=(select auth.uid())
  and private.has_org_permission(organization_id,'parts')
  and exists (
    select 1 from public.purchase_orders po
    where po.id=purchase_order_lines.purchase_order_id
      and po.organization_id=purchase_order_lines.organization_id
      and po.requested_by=(select auth.uid())
      and (po.branch_id is null or private.is_org_admin(po.organization_id) or exists (
        select 1 from public.organization_branch_memberships bm
        where bm.organization_id=po.organization_id and bm.branch_id=po.branch_id and bm.user_id=(select auth.uid())
      ))
  )
);
