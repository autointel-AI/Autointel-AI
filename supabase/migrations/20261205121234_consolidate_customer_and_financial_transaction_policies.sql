-- Consolidate duplicate customer and financial transaction write/read paths.
-- Existing authorization expressions are retained as explicit OR branches.

drop policy if exists "Authorized staff can create customers" on public.customers;
drop policy if exists employee_permission_customers_insert on public.customers;
create policy customers_authenticated_insert
on public.customers
for insert to authenticated
with check (
  (
    created_by = (select auth.uid())
    and exists (
      select 1 from public.organization_memberships m
      where m.organization_id = customers.organization_id
        and m.user_id = (select auth.uid())
        and m.role = any (array['owner'::text,'admin'::text,'dealer'::text,'body_shop'::text,'fleet'::text,'staff'::text])
    )
  )
  or (
    created_by = (select auth.uid())
    and exists (
      select 1 from public.organization_memberships m
      where m.organization_id = customers.organization_id
        and m.user_id = (select auth.uid())
    )
    and private.has_org_permission(organization_id, 'customers'::text)
  )
);

drop policy if exists "Authorized staff can update customers" on public.customers;
drop policy if exists employee_permission_customers_update on public.customers;
create policy customers_authenticated_update
on public.customers
for update to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = customers.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text,'admin'::text,'dealer'::text,'body_shop'::text,'fleet'::text,'staff'::text])
  )
  or (
    exists (
      select 1 from public.organization_memberships m
      where m.organization_id = customers.organization_id
        and m.user_id = (select auth.uid())
    )
    and private.has_org_permission(organization_id, 'customers'::text)
  )
)
with check (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = customers.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text,'admin'::text,'dealer'::text,'body_shop'::text,'fleet'::text,'staff'::text])
  )
  or (
    exists (
      select 1 from public.organization_memberships m
      where m.organization_id = customers.organization_id
        and m.user_id = (select auth.uid())
    )
    and private.has_org_permission(organization_id, 'customers'::text)
  )
);

drop policy if exists "Owners and admins can create organization financial transaction" on public.financial_transactions;
drop policy if exists employee_permission_financial_transactions_insert on public.financial_transactions;
create policy financial_transactions_authenticated_insert
on public.financial_transactions
for insert to authenticated
with check (
  (
    created_by = (select auth.uid())
    and exists (
      select 1 from public.organization_memberships m
      where m.organization_id = financial_transactions.organization_id
        and m.user_id = (select auth.uid())
        and m.role = any (array['owner'::text,'admin'::text])
    )
  )
  or (
    created_by = (select auth.uid())
    and private.has_org_permission(organization_id, 'financials'::text)
    and (
      private.is_org_owner(organization_id)
      or private.is_org_admin(organization_id)
      or (
        branch_id is not null
        and exists (
          select 1 from public.organization_branch_memberships bm
          where bm.organization_id = financial_transactions.organization_id
            and bm.branch_id = financial_transactions.branch_id
            and bm.user_id = (select auth.uid())
        )
      )
    )
  )
);

drop policy if exists "Owners and admins can view organization financial transactions" on public.financial_transactions;
drop policy if exists employee_permission_financial_transactions_select on public.financial_transactions;
create policy financial_transactions_authenticated_select
on public.financial_transactions
for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = financial_transactions.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text,'admin'::text])
  )
  or (
    private.has_org_permission(organization_id, 'financials'::text)
    and (
      private.is_org_owner(organization_id)
      or private.is_org_admin(organization_id)
      or (
        branch_id is not null
        and exists (
          select 1 from public.organization_branch_memberships bm
          where bm.organization_id = financial_transactions.organization_id
            and bm.branch_id = financial_transactions.branch_id
            and bm.user_id = (select auth.uid())
        )
      )
    )
  )
);