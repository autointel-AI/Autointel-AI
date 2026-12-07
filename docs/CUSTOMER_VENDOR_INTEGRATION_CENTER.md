# AutoIntel customer-owned Vendor Integration Center

## Product decision
Every customer organization connects and manages its own third-party vendor accounts from inside AutoIntel. AutoIntel must not collect or reuse a customer's vendor website password. The connection belongs to exactly one AutoIntel organization and, where applicable, one branch. Prestige Auto Finance Inc. remains the founding owner and receives AutoIntel first-party modules at $0; that entitlement does not grant free third-party vendor licenses.

## Customer experience
1. An authorized organization owner/admin opens **Vendor Integrations**.
2. AutoIntel filters the catalog by the organization's business type and enabled modules.
3. The customer chooses a provider and sees: supported connection method, vendor account/license requirements, vendor charges (if known), AutoIntel integration fee (if any), data/workflow permissions, and any provider approval gate.
4. For OAuth providers, the customer is redirected to the provider's official authorization page. AutoIntel stores only the returned authorization tokens server-side, encrypted/managed by an approved secret store, scoped to the organization and branch, and only after provider terms permit this model.
5. For API-key providers, the UI links to the vendor's official credential portal and accepts credentials only through a server-side, authenticated provisioning flow. Never put secrets in React state, browser storage, organization rows, analytics, logs, or chat.
6. Where the vendor offers only a web portal and no approved integration, show **Open vendor sign-in** as an external link. Do not scrape, automate, proxy, or claim an in-app connection. The customer signs in directly with the vendor.
7. AutoIntel displays an honest lifecycle status: Not connected, Request submitted, Vendor approval required, Awaiting credentials, Sandbox testing, Connected, Expiring, Paused, or Revoked. A saved request is not a verified connection.
8. Customers can disconnect/revoke an integration and see last verification time, permitted scopes, branch scope, who connected it, and an auditable event history.

## Catalog by organization type

| Organization type | Initial catalog |
| --- | --- |
| Dealer | CARFAX for Dealers, AutoCheck, NMVTIS-authorized report providers, Black Book, Kelley Blue Book, vAuto, auction/transport providers, parts suppliers |
| Body shop | CCC ONE, Mitchell, parts suppliers (including RepairLink/PartsTech/Nexpart only when licensed), insurance/claims partners, payment provider |
| Mechanic shop | Mitchell and other licensed repair-information providers, parts suppliers, diagnostics providers, payment provider |
| Rental company | Payment provider, reservation/channel providers, fleet/telematics providers, identity/eligibility vendors where permitted |
| Fleet | Fleet/telematics, maintenance, fuel, parts and dispatch providers |
| Towing company | Dispatch/marketplace providers, payment provider, fleet/telematics providers |

Catalog entries are not a representation that a vendor has approved AutoIntel. Every provider starts disabled until legal/commercial review and technical verification are complete.

## Data and authorization boundaries
- Every connection record is tenant-isolated by organization_id and optionally branch_id; users must be current organization members and have the integration-management permission (owner/admin by default).
- The server derives the signed-in user from the validated Supabase session. Never trust organization_id, role, branch, provider status, or entitlement sent by the browser without checking membership and permission server-side.
- Secrets live only in a server-side secret store. Public connection rows contain non-secret metadata and a secret reference/version, never credential values.
- Tokens are least-privilege, provider-specific, tenant-scoped, encrypted at rest, rotated, revocable, and excluded from logs. Do not store raw vendor passwords.
- RLS must protect every exposed table. UPDATE policies require both USING and WITH CHECK. Any privileged Edge Function must independently validate user, organization membership, role, branch scope, provider allowlist, module entitlement, and transition.
- Provider status changes are a controlled state machine. Customers may request and revoke their own organization's connections; only approved platform operations may mark a provider approved, provision credentials, or mark it verified/connected.
- Do not claim "Connected" until a real sandbox/production handshake succeeds and the allowed data operation has been tested.
- Respect provider contract terms, sublicensing, per-location limits, report/data retention, display attribution, and resale restrictions. A customer's personal web subscription is not proof of API or multi-tenant redistribution rights.

## Provider-specific activation gates
- CARFAX / AutoCheck / NMVTIS: written confirmation of dealer account type, API access, VIN lookup/report entitlements, multi-tenant use, report display/retention, and test credentials.
- Black Book / KBB / vAuto: licensed valuation feed/API, usage limits, per-rooftop terms, and supported valuation use cases.
- CCC ONE / Mitchell: partner/API access, estimating data rights, export/import permissions, supplement and total-loss workflow boundaries.
- PartsTech / Nexpart / RepairLink: signed partner terms, sandbox credentials, fitment/quote/order rights, exclusivity review, branch/tenant sublicensing.
- Stripe / Resend: customer-owned provider accounts where supported; verified webhooks, tenant separation, consent, receipts and delivery tests.
- Dispatch / transport: approved partner API, sandbox, dispatch lifecycle and customer data sharing terms.

## Rollout phases
1. **Catalog + request workflow:** business-type catalog, external official sign-in links, connection requests, status explanations, owner/admin controls, tenant-scoped audit history. No credential collection and no false connected status.
2. **Secure authorization framework:** organization/branch connection records, provider state machine, server-side OAuth callback and secret-store references, revoke/rotate flow, permission checks and audit events.
3. **Provider adapters:** one provider at a time after signed terms, docs, sandbox and customer consent. Contract tests for every provider.
4. **Pilot:** one customer organization per business type; verify cross-tenant isolation and branch permissions before wider enablement.

## Acceptance criteria
- A user from Organization A cannot read, update, disconnect, or infer the existence of Organization B's connections.
- A non-admin employee cannot connect or manage vendors unless explicitly granted the integration permission.
- No vendor password or API secret appears in browser network responses, local/session storage, client logs, or database plaintext.
- A web-only provider is clearly labeled external sign-in, never Connected.
- A connection request never changes status to Connected.
- Status transitions and credential actions are server-validated and auditable.
- The customer can identify vendor fees separately from AutoIntel fees.
- A provider remains unavailable until legal approval, sandbox verification, and applicable tenant entitlements pass.
- Prestige Auto Finance Inc. receives the first-party AutoIntel modules at $0; third-party vendor fees remain payable under vendor agreements.


## Development schema correction — 2026-12-07
- Added migration `20261207193506_create_dealer_provider_connections.sql` and applied it to the designated development Supabase project `iseyjqytytbsdzshsqpz`.
- The table stores organization-scoped request/status metadata only. It has no vendor-password, API-key, or OAuth-token columns.
- RLS permits organization members to read their own organization's status; only organization owners/admins can create or update pending `requested` rows.
- Client-side users cannot write `connected` or other provider-verified states. Those transitions require a trusted server-side provider verification path.
- Verified: table columns, RLS policies, and grants; owner request insert succeeded inside a rolled-back test transaction; staff request insert was denied; client attempt to mark a provider connected was denied. All temporary test data and role changes were rolled back.
- Production Supabase was not changed. This schema correction enables request tracking only; it does not create OAuth/API adapters or a live vendor connection.
