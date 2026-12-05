drop policy if exists "AR AP document branch scope select" on public.ar_ap_documents;
create policy "AR AP document branch scope select" on public.ar_ap_documents as restrictive
for select to authenticated using (
  branch_id is null
  or private.is_org_admin(organization_id)
  or not exists(select 1 from public.organization_memberships m
    where m.organization_id=ar_ap_documents.organization_id and m.user_id=(select auth.uid()))
  or exists(select 1 from public.customer_portal_access a
    where a.organization_id=ar_ap_documents.organization_id
      and a.customer_id=ar_ap_documents.customer_id
      and a.user_id=(select auth.uid()) and a.is_active)
);
