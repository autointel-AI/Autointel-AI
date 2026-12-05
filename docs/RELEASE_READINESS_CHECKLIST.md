# AutoIntel AI — Release Readiness Checklist

Last reviewed: 2026-12-05
Target branch: `feature/provider-adapter-foundation`
Release state: **NOT READY — staging verification and deployment access remain blocked**
Production safety: **No production deployment, production database migration, or production provider/payment activation is authorized by this checklist.**

## Release gates

| Area | Current status | Evidence / next action |
|---|---|---|
| Source-control build | PASS | Latest application-code commit: `c7bab3f89c86bd88ac7c3f97c31bc83703982b07`; later changes have been release-readiness documentation only. Both GitHub Actions workflows passed on documentation-only commit `58dce0800e39cb729a9e54b6f2719c9c99dcb891` (run #1119 build verification and #541 build/test). |
| Automated test workflow | PASS | Latest `AutoIntel build and test check` completed successfully. Review test coverage and retain the run as release evidence. |
| Vercel preview | BLOCKED | The READY Preview on project `autointel-ai-mgqr` has no configured environment variables and is not valid for app testing. The correct project is `autointel-ai-r9ge`; its `feature/provider-adapter-foundation` Preview environment variables point to confirmed development Supabase project `nucesjqlrtejvotqyhch`, but its newest READY deployment is stale at commit `01a8056b9f2a011457642046d4d2b8a38e991cd9`. A fresh Preview for current app code is blocked by the team's Vercel build-rate limit. Manual sign-in and role journeys remain pending. |
| Authenticated multi-role / branch RLS | BLOCKED | Staging plan records only one Auth user, one membership, zero branches, zero branch memberships and zero customers. Provision synthetic identities and two branches through approved staging Auth workflows, then run the complete matrix. |
| Customer portal isolation | BLOCKED | Requires separate synthetic customer identities and active/revoked portal-access tests in staging. |
| Supabase Auth hardening | BLOCKED | Leaked-password protection was reported disabled in the reviewed staging security plan. Enable and verify before release. |
| Business-type onboarding compatibility | REVIEW REQUIRED | Verify the target staging schema has the organization types and constraints required by dealer, body shop, mechanic shop, rental, fleet and towing onboarding. Do not assume the connected Supabase project is development. |
| Development database security | PARTIAL | Confirmed development project `nucesjqlrtejvotqyhch`. `billing_webhook_events` has RLS enabled and grants only to `service_role`/`postgres`, as intended. Supabase Auth leaked-password protection remains disabled; the available project tools cannot change that Auth Dashboard setting. Performance advisor reports 124 unindexed foreign keys for review. No separate test branches, branch memberships or customer identities are provisioned yet. |
| Vehicle / VIN experience | PARTIAL | Validate VIN scanning/entry, decoding, errors, history display and graceful provider-unavailable states in the exact preview. |
| CARFAX / AutoCheck / NMVTIS | BLOCKED for live reports | Provider contracts, approved API access, sandbox credentials and display/retention terms are not verified. Dealer website logins alone do not authorize platform API access. |
| RepairLink / parts providers | BLOCKED for live ordering | Confirm partner/API authorization, sandbox, pricing/fitment scope and order permissions. |
| Billing / Stripe / email | BLOCKED for live transactions | Follow `docs/BILLING_EMAIL_AND_STRIPE_SETUP.md` in a verified non-production project with Stripe test mode and Resend test recipient. Verify webhook signature, consent, checkout, receipt and reminder behavior. |
| 30-day free trial | CATALOG SEEDED; AUTOMATIC ACTIVATION BLOCKED | The 30-day default migration is recorded in confirmed development project `nucesjqlrtejvotqyhch`. Seeded five plan rows (free trial, Starter $149, Professional $299, Business $599, Enterprise custom) and nine optional module rows plus 13 vendor-integration entries. These are development-only draft prices/catalog data; the seed SQL is not yet committed as a migration. Signup still only stores Auth metadata, and workspace creation does not create a trial subscription or module entitlements. `billing-checkout` and `billing-portal` are not deployed. Do not advertise a working trial until automatic trial activation, expiry/upgrade handling and sandbox billing are implemented and tested. |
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

1. Confirm the correct dedicated development Supabase project and reconcile migrations.
2. Apply the 30-day trial migration to development only; verify plan records and actual signup behavior.
3. Provision synthetic test identities, organizations and branches in staging; complete authenticated security tests.
4. Complete provider and billing sandbox tests; keep unapproved providers disabled.
5. Obtain a fresh Vercel preview for the exact release candidate commit once the build-rate limit clears.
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
