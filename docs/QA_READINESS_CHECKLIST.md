# AutoIntel QA Readiness Checklist

Updated 2026-12-04 (local). This document distinguishes verified code/staging checks from work that still requires authenticated browser testing or third-party credentials.

## Verified on the development branch

- Latest checked commit: `bbae1753263fd04f8b09026ebdcec17149bad8d6`.
- GitHub Actions: full Node test suite passed; Vite production build passed; Vercel API TypeScript validation passed; all listed Deno Edge Function checks passed, including supplier provider connections, parts, Stripe payments, customer notifications, organization employees, inventory feed and collision assessment.
- Supplier connection endpoint now handles malformed JSON as HTTP 400, uses a typed request payload, and permits the AutoIntel-owned HTTPS branch-preview hostname pattern.
- Stripe payments, customer notifications and parts inventory CORS allowlists were aligned with the same AutoIntel branch-preview hostname pattern.
- The preview-origin updates and supplier security changes are committed on `feature/provider-adapter-foundation`.

## Staging verification

- Staging Supabase project: `nucesjqlrtejvotqyhch` (ACTIVE_HEALTHY). Production Supabase project `iseyjqytytbsdzshsqpz` was not modified.
- Staging migration history includes supplier connection management, tenant-consistent supplier events and the Vault credential lifecycle migration.
- Supabase Vault extension is installed. The `supplier_provider_store_credential` RPC exists; execution is denied to `anon` and `authenticated`, and granted to `service_role` only.
- Staging Edge Functions are ACTIVE: supplier-provider-connections v2, stripe-payments v7, customer-notifications v7, parts-inventory v9, organization-employees v12, autointel-ai-assistant v2, collision-damage-assessment v4 and vehicle-website-feed v4.
- Read-only RLS simulation: the existing staging owner sees their one organization and one vehicle; an unrelated synthetic user sees zero organizations and zero vehicles.
- The temporary cross-organization RLS probe was run inside a transaction and rolled back. A follow-up query confirmed no probe organization remained.
- Staging currently has one owner membership and zero organization branches. This is not enough to prove branch-manager or multi-employee isolation.

## Outstanding release blockers

- **Authenticated browser tests:** sign-up, email confirmation, sign-in/out, password recovery, invitations, role switching, customer portal access and every workspace tab still need end-to-end testing with real staging sessions.
- **Tenant and branch isolation:** create separate synthetic staging identities and at least two test organizations plus branches; test owner, admin, branch manager, staff, technician, customer and unrelated-user access. Do not create test identities or business records in production.
- **Supplier providers:** adapters intentionally remain disabled until each partner grants API/commercial permission and supplies sandbox credentials. RepairLink, PartsTech and Nexpart still need provider contract tests for authentication, search, fitment, quote expiry, rate limits, order idempotency and approved test orders. CARFAX, AutoCheck and MVITS also require their own authorized access; no live reports should be claimed yet.
- **Payments and email:** verify staging-only Stripe Connect test credentials, webhook signing secret, Resend key/from address and automation secrets. No live card payment or customer email was sent as part of this QA pass.
- **Platform administrator allowlist:** confirm the staging Edge Function secret `SUPPLIER_PLATFORM_ADMIN_USER_IDS` contains the authorized platform administrator before exercising lifecycle transitions or credential provisioning.
- **AI services:** confirm the staging AI Gateway key and run authenticated, role-scoped assistant and collision-assessment tests. Do not assume model responses are live until this is verified.
- **Auth security:** Supabase reports leaked-password protection disabled. Enable it in staging and verify sign-in/password behavior before production.
- **Database performance:** current staging advisors report five auth RLS init-plan findings and 64 multiple-permissive-policy findings. Review policy semantics before consolidating; permissive policies are OR-combined, so blindly merging them could change access.
- **Vercel preview:** a branch preview was reported READY for an earlier branch commit, but the latest commit still needs its own preview verification. The `autointel-ai-r9ge` project has previously hit the team's 100-deployments-per-24-hours API limit.

## Required end-to-end acceptance tests

1. Authenticate each role and verify tenant/branch access boundaries.
2. Dealer: vehicle creation, VIN decode, recall lookup, inventory, appraisal, listings, photos and customer report purchase.
3. Body shop: damage photos, AI assessment, preliminary estimate, parts alternatives, labor/tax calculation, review and PDF output.
4. Mechanic/service: appointment scheduling, bay/technician assignment, inspections/photos, repair orders, parts usage and service history.
5. Parts: catalog search, dealer part numbers, quote comparison, purchase-order approval, receiving and stock movements.
6. Rental/towing: availability, reservations, contracts, check-in/out, damage, dispatch and billing.
7. Collections: statements, overdue reminders, email consent, vendor approvals, recurring bills, Stripe test checkout, webhook idempotency, receipts, credit notes and payment reversals.
8. Customer portal: only the linked customer's own appointments, estimates, invoices, repair progress and payment links.
9. AI: role-scoped context, usage limits, safe failure when keys are missing, and human approval before external actions.
10. Run CI and Supabase security/performance checks on the exact release commit.

## Production safety

No production migrations, Edge Function deployments, secret changes, domain changes, PR merge or production deployment were performed. Do not promote the preview or invite real customers until all authentication, tenant-isolation, payment, backup/recovery and workflow gates pass and the owner explicitly approves release.
