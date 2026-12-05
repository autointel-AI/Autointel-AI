# AutoIntel AI — Release Readiness Checklist

Last reviewed: 2026-12-05
Target branch: `feature/provider-adapter-foundation`
Release state: **NOT READY — fresh preview is ready; authenticated staging and release gates remain**
Production safety: **No production deployment, production database migration, or production provider/payment activation is authorized by this checklist.**

## Release gates

| Area | Current status | Evidence / next action |
|---|---|---|
| Source-control build | PASS | Trial onboarding app commit `2a07b29b3f25bcac51459e4aceaeb3a0a44ea73c` passed runs #1130 and #545. Latest RLS policy migration commit `1af6ce25de5d022adcf3b47955a109a5fb6b9207` passed run #1184 build verification, run #1185 PR build verification and run #563 build/test. The subsequent checklist-only commits do not change application code. |
| Automated test workflow | PASS | `AutoIntel build and test check` run #563, `AutoIntel build verification` run #1184 and PR validation run #1185 completed successfully on exact RLS-policy migration commit `1af6ce25de5d022adcf3b47955a109a5fb6b9207`. The complete Node test suite, application build, smoke tests, Vercel API TypeScript validation and all eight configured Edge Function type checks passed. |
| Vercel preview | READY — manual test pending | Exact app commit `2a07b29b3f25bcac51459e4aceaeb3a0a44ea73c` deployed successfully to the correct project `autointel-ai-r9ge` as Preview `https://autointel-ai-r9ge-rcgyhia79-auto-29e4.vercel.app`. The branch Preview environment points to development Supabase `nucesjqlrtejvotqyhch`. Manual sign-in and role journeys remain pending. Do not promote this Preview to Production. |
| Authenticated multi-role / branch RLS | BLOCKED — HELPER FIX APPLIED; LIVE IDENTITIES MISSING | Staging still has only one persistent Auth identity and no customer/branch fixtures. Both shared permission helpers deny callers without organization membership; helper-level SQL assertions passed. Active customer-portal exceptions were added to the relevant restrictive read gates without adding portal write policies. These are static/catalog checks only, not live multi-user RLS tests. Provision separate identities and branches through approved staging Auth workflows before release. |
| Customer portal isolation | BLOCKED — READ GATES CORRECTED; LIVE TEST PENDING | Portal self-select policies remain scoped to the matching organization/customer/user and `is_active=true`. Review found the new non-member-deny helper also blocked portal reads through restrictive customer, invoice, adjustment, payment-link and payment gates. Development migration `20261205115858_preserve_customer_portal_reads_after_membership_hardening` adds a narrowly matched active-portal exception to those gates; permissive write policies still require organization membership/permissions. Staging currently has zero customer, receivable-document or portal-access rows, so real active/revoked portal tests remain mandatory. |
| Supabase Auth hardening | BLOCKED — DASHBOARD SETTING REQUIRED | Leaked-password protection remains disabled. The available Supabase connector has no Auth configuration write action, so I cannot toggle this setting safely from the current tool connection. Enable “Prevent use of leaked passwords” in the development project's Auth settings under Email provider, then rerun the security advisor. Supabase documents this as available on Pro plan and above: https://supabase.com/docs/guides/auth/password-security#password-strength-and-leaked-password-protection. |
| Business-type onboarding compatibility | SCHEMA VERIFIED; AUTH TEST PENDING | On development project `nucesjqlrtejvotqyhch`, the onboarding select values match the database constraint for all six types: dealer, body shop, mechanic shop, rental company, fleet and towing company. The `trialing` status and subscription columns also match the deployed trial function. Authenticated signup for each type remains untested. |
| Development database security | PARTIAL — HARDENING APPLIED; RELEASE BLOCKED | Development migrations `20261205115503_deny_nonmember_org_permission_fallbacks`, `20261205115753_optimize_auction_rls_auth_initplans`, `20261205115858_preserve_customer_portal_reads_after_membership_hardening`, `20261205121157_consolidate_customer_and_ai_select_rls_policies`, `20261205121234_consolidate_customer_and_financial_transaction_policies`, `20261205121300_consolidate_organization_membership_select_policy`, `20261205121425_consolidate_vehicle_repair_rental_select_policies`, and `20261205121455_consolidate_ar_ap_select_access_policies` are applied and their SQL sources are committed under `supabase/migrations/`. The shared permission helpers deny non-members; five auction policies use `(select auth.uid())`; active customer-portal reads are explicitly allowed through matching restrictive gates while portal write policies remain membership/permission-gated. Sixteen duplicate-policy action findings were consolidated using equivalent OR predicates; the Supabase multiple-permissive-policy finding fell from 64 to 48. The five auth RLS init-plan findings remain cleared. The 124 unindexed-FK warnings were reviewed against staging table statistics: all affected tables currently have 0–1 estimated live rows and are very small, so no blanket indexes were added without workload evidence. The staging database has zero customer/receivable/portal rows, so real separate-user portal behavior remains untested. `billing_webhook_events` remains RLS-enabled and service-role-only. Security advisor still reports leaked-password protection disabled. |
| Vehicle / VIN experience | PARTIAL | Validate VIN scanning/entry, decoding, errors, history display and graceful provider-unavailable states in the exact preview. |
| CARFAX / AutoCheck / NMVTIS | BLOCKED for live reports | Provider contracts, approved API access, sandbox credentials and display/retention terms are not verified. Dealer website logins alone do not authorize platform API access. |
| RepairLink / parts providers | BLOCKED for live ordering | Confirm partner/API authorization, sandbox, pricing/fitment scope and order permissions. |
| Billing / Stripe / email | BLOCKED for live transactions | Follow `docs/BILLING_EMAIL_AND_STRIPE_SETUP.md` in a verified non-production project with Stripe test mode and Resend test recipient. Verify webhook signature, consent, checkout, receipt and reminder behavior. |
| 30-day free trial | IMPLEMENTED IN DEVELOPMENT; AUTHENTICATED JOURNEY PENDING | Deployed `create-workspace-with-trial` Edge Function v1 to development project `nucesjqlrtejvotqyhch` with JWT verification. Workspace onboarding now calls it; it validates the signed-in user and business type, creates the owner membership, starts a 30-day zero-price trial, activates all nine included module entitlements, then enables subscription enforcement. It compensates by deleting a partially created workspace if setup fails. Frontend change is in app commit `2a07b29b3f25bcac51459e4aceaeb3a0a44ea73c`; CI passed and exact Vercel Preview is READY. A real authenticated signup, trial expiry, upgrade and Stripe sandbox journey have not yet been exercised. Prices/catalog are development-only drafts; vendor entries remain quote-required. `billing-checkout` and `billing-portal` are not deployed. Do not announce general availability until end-to-end tests pass. |
| Core role workspaces | AUTOMATED CHECKS PASS; MANUAL TEST PENDING | Verify dealer, body-shop, mechanic, rental and towing navigation, shortcuts, permissions, mobile layouts and empty/error states with separate staging identities. |
| Customer-facing flows | MANUAL TEST PENDING | Verify customer invitation/login, report purchase link, estimate authorization, repair progress, invoice/payment link and logout/session expiry. |
| Mobile app / App Store | NOT SUBMISSION-READY | Current repository package manifest is a Vite/React web app and does not declare a native iOS packaging toolchain. App icon and store screenshots are design assets only; native iOS packaging, signing, privacy disclosures, support URL, review metadata and device testing remain to be completed. |
| Legal / operational launch materials | PENDING | Prepare privacy policy, terms, data retention/provider disclosures, support contact, onboarding guide, training deck and incident/support process. Verify all URLs and business details before submission. |

## Required staging test matrix

- [ ] Dealer owner and admin: inventory, VIN, vehicle reports, sales, finance and team administration.
- [ ] Body-shop owner and staff: photo intake, estimate review/edit, parts lookup, repair order, customer authorization and PDF output.
- [ ] Mechanic-shop owner and technician: service scheduling, technician assignment, repair order, parts and branch boundaries.
- [ ] Rental owner and staff: vehicle availability, agreements, check-out/check-in inspections, customer and billing workflows.
- [ ] Towing dispatcher and driver: dispatch, assignment, status updates, customer communication and job completion.
- [ ] Customer A and Customer B: verify each sees only their own portal records; verify revoked access is denied.
- [ ] Cross-organization and cross-branch negative tests for read, insert, update and delete.
- [ ] Invalid/expired token tests for every privileged Edge Function.
- [ ] Payment and email tests use sandbox/test credentials only.
- [ ] Keyboard, screen-reader labels, contrast, responsive layouts, loading, empty, offline and error states.

## Release sequence

1. Confirm the correct dedicated development Supabase project and reconcile migrations. **Done for current development work.**
2. Apply the 30-day trial migration and seed the development-only plan/module catalog. **Done; verify through authenticated signup.**
3. Provision synthetic test identities, organizations and branches in staging; complete authenticated security tests.
4. Complete provider and billing sandbox tests; keep unapproved providers disabled.
5. Obtain a fresh Vercel Preview for the exact release candidate. **Done: Preview for `2a07b29` is READY.**
6. Run manual role-by-role and customer journey tests on desktop and mobile.
7. Fix all release-blocking defects; rerun CI and security checks.
8. Build and test the native iOS app separately if App Store distribution is required; prepare Android packaging if desired.
9. Review release notes, support process, legal pages, monitoring and rollback plan.
10. Present the release candidate and evidence for explicit owner approval.
11. Only after approval, schedule production migrations, deployment and provider/payment activation as separate controlled steps.

## Production protection

Until explicit release approval:
- Do not merge this feature branch into the production branch.
- Do not promote or deploy a production Vercel build.
- Do not apply feature migrations to the production Supabase project.
- Do not enable live payment, email, report-purchase or provider API traffic.
- Do not claim a feature is live based solely on source code, UI labels or a successful CI build.
