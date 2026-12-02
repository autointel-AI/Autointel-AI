create or replace function public.guard_financial_transaction_update()
returns trigger
language plpgsql
security invoker
set search_path = pg_catalog, public
as $$
begin
  if old.status <> 'posted' or new.status <> 'void' then
    raise exception 'Posted financial transactions can only be voided once';
  end if;
  if (to_jsonb(new) - 'status' - 'updated_at') is distinct from (to_jsonb(old) - 'status' - 'updated_at') then
    raise exception 'Financial transaction details are immutable; void and create a corrected entry';
  end if;
  new.updated_at := now();
  return new;
end;
$$;
revoke all on function public.guard_financial_transaction_update() from public, anon, authenticated;
grant execute on function public.guard_financial_transaction_update() to authenticated;
grant execute on function public.validate_financial_transaction_links() to authenticated;
drop trigger if exists financial_transactions_guard_update on public.financial_transactions;
create trigger financial_transactions_guard_update
before update on public.financial_transactions
for each row execute function public.guard_financial_transaction_update();
drop policy if exists "Owners and admins can update organization financial transactions" on public.financial_transactions;
create policy "Owners and admins can void organization financial transactions"
on public.financial_transactions for update to authenticated
using (exists (select 1 from public.organization_memberships m where m.organization_id = financial_transactions.organization_id and m.user_id = (select auth.uid()) and m.role in ('owner','admin')))
with check (exists (select 1 from public.organization_memberships m where m.organization_id = financial_transactions.organization_id and m.user_id = (select auth.uid()) and m.role in ('owner','admin')));
drop policy if exists "Owners and admins can delete organization financial transactions" on public.financial_transactions;
revoke delete on public.financial_transactions from authenticated;
