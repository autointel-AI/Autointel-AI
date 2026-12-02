create or replace function public.validate_ar_ap_document()
returns trigger language plpgsql security invoker set search_path=pg_catalog,public
as $$
begin
 if tg_op='UPDATE' and new.organization_id is distinct from old.organization_id then raise exception 'Document organization cannot be changed'; end if;
 if tg_op='UPDATE' and new.created_by is distinct from old.created_by then raise exception 'Document creator cannot be changed'; end if;
 if new.customer_id is not null and not exists(select 1 from public.customers c where c.id=new.customer_id and c.organization_id=new.organization_id) then raise exception 'Customer must belong to the same organization'; end if;
 if new.vehicle_id is not null and not exists(select 1 from public.vehicles v where v.id=new.vehicle_id and v.organization_id=new.organization_id) then raise exception 'Vehicle must belong to the same organization'; end if;
 if new.repair_order_id is not null and not exists(select 1 from public.repair_orders r where r.id=new.repair_order_id and r.organization_id=new.organization_id) then raise exception 'Repair order must belong to the same organization'; end if;
 if new.rental_contract_id is not null and not exists(select 1 from public.rental_contracts r where r.id=new.rental_contract_id and r.organization_id=new.organization_id) then raise exception 'Rental contract must belong to the same organization'; end if;
 if new.tow_job_id is not null and not exists(select 1 from public.tow_jobs t where t.id=new.tow_job_id and t.organization_id=new.organization_id) then raise exception 'Tow job must belong to the same organization'; end if;
 if tg_op='UPDATE' then
   if old.document_status='void' and new.document_status<>'void' then raise exception 'Voided documents cannot be reopened'; end if;
   if exists(select 1 from public.ar_ap_payments p where p.document_id=old.id) and (to_jsonb(new)-'due_date'-'notes'-'updated_at') is distinct from (to_jsonb(old)-'due_date'-'notes'-'updated_at') then raise exception 'A document with recorded payments cannot have its financial details changed'; end if;
   if new.document_status='void' and exists(select 1 from public.ar_ap_payments p where p.document_id=old.id) then raise exception 'A document with recorded payments cannot be voided'; end if;
   new.updated_at=now();
 end if;
 return new;
end;
$$;
create or replace function public.prevent_ar_ap_payment_mutation()
returns trigger language plpgsql security invoker set search_path=pg_catalog,public
as $$
begin raise exception 'Recorded payments are immutable; payment reversal and correction tools are not available yet'; end;
$$;
revoke all on function public.validate_ar_ap_document() from public,anon,authenticated;
revoke all on function public.prevent_ar_ap_payment_mutation() from public,anon,authenticated;
