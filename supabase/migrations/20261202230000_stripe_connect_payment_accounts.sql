-- Per-workspace Stripe Connect account status. Sensitive provider operations stay server-side.
CREATE TABLE IF NOT EXISTS public.payment_provider_accounts (
  organization_id uuid PRIMARY KEY REFERENCES public.organizations(id) ON DELETE CASCADE,
  provider text NOT NULL DEFAULT 'stripe' CHECK (provider='stripe'),
  provider_account_id text NOT NULL UNIQUE,
  details_submitted boolean NOT NULL DEFAULT false,
  charges_enabled boolean NOT NULL DEFAULT false,
  payouts_enabled boolean NOT NULL DEFAULT false,
  onboarding_completed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.payment_provider_accounts ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.payment_provider_accounts FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.payment_provider_accounts TO authenticated;
CREATE POLICY payment_provider_accounts_owner_admin_select
ON public.payment_provider_accounts FOR SELECT TO authenticated
USING (EXISTS (
  SELECT 1 FROM public.organization_memberships m
  WHERE m.organization_id=payment_provider_accounts.organization_id
    AND m.user_id=(SELECT auth.uid())
    AND m.role IN ('owner','admin')
));

CREATE UNIQUE INDEX IF NOT EXISTS ar_ap_payments_stripe_reference_uidx
ON public.ar_ap_payments(reference_number)
WHERE reference_number LIKE 'stripe:cs_%';

COMMENT ON TABLE public.payment_provider_accounts IS
  'Server-managed payment processor account connections for each AutoIntel organization. Never store provider secret keys here.';
COMMENT ON COLUMN public.payment_provider_accounts.provider_account_id IS
  'Stripe Connect Express account identifier; managed only by the Stripe Edge Function.';
