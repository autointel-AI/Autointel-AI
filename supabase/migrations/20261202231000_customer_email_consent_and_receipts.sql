-- Customer email consent and auditable transactional delivery records.
ALTER TABLE public.customers
  ADD COLUMN IF NOT EXISTS email_notifications_enabled boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS email_consent_at timestamptz,
  ADD COLUMN IF NOT EXISTS email_consent_source text;

ALTER TABLE public.customers
  ADD CONSTRAINT customers_email_consent_consistency
  CHECK (
    (email_notifications_enabled=false)
    OR (email_notifications_enabled=true AND email IS NOT NULL AND btrim(email)<>'' AND email_consent_at IS NOT NULL AND email_consent_source IS NOT NULL)
  );

CREATE TABLE IF NOT EXISTS public.customer_email_consent_events (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE RESTRICT,
  customer_id uuid NOT NULL,
  enabled boolean NOT NULL,
  source text NOT NULL CHECK(source IN ('customer_verbal_permission','customer_written_permission','customer_portal_opt_in')),
  recorded_by uuid NOT NULL REFERENCES auth.users(id),
  recorded_at timestamptz NOT NULL DEFAULT now(),
  notes text,
  CONSTRAINT customer_email_consent_customer_org_fk
    FOREIGN KEY(customer_id,organization_id) REFERENCES public.customers(id,organization_id) ON DELETE RESTRICT
);
CREATE INDEX IF NOT EXISTS customer_email_consent_events_customer_idx
  ON public.customer_email_consent_events(organization_id,customer_id,recorded_at DESC);
ALTER TABLE public.customer_email_consent_events ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.customer_email_consent_events FROM PUBLIC, anon, authenticated;
GRANT SELECT,INSERT ON public.customer_email_consent_events TO authenticated;
CREATE POLICY customer_email_consent_events_admin_select
  ON public.customer_email_consent_events FOR SELECT TO authenticated
  USING (EXISTS(SELECT 1 FROM public.organization_memberships m
    WHERE m.organization_id=customer_email_consent_events.organization_id
      AND m.user_id=(SELECT auth.uid()) AND m.role IN ('owner','admin')));
CREATE POLICY customer_email_consent_events_admin_insert
  ON public.customer_email_consent_events FOR INSERT TO authenticated
  WITH CHECK (recorded_by=(SELECT auth.uid()) AND EXISTS(SELECT 1 FROM public.organization_memberships m
    WHERE m.organization_id=customer_email_consent_events.organization_id
      AND m.user_id=(SELECT auth.uid()) AND m.role IN ('owner','admin')));

CREATE TABLE IF NOT EXISTS public.payment_receipt_deliveries (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE RESTRICT,
  payment_id uuid NOT NULL,
  customer_id uuid,
  recipient_email text NOT NULL,
  status text NOT NULL DEFAULT 'queued' CHECK(status IN ('queued','sent','failed','skipped')),
  provider text NOT NULL DEFAULT 'resend' CHECK(provider='resend'),
  provider_reference text,
  error_message text,
  sent_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT payment_receipt_payment_org_fk
    FOREIGN KEY(payment_id,organization_id) REFERENCES public.ar_ap_payments(id,organization_id) ON DELETE RESTRICT,
  CONSTRAINT payment_receipt_customer_org_fk
    FOREIGN KEY(customer_id,organization_id) REFERENCES public.customers(id,organization_id) ON DELETE RESTRICT,
  CONSTRAINT payment_receipt_one_per_payment UNIQUE(payment_id)
);
CREATE INDEX IF NOT EXISTS payment_receipt_deliveries_org_status_idx
  ON public.payment_receipt_deliveries(organization_id,status,created_at DESC);
ALTER TABLE public.payment_receipt_deliveries ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.payment_receipt_deliveries FROM PUBLIC,anon,authenticated;
GRANT SELECT ON public.payment_receipt_deliveries TO authenticated;
CREATE POLICY payment_receipt_deliveries_admin_select
  ON public.payment_receipt_deliveries FOR SELECT TO authenticated
  USING (EXISTS(SELECT 1 FROM public.organization_memberships m
    WHERE m.organization_id=payment_receipt_deliveries.organization_id
      AND m.user_id=(SELECT auth.uid()) AND m.role IN ('owner','admin')));
COMMENT ON COLUMN public.customers.email_notifications_enabled IS
  'Explicit opt-in for transactional invoice and payment email. Defaults off; not marketing consent.';
COMMENT ON TABLE public.customer_email_consent_events IS
  'Append-only evidence of customer permission for transactional billing emails.';
COMMENT ON TABLE public.payment_receipt_deliveries IS
  'Server-managed, idempotent audit log for payment receipt email delivery.';

CREATE OR REPLACE FUNCTION public.record_customer_email_consent(
  p_organization_id uuid,
  p_customer_id uuid,
  p_enabled boolean,
  p_source text,
  p_notes text DEFAULT NULL
) RETURNS void
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path=pg_catalog,public
AS $$
DECLARE c public.customers%ROWTYPE;
BEGIN
  IF auth.uid() IS NULL OR NOT EXISTS (
    SELECT 1 FROM public.organization_memberships m
    WHERE m.organization_id=p_organization_id AND m.user_id=auth.uid()
      AND m.role IN ('owner','admin')
  ) THEN RAISE EXCEPTION 'Owner or admin access required'; END IF;
  IF p_source NOT IN ('customer_verbal_permission','customer_written_permission','customer_portal_opt_in') THEN
    RAISE EXCEPTION 'A valid customer permission source is required';
  END IF;
  SELECT * INTO c FROM public.customers
    WHERE id=p_customer_id AND organization_id=p_organization_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Customer not found'; END IF;
  IF p_enabled AND (c.email IS NULL OR btrim(c.email)='' OR c.status<>'active') THEN
    RAISE EXCEPTION 'An active customer with an email address is required';
  END IF;
  UPDATE public.customers SET
    email_notifications_enabled=p_enabled,
    email_consent_at=CASE WHEN p_enabled THEN now() ELSE email_consent_at END,
    email_consent_source=CASE WHEN p_enabled THEN p_source ELSE email_consent_source END,
    updated_at=now()
  WHERE id=p_customer_id AND organization_id=p_organization_id;
  INSERT INTO public.customer_email_consent_events(organization_id,customer_id,enabled,source,recorded_by,notes)
  VALUES(p_organization_id,p_customer_id,p_enabled,p_source,auth.uid(),NULLIF(btrim(p_notes),''));
END;
$$;
REVOKE ALL ON FUNCTION public.record_customer_email_consent(uuid,uuid,boolean,text,text) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.record_customer_email_consent(uuid,uuid,boolean,text,text) TO authenticated;
