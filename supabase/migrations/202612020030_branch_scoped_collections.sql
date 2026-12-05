-- Make AR/AP documents and recurring bills branch-aware.
alter table public.ar_ap_documents add column if not exists branch_id uuid;
alter table public.ar_ap_documents add constraint ar_ap_documents_branch_org_fk
  foreign key (branch_id,organization_id)
  references public.organization_branches(id,organization_id) on delete restrict;
alter table public.ar_ap_recurring_bills add column if not exists branch_id uuid;
alter table public.ar_ap_recurring_bills add constraint ar_ap_recurring_bills_branch_org_fk
  foreign key (branch_id,organization_id)
  references public.organization_branches(id,organization_id) on delete restrict;
create index if not exists ar_ap_documents_org_branch_due_idx
  on public.ar_ap_documents(organization_id,branch_id,due_date)
  where document_status='open';
create index if not exists ar_ap_recurring_bills_org_branch_active_idx
  on public.ar_ap_recurring_bills(organization_id,branch_id,is_active,next_issue_date);

create policy "AR AP document branch scope select" on public.ar_ap_documents as restrictive
for select to authenticated using (
  branch_id is null or private.is_org_admin(organization_id)
  or not exists(select 1 from public.organization_memberships m
    where m.organization_id=ar_ap_documents.organization_id and m.user_id=(select auth.uid()))
);
create policy "AR AP document branch scope insert" on public.ar_ap_documents as restrictive
for insert to authenticated with check (branch_id is null or private.is_org_admin(organization_id));
create policy "AR AP document branch scope update" on public.ar_ap_documents as restrictive
for update to authenticated using (branch_id is null or private.is_org_admin(organization_id))
with check (branch_id is null or private.is_org_admin(organization_id));

create policy "AR AP recurring bill branch scope select" on public.ar_ap_recurring_bills as restrictive
for select to authenticated using (branch_id is null or private.is_org_admin(organization_id));
create policy "AR AP recurring bill branch scope insert" on public.ar_ap_recurring_bills as restrictive
for insert to authenticated with check (branch_id is null or private.is_org_admin(organization_id));
create policy "AR AP recurring bill branch scope update" on public.ar_ap_recurring_bills as restrictive
for update to authenticated using (branch_id is null or private.is_org_admin(organization_id))
with check (branch_id is null or private.is_org_admin(organization_id));
