# AutoIntel QA Readiness Checklist

## Automated checks

The repository uses Node's built-in test runner for lightweight smoke checks:
- Vercel cron configuration format and route.
- Cron endpoint secret guard before privileged database client creation.
- AI assistant bearer authentication and organization membership checks.
- Vehicle Lifecycle navigation registration.
- Presence of the required collision, customer portal, payment, and supplier migrations.

These are source-level smoke checks. They do not replace browser-based end-to-end testing, multi-tenant RLS tests, or a live payment test.

## Current environment findings (read-only review)

- The latest Vercel Preview could not be created during this QA pass because the Vercel deployment API returned `api-deployments-free-per-day` (over 100 deployments in the 24-hour period).
- The most recent Vercel build failure before the cron fix was caused by the legacy `schedules` configuration and an unsupported experimental trigger declaration. The root configuration was changed to the standard `crons` array.
- The Vercel project currently exposes only the public Supabase URL and publishable key in its environment-variable listing. The daily workflow requires server-only `CRON_SECRET`, `SUPABASE_URL` (or `VITE_SUPABASE_URL`), and `SUPABASE_SERVICE_ROLE_KEY` (or `SUPABASE_SECRET_KEY`). The missing server-side values must be configured by the project owner before the cron can run.
- Supabase project `Autointel AI` is healthy. Its migration history currently ends at `20261202164407`. The 12 later feature migrations from `20261202180000` through `20261202241000` are not applied.
- Live schema inspection confirmed that the current database does not yet contain `customer_repair_updates`, `parts_supplier_quotes`, or `supplier_provider_requests`; collision-claim, supplement, branch, and final-invoice columns/RPC are also not present.
- The deployed Supabase Edge Function list does not yet include `stripe-payments` or `customer-notifications`.
- Supabase security advisors report leaked-password protection disabled and one RLS-enabled service-only table with no policies. Performance advisors report unindexed foreign keys and overlapping permissive policies; review before scaling.
- Vercel's latest production deployment is from `feature/supabase-auth`, not the current development branch. It is older than the current feature work.
- `autointel-ai.online` and `prestigeaf.com` are both attached to the same Vercel project. Confirm this is intentional before changing domain assignments.

## Required release test plan

1. Create a dedicated staging Supabase project or explicitly identify the intended development project.
2. Reconcile migration history and apply the reviewed feature migrations to staging only.
3. Deploy the required Edge Functions and configure staging-only secrets.
4. Create a Vercel Preview for the exact reviewed commit once the deployment quota resets.
5. Test login, password recovery, invitations, role permissions, branch isolation, and cross-organization isolation.
6. Test vehicle creation, VIN decoding, vehicle lifecycle links, inspections/photos, repair orders, estimates, collision claims, supplements, and invoice conversion.
7. Test parts receiving, stock movement, quote capture, supplier comparison, and manager PO approval.
8. Test rental/tow workflows, customer portal access, email consent, reminders, Stripe Connect test payments, webhook idempotency, and receipts.
9. Test AI context grounding, role-specific data access, usage limits, and approval boundaries.
10. Run security and performance checks, then require owner approval before production release.

## Production safety

No production migrations, Edge Function deployments, secret changes, domain changes, PR merge, or production deployment were performed during this QA pass.

## Founding-owner access and isolated preview

- The Prestige Automotive founding-owner workspace is flagged with `organizations.is_founding_owner=true`.
- Founding-owner access bypasses the 30-day trial/subscription gate for first-party AutoIntel platform modules and service add-ons, including AI Copilot Advanced.
- Third-party software integrations remain subject to vendor licensing, credentials, and fees; founding-owner status does not grant vendor data rights.
- The web app, Subscription Center, and AI Copilot API must all honor the same founding-owner rule.
- The `release-prep/founding-owner-access` Vercel Preview is explicitly overridden to use the designated AutoIntel development Supabase project `iseyjqytytbsdzshsqpz` only. The separate personal project `nucesjqlrtejvotqyhch` must not be used or modified. Do not test this branch against the global production environment.
- Required manual verification: sign in with the Prestige Automotive development owner account, confirm first-party modules remain accessible, and submit an AI Copilot business-overview prompt. Do not simulate trial expiry by changing the live development owner's subscription dates.

## 2026-12-06 release verification update

### Completed in development
- GitHub Actions run `47634523066` passed the production build, application smoke tests, Vercel API TypeScript bundle check, and Deno checks for all 12 deployed Supabase Edge Functions.
- Added source-controlled copies of billing checkout, billing portal, billing webhook, and supplier-provider-connections Edge Functions; CI now type-checks all 12 deployed functions.
- Billing checkout, billing portal, and billing webhook now use an explicit `STRIPE_MODE` setting. It defaults to `test`; a production deployment must deliberately set `STRIPE_MODE=live` and provide matching live credentials and the matching webhook signing secret.
- Deployed those three updated billing functions to the development Supabase project only. Production Supabase and production Vercel deployments were not changed.
- Applied migration `restrict_vehicle_branch_permission_bypass` to development only. Restrictive policies now require both vehicle/sales permissions and branch access for vehicles, reports, appraisals, and deal records; linked customer portal vehicle reads remain read-only.
- Transactional RLS checks passed for owner access, staff with vehicle permission, staff without vehicle permission, staff assigned to a branch, staff without branch assignment, and anonymous denial. All temporary role, permission, branch, and vehicle changes were rolled back.
- Verified the development workspace returned to owner role, with no test branches or branch memberships left behind.

### Remaining release blockers
- Supabase Auth leaked-password protection is still disabled. Enable it in the development project's Auth password-security settings and re-run the security advisor before release. This setting cannot be changed using the connected Supabase project/database actions currently available.
- A fresh Vercel Preview for the current release-prep commit is available after the preview-only Supabase environment override was corrected to `iseyjqytytbsdzshsqpz`; authenticated browser tests still need to be completed.
- Real authenticated UI/API tests still require a fresh Preview and valid development test accounts for dealer, body shop, mechanic, rental, towing, employees, and customer portal roles. The current development database contains only one owner workspace (named `Prestige Auto Finance`, type `dealer`), so separate business-type identities have not been verified end-to-end.
- Stripe checkout, customer portal, webhook signature handling, refunds, Resend delivery, and vendor integrations still require sandbox credentials and end-to-end requests. CI type-checking is not a substitute for live sandbox tests.
- Reconcile the remote Supabase migration history with the repository's source-controlled migrations/baseline so a clean production project can be recreated deterministically.
- iOS packaging, TestFlight, App Store metadata, privacy disclosures, and final mobile-device testing remain outstanding.

Keep PR #12 draft and unmerged. Keep Production deployments and Production Supabase untouched until every release blocker is closed.
