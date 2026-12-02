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
