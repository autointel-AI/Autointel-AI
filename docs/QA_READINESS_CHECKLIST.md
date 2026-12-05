# AutoIntel QA Readiness Checklist

Updated 2026-12-04 local time. This document separates verified development/staging work from items that still need real authenticated sessions, external credentials or a new Vercel preview deployment.

## Verified on the development branch

- Latest checked code commit before the current branch RLS fix: `01fbab87f3c83353b28f8f1fafadcf8839b78aed`; current branch now also includes migration `20261204200000_fix_ar_ap_branch_visibility.sql`.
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
- Staging Edge Functions are ACTIVE: supplier-provider-connections v2, stripe-payments v8, customer-notifications v9, parts-inventory v9, organization-employees v12, autointel-ai-assistant v2, collision-damage-assessment v4 and vehicle-website-feed v4.
- Rollback-only authenticated RLS simulation: temporary staff role with finance/vehicle permissions and assignment to one of two temporary branches saw 1 assigned-branch vehicle and 1 assigned-branch invoice, 0 unassigned-branch vehicles, and 0 vehicles in a second organization. All temporary fixtures and role changes were rolled back. This verifies selected RLS paths but is not a separate-user browser test.
- A rollback-only database test confirmed an authenticated client cannot mark a credit-note adjustment as applied directly. The status remained pending and the temporary invoice/adjustment records were rolled back.
- Staging currently has one owner membership and zero organization branches. This is not enough to prove branch-manager or multi-employee isolation.
- Vercel preview-only `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY` values are now configured for `feature/provider-adapter-foundation` on the `autointel-ai` and `autointel-ai-r9ge` projects. They point to staging only; production environment variables were not changed.

## Outstanding release blockers

- **Fresh Vercel preview:** the Vercel API rejected a new preview deployment with HTTP 402 because the team exceeded 100 deployments in 24 hours (retry window 24 hours). The currently available preview is stale and was built before the branch-specific staging environment variables were added. It cannot validate login until a new preview build is created after the quota resets or the team resolves its deployment limit.
- **Authenticated browser tests:** sign-up, email confirmation, sign-in/out, password recovery, invitations, role switching, customer portal access and every workspace tab still need end-to-end testing with real staging sessions.
- **Tenant and branch isolation:** full separate-user testing is still outstanding. Current rollback-only tests cover a simulated staff identity and temporary branch/organization fixtures; provision separate staging Auth identities and persistent test branches to verify owner, admin, branch manager, staff, technician, customer and unrelated-user access through real sessions.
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


## Latest staging security retest (2026-12-04)

- Found and fixed the AR/AP branch SELECT policy omission that prevented assigned branch staff from seeing their own invoices. Migration `20261204200000_fix_ar_ap_branch_visibility.sql` is committed on the development branch and applied to staging only.
- Authenticated transaction tests passed: assigned branch access true, unassigned branch access false, 1 of 2 branch vehicles visible, 0 second-organization vehicles visible, and 1 of 2 finance documents visible. A separate update test changed 1 assigned-branch vehicle and 0 unassigned-branch vehicles.
- Finance child tables remain owner/admin SELECT-scoped; simulated staff saw zero adjustment, vendor approval, and reminder-event rows. No access was broadened without a product decision.
- The temporary role, branches, and records were all rolled back. The staging project still has only one persistent Auth user and no persistent branches.
- Latest GitHub Actions run on commit `01fbab87f3c83353b28f8f1fafadcf8839b78aed` passed 78/78 Node tests and all application build, smoke, Vercel API TypeScript, and Deno Edge Function checks. The new migration commit still requires its own CI run.
- Fresh Vercel preview lookup for `01fbab87f3c83353b28f8f1fafadcf8839b78aed` returned no deployment. Vercel preview/browser verification remains blocked.
- Staging security advisor still reports leaked-password protection disabled. The available Supabase project tools do not expose the Auth security-settings mutation; this remains a staging owner action before release.


## Finance performance and preview capacity follow-up

- Applied and verified 12 indexes for high-value finance document/payment/branch relationships. Supabase's unindexed-FK advisor count fell from 136 to 124; remaining warnings are not blanket-indexed because indexes must match actual query paths and add write overhead.
- The Vercel team is on the Hobby plan with four Git-linked projects connected to the same repository. The latest branch commit has no preview deployment because the team hit the deployment build-rate limit. Project links and production settings were left unchanged.
