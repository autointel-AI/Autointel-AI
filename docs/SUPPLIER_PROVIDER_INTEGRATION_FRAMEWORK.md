# AutoIntel supplier provider integration framework

## Current scope
This release tracks partner onboarding and prepares a provider-neutral adapter contract. It does not call external supplier APIs, store provider credentials, display live supplier inventory, or place orders.

## Provider onboarding gates

### PartsTech
- Developer API access requires a signed order form and provider-issued API credentials.
- The published API agreement describes PartsTech as the exclusive aftermarket parts-catalog and procurement provider for the developer application while the agreement applies, subject to its terms and any written waiver.
- Before enabling PartsTech, legal/business review must confirm whether AutoIntel can offer its own manual supplier quotes, other catalog connections, OEM sourcing, and multi-vendor workflows under the proposed contract.
- Confirm supported use cases, locations, per-tenant sublicensing, data display/retention, production/test keys, rate limits, support, ordering authority, cancellation and webhook behavior directly with PartsTech.
- Official agreement: https://partstech.com/api-agreement-terms/

### Nexpart / WHI
- Do not assume an open public API or use browser automation/scraping.
- Request WHI's certified integration/partner documentation, sandbox, credential model, commercial terms, supported workflow and permission to sublicense to AutoIntel tenants.
- Keep disabled until written approval and technical specifications are received.

## Adapter contract
Implement provider adapters server-side only. Each adapter must expose:
- getConnectionStatus(tenant, branch)
- searchParts(vehicleContext, query, branch)
- getQuote(part, quantity, vehicleContext, branch)
- checkAvailability(quote, quantity, branch)
- createDraftCart(approvedQuote, quantity, branch)
- submitOrder(approvedCart, approvalContext), only after explicit authorized user confirmation.

Normalize results into AutoIntel's internal shape: provider key and quote reference; supplier identity and location; part number, brand, description and fitment evidence; unit price with core/fees/tax separated; available quantity and timestamp; ETA; return policy; quote expiry; and data provenance.

## Security and operational controls
- Never send provider secrets to React or store them in browser storage.
- Store secrets only in an approved server-side secret store; do not place API keys in organization rows or logs.
- Every request must validate user session, organization membership, branch permission, provider entitlement and rate limits.
- Keep provider data tenant-isolated and apply provider retention/display rules.
- Search, quote and availability are read-only. Cart creation is draft-only. Order submission requires explicit confirmation showing supplier, branch, part, quantity, total, fees, ETA and return terms.
- Use idempotency keys and record external order references. Never auto-submit purchase orders from an AI recommendation.
- Preserve manual quotes as a separate source; never label them live provider data.
- Fail closed when credentials, entitlements, fitment evidence, or approval is missing.

## Activation checklist
1. Obtain provider written approval and executed agreement.
2. Review exclusivity, tenant sublicensing, content rights, retention and use of competing providers.
3. Receive API documentation, sandbox credentials and test accounts.
4. Implement provider adapter and contract tests.
5. Validate vehicle fitment, price freshness, branch availability and order lifecycle.
6. Complete security review and tenant acceptance testing.
7. Enable provider for selected pilot tenants; expand only after sign-off.

## Present status
PartsTech: partner/contract review required. Nexpart: certified partner access and documentation required. No live provider is connected.
