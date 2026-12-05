# AutoIntel Automotive Operating System Roadmap

## Product objective

Build AutoIntel AI as a unified operating system for dealerships, rental fleets, collision centers, mechanical repair shops, and towing/transport operators. A shared vehicle identity and tenant-safe data model connect the workflows, while each business type receives role-appropriate modules and subscription entitlements.

## Development principles

- Build on the existing organization, branch, customer, vehicle, repair, estimate, rental, towing, inventory, AR/AP, and employee foundations before introducing duplicate systems.
- Every business record must be scoped to its organization; branch visibility and employee permissions must be enforced server-side, not only hidden in the UI.
- Keep financial actions, customer communications, insurance submissions, orders, refunds, and destructive changes behind explicit permissions and auditable approvals.
- Treat AI suggestions as drafts until a permitted employee confirms them. AI must not claim that a payment cleared, a repair was authorized, an insurer approved a supplement, or a provider is connected unless the source system confirms it.
- Use licensed provider APIs and agreements. Do not scrape or redistribute CARFAX, AutoCheck, OEM catalog, CCC, Mitchell, PartsTech, Nexpart, KBB, Black Book, or dispatch-provider data without the required rights.
- Add migrations and Edge Functions to the development branch only. Apply to a real Supabase environment only after the target environment, backup, and deployment plan are verified and explicitly approved.

## Workstream 1 — Shared vehicle lifecycle

**Initial UI foundation added:** `src/VehicleLifecycleCenter.jsx`, linked from the main navigation as **Vehicle Lifecycle**.

The first version assembles a vehicle history from existing organization-scoped records:
- Vehicle identity, VIN, stock number, mileage, colors, branch, and status.
- Linked repair orders and collision estimates.
- Rental contracts.
- Tow jobs matched by VIN.
- Navigation to Collision Suite, Rentals, Parts & Purchasing, and Tow Center.

Current limitations:
- This is a read-only timeline assembled from existing records; it does not create a new event ledger.
- Records link by vehicle ID or VIN. Unlinked records remain unassociated rather than guessed.
- External history, OEM fitment, vehicle profitability, and odometer verification are not included yet.

**Next increments**
1. Add an immutable vehicle event ledger with source record references and actor/time metadata.
2. Link repair orders and tow jobs to a canonical vehicle ID where schema and workflow permit.
3. Add odometer/service intervals, ownership and inventory status transitions, and photo/document attachments.
4. Add acquisition, reconditioning, retail sale, rental, service, collision, and wholesale milestones.
5. Add role-aware vehicle cost and gross-profit views.

## Workstream 2 — AI Brain integration

Connect the existing assistant to approved organization data and tool actions:
- Search customers, vehicles, repair orders, collision estimates, parts, purchase orders, rentals, and collections.
- Explain parts reorder recommendations and show the actual inventory/quote evidence used.
- Read an estimate and prepare a draft parts list or purchase order.
- Identify missing vehicle links, overdue tasks, low stock, aging inventory, and stalled repair/rental workflows.
- Generate customer-facing drafts only; send only with recorded consent and authorized user confirmation.
- Require approval for purchase orders, payments, refunds, invoice changes, customer data exports, and other consequential actions.

The current Parts Purchasing Assistant is a deterministic recommendation panel, not a conversational LLM. Keep that distinction clear until an authenticated model/tool layer is implemented.

## Workstream 3 — Smart service scheduling

Planned capabilities:
- Customer appointment requests and staff-created bookings.
- Branch hours, repair bays, technician skills, time-off, and capacity.
- Appointment confirmation and reminder preferences.
- Repair-order conversion, check-in, inspection, estimate, authorization, work-in-progress, quality check, and pickup.
- Conflict detection and manager override audit trail.

Build the scheduling schema only after confirming current branch, employee, repair-order, and time-clock fields. Do not assume calendar availability from incomplete data.

## Workstream 4 — Digital vehicle inspections

Planned capabilities:
- Configurable inspection templates by business type and vehicle class.
- Walkaround photos/video, condition ratings, technician notes, and customer-facing findings.
- Damage/part locations linked to the vehicle diagram and estimate line items.
- Customer approval workflow with a legally appropriate e-signature provider where required.
- Before/after evidence and immutable audit metadata.

## Workstream 5 — AI inventory and sales profit manager

Planned capabilities:
- Acquisition cost, fees, transport, reconditioning, parts, labor, and advertising cost roll-up.
- Days-in-stock and price-change history.
- Market valuation from properly licensed data sources.
- Retail/wholesale recommendations with visible assumptions and confidence.
- Branch-level gross profit and aging alerts.

Do not present estimated gross profit as accounting-book profit; clearly separate booked and forecast amounts.

## Workstream 6 — Rental fleet intelligence

Planned capabilities:
- Reservations, availability calendar, vehicle assignment, contract lifecycle, check-in/check-out condition reports.
- Mileage, fuel/charge, deposits, late-return and extension workflow.
- Damage, incident, insurance, maintenance, and downtime tracking.
- Loaner fleet workflows tied to repair orders.
- Customer communication preferences, deposits, and payment receipts.

## Workstream 7 — Executive profit dashboard

Planned capabilities:
- Revenue, cost, gross profit, expenses, AR/AP, payroll/time, inventory, and utilization by organization, branch, and department.
- Distinguish posted actuals from estimates, forecasts, and imported figures.
- Reconcile against the source ledger; do not imply bank settlement reconciliation without processor/bank data.
- Restrict sensitive financial detail to authorized roles and record exports.

## Workstream 8 — Transportation command center

Planned capabilities:
- Internal transport requests, dispatch board, carrier quotes, pickup/delivery milestones, photos, proof of delivery, and invoices.
- Carrier onboarding, insurance/document expiry, service area, and performance history.
- External integrations only after partner agreements, API access, and sandbox certification.
- Human approval before carrier assignment or payment.

## Workstream 9 — Parts receiving, returns, and warranty

Planned capabilities:
- Receive purchase orders by line, partial deliveries, barcode scan, discrepancy and damage capture.
- Update stock only from validated receiving transactions.
- Core tracking, returns, warranty claims, supplier credits, and credit-note linkage.
- Supplier scorecards based only on recorded quote, order, receiving, return, and invoice timestamps.
- Live supplier availability and pricing only through approved provider connections.

## Workstream 10 — CRM and customer communication

Planned capabilities:
- Unified lead/customer timeline, source, consent, preferred channel, and follow-up tasks.
- Sales pipeline, appointment scheduling, call notes, and templates.
- AI-generated response drafts grounded in actual inventory and service records.
- Explicit consent and unsubscribe/suppression controls for email/SMS; no bulk messaging by default.

## Platform foundation — security, subscriptions, and reliability

- Enforce organization and branch scope in database policies and server-side functions.
- Build permission matrices for owner, admin, manager, service advisor, technician, parts, rental, accounting, and read-only roles.
- Use audit events for privileged changes, approvals, AI actions, exports, and overrides.
- Entitlements should be per business type, module, branch/user limits, and usage add-ons; server-side checks must protect APIs as well as navigation.
- Provide tenant-safe backups, monitoring, error reporting, retention controls, and tested restore procedures.
- Complete accessibility, mobile layout, and performance checks before launch.

## Recommended implementation sequence

1. Vehicle Lifecycle UI foundation (added on development branch).
2. AI Brain read-only context and draft actions for estimates and parts.
3. Parts receiving, returns, and supplier scorecards.
4. Service scheduling and digital inspections.
5. Rental fleet lifecycle.
6. CRM and consent-aware communications.
7. Vehicle profitability and executive dashboards.
8. Transportation workflows and licensed partner integrations.
9. Enterprise permission, subscription, reliability, and launch hardening.

## Release gates

- Development branch CI must pass on the exact latest commit.
- Review database migrations and RLS with a non-owner test account and multiple organizations.
- Validate duplicate prevention, audit trails, and approval boundaries.
- Run end-to-end tests with synthetic records before connecting production customers.
- Keep the pull request unmerged and production services untouched until the owner explicitly approves release.
