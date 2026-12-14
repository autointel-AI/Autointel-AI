create function private.validate_adjusted_payment_balance() returns trigger language plpgsql security definer set search_path=pg_catalog,public as $$
declare total numeric; paid numeric; adjusted numeric;
begin
 select total_amount into total from public.ar_ap_documents where id=new.document_id and organization_id=new.organization_id for update;
 if not found then raise exception 'Document not found in this organization'; end if;
 select coalesce(sum(amount),0) into paid from public.ar_ap_payments where document_id=new.document_id and organization_id=new.organization_id;
 select coalesce(sum(case when adjustment_type='credit_note' then -amount when adjustment_type='payment_reversal' then amount else 0 end),0) into adjusted from public.ar_ap_adjustments where document_id=new.document_id and organization_id=new.organization_id and status='applied';
 if paid > total+adjusted then raise exception 'Payment exceeds adjusted document balance'; end if;
 return new;
end; $$;
revoke all on function private.validate_adjusted_payment_balance() from public,anon,authenticated;
create trigger ar_ap_payment_adjusted_balance after insert on public.ar_ap_payments for each row execute function private.validate_adjusted_payment_balance();
