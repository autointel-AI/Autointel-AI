# AutoIntel provider authorization and API test plan

## Objective

A dealership employee enters a VIN once in Acquisition & Sales or the relevant repair workflow. AutoIntel requests authorized provider data through approved partner interfaces, normalizes the results, and displays each report with its provider, retrieval time, and connection state.

No scraping, shared dealer passwords, browser-session extraction, or unapproved report reuse. Provider secrets belong only in server-side secret storage; never in browser code, ordinary organization metadata, logs, or source control.

## Provider workstreams

### 1. Experian AutoCheck + NMVTIS

- Treat this as one commercial onboarding workstream initially: Experian publicly describes dealer access to AutoCheck and NMVTIS through one user ID, invoice, and website.
- Ask Experian for the appropriate AutoCheck Fast Link / vehicle-history API partner path, technical documentation, sandbox credentials, VIN query limits, report display rules, per-VIN pricing, and rights to cache or display reports inside a multi-tenant dealer platform.
- Confirm that the dealer subscription the dealership already owns permits third-party platform integration; a dealer login alone is not API authorization.
- NMVTIS must be supplied through an approved data-provider relationship. Experian is listed by DOJ as an approved commercial-only provider. Preserve NMVTIS-specific disclosures and source attribution.

Official starting points:
- https://www.experian.com/automotive/autocheck-integrations
- https://www.experian.com/automotive/automotive-autocheck-nmvtis-new-customer
- https://vehiclehistory.bja.ojp.gov/nmvtis_vehiclehistory

### 2. CARFAX

- Contact CARFAX Business Development for a third-party integration agreement and the correct dealer-report API / partner authentication flow.
- Confirm which existing dealer subscription(s) permit AutoIntel to initiate reports and display results to authorized users.
- Request sandbox/test VINs, documentation, report fields, attribution/disclaimer requirements, pricing, rate limits, retention rules, and partner support process.
- CARFAX identifies busdevpartner@carfax.com for third-party integrations.

Official starting point:
- https://www.carfax.com/company/partners

### 3. OEConnection RepairLink

- Request a managed software integration / partnership with OEConnection for RepairLink Shop.
- Ask for integration documentation, test environment, supported repair-management workflows, dealer catalog/fitment data scope, pricing/ordering permissions, webhooks or supported callbacks, and certification requirements.
- Keep RepairLink in Parts & Purchasing for mechanical parts. For collision-specific OEM parts, confirm the separate CollisionLink product and its own access requirements; do not assume RepairLink credentials include CollisionLink.
- A RepairLink Shop login is not evidence of API authorization.

Official starting points:
- https://oeconnection.com/products/repairlink-shop/
- https://oeconnection.com/products/collisionlink/

## Shared technical contract

- VIN is entered once and validated/normalized before provider calls.
- Provider calls run server-side only; each call is scoped to the authenticated user's organization and permission.
- Each provider returns a normalized envelope: provider key, VIN, request ID, retrieved timestamp, report status, source-specific payload, display disclaimer, and error category.
- Preserve provider-native report data only as permitted by contract. Apply provider retention, re-display, and deletion requirements.
- Never mark a provider as connected based only on a dealer's hosted-login account.
- Do not store passwords, API keys, access tokens, or client secrets in public tables or frontend code.
- Record audit events for report requests and viewing; redact secrets and sensitive payloads from logs.
- Provider failure must not block the VIN page or other providers.

## Acceptance tests before enabling live reports

1. Valid VIN, invalid VIN, malformed VIN, and VIN with whitespace/case normalization.
2. One VIN triggers each authorized provider at most according to agreed billing/idempotency rules.
3. Each report clearly shows provider name, retrieval time, report freshness, and source disclaimers.
4. Timeout, rate limit, authentication failure, provider outage, no-record, and billable error handling.
5. Duplicate requests and retries do not create unintended duplicate billable lookups.
6. Cross-organization access is denied for both request and result retrieval.
7. Employee roles without provider/report permission cannot run or view restricted reports.
8. Provider tokens are server-side only and rotated/revoked safely.
9. Contractual retention, caching, display, and deletion rules are enforced.
10. Staging tests use provider-approved test credentials and test VINs; no production dealer credentials or real paid VIN lookups in CI.

## Current status

- AutoIntel has a dealership-scoped provider connection registry in staging.
- UI exposes per-provider connection status and owner/admin request controls.
- Live API credentials, provider contracts, sandbox documentation, and provider approvals have not yet been supplied or verified.
- No live provider report is currently claimed as connected.
