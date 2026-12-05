-- Remove broad default client grants from billing-sensitive tables.
-- RLS does not protect TRUNCATE, so table privileges must also be least-privilege.
revoke all privileges on table
  public.payment_provider_accounts,
  public.payment_receipt_deliveries,
  public.customer_email_consent_events,
  public.billing_webhook_events
from public, anon, authenticated;

-- Signed-in workspace owners/admins may read only the rows allowed by the
-- existing SELECT RLS policies. All writes remain service-role only.
grant select on table
  public.payment_provider_accounts,
  public.payment_receipt_deliveries,
  public.customer_email_consent_events
to authenticated;

-- billing_webhook_events intentionally has no client grants at all.
