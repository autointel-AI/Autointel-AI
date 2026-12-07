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
- The designated AutoIntel development Supabase project is `iseyjqytytbsdzshsqpz`. Its migration history was extended through `20261207182504` during the 2026-12-07 continuation. The historical migration baseline still needs full reconciliation; do not assume every source migration has been applied.
- Live schema inspection confirmed that the current database does not yet contain `customer_repair_updates`, `parts_supplier_quotes`, or `supplier_provider_requests`; collision-claim, supplement, branch, and final-invoice columns/RPC are also not present.
- The designated development project currently has 10 active Edge Functions, including `stripe-payments`, `customer-notifications`, `organization-employees`, `parts-inventory`, `autointel-ai-assistant`, and `create-workspace-with-trial`.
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

- The Prestige Auto Finance Inc founding-owner workspace is flagged with `organizations.is_founding_owner=true`.
- Founding-owner access bypasses the 30-day trial/subscription gate for first-party AutoIntel platform modules and service add-ons, including AI Copilot Advanced.
- Third-party software integrations remain subject to vendor licensing, credentials, and fees; founding-owner status does not grant vendor data rights.
- The web app, Subscription Center, and AI Copilot API must all honor the same founding-owner rule.
- The `release-prep/founding-owner-access` Vercel Preview is explicitly overridden to use the designated AutoIntel development Supabase project `iseyjqytytbsdzshsqpz` only. The separate personal project `nucesjqlrtejvotqyhch` must not be used or modified. Do not test this branch against the global production environment.
- Required manual verification: sign in with the Prestige Auto Finance Inc development owner account, confirm first-party modules remain accessible, and submit an AI Copilot business-overview prompt. Do not simulate trial expiry by changing the live development owner's subscription dates.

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
- Real authenticated UI/API tests still require a fresh Preview and valid development test accounts for dealer, body shop, mechanic, rental, towing, employees, and customer portal roles. The current development database contains only one owner workspace (named `Prestige Auto Finance Inc`, type `dealer`), so separate business-type identities have not been verified end-to-end.
- Stripe checkout, customer portal, webhook signature handling, refunds, Resend delivery, and vendor integrations still require sandbox credentials and end-to-end requests. CI type-checking is not a substitute for live sandbox tests.
- Reconcile the remote Supabase migration history with the repository's source-controlled migrations/baseline so a clean production project can be recreated deterministically.
- iOS packaging, TestFlight, App Store metadata, privacy disclosures, and final mobile-device testing remain outstanding.

Keep PR #12 draft and unmerged. Keep Production deployments and Production Supabase untouched until every release blocker is closed.

## 2026-12-07 continuation — development recovery and RLS verification

### Completed in the designated AutoIntel development project only
- Corrected the branch-scoped Vercel Preview environment variables to use https://iseyjqytytbsdzshsqpz.supabase.co and that project's public publishable key. The separate personal project nucesjqlrtejvotqyhch was not modified.
- Updated the web app so accounts with multiple organization memberships must choose a company. Switching workspaces clears the previous workspace's data before loading the next one.
- Corrected browser CORS/preflight handling and internal bearer-session validation for organization-employees, parts-inventory, and autointel-ai-assistant; deployed versions 4, 2, and 3 respectively with gateway JWT verification disabled only because each handler validates the bearer session itself.
- Deployed the previously missing create-workspace-with-trial Edge Function (version 1) with the same internal bearer-session validation. The 30-day trial setup remains server-managed.
- Applied and source-aligned eight development migrations: employee job titles, employee permission profiles, branch-manager capability/RPC boundary, admin branch assignment management, employee branch scope, vehicle-child branch scope, and restrictive vehicle/appraisal/deal/report guards.
- Transactional RLS checks passed against the designated project: owner can read the vehicle; a staff identity with the vehicle permission and an assigned branch can read it; the same staff identity without the branch assignment sees zero rows; and a staff identity with the vehicle permission disabled sees zero rows. All temporary membership, branch, vehicle, and permission changes were rolled back.
- Verified the original owner membership remains owner with job title Owner, one permission profile, and no temporary branch or branch-membership rows.
- GitHub Actions run 1478 passed the Vite production build, application smoke tests, Vercel API TypeScript validation, and all 12 source-controlled Edge Function type checks. A later run exposed stale test paths after migration-file version alignment; those paths were corrected and a fresh run is required before marking the latest commit green.
- Vercel Preview for the runtime changes is READY at commit fb568dc3c917fb6ee796a921d1c1fb2ca887c346: https://autointel-ai-r9ge-4krwau0lu-auto-29e4.vercel.app. It remains team-SSO protected. The latest migration/test-only commits need a final CI/preview refresh.

### Remaining release blockers
- Full historical migration reconciliation remains outstanding. Some feature schema is still absent in the designated development database, including collision damage/photo, service appointment/event, parts supplier quote, and customer repair-progress structures. Do not claim those workflows are end-to-end ready until their prerequisite migrations are reconciled and applied in dependency order.
- Supabase Auth leaked-password protection remains disabled.
- Supabase advisors currently report 22 overlapping permissive-policy warnings and 121 unindexed foreign-key warnings. Review and resolve before production scale; one RLS-enabled service-only trial-claims table intentionally has no client policies.
- Authenticated browser testing with dedicated dealer, body shop, mechanic, rental, towing, employee, and customer accounts is still outstanding.
- CARFAX, AutoCheck, NMVTIS, RepairLink, auction, Stripe, and email provider workflows require authorized credentials and sandbox/live integration tests. No provider data access is implied by UI placeholders.
- iOS/Android packaging, TestFlight/App Store requirements, privacy disclosures, and device testing remain.
- Keep PR #12 draft and unmerged. Production Supabase and production Vercel remain untouched.

## 2026-12-07 latest release QA checkpoint

### Corrections completed in development
- Added `organizations.is_founding_owner` through `20261207193812_add_founding_owner_access.sql`. The field defaults false and a database trigger blocks authenticated clients from self-assigning or changing the entitlement. Verified exactly one workspace is flagged: **Prestige Auto Finance Inc**. The other two Prestige organization records remain unflagged. Subscription enforcement is enabled for all three workspaces; the founding owner bypasses the trial/subscription gate through the protected flag, while non-founders do not. A test transaction also verified the first-owner-membership trigger enables subscription enforcement for a normal new workspace while leaving `is_founding_owner=false`.
- Added `public.user_preferences` through `20261207193203_create_user_preferences.sql`. Verified own-row SELECT/INSERT/UPDATE RLS, anon SELECT denied, and cross-user update blocked. Test data was rolled back.
- Added `public.dealer_provider_connections` through `20261207193506_create_dealer_provider_connections.sql`. Verified organization-scoped reads, owner/admin-only request writes, staff write denial, cross-organization read isolation, and client-side attempts to mark a provider `connected` denied. Test data was rolled back.
- Corrected the Vercel Preview environment overrides for `release-prep/founding-owner-access`, `mobile-app-foundation`, `feature/customer-vendor-integration-center`, and `feature/globalization-foundation` so their Preview builds target the designated development Supabase project `iseyjqytytbsdzshsqpz`. Production environment variables were not changed.
- Updated owner naming in the Vendor Integration Center documentation and PR descriptions to **Prestige Auto Finance Inc**.
- Added Android Capacitor dependency, Android debug build workflow, Android scanner module readiness check, and iOS/Android physical-device acceptance checklist on the mobile feature branch.

### Local source validation
These are local checks on the named feature branches, not authenticated browser tests or GitHub-hosted native build results:
- `release-prep/founding-owner-access`: 38/38 tests passed; Vite build passed; npm audit high threshold reported 0 vulnerabilities.
- `feature/customer-vendor-integration-center`: 35/35 tests passed; Vite build passed; npm audit high threshold reported 0 vulnerabilities.
- `feature/globalization-foundation`: 48/48 tests passed; Vite build passed; npm audit high threshold reported 0 vulnerabilities.
- `mobile-app-foundation`: 35/35 tests passed; Vite build passed; npm audit high threshold reported 0 vulnerabilities.
- Headless Chromium smoke test on the mobile feature branch rendered the sign-in screen, confirmed the expected Supabase Auth invalid-credentials response using a reserved `.invalid` test address, and rendered all six supported business-type options on signup. No browser page/console errors. This does not validate a successful authenticated login or business dashboard.

### Current blockers — do not approve production
- GitHub Actions iOS and Android workflow attempts ended in `startup_failure` before any job ran. A local Android native build has since passed on the current mobile feature branch: Capacitor synced the camera and ML Kit plugins, Gradle `assembleDebug` succeeded, and the 29 MB debug APK was verified to bundle only the designated development Supabase host. This is an unsigned debug artifact, not a device test or store build. The older iOS run passed on an earlier commit only; a current-head iOS Simulator build remains unverified.
- Vercel returned HTTP 402 `api-deployments-free-per-day` after more than 100 deployments in the 24-hour period. A new Preview for the latest feature commits could not be created; the existing Preview is older than the current branch heads. Vercel reported a 24-hour retry window. Do not bypass this by changing billing or targeting production.
- Existing Vercel Preview deployment `dpl_1CSebWdACF4B4pqzSJwnX1t5F4CM` is READY at commit `d55c98d`; its root returns HTTP 200 and Vercel reported no runtime-error clusters in the last 24 hours. This Preview is older than the latest source/database corrections and does not count as current-head end-to-end validation. It remains team-SSO protected.
- Supabase Auth leaked-password protection remains disabled. The connected Supabase project actions available here cannot change that Auth dashboard setting.
- The Supabase advisor still reports 22 overlapping permissive-policy warnings and 121 unindexed foreign-key warnings. These need a table-by-table review; do not remove policies or add indexes blindly.
- Only one development owner membership is present. Dedicated test identities for dealer, body shop, mechanic, rental, towing, employee, and customer roles have not been created or authenticated end-to-end.
- Physical iPhone and Android camera/VIN tests, app signing, TestFlight, Play internal testing, store privacy disclosures, and store review are not complete.
- CARFAX, AutoCheck, NMVTIS, RepairLink, auctions, Stripe, and email delivery still need provider credentials and real sandbox handshakes. The vendor table tracks onboarding requests only; it does not connect provider APIs or prove vendor data access.
- Full historical migration reconciliation is still required before a clean production database can be reproduced. The latest feature migrations are source-controlled and applied to development, but not all historical feature schemas are present or verified.
- GitHub currently reports PR #12 and PR #15 as not mergeable; PR #14 and PR #16 are mergeable but remain draft. Resolve/reconcile the branch history and integrate the PRs in dependency order before release. No PR has been merged.

### Production safety
Production Supabase schema/data, production Vercel deployment, live payment settings, and public domains remain unchanged. PRs #12, #14, #15, and #16 remain draft/unmerged. No App Store or Play Store submission has been made. Production launch remains **not approved** until every blocker above has evidence of a successful correction and re-test.
