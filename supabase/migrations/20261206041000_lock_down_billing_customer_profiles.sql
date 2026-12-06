-- Stripe customer identifiers are consumed only by trusted billing Edge Functions.
-- No browser client needs direct read or write access to this mapping.
DROP POLICY IF EXISTS "Org admins can view billing customer profile"
  ON public.billing_customer_profiles;
DROP POLICY IF EXISTS billing_customer_profiles_deny_client_access
  ON public.billing_customer_profiles;

CREATE POLICY billing_customer_profiles_deny_client_access
  ON public.billing_customer_profiles FOR ALL TO anon, authenticated
  USING (false) WITH CHECK (false);

REVOKE ALL ON public.billing_customer_profiles FROM anon, authenticated;
GRANT ALL ON public.billing_customer_profiles TO service_role;

COMMENT ON POLICY billing_customer_profiles_deny_client_access
  ON public.billing_customer_profiles IS
  'Stripe customer-to-organization mapping is private to trusted billing Edge Functions; browser clients have no table privileges.';
