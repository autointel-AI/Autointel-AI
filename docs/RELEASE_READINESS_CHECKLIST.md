# AutoIntel AI — Release Readiness Checklist

Last reviewed: 2026-12-05
Target branch: `feature/provider-adapter-foundation`
Release state: **NOT READY — fresh preview is ready; authenticated staging and release gates remain**
Production safety: **No production deployment, production database migration, or production provider/payment activation is authorized by this checklist.**

## Release gates

| Area | Current status | Evidence / next action |
|---|---|---|
| Source-control build | PASS | Trial onboarding app commit `2a07b29b3f25bcac51459e4aceaeb3a0a44ea73c` passed runs #1130 and #545. Tenant permission hardening migration commit `a2c92f16a95f71ee283af738e0ee4b99210b1580` also passed both workflows: run #1139 build verification and run #548 build/test. The later checklist-only commit does not change application code. |
| Automated test workflow | PASS | `AutoIntel build and test check` run #548 and `AutoIntel build verification` run #1139 completed successfully on exact tenant-hardening commit `a2c92f16a95f71ee283af738e0ee4b99210b1580`; earlier app commit checks #545 and #1130 also passed. |
| Vercel preview | READY — manual test pending | Exact app commit `2a07b29b3f25bcac51459e4aceaeb3a0a44ea73c` deployed successfully to the correct project `autointel-ai-r9ge` as Preview `https://autointel-ai-r9ge-rcgyhia79-auto-29e4.vercel.app`. The branch Preview environment points to development Supabase `nucesjqlrtejvotqyhch`. Manual sign-in and role journeys remain pending. Do not promote this Preview to Production. |
| Authenticated multi-role / branch RLS | BLOCKED — HELPER FIX APPLIED | Staging plan records only one Auth user, one membership, zero branches, zero branch memberships and zero customers. The non-member fallback in both shared permission helpers has been removed and helper-level SQL assertions pass. Static checks are not a substitute for live RLS tests. Provision synthetic identities and two branches through approved staging Auth workflows, then test cross-org, cross-branch, employee-permission and portal isolation. |
| Customer portal isolation | BLOCKED — POLICY REVIEWED | Nine portal self-select policies are scoped to a matching organization/customer/user row with `is_active=true`. The shared helper change does not remove those direct portal paths. Requires separate synthetic customer identities and active/revoked portal-access tests in staging. |
| Supabase Auth hardening | BLOCKED — DASHBOARD SETTING REQUIRED | Leaked-password protection remains disabled. The available Supabase connector has no Auth configuration write action, so I cannot toggle this setting safely from the current tool connection. Enable “Prevent use of leaked passwords” in the development project's Auth settings under Email provider, then rerun the security advisor. Supabase documents this as available on Pro plan and above: https://supabase.com/docs/guides/auth/password-security#password-strength-and-leaked-password-protection. |
| Business-type onboarding compatibility | SCHEMA VERIFIED; AUTH TEST PENDING | On development project `nucesjqlrtejvotqyhch`, the onboarding select values match the database constraint for all six types: dealer, body shop, mechanic shop, rental company, fleet and towing company. The `trialing` status and subscription columns also match the deployed trial function. Authenticated signup for each type remains untested. |
| Development database security | PARTIAL — RELEASE BLOCKED | Applied development migration `20261205115503_deny_nonmember_org_permission_fallbacks` and committed its source as `supabase/migrations/20261205115503_deny_nonmember_org_permission_fallbacks.sql` (commit `a2c92f16a95f71ee283af738e0ee4b99210b1580`). Both `private.has_org_permission` and `private.has_org_branch_access` now return false when the caller has no membership; SQL assertions passed for a non-member denial and existing owner access. Nine customer-portal self-select policies remain based on a matching active `customer_portal_access` record and were not changed. `billing_webhook_events` has RLS enabled and grants only to `postgres` and `service_role`, so the no-policy advisor finding is consistent with its service-only design. This is helper-level verification, not full RLS simulation: cross-organization, branch, employee-permission and active/revoked customer-portal tests still require synthetic authenticated identities. Security advisor still reports leaked-password protection disabled. Performance advisor reports 64 multiple-permissive-policy findings and 5 auth init-plan findings; earlier review also recorded 124 unindexed foreign keys. |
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
