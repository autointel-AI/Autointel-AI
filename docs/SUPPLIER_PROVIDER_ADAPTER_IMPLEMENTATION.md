# Supplier provider adapter foundation

## What is implemented

The server-side shared layer now has a provider-neutral adapter contract and registry:

- Provider keys are explicit: RepairLink, PartsTech and Nexpart.
- The default registry creates disabled adapters for every provider.
- A provider can only be supplied to the registry through server-side dependency injection after the operator has completed its contract, credentials, entitlement, sandbox and security checks.
- Entitlements are tracked independently per provider, so a tenant can subscribe to one catalog without implicitly receiving access to another.
- Search fans out independently across requested providers. A disconnected, unentitled or failing provider does not prevent other provider results from returning.
- Returned quotes are checked for provider identity, supplier and part identifiers, valid price, timestamp and available quantity before they are exposed to the caller.
- Error messages are deliberately sanitized; provider response bodies and secrets are not returned.
- Order submission requires an injected approval verifier. The default verifier always denies submission. The verifier must confirm the authenticated user, organization, branch, provider, draft reference, approval record and idempotency key before the adapter is allowed to submit.

## What is deliberately not implemented or enabled

- No provider API endpoint is called.
- No scraping or browser automation is used.
- No provider credentials or customer credentials are stored in this layer.
- No provider is marked connected.
- No live supplier price, inventory or fitment is represented.
- No order can be submitted through the default registry.
- No production database, deployment or data was changed.

## Required integration sequence

1. Confirm written commercial rights, tenant sublicensing, data display/retention and exclusivity for the specific provider.
2. Obtain provider-issued sandbox credentials and API documentation.
3. Store credentials only in an approved server-side secret store, scoped to the relevant tenant/provider connection.
4. Implement the provider adapter against the official API and provider sandbox.
5. Add provider contract tests for auth failures, rate limits, malformed data, timeouts, quote expiry, availability refresh, fitment evidence and idempotent order submission.
6. Implement the approval verifier against an authoritative database record and enforce the same organization/branch permission checks as the parts purchasing workflow.
7. Run staging tests with synthetic or provider-approved test data, then security review and an explicitly approved pilot.
8. Enable only the specific provider/tenant connection that has passed all gates.

## Important fitment and provenance rule

The adapter contract carries the provider, quote reference, supplier identity, supplier part number, fitment status/evidence, price components, availability and checked-at timestamp. An adapter must never promote an unverified or ambiguous match to verified fitment. Internal inventory and manually recorded supplier quotes remain separate from live provider results in the application UI.

## Test coverage added

`tests/supplier-provider-adapter.test.mjs` checks that the default registry remains disabled, provider search is isolated, quote fields are validated, order submission requires a fail-closed approval verifier, and the adapter layer does not introduce scraping or browser-side secrets.

These are source-level regression checks. Provider API integration, database-backed authorization, and end-to-end supplier order tests remain pending until authorized sandbox access is available.
