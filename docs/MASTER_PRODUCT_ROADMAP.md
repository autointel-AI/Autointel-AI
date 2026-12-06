# AutoIntel AI — Master Product Roadmap

## Product mission
Build the connected operating system for automotive businesses: dealerships, collision centers, mechanical shops, parts departments, rental/fleet operators, towing companies, vehicle transporters and approved insurance/service partners.

## Product principles
1. One organization-aware platform with modular subscriptions.
2. One shared customer and vehicle identity across departments.
3. One chronological activity history across every permitted workflow.
4. AI is grounded in the organization's authorized records and cannot invent facts.
5. Sensitive actions require explicit permissions and, where configured, human approval.
6. Mobile-first workflows for owners, staff, technicians, customers and drivers.
7. Vendor integrations are only advertised as automated when API access and commercial permission are approved.

## Product families
- AutoIntel Core: identity, organizations, roles, locations, CRM, global search, tasks, notifications and audit history.
- AutoIntel Dealer: inventory, appraisals, leads, sales, deal jackets, financing workflows and auction acquisition.
- AutoIntel Collision: estimates, supplements, photo intake, claims documentation, repair production and customer approvals.
- AutoIntel Service: appointments, repair orders, inspections, technician dispatch, diagnostics and maintenance.
- AutoIntel Parts: catalog, fitment, supplier sourcing, purchasing, stock, returns and pricing.
- AutoIntel Rental & Fleet: reservations, contracts, inspections, replacement rentals, loaners and utilization.
- AutoIntel Tow: company profiles, jobs, dispatch, drivers, trucks, storage, photos, signatures and roadside network.
- AutoIntel Transport: carrier/broker workflows, dispatch, quotes, BOL, delivery evidence and claims.
- AutoIntel Insurance: claim intake, estimates, supplements, valuation and repair-vs-total-loss workflow.
- AutoIntel Finance: revenue, expenses, receivables, vendor bills, commissions and profit reporting.
- AutoIntel AI: Executive Assistant, dealer agents, voice/phone, SMS, email, agent builder, document extraction and workflow automation.
- AutoIntel Marketplace: approved business discovery, vehicles, parts, towing, transport, rentals and service leads.
- AutoIntel Mobile: owner, sales, technician, driver and customer experiences.
- Enterprise & White Label: multi-location controls, custom branding, custom domains, configurable roles and enterprise reporting.

## Foundation started
The Supabase migration `20261202070523_create_shared_customer_ai_foundation` adds:
- Shared organization-scoped customer records.
- Customer foreign-key links on vehicles, repair orders, repair estimates, collision estimates, rental contracts and tow jobs.
- Append-only cross-department activity events.
- AI agent profile/configuration per organization.
- AI conversation and message history.
- Human approval queue for sensitive AI actions.
- Cross-department business tasks.
- Row-level security policies and organization-scoped indexes.

The Customer Hub UI is the first application surface for the shared customer record and timeline. The app navigation now includes Customer Hub, Business Task Center and AI Studio. The AI Studio configures the dealer's representative and displays a human approval queue; it does not yet connect a live model or telephony provider.\n\nThe follow-up migration `20261202071007_add_cross_department_activity_triggers` appends activity events when customers, vehicles, repair orders, estimates, rentals and tow jobs are created.

## AI Brain architecture
- Provider-neutral server-side model gateway; do not put provider keys in the browser.
- Organization-scoped retrieval from permitted records only.
- Tool/action registry with role checks, input validation, audit events and approval requirements.
- Conversation memory scoped to the organization and customer, with retention controls.
- Agent profiles for official AutoIntel support and each dealership's own customer-facing assistant.
- Voice and messaging channels connect through approved telephony/messaging providers.
- Usage metering and separate AI subscription/usage billing; billing activation only from verified server-side payment events.

## Approval-required actions by default
Sending external messages, outbound marketing calls, changing prices, issuing refunds, submitting insurance claims, promising financing approval, committing to paid services, dispatching third-party jobs, signing documents and making legal/financial commitments.

## Integrations
CARFAX, AutoCheck, NMVTIS-authorized providers, valuation sources, CCC/Mitchell/OEM data, Super Dispatch, Central Dispatch, Agero, AAA, Allstate Roadside, Urgently and HONK are candidates. Each requires an approved API/partner agreement or a clearly labeled manual import/link workflow.

## Phased delivery
1. Foundation: shared CRM, customer/vehicle identity, event timeline, tasks, roles and global search.
2. Core operations: dealer, service, collision, parts and rental.
3. AI Brain: secure model gateway, grounded Q&A, Executive Assistant, agent builder and approvals.
4. Communication: phone, voice, SMS, email, appointment and lead automation.
5. Logistics: tow network, dispatch, transport and driver app.
6. Intelligence: financial reporting, vehicle valuations, total-loss workflows and business recommendations.
7. Expansion: marketplace, customer portal, mobile apps and white-label enterprise.

## Explicit non-goals for initial release
- No automated insurance decisions or financing approvals.
- No AI-only repair authorization or safety-critical diagnosis.
- No unlicensed copying of CCC, Mitchell, OEM or valuation databases.
- No shared vendor credentials across organizations.
- No production payment testing until the owner explicitly resumes billing work.


## AI Brain foundation — started

The AI Assistant screen now calls a same-origin Vercel serverless endpoint at `/api/autointel-ai-assistant`. The endpoint:
- Authenticates the signed-in Supabase user and verifies organization membership server-side.
- Applies a role-to-module allowlist and the organization's AI Studio module settings.
- Retrieves only workspace-scoped records from modules allowed for that role.
- Sends bounded, minimized operational summaries to Vercel AI Gateway; contact phone/email, full addresses and VINs are excluded from this first context pack.
- Persists user/assistant messages and conversation records in the workspace.
- Tracks model/token usage and enforces a preliminary 60-request-per-user rolling 24-hour limit.
- Uses Vercel OIDC via `@vercel/oidc` so no provider API key is placed in the browser or Supabase.

The current model default is `openai/gpt-6.2-sol`, configurable through the server-side `AUTOINTEL_AI_MODEL` environment variable. The assistant is read-only: it can analyze and draft, but it cannot execute external actions or mutate dealership records. Human approval and action-execution services remain a separate phase.

The endpoint and UI are committed to `feature/supabase-auth`. The API also checks active platform and module subscriptions when subscription enforcement is enabled. A preliminary 60-request-per-user rolling 24-hour cap is applied. Technician and driver access remains intentionally excluded until assigned-record-level permissions are implemented. The current Vercel project is still blocked by the account's build-rate limit, so this new endpoint has not yet been built or deployed. Live model responses are not verified until a successful Vercel deployment and authenticated smoke test.


## AutoIntel Network — provider directory foundation

The first cross-category provider directory is now in the database and app navigation:
- Provider categories: dealerships, body shops, mechanical repair, parts suppliers, towing, rentals, vehicle transport, insurance support and finance providers.
- Organization-owned provider profiles with contact details, service area, radius and referral preference.
- Directory visibility is limited to authenticated AutoIntel users and only verified, listed providers appear to other organizations.
- New profiles default to pending and unlisted. Organization owners/admins can edit business details but cannot grant themselves verified/listed status through the client.
- Row-level security is enabled; only owners/admins can register or edit their organization's profile. Verification is reserved for trusted server-side administration.

The Network Center UI supports provider registration and searching verified listings. The existing Tow Center remains available and is not replaced.

## Current implementation status — 2026-12-02

- AI Brain model configuration corrected to the live Vercel AI Gateway catalog ID `openai/gpt-6.2-sol`; the model does not accept temperature, so that parameter is omitted.
- AI Brain context now includes the cross-department activity feed for approved modules.
- AutoIntel Network provider profile table and RLS policies applied and verified.
- Network Center added to main navigation.
- The latest changes are on `feature/supabase-auth`. Vercel deployment API is currently rate-limited for this team; the latest commit is not yet deployed or live-tested.


## AutoIntel Opportunity Engine — first release

The first release is available in the application navigation on `feature/supabase-auth`.
- Rules-based signals from organization-scoped records: inventory in stock for 30+ days, repair orders open for 7+ days, draft estimates for 3+ days, active rentals past due, unassigned open tow jobs, and overdue business tasks.
- Each recommendation displays its triggering evidence, department, priority and a route to the relevant records.
- Owners and staff can create a follow-up task in the existing Business Task Center; task creation is not an automatic external communication or business commitment.
- No estimated profit, savings, vehicle market value or AI forecast is presented without source data.
- The component uses existing tables and RLS; no additional database migration was needed.

Build verification:
- GitHub Actions build check succeeded for commit `fc3d8f0bf1f7305d51d25dd81d02bb1877fd0a6c` on 2026-12-02.
- A Vercel preview deployment could not be created because the team hit Vercel's 24-hour deployment API limit (more than 100 deployments). The code is not yet live in production.


## AutoIntel AI Executive Manager — first release

The owner/admin Executive Manager is now connected in the app navigation on `feature/supabase-auth`.
- Organization-scoped morning briefing using existing `business_tasks`, `activity_events`, vehicles, repair orders, estimates, rental contracts and tow jobs.
- Operational alerts for high-priority overdue tasks, overdue rental returns, unassigned tow jobs, open repair orders and draft estimates.
- Department health counts with navigation to the relevant module.
- Recent company activity timeline and today's recorded activity count.
- Owners/admins can convert a briefing item into a follow-up task assigned to themselves.
- Access is limited in the UI to organization owners and admins; all database reads and writes continue to rely on existing Supabase RLS.
- No sales, profit, cash-flow or savings figures are shown because the current schema does not yet provide a complete reconciled financial ledger. Financial intelligence remains a planned milestone.

Verification on 2026-12-02:
- GitHub Actions run 58 succeeded for app navigation commit `4035dd57a8e8ca3018429b05872a5cd903fe2fb7`.
- GitHub Actions run 57 succeeded for Executive Manager component commit `976641412b4ff7ebd1bc48b70e8e270f947c8833`.
- No production deployment was performed. Preview deployment limits previously prevented a deployment; the feature is committed and build-verified but still requires preview/browser validation.


## Financial Intelligence Center — first release

The owner/admin Financial Intelligence Center is connected in app navigation on `feature/supabase-auth`.
- Added an organization-scoped `financial_transactions` cash ledger for actual money received and paid.
- Captures date, income/expense direction, department, category, amount (USD), counterparty, reference, payment method, notes and optional links to a vehicle, repair order, rental contract or tow job.
- Dashboard supports month-to-date, last 30 days, year-to-date and all-time filters; department performance; net recorded cash movement; linked vehicle/job contribution; and transaction history.
- Quotes, estimates, unpaid invoices and uncollected deposits are not automatically treated as revenue.
- Only organization owners/admins can view or create entries. RLS is enabled; authenticated table access is explicitly granted for the Supabase Data API; same-organization record links are validated.
- Posted ledger entries are immutable. Owners/admins may void an entry; voided records remain in the audit ledger and are excluded from totals. Delete permission is revoked.
- Linked source records cannot be deleted while referenced by ledger entries, preserving audit traceability.
- Reporting is explicitly cash-basis management reporting, not a full accrual P&L, bank reconciliation, tax return or accounting-system replacement.

Database migrations applied and committed:
- `20261202073006_create_financial_transactions_ledger`
- `20261202073109_validate_financial_transaction_organization_links`
- `20261202073123_make_financial_ledger_entries_immutable`
- `20261202073201_preserve_financial_ledger_references`
- `20261202073257_index_financial_transaction_foreign_keys`

Next financial milestones:
- Accounts receivable and payable with invoice/bill due dates, aging, partial payments and payment status.
- Bank and card reconciliation / import.
- Payroll, commissions, tax liability and accounting exports.
- Vehicle acquisition and recon costing with sale proceeds to calculate complete vehicle gross.
- Job costing for repair orders, rentals and tow jobs with linked parts, labor and subcontractor costs.
- Accrual accounting and formal P&L only after the accounting model is designed and reconciled.


Executive Manager integration:
- The owner/admin briefing now reads posted financial transactions for the current month and displays recorded income, expenses and net cash movement.
- The financial summary links directly to Financial Intelligence.
- Values are sourced from the new ledger and are explicitly described as recorded cash movement, not accrual profit or reconciled bank balances.


## Accounts Receivable & Accounts Payable — first release

The owner/admin Accounts Center is connected in app navigation as **Receivables & Payables**.
- Create customer invoices (AR) and vendor bills (AP), with document number, customer/vendor, issue date, due date, department, description, subtotal, tax, total, reference and notes.
- Optionally link receivable invoices to an existing CRM customer and link documents to a vehicle, repair order, rental contract or tow job.
- Record full or partial payments with date, method, check/transaction reference and notes.
- Each payment is posted atomically into the existing `financial_transactions` cash ledger: AR payments become income; AP payments become expenses. Unpaid documents do not affect cash totals.
- Remaining balances are calculated from document totals less immutable payment records.
- Aging report separates not-yet-due, 1–30, 31–60, 61–90 and 90+ day balances for AR and AP.
- Voiding is available only before any payment has been recorded. Documents with payments cannot have their financial amounts changed; payment records cannot be edited or deleted. Payment reversal/correction workflow is a future milestone.
- RLS restricts document and payment access to organization owners/admins. Same-organization customer/vehicle/repair/rental/tow links are validated; payments are protected by a composite document/organization foreign key and row lock during balance validation.
- These tools provide operational AR/AP tracking, not a complete general ledger, bank reconciliation, tax system or accrual accounting package.

Database migrations applied and committed:
- `20261202073715_create_accounts_receivable_payable`
- `20261202073830_tighten_ar_ap_document_and_payment_guards`

Next milestones:
- Payment reversals/credit notes and refund handling with compensating ledger entries.
- Vendor master records, recurring bills, purchase orders and approval workflow.
- Customer statements, reminders, payment links and payment portal.
- Multi-invoice payment allocation and bank reconciliation.
- Sales tax liabilities, accounting exports and full accrual accounting.


## AutoIntel Collections & Payments — workflow foundation

The next collections and payments milestone has started on `feature/supabase-auth`.

Database foundation applied:
- Reminder queue records for email, SMS, phone and manual follow-up, with delivery status and audit references. Queueing a reminder does not send it.
- Vendor payment approval records with requester and approver identity.
- Recurring vendor-bill templates with weekly, monthly, quarterly and annual schedules. Bills are generated only when an authorized user triggers generation; no automatic payments occur.
- Payment-link intent records. Provider remains unconfigured and no checkout link is issued until a processor integration is approved and tested.
- Credit-note and payment-reversal request records. Requests remain pending; no financial ledger changes are made by this initial workflow.
- Parts inventory catalog, purchase orders, purchase-order lines and inventory movement history.
- Receiving a purchase-order line increases the linked part's on-hand quantity and writes an inventory movement record through a database trigger.
- New tables have RLS enabled, organization-scoped owner/admin policies, authenticated grants and no authenticated delete grants.

Application surface:
- Added Collections & Payments navigation with customer statement print view, reminder queue, vendor approval queue, recurring bill templates and manual bill generation, payment-link status, pending adjustment requests, parts inventory and purchase order receipt UI.
- Customer statements are generated for printing only; no email/SMS is sent.
- Payment links remain draft/unconfigured until provider integration.
- Credit-note/reversal requests remain pending until a controlled accounting posting workflow is completed.

Important limitations:
- No live payment processor is connected and no card data is stored.
- No reminder messages are transmitted; provider credentials, consent, opt-out and delivery webhooks are not configured.
- Purchase order receipts update the new AutoIntel parts inventory table. This is the initial parts stock ledger and still needs to be connected to repair-order parts usage and supplier catalogs.
- Vendor approval UI is owner/admin-only; separation of duties prevents the requester from approving their own request.
- Payment reversal and credit-note posting must be completed with compensating ledger entries and balance recalculation before these requests can be marked applied.


Additional hardening:
- Server-managed transitions are protected by database triggers: clients cannot mark reminders sent/failed, activate or settle payment links, or post credit/reversal adjustments.
- Vendor approval records must be created pending; approver identity must match the signed-in user, and a requester cannot approve their own payment.
- The follow-up migration `20261202074319_guard_collections_server_managed_transitions` is applied and committed.


## AutoIntel Customer Portal — first release

Implemented on `feature/supabase-auth` and database migrations applied to the connected Supabase project.

Customer experience:
- Customer sign-in / account creation using a Supabase email magic link.
- Customer account ID displayed for secure linking by the business.
- Multi-business selector for customers linked to more than one organization.
- Linked vehicles, repair progress, estimates, invoices, payment history and rental contract details.
- Customers can submit estimate approval decisions and estimate questions. These are recorded for business review; the estimate itself is not automatically marked approved.
- Customers can request appointments with a preferred date/time and vehicle, or send a general message. Requests are not confirmed bookings.
- Active payment links are displayed when a payment processor has created and activated one. Draft/unconfigured links are not exposed.

Business workflow:
- Customer Hub owner/admin controls to grant or disable portal access by customer account UUID.
- Owner/admin review controls for incoming portal requests: reviewing, complete or decline.
- Repair orders, estimates and rental contracts can now be linked to a CRM customer when created in the main app.
- Existing operational records only appear after their `customer_id` is linked to the relevant customer profile.

Security:
- A customer portal access mapping ties one authenticated user to a specific organization/customer record.
- RLS policies scope customer reads to that exact linked customer and organization; customers cannot create or update business records.
- Customer-facing views expose a limited set of fields and are configured with `security_invoker=true` so underlying RLS is enforced.
- Customer actions are insert-only for the customer and are forced to start in `submitted` status; owner/admins manage responses.
- Payment links appear only when marked active by the trusted server-side payment workflow.
- No service-role credentials are exposed to the browser.

Limitations / next steps:
- Business staff must verify the customer identity and manually link the customer's Supabase account UUID from the portal. Automated customer email invitations are a follow-up.
- Appointment requests are requests only; calendar availability, booking confirmation, reminders and rescheduling are future work.
- Estimate approvals are customer authorization requests recorded in the portal; the business must review and confirm them.
- Payment collection remains unavailable until a payment processor and server-side webhook workflow are configured and tested.
- Existing repair orders, estimates and rentals without a linked `customer_id` must be linked before they appear in the portal.
- The portal is in the development branch and has not been deployed to the live website.

- When an owner/admin accepts a customer estimate-approval request, a database trigger updates the linked estimate to `approved` in the same transaction. The customer cannot self-approve or alter the estimate directly.
- Customer portal API grants are explicitly limited: access/action tables allow select/insert/update; customer-facing views are select-only. No customer-facing delete or direct payment-write permissions are granted.

## Unified Customer & Vehicle Intelligence — first workspace release

Implemented on `feature/supabase-auth` using the existing organization-scoped CRM and vehicle records; no duplicate customer or vehicle tables were introduced.
- Added Vehicle Intelligence navigation and a searchable vehicle registry by VIN, stock number, year, make, model, trim and status.
- Vehicle detail brings together linked customer contact, repair orders, estimates, rental history, maintenance records, vehicle-report metadata and the vehicle activity timeline.
- Owner/admin users also see recorded vehicle-linked cash transactions; other roles do not receive that query or financial display.
- Extended global search to customer names, company names, phone numbers and email addresses. Selecting a customer opens that customer's 360 profile; selecting a vehicle opens its Vehicle Intelligence record.
- Customer estimate action is labeled “Request approval” to make clear that the business must review and accept it before the estimate changes status.

Verification still required after deployment: test with owner/admin and staff accounts, confirm RLS-limited history visibility, verify vehicle/customer search and selection, and check records with missing customer links. No new database migration was required.

## Vehicle Intelligence — history, safety and lifecycle release

- Added organization-scoped vehicle ownership/title event history (acquisition, transfer, sale, trade-in, title updates), including owner/counterparty, odometer, title state/status, date and notes. Ownership entries are append-only for staff; owner/admin deletion is governed by RLS.
- Added vehicle recall campaign records with status tracking (open, repaired, not applicable), campaign/component/summary/consequence/remedy, source and last-checked timestamps.
- Added NHTSA public recall lookup from the selected vehicle's year/make/model and save-new-campaign behavior that preserves previously marked recall statuses. Important: this public lookup is year/make/model-based, not a VIN-level determination; confirm applicability with NHTSA or an authorized dealer.
- Added date- and mileage-based service reminders, due/overdue indicators and completion audit fields. This release displays reminders in the workspace; scheduled SMS/email/push notifications require the separate notification/automation layer.
- Expanded vehicle report records for CARFAX, AutoCheck, NHTSA and other providers: provider reference/order ID, report type, import timestamp, notes and pasted raw/JSON report data. This is a report-import ledger, not a paid report retrieval integration; direct CARFAX/AutoCheck API access remains subject to vendor approval, credentials and licensing. PDF upload/storage and automated ordering remain follow-up work.
- Added owner/admin-only vehicle financial summary using posted transactions linked directly to the vehicle: recorded income, recorded expenses and recorded margin. It is explicitly not represented as full vehicle profit unless all acquisition, recon, operating costs and revenue are recorded.
- Added dedicated RLS policies and restricted update grants so staff cannot rewrite ownership history or change protected vehicle/report linkage fields. Composite organization/vehicle foreign keys now prevent cross-organization vehicle references in ownership, recall, reminder and report records.
- Database migrations applied: `20261202075645_vehicle_intelligence_history_recalls_and_reminders`, `20261202075844_lock_vehicle_history_write_columns` and `20261202080114_enforce_vehicle_history_organization_links`.
- Remaining verification: live browser test with owner/admin and technician roles; test NHTSA lookup against known VINs and confirm campaign applicability separately; test report data entry and service reminder completion; test vehicle-level ledger completeness. No live CARFAX/AutoCheck vendor integration has been activated.

## Vehicle Inspections & Damage Capture
- Added an organization-scoped inspection workflow for inventory intake, pre-purchase/auction, customer delivery, rental return, service and collision inspections.
- Includes a structured condition checklist for exterior, glass/lights, tires/wheels/brakes, interior, dashboard warnings, engine bay, undercarriage, mechanical/road test and keys/accessories.
- Staff can record odometer, overall condition, damage summary, notes and categorized photo evidence.
- Photos use a private Supabase Storage bucket with a 12 MB per-image limit and JPEG/PNG/WebP/HEIC support. Storage paths are scoped to organization, vehicle and inspection; members of the same organization can view; uploads are accepted only for draft inspections.
- Inspection photo metadata is organization-scoped and tied to the exact inspection/vehicle composite key. Photo metadata is append-only; completed/cancelled inspections are locked and require a follow-up inspection for additional records.
- Creating and completing inspections automatically append lifecycle events. No accounting entries are created.
- This is a manual inspection and photo documentation workflow; AI damage recognition, VIN decoding from images, OEM procedure lookups and automated repair estimates remain future integrations requiring validation and licensed data.

## Vehicle Appraisal & Pricing Intelligence
- Added an owner/admin-only appraisal workspace linked to each vehicle and its lifecycle history.
- Stores dated valuation snapshots, condition, odometer, dealer-entered retail/wholesale/trade-in values, valuation source notes and structured comparable vehicle evidence.
- Includes an auction maximum-bid calculator: selected exit value less fixed buyer fees, transport, recon, title/registration, other costs, contingency and target gross profit, divided by one plus the buyer-fee percentage.
- Displays comparable price average, median and range using only comps entered by the organization. Comparable listings and completed sales are explicitly typed; their source, date, mileage, distance and URL can be retained.
- Appraisals are append-only, organization-scoped and linked to the vehicle through a composite foreign key. Members can read; owners/admins can create; client-side updates/deletes are revoked.
- New appraisals automatically append an `appraisal_created` lifecycle event. No financial transaction or accounting posting is created by an appraisal.
- Market-data limitation: no live pricing feeds, auction results, CARFAX/AutoCheck, Black Book or KBB vendor API is connected. The first release relies on staff-entered valuation evidence and labels it accordingly. It does not fabricate market values or treat an asking price as a completed sale.
- The Acquisition & Sales Center now displays the latest saved appraisal, market estimates and maximum-bid guidance for the selected vehicle, creating a direct handoff from appraisal to acquisition planning.

## Vehicle Acquisition & Sales Center
- Added an owner/admin-only center for recording acquisition method, auction house, lot number, seller, purchase date/odometer, sale channel, buyer, sale date/odometer and deal notes for each organization vehicle.
- Vehicle costs and proceeds are posted once to the existing immutable financial transaction ledger and linked to the vehicle. Categories include purchase price, auction fees, transportation, reconditioning, parts, inspection, detailing, title/registration, other expenses and sale proceeds.
- Posted vehicle-linked financial transactions automatically append a lifecycle event with a reference to the financial transaction; the event does not duplicate the ledger amount in lifecycle totals.
- Acquisition and sale dates in the deal record create linked lifecycle acquisition/disposition events. The module shows recorded posted income, expenses, net and expense categories, while warning that the result is not complete vehicle profit unless all costs and revenue are recorded.
- New table `vehicle_deal_records` is organization-scoped with a composite vehicle/organization foreign key, member read access and owner/admin write access. A follow-up migration restricts update columns and disallows deletes. Financial transactions now also enforce a composite vehicle/organization link.
- Migrations applied: `20261202081921_vehicle_acquisition_sales_center` and `20261202082021_restrict_vehicle_deal_record_update_columns`.
- This is a first operational ledger screen, not an auction API or inventory import integration. Auction data, fees, invoices and sales must be entered by staff until approved vendor integrations are configured.

## Vehicle Lifecycle Manager

- Added an organization-scoped, append-only `vehicle_lifecycle_events` ledger attached to each vehicle with composite organization/vehicle foreign-key enforcement.
- Tracks the vehicle journey through auction acquisition, inventory receipt, reconditioning, retail listing/sale, service, rental, wholesale sale, transport and disposal. Each event stores lifecycle stage, date, odometer, counterparty, notes and optional linked record reference.
- Supports separately categorized lifecycle amounts: acquisition cost, reconditioning cost, sale proceeds, rental revenue, service revenue, operating expense and other income/expense. The Vehicle Intelligence screen summarizes recorded lifecycle costs and inflows without claiming a complete profit calculation.
- Lifecycle entries do not automatically mutate vehicle inventory status or create accounting transactions. This prevents silent cross-module state changes and duplicate financial postings while the approved handoff workflows are built.
- RLS limits reads to organization members, event creation to authorized operational roles, and deletion to owners/admins. No update grant is provided, preserving an auditable event trail.
- Migration applied: `20261202080335_vehicle_lifecycle_event_history`.
- Existing records are not backfilled automatically; the timeline starts capturing future changes so historical dates and amounts are not guessed.
- Follow-up migration `20261202080921_vehicle_lifecycle_module_handoffs` installs organization-scoped database triggers for new vehicles, vehicle status changes, repair order opening/completion, rental activation/return, completed maintenance and towing status changes. Towing links only when the VIN matches exactly one vehicle in the same organization.
- Estimate handoff migrations `20261202081332_vehicle_estimate_lifecycle_handoffs` and `20261202081428_fix_vehicle_estimate_lifecycle_trigger` add repair-estimate and collision-estimate creation/status events. They resolve the vehicle by its explicit vehicle link, linked repair order, or a unique VIN match within the same organization. The Vehicle Intelligence screen also shows collision estimates.
- Trigger-generated events link back to their source record and are deduplicated. Completed internal maintenance can carry its recorded cost as an operating-expense lifecycle amount; estimate totals, rental rates and tow quotes are not treated as realized revenue.
- Fix migration `20261202081012_fix_vehicle_lifecycle_tow_vin_lookup` avoids unsupported UUID aggregation in the VIN matcher.
- Handoffs do not post accounting transactions or mutate other modules. Purchase/sale transaction linking, parts/reconditioning line costs and complete reconciled vehicle profitability remain future work. Validate live user workflows before enabling broader automatic financial rollups.
