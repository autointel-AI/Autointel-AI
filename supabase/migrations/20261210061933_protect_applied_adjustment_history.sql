create function private.prevent_applied_adjustment_mutation() returns trigger language plpgsql set search_path=pg_catalog,public as $$
begin
 if old.status='applied' then raise exception 'Applied adjustments are immutable'; end if;
 if tg_op='DELETE' then return old; end if;
 return new;
end; $$;
revoke all on function private.prevent_applied_adjustment_mutation() from public,anon,authenticated;
create trigger ar_ap_applied_adjustments_immutable before update or delete on public.ar_ap_adjustments for each row execute function private.prevent_applied_adjustment_mutation();
