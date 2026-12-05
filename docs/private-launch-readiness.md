# AutoIntel AI — Private Launch Readiness

## Release policy
- Launch mode: private, invitation-only pilot.
- Preserve the existing production database and deployment.
- Do not merge to the production branch, promote a preview, change production configuration, or invite real customers until every release gate is verified and the owner explicitly authorizes release.
- Use synthetic test data and isolated staging credentials only.

## Current baseline (2026-12-03)
- Development branch: `feature/collections-hardening`.
- Latest known preview commit before this document: `183a2df6d197278a95b5ce72c277b6de1fa3c91e`.
- Latest known preview deployment was reported READY; CI/build/smoke checks passed.
- Supabase project health was reported ACTIVE_HEALTHY; 43 migrations were recorded.
- These checks do not establish authenticated end-to-end readiness.
- Customer portal account currently reports no linked customer profile. Prior read-only inspection found zero rows in `customers` and `customer_portal_access`; do not create or attach production records without verified customer identity and organization.
- Security review identified leaked-password protection disabled, 118 unindexed foreign keys, 22 multiple-permissive-policy findings, and browser-role grants on `public.billing_webhook_events` despite RLS being enabled with no policies. Review these; do not apply unvalidated production changes.

## Staging verification (2026-12-03)
- Confirmed the feature-branch Vercel preview variables are branch-scoped to `feature/collections-hardening` and point to the separate Supabase project `nucesjqlrtejvotqyhch`; no secret values are recorded here.
- Confirmed the existing production Supabase project is `iseyjqytytbsdzshsqpz`; no production variables or database records were changed.
- Staging currently contains one owner auth account, one organization, and one membership; customers, customer portal access, vehicles, repair orders, and invoices have zero rows. Treat the owner account/organization as an existing staging fixture, not an empty database.
- Read-only authenticated-role RLS simulation: the existing staging owner can see one organization; an unrecognized synthetic UUID sees zero organizations. This is a basic policy check, not a complete cross-tenant test.
- Latest preview for commit `e76ba73542b09b3f5ae90892419e4bfbd1790748` is READY. This remains a preview deployment.
- Staging security advisor still reports leaked-password protection disabled and 23 multiple-permissive-policy findings. No security settings, grants, or policies were changed.

## Release gates — all required

### A. Environment and recovery
- [x] Confirm production and staging project IDs are distinct.
- [x] Confirm the feature-branch preview has branch-scoped staging Supabase URL and publishable key.
- [ ] Confirm staging is isolated from all production credentials, payment processors, email delivery, and third-party live integrations.
- [ ] Confirm a recent production backup exists and recovery/restore procedure is documented and tested outside production.
- [ ] Document rollback owner, steps, and decision threshold.

### B. Authentication and account lifecycle
- [ ] Create/verify a separate synthetic test account from the current preview URL.
- [ ] Confirm email links never redirect to localhost or an obsolete deployment.
- [ ] Test sign-in, sign-out, session refresh, and password recovery.
- [ ] Verify rate-limit and error states do not expose secrets.
- [ ] Review leaked-password protection and enable it in staging; validate impact before any production setting change.
- [ ] Verify owner, admin, employee, and customer account flows independently.

### C. Tenant isolation and authorization
- [ ] Create at least two synthetic organizations with separate owners.
- [ ] Verify users in organization A cannot read, update, export, or delete organization B records.
- [x] Basic RLS smoke check: existing owner sees their organization; unknown UUID sees none.
- [ ] Verify employees cannot access owner/admin-only settings or payment approvals.
- [ ] Verify invitations, revocation, disabled employees, and organization switching.
- [ ] Test RLS policies and helper functions through real authenticated app sessions.
- [ ] Resolve duplicate organization selection/onboarding behavior without deleting or merging production organizations.

### D. Customer portal
- [ ] Define an auditable process for linking a customer login to the correct customer and organization.
- [ ] Test valid link, wrong organization, expired/revoked link, duplicate link, and unlinked account.
- [ ] Confirm customers see only their own vehicles, appointments, estimates, invoices, and messages.
- [ ] Do not use the existing production account as a test identity or create a production customer merely to clear the unlinked screen.

### E. Payments, collections, and financial controls
- [ ] Use payment-provider test mode and test credentials only.
- [ ] Verify payment links, invoice status, overdue reminders, statements, and recurring vendor bills.
- [ ] Verify vendor payment approval permissions and purchase orders connected to parts inventory.
- [ ] Verify payment reversal, refund, and credit-note audit trails.
- [ ] Verify webhook signature validation, idempotency, replay handling, and failure recovery.
- [ ] Review least-privilege access to `billing_webhook_events`; any privilege migration must pass staging tests and review before production.

### F. Core business workflows
- [ ] Dealer: vehicle entry, VIN decode, recall lookup, inventory, trade-in, and history-provider integration status.
- [ ] Rental: availability, reservations, contracts, check-in/out, damage records, and billing.
- [ ] Body shop: repair order, estimate, labor/parts/tax calculations, supplements, photos, and approvals.
- [ ] Mechanic shop: inspections, repair orders, parts usage, and service history.
- [ ] Shared: notifications, search, file uploads, exports, and audit logs.
- [ ] Clearly label integrations that are prototypes, manual workflows, or awaiting third-party API/commercial approval. Do not claim Carfax, AutoCheck, valuation, dispatch, or estimating integrations are live until credentials, licensing, and end-to-end tests prove it.

### G. Reliability, privacy, and support
- [ ] Run CI, build, lint/type checks, migration checks, and smoke tests on the exact release commit.
- [ ] Run authenticated end-to-end tests for every role and business workflow.
- [ ] Review logs for errors, failed jobs, and sensitive-data leakage.
- [ ] Verify rate limits, upload restrictions, input validation, and secure headers.
- [ ] Prepare privacy notice, terms, support contact, data-retention policy, and incident-response steps before pilot invitations.
- [ ] Prepare support intake and daily pilot monitoring checklist.

## Private pilot sequence
1. Internal staging verification with synthetic identities.
2. Owner-only preview walkthrough.
3. Invite one trusted pilot organization after all security and workflow gates pass.
4. Monitor daily; pause invitations on cross-tenant access, payment mismatch, data loss, or critical authentication issue.
5. Expand to a small number of pilot organizations only after the first pilot is stable and issues are closed.
6. Production release requires separate explicit approval.

## Go / no-go rule
**NO-GO** if any authentication, tenant-isolation, authorization, payment, backup/recovery, or customer-data test is incomplete or failing. CI green and a READY preview are necessary but not sufficient. No production changes are part of this checklist.
