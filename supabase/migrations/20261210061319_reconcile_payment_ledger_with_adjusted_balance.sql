create or replace function public.post_ar_ap_payment_to_ledger() returns trigger language plpgsql set search_path to 'pg_catalog','public' as $function$
declare d public.ar_ap_documents%rowtype;
begin
 select * into d from public.ar_ap_documents where id=new.document_id and organization_id=new.organization_id for update;
 if not found then raise exception 'Document not found in this organization'; end if;
 if d.document_status <> 'open' then raise exception 'Only open documents can receive payments'; end if;
 insert into public.financial_transactions(organization_id,transaction_date,direction,department,category,amount,currency,description,reference_number,counterparty,payment_method,vehicle_id,repair_order_id,rental_contract_id,tow_job_id,notes,created_by,status)
 values(new.organization_id,new.payment_date,case when d.direction='receivable' then 'income' else 'expense' end,d.department,case when d.direction='receivable' then 'Customer invoice payment' else 'Vendor bill payment' end,new.amount,'USD',case when d.direction='receivable' then 'Payment received: ' else 'Vendor bill payment: ' end||coalesce(d.document_number,d.id::text)||' — '||d.description,coalesce(new.reference_number,'PAY-'||left(new.id::text,8)),d.party_name,new.payment_method,d.vehicle_id,d.repair_order_id,d.rental_contract_id,d.tow_job_id,new.notes,new.created_by,'posted');
 return new;
end;
$function$;
