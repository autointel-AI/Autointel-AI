# AutoIntel billing email and payment setup

This feature is implemented on the development branch. It is not active until the database migration, Edge Functions, and provider secrets are configured in a non-production Supabase project.

## 1. Apply the database migration

Apply migrations in order, including:

- `20261202230000_stripe_connect_payment_accounts.sql`
- `20261202231000_customer_email_consent_and_receipts.sql`
- `20261202231100_customer_portal_live_invoice_balances.sql`
- `20261204000100_atomic_customer_reminder_claims.sql`

The email-consent migration defaults every customer to email notifications off. Staff must record the customer's permission before receipts or reminders are sent.

## 2. Deploy Edge Functions

Deploy:

- `stripe-payments`
- `customer-notifications`

Both functions are configured with `verify_jwt = false` because they validate the caller themselves: Stripe's webhook signature for Stripe events, Supabase user tokens for staff actions, and a separate shared secret for the scheduled reminder worker.

## 3. Configure Supabase Edge Function secrets

Set these in Supabase Edge Function secrets:

- `SUPABASE_URL`
- `SUPABASE_SERVICE_ROLE_KEY` (server-side only; never expose to the browser)
- `STRIPE_SECRET_KEY`
- `STRIPE_CONNECT_WEBHOOK_SECRET`
- `RESEND_API_KEY`
- `RESEND_FROM_EMAIL` (for example, `AutoIntel Billing <billing@autointel-ai.online>`)
- `AUTOMATION_SECRET` (long random secret for the daily reminder worker)
- `APP_BASE_URL` (for example, `https://autointel-ai.online`)

The verified sending domain must authorize the chosen From address in Resend.

## 4. Configure Stripe Connect webhook

Create a Connect webhook endpoint pointing to:

`https://<YOUR_SUPABASE_PROJECT_REF>.supabase.co/functions/v1/stripe-payments`

Subscribe to connected-account events:

- `checkout.session.completed`
- `checkout.session.async_payment_succeeded`

Store the endpoint signing secret as `STRIPE_CONNECT_WEBHOOK_SECRET`. Payment records are written only after the signature, connected account, invoice, amount, and paid status are verified.

## 5. Enable daily overdue reminders

Add these GitHub Actions repository secrets:

- `SUPABASE_CUSTOMER_NOTIFICATIONS_URL`: `https://<YOUR_SUPABASE_PROJECT_REF>.supabase.co/functions/v1/customer-notifications`
- `AUTOMATION_SECRET`: the same value configured in Supabase Edge Function secrets

The daily workflow runs at 13:00 UTC (8 AM Central during daylight time, 7 AM during standard time). It only emails active customers with a valid email address and an explicitly recorded billing-email opt-in. It avoids sending the same reminder stage more than once in a rolling seven-day window.

## 6. Test safely

Use Stripe test mode and a non-production Supabase project first:

1. Create a test customer with an email address.
2. Record explicit email permission in Collections & Payments → Email & receipts.
3. Complete Stripe Connect test onboarding.
4. Create an open receivable invoice linked to that customer.
5. Create a secure checkout link and complete a Stripe test payment.
6. Verify exactly one payment row, one paid payment link, and one receipt-delivery record.
7. Confirm the receipt arrives at the opted-in test email.
8. Run the daily reminder workflow manually against a test overdue invoice and verify one reminder event and one email.
9. Disable the customer's email permission and verify no further email is sent.

## Current limitations

- No production payments or customer emails are enabled by these code changes alone.
- Customers without explicit email permission receive no automatic receipt or reminder.
- SMS and phone reminders are not enabled.
- A failed receipt is logged for review; an automatic receipt retry control is not yet exposed in the UI.
- Customer portal balances recalculate from posted payments and applied adjustments. A browser return from checkout never marks an invoice paid.
- Daily reminder workflow requires the two GitHub Actions secrets above before it can run.
- Platform fees, marketplace commissions, refunds, and payout operations are not configured.


## Daily AutoIntel workflow scheduler

The Vercel scheduler is configured in the repository root `vercel.json` using the standard `crons` array. It calls `/api/cron/daily-workflows` daily at **13:00 UTC** (7:00 AM Central during standard time / 8:00 AM Central during daylight time).

Before enabling this scheduled endpoint in a Vercel environment:
1. Add a strong `CRON_SECRET` environment variable to the Vercel **Production** environment.
2. Add `SUPABASE_URL` (or `VITE_SUPABASE_URL`) and `SUPABASE_SERVICE_ROLE_KEY` (or `SUPABASE_SECRET_KEY`) as server-only environment variables.
3. Confirm the `run_autointel_daily_workflows` database RPC exists in the intended environment and has been reviewed.
4. Redeploy Production only after explicit release approval. Vercel Cron jobs run on Production deployments, not Preview deployments.

The endpoint rejects requests unless the `Authorization: Bearer <CRON_SECRET>` header matches the configured secret. Do not expose the secret to browser code or commit it to the repository.

## Reminder concurrency and retry behavior

The scheduled customer reminder worker claims each invoice/stage through
`claim_customer_overdue_reminder`. The database function serializes concurrent
claims for the same organization, invoice, and reminder stage, then rechecks
that the invoice is still open and overdue, has a positive balance, and belongs
to an active customer with recorded billing-email consent.

A successfully sent reminder suppresses another reminder for the same stage
for seven days. A queued claim suppresses overlapping workers for 30 minutes;
if a worker crashes before sending, a later run can reclaim the reminder after
that window. Failed sends are recorded as failed and can be attempted again by
a later scheduled run. Monitor failed events before enabling this workflow for
real customers.
