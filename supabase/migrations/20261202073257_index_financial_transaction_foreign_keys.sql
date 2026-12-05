create index if not exists financial_transactions_created_by_idx on public.financial_transactions (created_by);
create index if not exists financial_transactions_vehicle_id_idx on public.financial_transactions (vehicle_id) where vehicle_id is not null;
create index if not exists financial_transactions_repair_order_id_idx on public.financial_transactions (repair_order_id) where repair_order_id is not null;
create index if not exists financial_transactions_rental_contract_id_idx on public.financial_transactions (rental_contract_id) where rental_contract_id is not null;
create index if not exists financial_transactions_tow_job_id_idx on public.financial_transactions (tow_job_id) where tow_job_id is not null;
