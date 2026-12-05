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


create or replace function public.generate_due_follow_up_task(p_schedule_id uuid)
returns table(task_id uuid, next_run_at timestamptz)
language plpgsql
security invoker
set search_path = public, pg_temp
as $$
declare
  v_schedule public.follow_up_schedules%rowtype;
  v_next_run_at timestamptz;
  v_task_id uuid;
begin
  select * into v_schedule
  from public.follow_up_schedules
  where id = p_schedule_id
  for update;

  if not found then raise exception 'Follow-up schedule not found.'; end if;
  if not private.is_org_admin(v_schedule.organization_id) then raise exception 'Workspace admin access is required.'; end if;
  if not v_schedule.is_active then raise exception 'This follow-up schedule is inactive.'; end if;
  if v_schedule.next_run_at > now() then raise exception 'This follow-up schedule is not due yet.'; end if;

  insert into public.business_tasks (organization_id,title,description,department,priority,status,due_at,assigned_to,source,created_by)
  values (v_schedule.organization_id,v_schedule.title,v_schedule.description,v_schedule.department,v_schedule.priority,'open',now(),v_schedule.assigned_to,'workflow',auth.uid())
  returning id into v_task_id;

  v_next_run_at := case v_schedule.frequency
    when 'weekly' then v_schedule.next_run_at + interval '7 days'
    when 'monthly' then v_schedule.next_run_at + interval '1 month'
    when 'quarterly' then v_schedule.next_run_at + interval '3 months'
    else null end;
  if v_next_run_at is null then raise exception 'Unsupported follow-up frequency.'; end if;

  update public.follow_up_schedules set next_run_at=v_next_run_at,last_generated_at=now(),updated_at=now() where id=v_schedule.id;
  return query select v_task_id,v_next_run_at;
end;
$$;
revoke all on function public.generate_due_follow_up_task(uuid) from public, anon;
grant execute on function public.generate_due_follow_up_task(uuid) to authenticated;
