-- SaaS subscription billing: explicit Stripe Price mapping for platform plans
-- and a private audit trail for checkout sessions. Stripe keys are never stored here.
ALTER TABLE public.subscription_plans
  ADD COLUMN IF NOT EXISTS stripe_monthly_price_id text,
  ADD COLUMN IF NOT EXISTS stripe_annual_price_id text;

CREATE UNIQUE INDEX IF NOT EXISTS subscription_plans_stripe_monthly_price_uidx
  ON public.subscription_plans(stripe_monthly_price_id)
  WHERE stripe_monthly_price_id IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS subscription_plans_stripe_annual_price_uidx
  ON public.subscription_plans(stripe_annual_price_id)
  WHERE stripe_annual_price_id IS NOT NULL;

CREATE TABLE IF NOT EXISTS public.billing_checkout_sessions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  item_type text NOT NULL CHECK (item_type IN ('plan','module')),
  plan_id uuid REFERENCES public.subscription_plans(id) ON DELETE RESTRICT,
  catalog_product_id uuid REFERENCES public.subscription_catalog(id) ON DELETE RESTRICT,
  billing_interval text NOT NULL CHECK (billing_interval IN ('monthly','annual')),
  stripe_checkout_session_id text NOT NULL UNIQUE,
  stripe_customer_id text NOT NULL,
  checkout_url text,
  status text NOT NULL DEFAULT 'open' CHECK (status IN ('open','completed','expired','failed')),
  expires_at timestamptz,
  created_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CHECK (
    (item_type='plan' AND plan_id IS NOT NULL AND catalog_product_id IS NULL)
    OR
    (item_type='module' AND catalog_product_id IS NOT NULL AND plan_id IS NULL)
  )
);
CREATE INDEX IF NOT EXISTS billing_checkout_sessions_org_created_idx
  ON public.billing_checkout_sessions(organization_id, created_at DESC);
CREATE INDEX IF NOT EXISTS billing_checkout_sessions_status_expiry_idx
  ON public.billing_checkout_sessions(status, expires_at);

ALTER TABLE public.billing_checkout_sessions ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS billing_checkout_sessions_deny_client_access
  ON public.billing_checkout_sessions;
CREATE POLICY billing_checkout_sessions_deny_client_access
  ON public.billing_checkout_sessions FOR ALL TO anon, authenticated
  USING (false) WITH CHECK (false);
REVOKE ALL ON public.billing_checkout_sessions FROM anon, authenticated;
GRANT ALL ON public.billing_checkout_sessions TO service_role;

COMMENT ON TABLE public.billing_checkout_sessions IS
  'Private service-role-only audit trail for AutoIntel SaaS Stripe Checkout sessions. Does not grant subscription access; verified webhooks do.';
