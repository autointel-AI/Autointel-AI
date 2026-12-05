-- Keep public RPCs SECURITY INVOKER. A private trigger records immutable audit events.
create or replace function private.audit_employee_time_change()
returns trigger language plpgsql security definer set search_path = public, private, pg_temp as $$
declare v_action text; v_reason text;
begin
  if tg_table_name='employee_time_entries' then
    if tg_op='INSERT' then
      v_action:='clock_in';
      insert into public.employee_time_entry_audit(organization_id,time_entry_id,actor_user_id,action,after_data)
      values(new.organization_id,new.id,auth.uid(),v_action,jsonb_build_object('clocked_in_at',new.clocked_in_at,'branch_id',new.branch_id,'department',new.department));
      return new;
    end if;
    if old.clocked_in_at is distinct from new.clocked_in_at or old.clocked_out_at is distinct from new.clocked_out_at then
      v_reason:=nullif(current_setting('app.time_correction_reason',true),'');
      if v_reason is not null then
        v_action:='manager_correction';
      elsif old.clocked_out_at is null and new.clocked_out_at is not null then
        v_action:='clock_out';
      else
        raise exception 'Time changes must use the approved clock or manager correction workflow';
      end if;
      insert into public.employee_time_entry_audit(organization_id,time_entry_id,actor_user_id,action,before_data,after_data,reason)
      values(new.organization_id,new.id,auth.uid(),v_action,
        jsonb_build_object('clocked_in_at',old.clocked_in_at,'clocked_out_at',old.clocked_out_at),
        jsonb_build_object('clocked_in_at',new.clocked_in_at,'clocked_out_at',new.clocked_out_at),v_reason);
    end if;
    return new;
  end if;
  if tg_table_name='employee_time_breaks' then
    if tg_op='INSERT' then
      insert into public.employee_time_entry_audit(organization_id,time_entry_id,actor_user_id,action,after_data)
      values(new.organization_id,new.time_entry_id,auth.uid(),'break_start',jsonb_build_object('break_id',new.id,'break_type',new.break_type,'started_at',new.started_at));
    elsif old.ended_at is null and new.ended_at is not null then
      insert into public.employee_time_entry_audit(organization_id,time_entry_id,actor_user_id,action,before_data,after_data)
      values(new.organization_id,new.time_entry_id,auth.uid(),'break_end',jsonb_build_object('break_id',new.id,'break_type',old.break_type,'started_at',old.started_at),jsonb_build_object('ended_at',new.ended_at));
    end if;
    return new;
  end if;
  return coalesce(new,old);
end; $$;
revoke all on function private.audit_employee_time_change() from public, anon, authenticated;
drop trigger if exists employee_time_entries_audit on public.employee_time_entries;
create trigger employee_time_entries_audit after insert or update on public.employee_time_entries
for each row execute function private.audit_employee_time_change();
drop trigger if exists employee_time_breaks_audit on public.employee_time_breaks;
create trigger employee_time_breaks_audit after insert or update on public.employee_time_breaks
for each row execute function private.audit_employee_time_change();

create or replace function private.enforce_employee_time_changes()
returns trigger language plpgsql set search_path = public, private, pg_temp as $$
begin
  if tg_table_name='employee_time_entries' and tg_op='UPDATE' then
    if old.clocked_in_at is distinct from new.clocked_in_at or old.clocked_out_at is distinct from new.clocked_out_at then
      if current_setting('app.time_operation',true) not in ('clock_out','manager_correction') then
        raise exception 'Use the time clock or audited manager correction workflow';
      end if;
      if current_setting('app.time_operation',true)='clock_out' then
        if old.clocked_out_at is not null or new.clocked_in_at is distinct from old.clocked_in_at then
          raise exception 'Invalid clock-out operation';
        end if;
        new.clocked_out_at:=clock_timestamp();
      end if;
      if current_setting('app.time_operation',true)='manager_correction'
        and nullif(current_setting('app.time_correction_reason',true),'') is null then
        raise exception 'Manager correction reason is required';
      end if;
    end if;
  elsif tg_table_name='employee_time_breaks' and tg_op='UPDATE' then
    if old.ended_at is distinct from new.ended_at then
      if old.ended_at is not null or new.ended_at is null then raise exception 'Invalid break end operation'; end if;
      new.ended_at:=clock_timestamp();
    end if;
  end if;
  return new;
end; $$;
revoke all on function private.enforce_employee_time_changes() from public, anon, authenticated;
drop trigger if exists employee_time_entries_enforce on public.employee_time_entries;
create trigger employee_time_entries_enforce before update on public.employee_time_entries
for each row execute function private.enforce_employee_time_changes();
drop trigger if exists employee_time_breaks_enforce on public.employee_time_breaks;
create trigger employee_time_breaks_enforce before update on public.employee_time_breaks
for each row execute function private.enforce_employee_time_changes();

drop policy if exists "Employees clock in for themselves" on public.employee_time_entries;
create policy "Employees clock in for themselves" on public.employee_time_entries
for insert to authenticated with check (
  user_id=(select auth.uid())
  and exists(select 1 from public.organization_memberships m where m.organization_id=employee_time_entries.organization_id and m.user_id=(select auth.uid()))
  and (branch_id is null or private.is_org_admin(organization_id)
    or exists(select 1 from public.organization_branch_memberships bm where bm.organization_id=employee_time_entries.organization_id and bm.branch_id=employee_time_entries.branch_id and bm.user_id=(select auth.uid())))
);
drop policy if exists "Employees and admins update time entries" on public.employee_time_entries;
create policy "Employees and admins update time entries" on public.employee_time_entries
for update to authenticated
using ((user_id=(select auth.uid()) and clocked_out_at is null) or private.is_org_admin(organization_id))
with check (user_id=(select auth.uid()) or private.is_org_admin(organization_id));
grant insert (organization_id,user_id,branch_id,department) on public.employee_time_entries to authenticated;
grant update (clocked_in_at,clocked_out_at) on public.employee_time_entries to authenticated;

drop policy if exists "Employees start own breaks" on public.employee_time_breaks;
create policy "Employees start own breaks" on public.employee_time_breaks
for insert to authenticated with check (exists(
  select 1 from public.employee_time_entries e where e.id=employee_time_breaks.time_entry_id
  and e.organization_id=employee_time_breaks.organization_id and e.user_id=(select auth.uid()) and e.clocked_out_at is null
));
drop policy if exists "Employees end own breaks" on public.employee_time_breaks;
create policy "Employees end own breaks" on public.employee_time_breaks
for update to authenticated using (exists(
  select 1 from public.employee_time_entries e where e.id=employee_time_breaks.time_entry_id
  and e.organization_id=employee_time_breaks.organization_id and e.user_id=(select auth.uid()) and e.clocked_out_at is null
)) with check (exists(
  select 1 from public.employee_time_entries e where e.id=employee_time_breaks.time_entry_id
  and e.organization_id=employee_time_breaks.organization_id and e.user_id=(select auth.uid()) and e.clocked_out_at is null
));
grant insert (organization_id,time_entry_id,break_type) on public.employee_time_breaks to authenticated;
grant update (ended_at) on public.employee_time_breaks to authenticated;

create or replace function public.employee_clock_in(p_organization_id uuid, p_branch_id uuid default null, p_department text default null)
returns uuid language plpgsql security invoker set search_path = public, private, pg_temp as $$
declare v_user uuid := auth.uid(); v_id uuid;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if not exists (select 1 from public.organization_memberships m where m.organization_id=p_organization_id and m.user_id=v_user) then
    raise exception 'You are not a member of this workspace';
  end if;
  if p_branch_id is not null and not exists (
    select 1 from public.organization_branches b
    where b.id=p_branch_id and b.organization_id=p_organization_id and b.is_active
      and (exists(select 1 from public.organization_branch_memberships bm where bm.organization_id=p_organization_id and bm.branch_id=p_branch_id and bm.user_id=v_user)
        or exists(select 1 from public.organization_memberships m where m.organization_id=p_organization_id and m.user_id=v_user and m.role in ('owner','admin')))
  ) then raise exception 'You are not assigned to this active branch'; end if;
  insert into public.employee_time_entries(organization_id,user_id,branch_id,department)
  values(p_organization_id,v_user,p_branch_id,nullif(btrim(p_department),''))
  returning id into v_id;
  return v_id;
end; $$;

create or replace function public.employee_start_break(p_time_entry_id uuid, p_break_type text default 'unpaid')
returns uuid language plpgsql security invoker set search_path = public, private, pg_temp as $$
declare v_user uuid := auth.uid(); v_org uuid; v_break uuid;
begin
  select organization_id into v_org from public.employee_time_entries
    where id=p_time_entry_id and user_id=v_user and clocked_out_at is null for update;
  if v_org is null then raise exception 'No active shift found'; end if;
  if p_break_type not in ('paid','unpaid') then raise exception 'Invalid break type'; end if;
  insert into public.employee_time_breaks(organization_id,time_entry_id,break_type)
    values(v_org,p_time_entry_id,p_break_type) returning id into v_break;
  return v_break;
end; $$;

create or replace function public.employee_end_break(p_time_entry_id uuid)
returns void language plpgsql security invoker set search_path = public, private, pg_temp as $$
declare v_user uuid := auth.uid(); v_org uuid; v_break uuid;
begin
  select organization_id into v_org from public.employee_time_entries
    where id=p_time_entry_id and user_id=v_user and clocked_out_at is null for update;
  if v_org is null then raise exception 'No active shift found'; end if;
  update public.employee_time_breaks set ended_at=clock_timestamp()
    where time_entry_id=p_time_entry_id and ended_at is null returning id into v_break;
  if v_break is null then raise exception 'No active break found'; end if;
end; $$;

create or replace function public.employee_clock_out(p_time_entry_id uuid)
returns void language plpgsql security invoker set search_path = public, private, pg_temp as $$
declare v_user uuid := auth.uid(); v_org uuid;
begin
  select organization_id into v_org from public.employee_time_entries
    where id=p_time_entry_id and user_id=v_user and clocked_out_at is null for update;
  if v_org is null then raise exception 'No active shift found'; end if;
  perform set_config('app.time_operation','clock_out',true);
  update public.employee_time_breaks set ended_at=clock_timestamp()
    where time_entry_id=p_time_entry_id and ended_at is null;
  update public.employee_time_entries set clocked_out_at=clock_timestamp(),updated_at=clock_timestamp() where id=p_time_entry_id;
end; $$;

create or replace function public.employee_manager_correct_time(
  p_time_entry_id uuid, p_clocked_in_at timestamptz, p_clocked_out_at timestamptz, p_reason text
) returns void language plpgsql security invoker set search_path = public, private, pg_temp as $$
declare v_user uuid := auth.uid(); v_org uuid;
begin
  if v_user is null or length(btrim(coalesce(p_reason,''))) < 8 then raise exception 'A correction reason of at least 8 characters is required'; end if;
  select organization_id into v_org from public.employee_time_entries where id=p_time_entry_id for update;
  if v_org is null then raise exception 'Time entry not found'; end if;
  if not exists(select 1 from public.organization_memberships m where m.organization_id=v_org and m.user_id=v_user and m.role in ('owner','admin')) then
    raise exception 'Only workspace owners and admins can correct time entries';
  end if;
  if p_clocked_in_at is null or (p_clocked_out_at is not null and p_clocked_out_at<=p_clocked_in_at) then raise exception 'Invalid corrected time range'; end if;
  perform set_config('app.time_operation','manager_correction',true);
  perform set_config('app.time_correction_reason',btrim(p_reason),true);
  update public.employee_time_entries set clocked_in_at=p_clocked_in_at,clocked_out_at=p_clocked_out_at,updated_at=clock_timestamp() where id=p_time_entry_id;
end; $$;

revoke all on function public.employee_clock_in(uuid,uuid,text) from public, anon;
revoke all on function public.employee_start_break(uuid,text) from public, anon;
revoke all on function public.employee_end_break(uuid) from public, anon;
revoke all on function public.employee_clock_out(uuid) from public, anon;
revoke all on function public.employee_manager_correct_time(uuid,timestamptz,timestamptz,text) from public, anon;
grant execute on function public.employee_clock_in(uuid,uuid,text) to authenticated;
grant execute on function public.employee_start_break(uuid,text) to authenticated;
grant execute on function public.employee_end_break(uuid) to authenticated;
grant execute on function public.employee_clock_out(uuid) to authenticated;
grant execute on function public.employee_manager_correct_time(uuid,timestamptz,timestamptz,text) to authenticated;

-- Keep updated_at server-managed; callers receive only clock field privileges.
create or replace function private.enforce_employee_time_changes()
returns trigger language plpgsql set search_path = public, private, pg_temp as $$
begin
  if tg_table_name='employee_time_entries' and tg_op='UPDATE' then
    new.updated_at:=clock_timestamp();
    if old.clocked_in_at is distinct from new.clocked_in_at or old.clocked_out_at is distinct from new.clocked_out_at then
      if current_setting('app.time_operation',true) not in ('clock_out','manager_correction') then
        raise exception 'Use the time clock or audited manager correction workflow';
      end if;
      if current_setting('app.time_operation',true)='clock_out' then
        if old.clocked_out_at is not null or new.clocked_in_at is distinct from old.clocked_in_at then
          raise exception 'Invalid clock-out operation';
        end if;
        new.clocked_out_at:=clock_timestamp();
      end if;
      if current_setting('app.time_operation',true)='manager_correction'
        and nullif(current_setting('app.time_correction_reason',true),'') is null then
        raise exception 'Manager correction reason is required';
      end if;
    end if;
  elsif tg_table_name='employee_time_breaks' and tg_op='UPDATE' then
    if old.ended_at is distinct from new.ended_at then
      if old.ended_at is not null or new.ended_at is null then raise exception 'Invalid break end operation'; end if;
      new.ended_at:=clock_timestamp();
    end if;
  end if;
  return new;
end; $$;
create or replace function public.employee_clock_out(p_time_entry_id uuid)
returns void language plpgsql security invoker set search_path = public, private, pg_temp as $$
declare v_user uuid := auth.uid(); v_org uuid;
begin
  select organization_id into v_org from public.employee_time_entries
    where id=p_time_entry_id and user_id=v_user and clocked_out_at is null for update;
  if v_org is null then raise exception 'No active shift found'; end if;
  perform set_config('app.time_operation','clock_out',true);
  update public.employee_time_breaks set ended_at=clock_timestamp()
    where time_entry_id=p_time_entry_id and ended_at is null;
  update public.employee_time_entries set clocked_out_at=clock_timestamp() where id=p_time_entry_id;
end; $$;
create or replace function public.employee_manager_correct_time(
  p_time_entry_id uuid, p_clocked_in_at timestamptz, p_clocked_out_at timestamptz, p_reason text
) returns void language plpgsql security invoker set search_path = public, private, pg_temp as $$
declare v_user uuid := auth.uid(); v_org uuid;
begin
  if v_user is null or length(btrim(coalesce(p_reason,''))) < 8 then raise exception 'A correction reason of at least 8 characters is required'; end if;
  select organization_id into v_org from public.employee_time_entries where id=p_time_entry_id for update;
  if v_org is null then raise exception 'Time entry not found'; end if;
  if not exists(select 1 from public.organization_memberships m where m.organization_id=v_org and m.user_id=v_user and m.role in ('owner','admin')) then
    raise exception 'Only workspace owners and admins can correct time entries';
  end if;
  if p_clocked_in_at is null or (p_clocked_out_at is not null and p_clocked_out_at<=p_clocked_in_at) then raise exception 'Invalid corrected time range'; end if;
  perform set_config('app.time_operation','manager_correction',true);
  perform set_config('app.time_correction_reason',btrim(p_reason),true);
  update public.employee_time_entries set clocked_in_at=p_clocked_in_at,clocked_out_at=p_clocked_out_at where id=p_time_entry_id;
end; $$;
