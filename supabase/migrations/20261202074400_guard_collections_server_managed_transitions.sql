-- Prevent client-side impersonation of delivery, payment and accounting posting states.
create or replace function public.guard_collections_client_transitions()
returns trigger language plpgsql set search_path=public as $$
begin
 if tg_table_name='ar_ap_vendor_approvals' then
   if new.status in ('approved','paid') then
     if auth.uid() is not null and new.approved_by is distinct from auth.uid() then raise exception 'Approver must match the signed-in user'; end if;
     if auth.uid() is not null and new.requested_by=auth.uid() and new.status='approved' then raise exception 'A requester cannot approve their own vendor payment'; end if;
   end if;
   if tg_op='INSERT' and new.status<>'pending' then raise exception 'Vendor approvals must be created as pending'; end if;
 elsif tg_table_name='ar_ap_reminder_events' then
   if new.status in ('sent','failed') and auth.uid() is not null then raise exception 'Reminder delivery status is server-managed'; end if;
 elsif tg_table_name='ar_ap_payment_links' then
   if new.status in ('active','paid','failed') and auth.uid() is not null then raise exception 'Payment-link activation and payment status are server-managed'; end if;
 elsif tg_table_name='ar_ap_adjustments' then
   if new.status='applied' and auth.uid() is not null then raise exception 'Adjustment posting requires the server-side ledger workflow'; end if;
   if tg_op='INSERT' and new.status<>'pending' then raise exception 'Adjustments must be created as pending'; end if;
 end if;
 return new;
end; $$;
create trigger trg_guard_vendor_approval_transitions before insert or update on public.ar_ap_vendor_approvals for each row execute function public.guard_collections_client_transitions();
create trigger trg_guard_reminder_delivery_status before insert or update on public.ar_ap_reminder_events for each row execute function public.guard_collections_client_transitions();
create trigger trg_guard_payment_link_status before insert or update on public.ar_ap_payment_links for each row execute function public.guard_collections_client_transitions();
create trigger trg_guard_adjustment_posting before insert or update on public.ar_ap_adjustments for each row execute function public.guard_collections_client_transitions();
