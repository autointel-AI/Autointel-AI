-- Align the service-only consent RPC with the existing payment and consent schema.
-- The audit table uses recorded_by / recorded_at and the provider table already
-- uses provider_account_id from the original Stripe Connect migration.
ALTER TABLE public.payment_provider_accounts
  ADD COLUMN IF NOT EXISTS provider_account_id text;

CREATE UNIQUE INDEX IF NOT EXISTS payment_provider_accounts_provider_account_id_unique
  ON public.payment_provider_accounts(provider_account_id)
  WHERE provider_account_id IS NOT NULL;

CREATE OR REPLACE FUNCTION public.record_customer_email_consent(
  p_organization_id uuid,
  p_customer_id uuid,
  p_enabled boolean,
  p_source text,
  p_notes text,
  p_actor_user_id uuid
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF p_source IS NULL OR p_source NOT IN (
    'customer_verbal_permission',
    'customer_written_permission',
    'customer_portal_opt_in'
  ) THEN
    RAISE EXCEPTION 'A valid customer permission source is required.';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.organization_memberships m
    WHERE m.organization_id = p_organization_id
      AND m.user_id = p_actor_user_id
      AND m.role IN ('owner', 'admin')
  ) THEN
    RAISE EXCEPTION 'Only a workspace owner or admin can change customer billing-email consent.';
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.customers c
    WHERE c.id = p_customer_id
      AND c.organization_id = p_organization_id
      AND (
        NOT p_enabled
        OR (
          c.status = 'active'
          AND c.email IS NOT NULL
          AND pg_catalog.length(pg_catalog.btrim(c.email)) > 0
        )
      )
  ) THEN
    RAISE EXCEPTION 'An active customer with an email address is required.';
  END IF;

  UPDATE public.customers
  SET email_notifications_enabled = p_enabled,
      email_consent_at = pg_catalog.now(),
      email_consent_source = p_source,
      updated_at = pg_catalog.now()
  WHERE id = p_customer_id
    AND organization_id = p_organization_id;

  INSERT INTO public.customer_email_consent_events (
    organization_id, customer_id, recorded_by, enabled, source, notes
  ) VALUES (
    p_organization_id,
    p_customer_id,
    p_actor_user_id,
    p_enabled,
    p_source,
    pg_catalog.left(coalesce(p_notes, ''), 500)
  );
END;
$$;

REVOKE ALL ON FUNCTION public.record_customer_email_consent(uuid, uuid, boolean, text, text, uuid)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.record_customer_email_consent(uuid, uuid, boolean, text, text, uuid)
  TO service_role;
