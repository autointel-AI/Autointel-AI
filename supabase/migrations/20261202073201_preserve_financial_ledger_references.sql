alter table public.financial_transactions drop constraint if exists financial_transactions_vehicle_id_fkey;
alter table public.financial_transactions add constraint financial_transactions_vehicle_id_fkey foreign key (vehicle_id) references public.vehicles(id) on delete restrict;
alter table public.financial_transactions drop constraint if exists financial_transactions_repair_order_id_fkey;
alter table public.financial_transactions add constraint financial_transactions_repair_order_id_fkey foreign key (repair_order_id) references public.repair_orders(id) on delete restrict;
alter table public.financial_transactions drop constraint if exists financial_transactions_rental_contract_id_fkey;
alter table public.financial_transactions add constraint financial_transactions_rental_contract_id_fkey foreign key (rental_contract_id) references public.rental_contracts(id) on delete restrict;
alter table public.financial_transactions drop constraint if exists financial_transactions_tow_job_id_fkey;
alter table public.financial_transactions add constraint financial_transactions_tow_job_id_fkey foreign key (tow_job_id) references public.tow_jobs(id) on delete restrict;
