-- Consolidate finance staff/owner and customer-portal SELECT paths.
-- Predicates are preserved as explicit OR branches; restrictive financial,
-- branch and active-portal gates remain independently enforced.

drop policy if exists ar_ap_adjustments_owner_admin_select on public.ar_ap_adjustments;
drop policy if exists ar_ap_adjustments_portal_self_select on public.ar_ap_adjustments;
create policy ar_ap_adjustments_authenticated_select
on public.ar_ap_adjustments
for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = ar_ap_adjustments.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text,'admin'::text])
  )
  or (
    status = 'applied'::text
    and exists (
      select 1
      from public.ar_ap_documents d
      join public.customer_portal_access a
        on a.organization_id = d.organization_id
       and a.customer_id = d.customer_id
      where d.id = ar_ap_adjustments.document_id
        and d.organization_id = ar_ap_adjustments.organization_id
        and d.direction = 'receivable'::text
        and a.user_id = (select auth.uid())
        and a.is_active
    )
  )
);

drop policy if exists "Owners and admins can view AR AP documents" on public.ar_ap_documents;
drop policy if exists ar_ap_documents_portal_self_select on public.ar_ap_documents;
drop policy if exists employee_permission_ar_documents_select on public.ar_ap_documents;
create policy ar_ap_documents_authenticated_select
on public.ar_ap_documents
for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = ar_ap_documents.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text,'admin'::text])
  )
  or (
    direction = 'receivable'::text
    and customer_id is not null
    and exists (
      select 1 from public.customer_portal_access a
      where a.organization_id = ar_ap_documents.organization_id
        and a.customer_id = ar_ap_documents.customer_id
        and a.user_id = (select auth.uid())
        and a.is_active
    )
  )
  or (
    exists (
      select 1 from public.organization_memberships m
      where m.organization_id = ar_ap_documents.organization_id
        and m.user_id = (select auth.uid())
    )
    and private.has_org_permission(organization_id, 'financials'::text)
    and (
      branch_id is null
      or private.is_org_admin(organization_id)
      or exists (
        select 1 from public.organization_branch_memberships bm
        where bm.organization_id = ar_ap_documents.organization_id
          and bm.branch_id = ar_ap_documents.branch_id
          and bm.user_id = (select auth.uid())
          and coalesce(bm.department,'general'::text) = any(array['general'::text,'finance'::text,'management'::text])
      )
    )
  )
);

drop policy if exists ar_ap_payment_links_owner_admin_select on public.ar_ap_payment_links;
drop policy if exists ar_ap_payment_links_portal_self_select on public.ar_ap_payment_links;
drop policy if exists employee_permission_ar_payment_links_select on public.ar_ap_payment_links;
create policy ar_ap_payment_links_authenticated_select
on public.ar_ap_payment_links
for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = ar_ap_payment_links.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text,'admin'::text])
  )
  or (
    status = 'active'::text
    and exists (
      select 1
      from public.ar_ap_documents d
      join public.customer_portal_access a
        on a.organization_id = d.organization_id
       and a.customer_id = d.customer_id
      where d.id = ar_ap_payment_links.document_id
        and d.organization_id = ar_ap_payment_links.organization_id
        and d.direction = 'receivable'::text
        and a.user_id = (select auth.uid())
        and a.is_active
    )
  )
  or (
    exists (
      select 1 from public.organization_memberships m
      where m.organization_id = ar_ap_payment_links.organization_id
        and m.user_id = (select auth.uid())
    )
    and private.has_org_permission(organization_id, 'financials'::text)
  )
);

drop policy if exists "Owners and admins can view AR AP payments" on public.ar_ap_payments;
drop policy if exists ar_ap_payments_portal_self_select on public.ar_ap_payments;
drop policy if exists employee_permission_ar_payments_select on public.ar_ap_payments;
create policy ar_ap_payments_authenticated_select
on public.ar_ap_payments
for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = ar_ap_payments.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text,'admin'::text])
  )
  or exists (
    select 1
    from public.ar_ap_documents d
    join public.customer_portal_access a
      on a.organization_id = d.organization_id
     and a.customer_id = d.customer_id
    where d.id = ar_ap_payments.document_id
      and d.organization_id = ar_ap_payments.organization_id
      and d.direction = 'receivable'::text
      and a.user_id = (select auth.uid())
      and a.is_active
  )
  or (
    exists (
      select 1 from public.organization_memberships m
      where m.organization_id = ar_ap_payments.organization_id
        and m.user_id = (select auth.uid())
    )
    and private.has_org_permission(organization_id, 'financials'::text)
  )
);