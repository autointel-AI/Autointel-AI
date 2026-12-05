-- Customer portal users may view only their own branch-assigned rental contracts.
-- This exception is SELECT-only and remains paired with the permissive portal-self policy.
drop policy if exists "Rental department scope select" on public.rental_contracts;

create policy "Rental department scope select"
  on public.rental_contracts as restrictive for select to authenticated
  using (
    branch_id is null
    or private.is_org_admin(organization_id)
    or exists (
      select 1
      from public.organization_branch_memberships bm
      where bm.organization_id = rental_contracts.organization_id
        and bm.branch_id = rental_contracts.branch_id
        and bm.user_id = (select auth.uid())
        and coalesce(bm.department, 'general') in ('general', 'rental')
    )
    or exists (
      select 1
      from public.customer_portal_access a
      where a.organization_id = rental_contracts.organization_id
        and a.customer_id = rental_contracts.customer_id
        and a.user_id = (select auth.uid())
        and a.is_active
    )
  );
