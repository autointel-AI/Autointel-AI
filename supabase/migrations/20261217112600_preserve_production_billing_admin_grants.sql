-- Preserve the stricter production ACL observed 2026-12-17.
-- Apply only after isolated replay and authenticated acceptance; no production promotion here.
revoke insert, update, delete on public.billing_payment_records from anon, authenticated;
revoke insert, update, delete on public.organization_subscriptions from authenticated;
revoke insert, update, delete on public.platform_admins from anon, authenticated;
-- SELECT and service_role grants are intentionally unchanged.
