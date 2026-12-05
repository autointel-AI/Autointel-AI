-- Add indexes for the finance workflow's common parent/child joins and branch lookups.
-- Keep this focused on foreign keys used by invoice, payment, and branch workflows.
create index if not exists ar_ap_adjustments_document_org_idx
  on public.ar_ap_adjustments (document_id, organization_id);
create index if not exists ar_ap_adjustments_payment_org_idx
  on public.ar_ap_adjustments (payment_id, organization_id);

create index if not exists ar_ap_documents_branch_org_idx
  on public.ar_ap_documents (branch_id, organization_id);
create index if not exists ar_ap_documents_vehicle_idx
  on public.ar_ap_documents (vehicle_id);
create index if not exists ar_ap_documents_repair_order_idx
  on public.ar_ap_documents (repair_order_id);
create index if not exists ar_ap_documents_rental_contract_idx
  on public.ar_ap_documents (rental_contract_id);
create index if not exists ar_ap_documents_tow_job_idx
  on public.ar_ap_documents (tow_job_id);

create index if not exists ar_ap_payment_links_document_org_idx
  on public.ar_ap_payment_links (document_id, organization_id);
create index if not exists ar_ap_payments_document_org_idx
  on public.ar_ap_payments (document_id, organization_id);
create index if not exists ar_ap_recurring_bills_branch_org_idx
  on public.ar_ap_recurring_bills (branch_id, organization_id);
create index if not exists ar_ap_reminder_events_document_org_idx
  on public.ar_ap_reminder_events (document_id, organization_id);
create index if not exists ar_ap_vendor_approvals_document_org_idx
  on public.ar_ap_vendor_approvals (document_id, organization_id);
