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
GRANT SELECT,INSERT ON public.customer_email_consent_events TO authenticated;
REVOKE UPDATE,DELETE ON public.customer_email_consent_events FROM authenticated;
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
COMMENT ON COLUMN public.customers.email_notifications_enabled IS
  'Explicit opt-in for transactional invoice and payment email. Defaults off; not marketing consent.';
COMMENT ON TABLE public.customer_email_consent_events IS
  'Append-only evidence of customer permission for transactional billing emails.';
COMMENT ON TABLE public.payment_receipt_deliveries IS
  'Server-managed, idempotent audit log for payment receipt email delivery.';
