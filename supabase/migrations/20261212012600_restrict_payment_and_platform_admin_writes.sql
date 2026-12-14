-- These tables have no authenticated write policies; make server-only writes explicit.
revoke insert, update, delete on public.billing_payment_records, public.platform_admins from authenticated, anon;
