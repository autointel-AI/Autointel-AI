# AutoIntel AI — Next Operational Intelligence Workstreams

Last updated: 2026-12-02
Target branch: `feature/collections-hardening`
Environment policy: development/staging only. No production migration, deployment, payment, or customer communication is authorized by this plan.

## Existing foundation — reuse, do not duplicate

The repository already contains an Owner Command Center in `src/ExecutiveManager.jsx`, linked from the owner/admin navigation in `src/App.jsx`. It currently reads organization-scoped tasks, activity, posted financial transactions, AR/AP documents and payments, parts inventory, and shared operational records. It produces explainable alerts and lets an owner create a follow-up task. Keep this as the executive home and extend it incrementally.

The repository also contains `src/VehicleInspectionCenter.jsx` and the vehicle inspection/photo schema. The next service work should connect these existing capabilities to repair orders and technician workflows instead of creating a second inspection product.

## Workstream 1 — Smart Service Scheduling & Digital Inspections

### Outcome

A service advisor can schedule work, assign a bay/technician, track promised completion, complete a digital vehicle inspection, attach evidence, and keep the customer and repair order timeline synchronized.

### Delivery sequence

1. **Discovery and schema contract**
   - Inspect the live development schema and current repair-order, branch, employee, vehicle, customer, inspection, and activity-event structures.
   - Confirm existing status, timestamp, technician, and branch fields before proposing additive columns or tables.
   - Do not introduce duplicate appointment, customer, vehicle, or inspection records.
2. **Appointment board**
   - Day/week views, branch filter, service lane/bay, advisor, technician, appointment type, customer concern, promised time, and status.
   - Create, reschedule, cancel, check in, and convert an appointment into a repair order.
   - Prevent overlapping assignments for the same technician or bay where the underlying scheduling data supports reliable conflict detection.
   - Display timezone explicitly and store timestamps consistently.
3. **Technician dispatch**
   - Assign work only to active employees with an authorized role and branch membership.
   - Show workload and promised-time conflicts; do not silently reassign work.
   - Record assignment and reassignment history.
4. **Digital inspection integration**
   - Reuse the existing inspection checklist, photo upload, private storage bucket, and completed-inspection lock.
   - Link inspection to the repair order and customer/vehicle timeline with organization and branch checks.
   - Allow advisor review of findings and preparation of an estimate/supplement draft; customer approval remains a separate explicit action.
5. **Customer updates**
   - Generate draft status updates from verified repair-order and inspection events.
   - Send only after consent, provider configuration, and an authorized staff action are verified.
6. **Operational reporting**
   - Appointment show rate, carryover, technician workload, cycle time, inspection completion, and promised-time performance.
   - Mark missing or incomplete source data; never infer a completed job or promise time.

### Security and integrity gates

- Every appointment and assignment is organization-scoped and branch-scoped.
- RLS must prevent cross-organization reads and writes.
- Employees see only records allowed by their role and branch assignment.
- Only authorized advisors/managers can reschedule, cancel, or reassign.
- All consequential changes record actor, timestamp, reason where applicable, and before/after values.
- Use database constraints or transactional RPCs for conflict-sensitive operations; client-side checks alone are insufficient.
- Completed inspections remain immutable; corrections use a follow-up record or an audited amendment flow.
- No automated diagnosis, safety clearance, repair authorization, or customer promise.

### Acceptance tests

- Two organizations cannot read or mutate each other's appointments, assignments, repair orders, or inspection media.
- A technician cannot view another branch's schedule unless explicitly assigned access.
- An employee cannot assign work to an unauthorized technician or inactive branch.
- Overlapping bay/technician assignments are rejected atomically.
- Reschedule/cancel actions preserve an audit trail.
- Appointment-to-repair-order conversion is idempotent and cannot create duplicate repair orders on retry.
- Inspection evidence remains private and signed URLs expire.
- Completed inspection content cannot be silently edited.
- Customer communications remain drafts until consent and delivery configuration are validated.

## Workstream 2 — AI Profit Leak Detector

### Outcome

Give owners a clear, explainable list of possible margin leaks using only records their organization is permitted to access. This is decision support, not accounting advice or autonomous financial action.

### Initial detection rules

1. **Receivables leakage**
   - Overdue invoices, aging buckets, unapplied payments, partial-payment discrepancies, and credit notes awaiting review.
2. **Payables leakage**
   - Vendor bills due soon/overdue, duplicate invoice candidates, recurring bills with changed amounts, and bills awaiting approval.
3. **Inventory leakage**
   - Vehicles held beyond configurable aging thresholds, carrying costs where recorded, stale asking prices, and missing recon-cost entries.
   - Parts at/below reorder point, excess/slow-moving stock where usage history is sufficient, and price/quote variance.
4. **Service and collision leakage**
   - Repair orders with open labor/parts lines, estimates not converted to authorized work, supplements pending review, missing parts, and jobs with no recent status event.
   - Compare estimated vs. posted actual cost only when both are available and refer to the same job/version.
5. **Rental and fleet leakage**
   - Overdue returns, idle available units, maintenance downtime, unbilled rental days, and incomplete check-in damage documentation.
6. **Operational leakage**
   - Unassigned tow jobs, jobs with stale status, and incomplete documentation that blocks billing.

### Explainability contract

Every finding must include:
- A stable finding type and severity.
- The source record IDs and module links.
- The exact rule and threshold used.
- The observed values and calculation period.
- Data freshness and any missing-data caveat.
- A suggested review action, never an automatic financial mutation.

Do not label a finding as lost profit or guaranteed savings unless a reconciled source calculation supports that amount. Use "potential exposure" or "review opportunity" when the financial impact is incomplete.

### Architecture

- Begin with deterministic SQL/query-backed rules and bounded organization-scoped summaries.
- Reuse the existing Executive Manager briefing and AI assistant read-only architecture.
- Keep calculations server-side where they depend on privileged or large datasets.
- Do not send full customer contact details, payment credentials, or unnecessary VIN/address data to a model.
- Add finding deduplication, stable source references, evaluation timestamps, and dismissal/acknowledgment history.
- AI may summarize and prioritize verified findings; it must not invent amounts, alter ledgers, send reminders, issue credits/refunds, or pay vendors.

### Acceptance tests

- Findings never cross organization or unauthorized branch boundaries.
- Every displayed amount can be traced to source records and a reproducible calculation.
- Duplicate source records do not create duplicate findings.
- Missing or stale data is disclosed.
- Dismissing a finding does not delete source records or financial history.
- AI summaries preserve the rule output and do not fabricate savings.
- No finding triggers an external communication, payment, refund, or record mutation.

## Workstream 3 — Owner Command Center extension

The existing Executive Manager remains the single owner landing page. Extend it only after the source modules and definitions are verified.

Planned additions:
- Date range, branch, and department filters.
- Appointment capacity and schedule exceptions.
- Technician workload and inspection completion.
- Reconciled gross margin only when revenue and cost sources are complete and comparable.
- Profit Leak Detector findings with drill-through to source records.
- Exportable daily briefing with generated-at timestamp and data coverage notes.

Do not add vanity KPIs or combine incompatible accounting bases. Label cash activity, revenue, gross profit, and contribution margin distinctly.

## Delivery gates and order

1. Keep the current Owner Command Center and inspection modules as the source of truth.
2. Finish authenticated staging tests for login, invitations, roles, branch isolation, and organization isolation.
3. Implement service appointment schema and RLS only after schema discovery; apply migrations to staging first.
4. Build appointment board and technician assignment, then link inspections to repair orders.
5. Add deterministic Profit Leak Detector rules after financial source-of-truth reconciliation.
6. Add owner dashboard filters and drill-through.
7. Run automated tests, staging browser tests, and security advisor checks.
8. Require explicit owner approval for any production release.

## Explicitly not included

- No production schema changes or deployment.
- No live vendor integrations without contract, API access, and permitted-use confirmation.
- No automatic diagnosis, repair authorization, claim submission, financing decision, bank transfer, payment, refund, or external customer message.
- No AI-generated financial figure without source records and a reproducible calculation.
