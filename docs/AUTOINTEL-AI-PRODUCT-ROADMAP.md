# AutoIntel AI — Product Delivery Roadmap

Last updated: 2026-12-02
Target branch: feature/supabase-auth
Environment policy: development/staging only. Production must remain untouched until the owner explicitly authorizes a release.

## Product principle

AutoIntel is one shared automotive operating system for dealerships, body shops, mechanical shops, rental/fleet operators, towing companies, and transport providers. Shared records (organizations, people, customers, vehicles, documents, payments, permissions, and audit events) should connect modules without duplicating data. Modules remain independently subscribable.

## Delivery rules

- Audit existing components, database tables, policies, and integrations before adding duplicates.
- Keep changes backward-compatible and scoped to the development branch and confirmed staging Supabase project.
- Never trigger customer communications, charge or refund money, dispatch providers, approve financing/claims, or alter live operational records without an explicit authorized workflow and human approval.
- Do not represent CARFAX, AutoCheck, CCC, Mitchell, Black Book, vAuto, KBB, Super Dispatch, Central Dispatch, GPS, insurance, or other vendor connectivity as live until API access, contract, permitted use, and credentials are verified.
- Add tenant isolation, role checks, auditability, idempotency, retries, and tests to workflows that change business data.
- Avoid using real customer or inventory records for test transactions; use clearly labeled staging fixtures.

## Current known foundation

- React/Vite frontend, Supabase authentication/database, Vercel preview deployments.
- Existing modules include Customer Hub/Portal, Vehicle Intelligence, inspections, Collision Suite, rental records, Tow Center/Network, subscriptions, employee management, AI Copilot, Financial Center, Accounts Center, and Collections & Payments.
- AI assistant API has organization/role checks and is designed for read/analyze/draft support, not autonomous financial or external actions.
- Collections & Payments includes statements, reminder queue drafts, vendor approvals, recurring-bill schedules, payment-link drafts, adjustments, parts, purchase orders, and receiving UI.
- Purchase order receipt now calls the atomic `receive_purchase_order_stock` RPC, which locks and validates the PO line, updates inventory and receipt movement, recalculates PO status, and is executable by authenticated users only. Applied to the confirmed development Supabase project; production untouched.
- A preview for latest known branch commit `fa5ba146abb9bb4f5f7e11802232957ba9c586a6` reached READY. Preview URL: https://autointel-ai-r9ge-ajl4xeg2o-auto-29e4.vercel.app
- Do not assume every visible module is production-ready; some finance/collections actions are currently drafts or local summaries and require verification.

## Workstream A — Finish operational foundations (highest priority)

1. Collections & Payments hardening
   - Reconcile invoices, payment ledger, credits, reversals, approval requests, recurring bills, and financial transactions.
   - Generate real Stripe Checkout/payment URLs only through a server-side, authenticated, organization-scoped flow; verify webhook signature, idempotency, amount/currency, and invoice balance.
   - Keep payment-link drafts visibly distinct from active links.
   - Reminder queue with consent/opt-out, delivery provider, retry/backoff, idempotency, delivery logs, and human-controlled activation.
   - Vendor approvals require separation of duties; approval alone must not silently initiate a bank transfer.
   - Credit notes and reversals must be append-only ledger events, with reason, approver, and immutable audit history.
   - Recurring bills should generate drafts; payment remains separately approved.
2. Financial integrity
   - Define source of truth for posted financial transactions versus AR/AP documents and payment events.
   - Prevent duplicate posting and negative/overpaid balances; add reconciliation and exports.
3. Security and reliability
   - Review RLS, organization membership checks, employee role boundaries, audit log coverage, leaked-password protection, backup/recovery, and FK indexing recommendations.
   - Add safe staging fixtures and automated smoke tests.
4. Data import center
   - CSV templates, preview/mapping, validation, duplicate detection, import report, rollback strategy, and audit logs.

## Workstream B — Owner Command Center / Business Intelligence

- Owner dashboard with daily sales, gross/net indicators where data supports them, AR aging, AP due, inventory aging, repair order status, technician productivity, rental utilization, tow/transport status, and cash position.
- Filters by date range, department, location, and business entity.
- Every KPI links to its source records; clearly label unavailable/incomplete data rather than estimating.
- AI daily briefing: exceptions, risks, suggested next actions, and explainable source links.

## Workstream C — Shared Vehicle Lifecycle & Digital File

- One canonical vehicle record and event timeline across acquisition, VIN decode, history reports, inspections, photos, reconditioning, parts, repair, title/document status, transport, listing, sale, warranty, rental, loaner, and service.
- Track ownership, stock status, location, cost basis, recon spend, sale/rental revenue, and margin with accounting links.
- Support manual make/model/year/trim/color entry as well as approved VIN decode/history providers.
- Add document/photo storage, access controls, retention policy, and audit trail.

## Workstream D — Customer Portal, contracts, and signatures

- Customer identity/profile linking with verified contact details and safe account recovery.
- Appointment/request intake, estimate review, repair status, rental details, invoices, statements, and secure active payment links.
- E-sign workflows for sales, rental, repair authorization, disclosures, and acknowledgements using a compliant signature provider.
- Preserve signed document versions, signer evidence, timestamps, and audit records.
- Customer communications remain queued until consent and provider configuration are validated.

## Workstream E — AutoIntel AI Brain & Receptionist

- One AI orchestration layer across modules; retire or clearly designate duplicate AI execution paths.
- Role-aware read access and source-grounded answers; no cross-organization leakage.
- Draft emails/texts, call summaries, appointment requests, task creation proposals, invoice follow-up drafts, and operational checklists.
- Voice receptionist: business hours, department routing, caller intent, contact capture, FAQs, appointment request intake, call summary, escalation to staff.
- Require confirmation and explicit permission for every consequential action; never independently promise prices, coverage, financing, repairs, or legal outcomes.
- Usage budgets, cost visibility, retention controls, abuse protections, and conversation audit.

## Workstream F — Body Shop, Mechanical, Insurance & Total Loss

- Repair order lifecycle, labor/parts/paint/material operations, estimate versions, supplements, approvals, parts ordering, technician assignment, photos, and delivery.
- Insurance claim workspace: carrier, claim, adjuster, coverage status, estimate/supplement submissions, approvals, payments, and customer responsibility.
- Total-loss valuation workspace with documented source data, comparable vehicles, condition adjustments, configurable assumptions, and human review.
- CCC/Mitchell-like workflows are product goals only; proprietary databases, labor guides, procedures, and integrations require licensing and approved access.

## Workstream G — Rental, Loaners, Fleet, GPS

- Availability calendar, reservations, agreements, check-out/check-in inspections, mileage/fuel, deposits, extensions, damage, maintenance, and billing.
- Loaner fleet linked to repair orders and customer authorization.
- Fleet utilization, cost per day/mile, maintenance due, registration/insurance reminders, and incident tracking.
- GPS/telematics only through approved providers and with clear disclosure, access control, and lawful usage.

## Workstream H — Towing & Transportation Network

- Tow dispatch board, provider directory, service areas, driver/truck assignment, job status, photos, proof of delivery, pricing, and billing.
- Carrier/load board workflows for transport providers, driver documents, status milestones, and settlement tracking.
- External networks such as Super Dispatch/Central Dispatch require approved APIs and contracts; do not scrape or bypass access controls.

## Workstream I — Team, locations, subscriptions, marketplace

- Granular permissions by role, module, location, and sensitive action; employee onboarding/offboarding and access reviews.
- Multi-location ownership dashboards with location-level reporting and controlled shared records.
- Starter / Professional / Enterprise plans plus separately priced add-on modules, seats, usage, and third-party data costs.
- Integration Marketplace with connection health, permission scopes, setup requirements, vendor pricing, and disconnect controls.
- Free guided demo workspace with synthetic data only.

## Workstream J — Security, compliance, and business continuity

- MFA, session management, login history, audit logs, least privilege, secrets rotation, tenant-isolation tests, rate limits, and security alerts.
- Automated backups, restore drills, disaster recovery objectives, and document retention policies.
- Privacy controls for customer data, communications consent, opt-outs, data export/deletion processes, and vendor data agreements.
- Security review before each production release.

## Suggested sequence

1. Complete and test Collections & Payments using isolated staging fixtures.
2. Reconcile financial ledger and activate secure payment-link generation only after Stripe configuration is verified.
3. Build owner Command Center with traceable metrics.
4. Strengthen shared vehicle timeline and document storage.
5. Complete customer portal and compliant signature integration.
6. Consolidate AI Brain and implement receptionist intake/drafts.
7. Expand Body Shop/insurance/total loss.
8. Expand rental/loaner/fleet and towing/transport.
9. Complete import center, multi-location controls, marketplace, and packaging.
10. Security, performance, accessibility, and operational readiness review before any production release.

## Definition of done for each feature

- Works against the staging database, not only local component state.
- Correct organization/role access and RLS.
- Loading, empty, success, validation, and error states.
- Audit trail for sensitive writes.
- Idempotency and safe retry for asynchronous operations.
- Automated tests or documented repeatable staging verification.
- No production deployment or external customer-facing activation without explicit release authorization.
