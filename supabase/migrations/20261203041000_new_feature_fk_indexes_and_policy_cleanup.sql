-- Index foreign-key columns introduced by the new collision, customer and supplier workflows.
-- Keep indexes explicit so parent-row updates/deletes do not scan child tables.
CREATE INDEX IF NOT EXISTS collision_estimates_branch_org_fk_idx
  ON public.collision_estimates(branch_id,organization_id);
CREATE INDEX IF NOT EXISTS collision_estimates_created_by_fk_idx
  ON public.collision_estimates(created_by);
CREATE INDEX IF NOT EXISTS collision_estimates_customer_org_fk_idx
  ON public.collision_estimates(customer_id,organization_id);
CREATE INDEX IF NOT EXISTS collision_estimates_final_invoice_fk_idx
  ON public.collision_estimates(final_invoice_id);
CREATE INDEX IF NOT EXISTS collision_estimates_parent_estimate_fk_idx
  ON public.collision_estimates(parent_estimate_id);
CREATE INDEX IF NOT EXISTS collision_estimates_vehicle_fk_idx
  ON public.collision_estimates(vehicle_id);

CREATE INDEX IF NOT EXISTS customer_email_consent_customer_org_fk_idx
  ON public.customer_email_consent_events(customer_id,organization_id);
CREATE INDEX IF NOT EXISTS customer_email_consent_recorded_by_fk_idx
  ON public.customer_email_consent_events(recorded_by);

CREATE INDEX IF NOT EXISTS customer_repair_updates_created_by_fk_idx
  ON public.customer_repair_updates(created_by);
CREATE INDEX IF NOT EXISTS customer_repair_updates_customer_org_fk_idx
  ON public.customer_repair_updates(customer_id,organization_id);
CREATE INDEX IF NOT EXISTS customer_repair_updates_order_org_fk_idx
  ON public.customer_repair_updates(repair_order_id,organization_id);

CREATE INDEX IF NOT EXISTS parts_supplier_quotes_branch_org_fk_idx
  ON public.parts_supplier_quotes(branch_id,organization_id);
CREATE INDEX IF NOT EXISTS parts_supplier_quotes_created_by_fk_idx
  ON public.parts_supplier_quotes(created_by);
CREATE INDEX IF NOT EXISTS parts_supplier_quotes_item_org_fk_idx
  ON public.parts_supplier_quotes(inventory_item_id,organization_id);

CREATE INDEX IF NOT EXISTS payment_receipt_customer_org_fk_idx
  ON public.payment_receipt_deliveries(customer_id,organization_id);
CREATE INDEX IF NOT EXISTS payment_receipt_payment_org_fk_idx
  ON public.payment_receipt_deliveries(payment_id,organization_id);

CREATE INDEX IF NOT EXISTS supplier_provider_requests_requested_by_fk_idx
  ON public.supplier_provider_requests(requested_by);

-- Combine the two intentionally overlapping SELECT policies without changing access logic.
DROP POLICY IF EXISTS customer_repair_updates_staff_select ON public.customer_repair_updates;
DROP POLICY IF EXISTS customer_repair_updates_customer_portal_select ON public.customer_repair_updates;
CREATE POLICY customer_repair_updates_select
ON public.customer_repair_updates FOR SELECT TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM public.organization_memberships m
    WHERE m.organization_id=customer_repair_updates.organization_id
      AND m.user_id=(SELECT auth.uid())
      AND m.role IN ('owner','admin')
  )
  OR EXISTS (
    SELECT 1 FROM public.customer_portal_access a
    WHERE a.organization_id=customer_repair_updates.organization_id
      AND a.customer_id=customer_repair_updates.customer_id
      AND a.user_id=(SELECT auth.uid())
      AND a.is_active
  )
);
