-- Reject direct time edits when the transaction has no approved operation context.
create or replace function private.enforce_employee_time_changes()
returns trigger language plpgsql set search_path = public, private, pg_temp as $$
begin
  if tg_table_name='employee_time_entries' and tg_op='UPDATE' then
    new.updated_at:=clock_timestamp();
    if old.clocked_in_at is distinct from new.clocked_in_at or old.clocked_out_at is distinct from new.clocked_out_at then
      if coalesce(current_setting('app.time_operation',true),'') not in ('clock_out','manager_correction') then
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
revoke all on function private.enforce_employee_time_changes() from public,anon,authenticated;
