# AutoIntel AI — Release Readiness

Last reviewed: 2026-12-05 (staging security hardening)

## Release policy

- Target release: only after all release gates below pass.
- First audience: Prestige Automotive private pilot.
- Production domain and production database must remain untouched until release approval.
- Development work is performed on `feature/collections-hardening`; staging Supabase project is `nucesjqlrtejvotqyhch`.
- Prestige Automotive's first-party AutoIntel platform modules are permanently fee-exempt. Third-party data, software, licensing, and payment-provider charges remain separate.

## Verified

- [x] Latest reviewed development branch: `dd9de3e291933109b5141c6a58924606e12e8c6b`; includes Subscription Center checkout/portal routing, Copilot quota/persistence hardening, and Stripe webhook event filtering. Staging RLS migrations are applied separately.
- [x] GitHub Actions build check and expanded build-verification passed for the latest checkout/webhook hardening, including Vite build, app smoke tests, Vercel API TypeScript, and Deno type checks for all three SaaS billing Edge Functions.
- [x] Earlier Vercel Preview deployment for the prior application baseline is READY: `https://autointel-ai-r9ge-3mba0kb9k-auto-29e4.vercel.app`. A fresh Preview for the new billing UI is still required; Vercel returned HTTP 402 (`api-deployments-free-per-day`) and a 24-hour retry window. A one-time automated retry is scheduled; no quota bypass or plan change was attempted.
- [x] Preview environment uses the staging Supabase URL and publishable key, not production.
- [x] Preview homepage returns HTTP 200; AI Copilot API route is present and rejects GET with the expected 405 for its POST-only contract.
- [x] AI Gateway model connectivity was separately smoke-tested; authenticated in-app request is not yet proven.
- [x] Staging workspace-creation Edge Function deployed at version 3 with JWT verification enabled.
- [x] Existing Prestige workspace is registered as the founding-owner workspace; the associated owner user is present in the server-controlled founding-owner registry.
- [x] Transactional staging test: all 9 active first-party catalog modules remained allowed with simulated expired subscription dates; Carfax and AutoCheck remained denied.
- [x] Staging SQL checks verified outsider isolation for organizations, vehicles, financial documents, parts inventory, and collision estimates (zero rows visible to an unrelated user).
- [x] Hardened the founding-owner registry with an explicit deny-all RLS policy for `anon` and `authenticated`; verified that only `service_role` retains table privileges. The earlier no-policy advisor finding is cleared.
- [x] Added SaaS billing schema in staging: Stripe Price ID columns for plans and a private `billing_checkout_sessions` audit table with RLS enabled and service-role-only grants.
- [x] Restricted `billing_customer_profiles` to service-role access; verified no `anon` or `authenticated` table grants remain.
- [x] Deployed staging `billing-checkout` v5 and `billing-portal` v1 with JWT verification, plus `billing-webhook` v3 with Stripe signature verification. Checkout rejects live Stripe keys and only accepts `sk_test_` credentials.
- [x] Updated Subscription Center so plans/modules with configured Stripe Price IDs use secure checkout; third-party integrations remain quote-only. The internal 30-day trial plan is not offered as a paid plan. Paid active/past-due subscriptions expose the billing portal; expired/free trials do not.
- [x] Scoped AI conversation and message history to the conversation creator and workspace owner, preventing ordinary employees from reading other employees' Copilot conversations. Applied the migration to staging and verified temporary RLS tests: owner saw 2/2 test conversations/messages; unrelated user saw 0/2; temporary rows rolled back.
- [x] Staging trial plan is active and configured for 30 days.
- [x] Production deployment/domain was not changed.

## Release gates still open

- [ ] Create a fresh Vercel Preview for the latest release candidate and verify it against staging. Vercel's current 24-hour deployment quota block is being rechecked by the scheduled retry.\n- [ ] Complete a real signed-in staging AI Copilot request and verify response, conversation persistence, usage logging, and role/module restrictions. Server-side quota and message-persistence error handling have been hardened; a real owner session is still required for end-to-end proof.
- [ ] Test all six business types with real owner/admin/staff test accounts. Static navigation maps are present for dealer, body shop, mechanic shop, rental company, fleet, and towing company; real-account acceptance remains open.
- [ ] Test employee permission and branch-scope boundaries with representative test accounts.
- [ ] Test customer portal isolation and invoice/payment visibility with a customer test account.
- [ ] Complete Stripe test-mode subscription checkout, webhook, renewal, cancellation, and billing portal flow. `billing-checkout`, `billing-portal`, and `billing-webhook` are now deployed in staging. The checkout/portal endpoints intentionally return unavailable until Stripe test-mode secrets are configured. All plan and module Stripe Price IDs are currently NULL, so no checkout can be initiated yet. Existing `stripe-payments` remains the separate organization customer invoice/Stripe Connect flow. No test-mode Stripe secret or webhook secret has been verified. Tracking issue: https://github.com/autointel-AI/Autointel-AI/issues/7
- [ ] Complete Stripe Connect test-mode onboarding, invoice payment, webhook, refund/reversal, and credit-note tests. Do not use live payment credentials for QA.
- [ ] Test collections reminders, statements, payment links, vendor approvals, recurring bills, and parts purchase-order approval end to end.
- [ ] Verify every Prestige division/workspace that should receive founding-owner access. Only one Prestige workspace is currently present in staging; do not infer that uncreated divisions are configured. Tracking issue: https://github.com/autointel-AI/Autointel-AI/issues/10
- [ ] Review remaining Supabase performance/RLS findings: the current advisor reports 125 unindexed foreign keys and multiple permissive-policy combinations. These are not automatically security defects; review by table and preserve the intended owner/admin/employee permission unions. Do not drop or merge policies without proving equivalent USING/WITH CHECK semantics and testing. Tracking issue: https://github.com/autointel-AI/Autointel-AI/issues/9
- [ ] Enable leaked-password protection when the staging project plan supports it; current Supabase security advisor still reports it disabled.
- [ ] Enable Supabase leaked-password protection when the staging project plan supports it; the current project reports it disabled. No billing-plan upgrade has been made.
- [ ] Confirm third-party provider contracts, account entitlements, data-use permissions, and credentials (CARFAX, AutoCheck, NMVTIS, Black Book, CCC ONE, Mitchell, vAuto, KBB, dispatch/parts providers).
- [ ] Complete mobile/tablet/desktop browser testing, accessibility review, backup/restore drill, monitoring/alerting, and privacy/terms review.
- [ ] Complete iOS packaging, Apple Developer signing, App Store metadata, privacy declarations, and TestFlight/App Store review preparation. Tracking issue: https://github.com/autointel-AI/Autointel-AI/issues/8
- [ ] Run final regression suite against the exact release candidate and obtain explicit production-release approval.

## Do not release until

All open gates have evidence attached, the exact release candidate passes CI and staging acceptance, and production promotion is explicitly approved.