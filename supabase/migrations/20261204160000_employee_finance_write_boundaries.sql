-- Finance managers may create/read invoices, payments, ledger entries and
-- maintain recurring bills, but sensitive voids, reversals and approvals stay
-- with the owner. UI hiding is not the security boundary.
drop policy if exists employee_permission_ar_documents_update on public.ar_ap_documents;
drop policy if exists "AR AP document branch scope update" on public.ar_ap_documents;
drop policy if exists employee_permission_ar_payment_links_update on public.ar_ap_payment_links;
drop policy if exists "Branch scope update" on public.financial_transactions;

drop policy if exists member_permission_gate_ar_ap_adjustments on public.ar_ap_adjustments;
create policy member_permission_gate_ar_ap_adjustments on public.ar_ap_adjustments
as restrictive for all to authenticated
using (private.has_org_permission(organization_id,'financials'))
with check (private.has_org_permission(organization_id,'financials'));

drop policy if exists member_permission_gate_ar_ap_vendor_approvals on public.ar_ap_vendor_approvals;
create policy member_permission_gate_ar_ap_vendor_approvals on public.ar_ap_vendor_approvals
as restrictive for all to authenticated
using (private.has_org_permission(organization_id,'financials'))
with check (private.has_org_permission(organization_id,'financials'));
