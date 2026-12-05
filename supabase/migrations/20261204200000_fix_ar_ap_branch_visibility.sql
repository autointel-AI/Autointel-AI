-- Restore branch-assigned employee visibility for AR/AP documents.
-- The older restrictive SELECT policy allowed org admins and customer-portal
-- users, but accidentally omitted employees assigned to the document's branch.
drop policy if exists "AR AP document branch scope select" on public.ar_ap_documents;

create policy "AR AP document branch scope select"
on public.ar_ap_documents
as restrictive
for select
to authenticated
using (
  branch_id is null
  or private.is_org_admin(organization_id)
  or not exists (
    select 1
    from public.organization_memberships m
    where m.organization_id = ar_ap_documents.organization_id
      and m.user_id = (select auth.uid())
  )
  or exists (
    select 1
    from public.customer_portal_access a
    where a.organization_id = ar_ap_documents.organization_id
      and a.customer_id = ar_ap_documents.customer_id
      and a.user_id = (select auth.uid())
      and a.is_active
  )
  or exists (
    select 1
    from public.organization_branch_memberships bm
    where bm.organization_id = ar_ap_documents.organization_id
      and bm.branch_id = ar_ap_documents.branch_id
      and bm.user_id = (select auth.uid())
      and coalesce(bm.department, 'general') in ('general', 'finance', 'management')
  )
);
