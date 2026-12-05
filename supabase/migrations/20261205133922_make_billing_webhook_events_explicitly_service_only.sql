drop policy if exists billing_webhook_events_deny_client_access on public.billing_webhook_events;
create policy billing_webhook_events_deny_client_access
on public.billing_webhook_events for all to anon, authenticated
using (false) with check (false);
