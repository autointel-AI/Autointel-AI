alter table public.ar_ap_payments add constraint ar_ap_payments_id_document_org_unique unique(id,document_id,organization_id);
alter table public.ar_ap_adjustments add constraint ar_ap_adjustments_payment_document_org_fk foreign key(payment_id,document_id,organization_id) references public.ar_ap_payments(id,document_id,organization_id) on delete restrict;
create function private.guard_applied_reversal_total() returns trigger language plpgsql security definer set search_path=pg_catalog,public as $$
declare original numeric; reversed numeric;
begin
 if new.status <> 'applied' or new.adjustment_type <> 'payment_reversal' then return new; end if;
 select amount into original from public.ar_ap_payments where id=new.payment_id and document_id=new.document_id and organization_id=new.organization_id for update;
 if not found then raise exception 'Original payment not found'; end if;
 select coalesce(sum(amount),0) into reversed from public.ar_ap_adjustments where payment_id=new.payment_id and status='applied' and adjustment_type='payment_reversal' and id<>new.id;
 if reversed+new.amount>original then raise exception 'Reversal exceeds original payment'; end if;
 return new;
end; $$;
revoke all on function private.guard_applied_reversal_total() from public,anon,authenticated;
create trigger ar_ap_adjustment_reversal_limit before insert or update on public.ar_ap_adjustments for each row execute function private.guard_applied_reversal_total();
