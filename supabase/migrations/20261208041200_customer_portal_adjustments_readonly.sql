-- Customer portal users may read only applied adjustments on their own receivable invoices.
-- Vendor/payable adjustments and all writes remain restricted to workspace staff.
drop policy if exists ar_ap_adjustments_portal_self_select on public.ar_ap_adjustments;
create policy ar_ap_adjustments_portal_self_select
  on public.ar_ap_adjustments
  for select
  to authenticated
  using (
    status = 'applied'
    and private.is_customer_portal_document(organization_id, document_id)
  );
