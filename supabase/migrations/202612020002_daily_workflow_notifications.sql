-- AutoIntel daily workflow runner and private in-app notifications.
create table if not exists public.user_notifications (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  notification_type text not null check (notification_type in ('task_created','task_escalation')),
  title text not null check (length(btrim(title)) between 1 and 180),
  message text not null check (length(btrim(message)) between 1 and 1000),
  entity_type text not null default 'business_task',
  entity_id uuid,
  dedupe_key text not null unique,
  read_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists user_notifications_user_created_idx on public.user_notifications(user_id, created_at desc);
create index if not exists user_notifications_unread_idx on public.user_notifications(user_id, created_at desc) where read_at is null;
alter table public.user_notifications enable row level security;
create index if not exists business_tasks_daily_escalation_due_idx on public.business_tasks(due_at) where due_at is not null and lower(status) not in ('completed','complete','cancelled','canceled','closed');
drop policy if exists "Users view their own workspace notifications" on public.user_notifications;
create policy "Users view their own workspace notifications" on public.user_notifications for select to authenticated
using (user_id = (select auth.uid()) and exists (select 1 from public.organization_memberships m where m.organization_id = user_notifications.organization_id and m.user_id = (select auth.uid())));
drop policy if exists "Users mark their own workspace notifications read" on public.user_notifications;
create policy "Users mark their own workspace notifications read" on public.user_notifications for update to authenticated
using (user_id = (select auth.uid()) and exists (select 1 from public.organization_memberships m where m.organization_id = user_notifications.organization_id and m.user_id = (select auth.uid())))
with check (user_id = (select auth.uid()) and exists (select 1 from public.organization_memberships m where m.organization_id = user_notifications.organization_id and m.user_id = (select auth.uid())));

create or replace function public.run_autointel_daily_workflows()
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_schedule public.follow_up_schedules%rowtype;
  v_task public.business_tasks%rowtype;
  v_next_run_at timestamptz;
  v_task_id uuid;
  v_recipient uuid;
  v_now timestamptz := now();
  v_generated integer := 0;
  v_escalations integer := 0;
  v_iterations integer;
begin
  if auth.role() is distinct from 'service_role' then raise exception 'Service role access is required for the daily workflow runner.'; end if;
  for v_schedule in select * from public.follow_up_schedules where is_active = true and next_run_at <= v_now order by next_run_at for update skip locked loop
    insert into public.business_tasks (organization_id,title,description,department,priority,status,due_at,assigned_to,source,created_by)
    values (v_schedule.organization_id,v_schedule.title,v_schedule.description,v_schedule.department,v_schedule.priority,'open',v_now,v_schedule.assigned_to,'workflow',v_schedule.created_by)
    returning id into v_task_id;
    v_next_run_at := v_schedule.next_run_at;
    v_iterations := 0;
    while v_next_run_at <= v_now and v_iterations < 100 loop
      v_next_run_at := case v_schedule.frequency when 'weekly' then v_next_run_at + interval '7 days' when 'monthly' then v_next_run_at + interval '1 month' when 'quarterly' then v_next_run_at + interval '3 months' else null end;
      if v_next_run_at is null then raise exception 'Unsupported follow-up frequency for schedule %.', v_schedule.id; end if;
      v_iterations := v_iterations + 1;
    end loop;
    if v_next_run_at <= v_now then raise exception 'Schedule % is too far behind to safely catch up.', v_schedule.id; end if;
    update public.follow_up_schedules set next_run_at=v_next_run_at,last_generated_at=v_now,updated_at=v_now where id=v_schedule.id;
    for v_recipient in select m.user_id from public.organization_memberships m where m.organization_id=v_schedule.organization_id and (m.role in ('owner','admin') or m.user_id=v_schedule.assigned_to) loop
      insert into public.user_notifications (organization_id,user_id,notification_type,title,message,entity_type,entity_id,dedupe_key)
      values (v_schedule.organization_id,v_recipient,'task_created','Recurring follow-up created','A scheduled task is ready: ' || v_schedule.title,'business_task',v_task_id,'schedule-task:' || v_task_id::text || ':' || v_recipient::text)
      on conflict (dedupe_key) do nothing;
    end loop;
    v_generated := v_generated + 1;
  end loop;
  for v_task in select * from public.business_tasks where due_at is not null and due_at <= v_now - interval '24 hours' and lower(status) not in ('completed','complete','cancelled','canceled','closed') order by due_at for update skip locked loop
    for v_recipient in select m.user_id from public.organization_memberships m where m.organization_id=v_task.organization_id and (m.role in ('owner','admin') or m.user_id=v_task.assigned_to) loop
      insert into public.user_notifications (organization_id,user_id,notification_type,title,message,entity_type,entity_id,dedupe_key)
      values (v_task.organization_id,v_recipient,'task_escalation','Overdue task needs attention','Task "' || v_task.title || '" is more than 24 hours overdue. Please review its owner and next step.','business_task',v_task.id,'task-escalation:' || v_task.id::text || ':' || v_recipient::text || ':' || (v_now::date)::text)
      on conflict (dedupe_key) do nothing;
      if found then v_escalations := v_escalations + 1; end if;
    end loop;
  end loop;
  return jsonb_build_object('ok',true,'generated_tasks',v_generated,'escalation_notifications',v_escalations,'ran_at',v_now);
end;
$$;
revoke all on function public.run_autointel_daily_workflows() from public, authenticated, anon;
grant execute on function public.run_autointel_daily_workflows() to service_role;
