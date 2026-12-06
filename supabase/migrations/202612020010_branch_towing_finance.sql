-- Branch-tag tow jobs and financial transactions for location-level operations.
alter table public.tow_jobs add column if not exists branch_id uuid;
alter table public.tow_jobs add constraint tow_jobs_branch_org_fk
  foreign key (branch_id,organization_id)
  references public.organization_branches(id,organization_id) on delete restrict;
alter table public.financial_transactions add column if not exists branch_id uuid;
alter table public.financial_transactions add constraint financial_transactions_branch_org_fk
  foreign key (branch_id,organization_id)
  references public.organization_branches(id,organization_id) on delete restrict;
create index if not exists tow_jobs_org_branch_status_idx
  on public.tow_jobs(organization_id,branch_id,job_status);
create index if not exists financial_transactions_org_branch_date_idx
  on public.financial_transactions(organization_id,branch_id,transaction_date desc);
