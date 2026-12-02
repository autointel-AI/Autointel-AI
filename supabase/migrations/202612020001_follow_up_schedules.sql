-- AutoIntel AI: recurring follow-up schedules.
-- Apply through the project's normal Supabase migration process before enabling the UI.
create table if not exists public.follow_up_schedules (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  title text not null check (length(btrim(title)) between 1 and 180),
  description text,
  department text not null default 'general',
  priority text not null default 'normal' check (priority in ('low','normal','high','urgent')),
  assigned_to uuid,
  frequency text not null check (frequency in ('weekly','monthly','quarterly')),
  next_run_at timestamptz not null,
  is_active boolean not null default true,
  last_generated_at timestamptz,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint follow_up_schedules_assignee_membership_fk
    foreign key (organization_id, assigned_to)
    references public.organization_memberships(organization_id, user_id)
    on delete set null (assigned_to)
);

create index if not exists follow_up_schedules_org_due_idx
  on public.follow_up_schedules(organization_id, is_active, next_run_at);

alter table public.follow_up_schedules enable row level security;

drop policy if exists "Workspace members can view follow-up schedules" on public.follow_up_schedules;
create policy "Workspace members can view follow-up schedules"
  on public.follow_up_schedules for select to authenticated
  using (exists (
    select 1 from public.organization_memberships m
    where m.organization_id = follow_up_schedules.organization_id
      and m.user_id = (select auth.uid())
  ));

drop policy if exists "Workspace admins manage follow-up schedules" on public.follow_up_schedules;
create policy "Workspace admins manage follow-up schedules"
  on public.follow_up_schedules for all to authenticated
  using (private.is_org_admin(organization_id))
  with check (private.is_org_admin(organization_id));

comment on table public.follow_up_schedules is
  'Organization-scoped recurring task templates. Generation is currently user-triggered; no automatic scheduler is implied.';
