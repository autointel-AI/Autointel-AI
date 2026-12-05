-- Preserve the established customer-consent audit schema from the original billing migration.
-- The audit table uses recorded_by / recorded_at; do not recreate it with a second shape.
ALTER TABLE public.customers
  ADD COLUMN IF NOT EXISTS email_notifications_enabled boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS email_consent_at timestamptz,
  ADD COLUMN IF NOT EXISTS email_consent_source text;

ALTER TABLE public.customers
  DROP CONSTRAINT IF EXISTS customers_email_consent_source_check;

ALTER TABLE public.customers
  ADD CONSTRAINT customers_email_consent_source_check
  CHECK (
    email_consent_source IS NULL
    OR email_consent_source IN (
      'customer_verbal_permission',
      'customer_written_permission',
      'customer_portal_opt_in'
    )
  );

CREATE INDEX IF NOT EXISTS customer_email_consent_events_org_customer_idx
  ON public.customer_email_consent_events(organization_id, customer_id, recorded_at DESC);
