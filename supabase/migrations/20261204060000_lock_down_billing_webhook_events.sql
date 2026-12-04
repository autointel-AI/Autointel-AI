-- Billing webhook event records are backend-only.
-- Edge Functions use the service role after validating the provider signature.
-- Keep RLS enabled with no client policies and remove direct client-role grants.
REVOKE ALL ON TABLE public.billing_webhook_events FROM PUBLIC, anon, authenticated;
GRANT ALL ON TABLE public.billing_webhook_events TO service_role;
