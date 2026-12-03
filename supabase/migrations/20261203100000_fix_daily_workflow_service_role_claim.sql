-- Replace the deprecated auth.role() helper while preserving the service-role-only RPC boundary.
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
  if coalesce(auth.jwt() ->> 'role', current_setting('request.jwt.claim.role', true)) is distinct from 'service_role' then raise exception 'Service role access is required for the daily workflow runner.'; end if;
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
