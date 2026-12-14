-- Subscription status and pricing are server-authoritative; workspace membership alone
-- must not permit self-granted paid entitlements. Preserve member reads and trusted
-- service-role billing writers, including the workspace trial RPC.
REVOKE INSERT, UPDATE, DELETE, TRUNCATE ON public.organization_subscriptions FROM PUBLIC, anon, authenticated;
