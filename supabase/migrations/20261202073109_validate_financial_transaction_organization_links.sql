create or replace function public.validate_financial_transaction_links()
returns trigger
language plpgsql
security invoker
set search_path = pg_catalog, public
as $$
begin
  if new.vehicle_id is not null and not exists (
    select 1 from public.vehicles v where v.id = new.vehicle_id and v.organization_id = new.organization_id
  ) then raise exception 'Linked vehicle must belong to the same organization'; end if;
  if new.repair_order_id is not null and not exists (
    select 1 from public.repair_orders r where r.id = new.repair_order_id and r.organization_id = new.organization_id
  ) then raise exception 'Linked repair order must belong to the same organization'; end if;
  if new.rental_contract_id is not null and not exists (
    select 1 from public.rental_contracts r where r.id = new.rental_contract_id and r.organization_id = new.organization_id
  ) then raise exception 'Linked rental contract must belong to the same organization'; end if;
  if new.tow_job_id is not null and not exists (
    select 1 from public.tow_jobs t where t.id = new.tow_job_id and t.organization_id = new.organization_id
  ) then raise exception 'Linked tow job must belong to the same organization'; end if;
  return new;
end;
$$;
revoke all on function public.validate_financial_transaction_links() from public, anon, authenticated;
drop trigger if exists financial_transactions_validate_links on public.financial_transactions;
create trigger financial_transactions_validate_links
before insert or update of organization_id, vehicle_id, repair_order_id, rental_contract_id, tow_job_id
on public.financial_transactions
for each row execute function public.validate_financial_transaction_links();
