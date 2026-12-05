create or replace function private.apply_customer_estimate_approval()
returns trigger language plpgsql set search_path=public,private as $$
begin
 if tg_op='UPDATE' and new.action_type='estimate_approval' and new.status='accepted' and old.status is distinct from 'accepted' then
  update public.repair_estimates set status='approved',updated_at=now()
  where id=new.estimate_id and organization_id=new.organization_id and customer_id=new.customer_id;
  if not found then raise exception 'Linked estimate could not be approved'; end if;
 end if;
 return new;
end; $$;
create trigger trg_apply_customer_estimate_approval before update of status on public.customer_portal_actions for each row execute function private.apply_customer_estimate_approval();
revoke all on function private.apply_customer_estimate_approval() from public,anon,authenticated;