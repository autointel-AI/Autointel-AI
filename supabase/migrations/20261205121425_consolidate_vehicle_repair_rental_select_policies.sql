-- Consolidate employee/member and customer-portal SELECT paths.
-- These are exact OR combinations of the prior permissive policy predicates.
-- Existing restrictive organization, module, branch and department gates remain.

drop policy if exists "members can view organization vehicles" on public.vehicles;
drop policy if exists vehicles_portal_self_select on public.vehicles;
create policy vehicles_authenticated_select
on public.vehicles
for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = vehicles.organization_id
      and m.user_id = (select auth.uid())
  )
  or (
    customer_id is not null
    and exists (
      select 1 from public.customer_portal_access a
      where a.organization_id = vehicles.organization_id
        and a.customer_id = vehicles.customer_id
        and a.user_id = (select auth.uid())
        and a.is_active
    )
  )
);

drop policy if exists "members can view estimates" on public.repair_estimates;
drop policy if exists repair_estimates_portal_self_select on public.repair_estimates;
create policy repair_estimates_authenticated_select
on public.repair_estimates
for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = repair_estimates.organization_id
      and m.user_id = (select auth.uid())
  )
  or (
    customer_id is not null
    and exists (
      select 1 from public.customer_portal_access a
      where a.organization_id = repair_estimates.organization_id
        and a.customer_id = repair_estimates.customer_id
        and a.user_id = (select auth.uid())
        and a.is_active
    )
  )
);

drop policy if exists "members can view repair orders" on public.repair_orders;
drop policy if exists repair_orders_portal_self_select on public.repair_orders;
create policy repair_orders_authenticated_select
on public.repair_orders
for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = repair_orders.organization_id
      and m.user_id = (select auth.uid())
  )
  or (
    customer_id is not null
    and exists (
      select 1 from public.customer_portal_access a
      where a.organization_id = repair_orders.organization_id
        and a.customer_id = repair_orders.customer_id
        and a.user_id = (select auth.uid())
        and a.is_active
    )
  )
);

drop policy if exists "fleet roles can view rental contracts" on public.rental_contracts;
drop policy if exists rental_contracts_portal_self_select on public.rental_contracts;
create policy rental_contracts_authenticated_select
on public.rental_contracts
for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = rental_contracts.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text,'admin'::text,'fleet'::text])
  )
  or (
    customer_id is not null
    and exists (
      select 1 from public.customer_portal_access a
      where a.organization_id = rental_contracts.organization_id
        and a.customer_id = rental_contracts.customer_id
        and a.user_id = (select auth.uid())
        and a.is_active
    )
  )
);