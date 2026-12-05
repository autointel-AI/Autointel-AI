# AutoIntel QA Readiness Checklist

Updated 2026-12-04 local time. This document separates verified development/staging work from items that still need real authenticated sessions, external credentials or a new Vercel preview deployment.

## Verified on the development branch

- Latest checked code commit: `73dd91a24a7d71d5b77b9263ccce5c4a09df0677`.
- GitHub Actions: **78/78 Node tests passed**. The Vite production build, application smoke tests, Vercel API TypeScript validation and all listed Deno Edge Function checks passed.
- Supplier connection endpoint returns HTTP 400 for malformed JSON, uses a typed request payload and permits the AutoIntel-owned HTTPS branch-preview hostname pattern.
- Stripe payments, customer notifications and parts inventory CORS allowlists support the AutoIntel branch-preview hostname pattern.
- Vendor approval UI now handles the one-record-per-document lifecycle correctly; a rejected vendor bill is not offered a request button that would fail against the unique constraint.
- Recurring vendor bill retries use a stable schedule-and-period reference. If a prior attempt created the bill but failed to advance the schedule, retry detects the existing bill and advances the schedule instead of creating a second bill.
- Collections adjustment review now requires a different owner/admin from the requester. Credit notes are balance-checked and posted only after approval. Stripe reversals require a verified Stripe Checkout session, matching organization/invoice/payment-link metadata, an exact amount check and a Stripe idempotency key. Non-Stripe reversals fail closed.
- These changes are committed on `feature/provider-adapter-foundation`.

## Staging verification

- Staging Supabase project: `nucesjqlrtejvotqyhch` (ACTIVE_HEALTHY). Production Supabase project `iseyjqytytbsdzshsqpz` was not modified.
- Staging migration history includes supplier connection management, tenant-consistent supplier events and the Vault credential lifecycle migration.
- Supabase Vault is installed. The `supplier_provider_store_credential` RPC exists; execution is denied to `anon` and `authenticated`, and granted to `service_role` only.
- Staging Edge Functions are ACTIVE: supplier-provider-connections v2, stripe-payments v8, customer-notifications v7, parts-inventory v9, organization-employees v12, autointel-ai-assistant v2, collision-damage-assessment v4 and vehicle-website-feed v4.
- Read-only RLS simulation: the existing staging owner sees their organization and vehicle; an unrelated synthetic user sees zero organizations and zero vehicles.
- A rollback-only database test confirmed an authenticated client cannot mark a credit-note adjustment as applied directly. The status remained pending and the temporary invoice/adjustment records were rolled back.
- Staging currently has one owner membership and zero organization branches. This is not enough to prove branch-manager or multi-employee isolation.
- Vercel preview-only `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY` values are now configured for `feature/provider-adapter-foundation` on the `autointel-ai` and `autointel-ai-r9ge` projects. They point to staging only; production environment variables were not changed.

## Outstanding release blockers

- **Fresh Vercel preview:** the Vercel API rejected a new preview deployment with HTTP 402 because the team exceeded 100 deployments in 24 hours (retry window 24 hours). The currently available preview is stale and was built before the branch-specific staging environment variables were added. It cannot validate login until a new preview build is created after the quota resets or the team resolves its deployment limit.
- **Authenticated browser tests:** sign-up, email confirmation, sign-in/out, password recovery, invitations, role switching, customer portal access and every workspace tab still need end-to-end testing with real staging sessions.
- **Tenant and branch isolation:** create separate synthetic staging identities and at least two test organizations plus branches; test owner, admin, branch manager, staff, technician, customer and unrelated-user access. Do not create test identities or business records in production.
- **Supplier providers:** adapters intentionally remain disabled until each partner grants API/commercial permission and supplies sandbox credentials. RepairLink, PartsTech and Nexpart still need provider contract tests for authentication, search, fitment, quote expiry, rate limits, order idempotency and approved test orders. CARFAX, AutoCheck and MVITS also require their own authorized access; no live reports should be claimed yet.
- **Stripe:** the staging refund approval path is deployed, but no actual Stripe test refund was executed. Verify the staging Stripe Connect account, `STRIPE_SECRET_KEY`, webhook signing secret, and test checkout/refund lifecycle before relying on refunds. Manual/non-Stripe payments cannot be reversed automatically.
- **Email and reminders:** Resend domain verification is not proof that the staging `RESEND_API_KEY` and sender configuration work. The notification function's automated overdue-reminder path requires `AUTOMATION_SECRET`. The Vercel daily workflow route requires `CRON_SECRET` plus a server-side Supabase service-role key; those server-side values are not present in the inspected Vercel project environment list. No customer email was sent in this QA pass.
- **Recurring vendor bills:** manual generation and safe sequential retry are implemented. Automatic daily generation is not scheduled yet. The existing daily database workflow only processes follow-up schedules and overdue business tasks; it does not yet generate recurring vendor bills or invoice reminders.
- **Platform administrator allowlist:** confirm the staging Edge Function secret `SUPPLIER_PLATFORM_ADMIN_USER_IDS` contains the authorized platform administrator before exercising supplier lifecycle transitions or credential provisioning.
- **AI services:** confirm the staging AI Gateway key and run authenticated, role-scoped assistant and collision-assessment tests. Do not assume model responses are live until this is verified.
- **Auth security:** Supabase reports leaked-password protection disabled. Enable it in staging and verify sign-in/password behavior before production.
- **Database performance:** current staging advisors report five auth RLS init-plan findings and 64 multiple-permissive-policy findings. Review policy semantics before consolidating; permissive policies are OR-combined, so blindly merging them could change access.

## Required end-to-end acceptance tests

1. Authenticate each role and verify tenant/branch access boundaries.
2. Dealer: vehicle creation, VIN decode, recall lookup, inventory, appraisal, listings, photos and customer report purchase.
3. Body shop: damage photos, AI assessment, preliminary estimate, parts alternatives, labor/tax calculation, review and PDF output.
4. Mechanic/service: appointment scheduling, bay/technician assignment, inspections/photos, repair orders, parts usage and service history.
5. Parts: catalog search, dealer part numbers, quote comparison, purchase-order approval, receiving and stock movements.
6. Rental/towing: availability, reservations, contracts, check-in/out, damage, dispatch and billing.
7. Collections: statements, overdue reminders, email consent, vendor approvals, recurring bills, Stripe test checkout, webhook idempotency, receipts, credit notes and Stripe test refunds.
8. Customer portal: only the linked customer's own appointments, estimates, invoices, repair progress and payment links.
9. AI: role-scoped context, usage limits, safe failure when keys are missing, and human approval before external actions.
10. Run CI and Supabase security/performance checks on the exact release commit.

## Production safety

No production migrations, Edge Function deployments, secret changes, domain changes, PR merge or production deployment were performed. Staging-only Supabase migrations, Edge Function deployments and preview-only Vercel environment variables were applied. Do not promote the preview or invite real customers until all authentication, tenant-isolation, payment, backup/recovery and workflow gates pass and the owner explicitly approves release.
