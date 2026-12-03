-- Connect collision estimates to the shared AR/AP receivables ledger.
ALTER TABLE public.collision_estimates
  ADD COLUMN IF NOT EXISTS customer_id uuid,
  ADD COLUMN IF NOT EXISTS final_invoice_id uuid,
  ADD COLUMN IF NOT EXISTS final_invoice_created_at timestamptz;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='collision_estimates_customer_org_fk') THEN
    ALTER TABLE public.collision_estimates
      ADD CONSTRAINT collision_estimates_customer_org_fk
      FOREIGN KEY (customer_id, organization_id)
      REFERENCES public.customers(id, organization_id) ON DELETE RESTRICT;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='collision_estimates_final_invoice_fk') THEN
    ALTER TABLE public.collision_estimates
      ADD CONSTRAINT collision_estimates_final_invoice_fk
      FOREIGN KEY (final_invoice_id) REFERENCES public.ar_ap_documents(id) ON DELETE RESTRICT;
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS collision_estimates_org_customer_idx
  ON public.collision_estimates (organization_id, customer_id);
CREATE INDEX IF NOT EXISTS collision_estimates_final_invoice_idx
  ON public.collision_estimates (organization_id, final_invoice_id)
  WHERE final_invoice_id IS NOT NULL;

CREATE OR REPLACE FUNCTION public.guard_collision_estimate_billing_links()
RETURNS trigger
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path=pg_catalog,public
AS $$
BEGIN
  IF NEW.customer_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.customers c
    WHERE c.id=NEW.customer_id AND c.organization_id=NEW.organization_id
  ) THEN
    RAISE EXCEPTION 'Billing customer must belong to the same organization';
  END IF;

  IF TG_OP='UPDATE' AND OLD.final_invoice_id IS NOT NULL THEN
    IF NEW.final_invoice_id IS DISTINCT FROM OLD.final_invoice_id THEN
      RAISE EXCEPTION 'A collision estimate final invoice link is immutable';
    END IF;
    IF NEW.customer_id IS DISTINCT FROM OLD.customer_id THEN
      RAISE EXCEPTION 'Billing customer cannot be changed after invoice creation';
    END IF;
  END IF;

  IF NEW.final_invoice_id IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM public.ar_ap_documents d
    WHERE d.id=NEW.final_invoice_id
      AND d.organization_id=NEW.organization_id
      AND d.direction='receivable'
      AND d.customer_id IS NOT DISTINCT FROM NEW.customer_id
  ) THEN
    RAISE EXCEPTION 'Final invoice must be a receivable for this customer and organization';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_guard_collision_estimate_billing_links ON public.collision_estimates;
CREATE TRIGGER trg_guard_collision_estimate_billing_links
BEFORE INSERT OR UPDATE ON public.collision_estimates
FOR EACH ROW EXECUTE FUNCTION public.guard_collision_estimate_billing_links();

CREATE OR REPLACE FUNCTION public.create_collision_final_invoice(p_estimate_id uuid)
RETURNS TABLE(invoice_id uuid, document_number text, total_amount numeric)
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path=pg_catalog,public
AS $$
DECLARE
  v_estimate public.collision_estimates%ROWTYPE;
  v_supplement_total numeric(12,2);
  v_missing_amount_count integer;
  v_total numeric(12,2);
  v_invoice_id uuid;
  v_document_number text;
  v_supplement_refs text;
BEGIN
  SELECT ce.* INTO v_estimate
  FROM public.collision_estimates ce
  WHERE ce.id=p_estimate_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Collision estimate not found';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.organization_memberships m
    WHERE m.organization_id=v_estimate.organization_id
      AND m.user_id=(SELECT auth.uid())
      AND m.role IN ('owner','admin')
  ) THEN
    RAISE EXCEPTION 'Owner or admin access is required to create a repair invoice';
  END IF;

  IF v_estimate.estimate_type <> 'initial' THEN
    RAISE EXCEPTION 'Create the final invoice from the original estimate, not a supplement';
  END IF;
  IF v_estimate.final_invoice_id IS NOT NULL THEN
    RAISE EXCEPTION 'This estimate already has a final invoice';
  END IF;
  IF v_estimate.customer_id IS NULL THEN
    RAISE EXCEPTION 'Link a customer record before creating the invoice';
  END IF;
  IF v_estimate.authorization_status NOT IN ('authorized','not_required') THEN
    RAISE EXCEPTION 'Repair authorization must be recorded before invoicing';
  END IF;
  IF v_estimate.claim_status NOT IN ('approved','repair_authorized','in_repair','quality_check','ready_for_delivery','closed') THEN
    RAISE EXCEPTION 'The claim must be approved or further along in the repair workflow';
  END IF;
  IF v_estimate.claim_status='total_loss' THEN
    RAISE EXCEPTION 'Total-loss claims cannot be converted into a repair invoice';
  END IF;
  IF COALESCE(v_estimate.grand_total,0) <= 0 THEN
    RAISE EXCEPTION 'The original estimate must have a positive total';
  END IF;

  PERFORM 1
  FROM public.collision_estimates s
  WHERE s.organization_id=v_estimate.organization_id
    AND s.parent_estimate_id=v_estimate.id
    AND s.estimate_type='supplement'
    AND s.supplement_status IN ('approved','partially_approved')
    AND s.final_invoice_id IS NULL
  ORDER BY s.id
  FOR UPDATE;

  SELECT count(*) INTO v_missing_amount_count
  FROM public.collision_estimates s
  WHERE s.organization_id=v_estimate.organization_id
    AND s.parent_estimate_id=v_estimate.id
    AND s.estimate_type='supplement'
    AND s.supplement_status IN ('approved','partially_approved')
    AND s.final_invoice_id IS NULL
    AND (s.insurer_approved_amount IS NULL OR s.insurer_approved_amount <= 0);

  IF v_missing_amount_count > 0 THEN
    RAISE EXCEPTION 'Enter a positive insurer-approved amount for every approved supplement before invoicing';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.collision_estimates s
    WHERE s.organization_id=v_estimate.organization_id
      AND s.parent_estimate_id=v_estimate.id
      AND s.estimate_type='supplement'
      AND s.supplement_status IN ('approved','partially_approved')
      AND s.final_invoice_id IS NULL
      AND s.customer_id IS NOT NULL
      AND s.customer_id <> v_estimate.customer_id
  ) THEN
    RAISE EXCEPTION 'All approved supplements must belong to the same billing customer as the original estimate';
  END IF;

  SELECT COALESCE(sum(s.insurer_approved_amount),0)::numeric(12,2),
         string_agg(COALESCE(s.estimate_number,s.id::text), ', ' ORDER BY s.created_at)
    INTO v_supplement_total,v_supplement_refs
  FROM public.collision_estimates s
  WHERE s.organization_id=v_estimate.organization_id
    AND s.parent_estimate_id=v_estimate.id
    AND s.estimate_type='supplement'
    AND s.supplement_status IN ('approved','partially_approved')
    AND s.final_invoice_id IS NULL;

  v_total := (v_estimate.grand_total + v_supplement_total)::numeric(12,2);
  IF v_total <= 0 THEN
    RAISE EXCEPTION 'The invoice total must be positive';
  END IF;

  INSERT INTO public.ar_ap_documents (
    organization_id,branch_id,direction,party_name,customer_id,vehicle_id,
    issue_date,due_date,department,description,subtotal,tax_amount,total_amount,
    reference_number,notes,document_status,created_by
  ) VALUES (
    v_estimate.organization_id,v_estimate.branch_id,'receivable',v_estimate.customer_name,
    v_estimate.customer_id,v_estimate.vehicle_id,current_date,current_date+30,'body_shop',
    'Collision repair invoice for estimate '||COALESCE(v_estimate.estimate_number,v_estimate.id::text),
    v_total,0,v_total,COALESCE(v_estimate.estimate_number,v_estimate.id::text),
    'Generated from collision estimate. Amounts carry forward the estimate totals, including any tax already calculated; no additional tax was calculated by invoice conversion.'
      || CASE WHEN v_supplement_refs IS NOT NULL THEN ' Approved supplements included: '||v_supplement_refs||'.' ELSE '' END,
    'open',(SELECT auth.uid())
  )
  RETURNING id,ar_ap_documents.document_number INTO v_invoice_id,v_document_number;

  UPDATE public.collision_estimates
  SET final_invoice_id=v_invoice_id,final_invoice_created_at=now()
  WHERE id=v_estimate.id AND organization_id=v_estimate.organization_id;

  UPDATE public.collision_estimates s
  SET customer_id=v_estimate.customer_id,
      final_invoice_id=v_invoice_id,
      final_invoice_created_at=now()
  WHERE s.organization_id=v_estimate.organization_id
    AND s.parent_estimate_id=v_estimate.id
    AND s.estimate_type='supplement'
    AND s.supplement_status IN ('approved','partially_approved')
    AND s.final_invoice_id IS NULL;

  RETURN QUERY SELECT v_invoice_id,v_document_number,v_total;
END;
$$;

REVOKE ALL ON FUNCTION public.create_collision_final_invoice(uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.create_collision_final_invoice(uuid) TO authenticated;

COMMENT ON COLUMN public.collision_estimates.customer_id IS
  'Customer record used for billing the collision repair estimate.';
COMMENT ON COLUMN public.collision_estimates.final_invoice_id IS
  'Receivable invoice created from this original estimate and any approved supplements.';
COMMENT ON FUNCTION public.create_collision_final_invoice(uuid) IS
  'Atomically creates one AR/AP receivable invoice from an authorized original collision estimate and unbilled approved supplement amounts.';
