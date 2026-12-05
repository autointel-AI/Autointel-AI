-- Add organization-safe branch assignment to operational tasks.
alter table public.organization_branches
  add constraint organization_branches_id_org_unique unique (id, organization_id);
alter table public.business_tasks
  add column if not exists branch_id uuid;
alter table public.business_tasks
  add constraint business_tasks_branch_org_fk
  foreign key (branch_id, organization_id)
  references public.organization_branches (id, organization_id)
  on delete restrict;
create index if not exists business_tasks_org_branch_due_idx
  on public.business_tasks (organization_id, branch_id, due_at)
  where branch_id is not null;
