# Customer-Purchased Vehicle History Reports

## Product behavior

AutoIntel supports a customer-facing purchase flow for a vehicle history report. A dealer or authorized AutoIntel staff member can generate a one-time or limited-use purchase link for a specific VIN and report product. The customer opens the link without needing a dealer account, verifies the vehicle and report terms, signs in or creates a customer account, pays through the approved payment processor, and receives access to the completed report in the Customer Portal.

## Customer journey

1. Dealer selects a vehicle already in the business workspace and chooses an available report product.
2. AutoIntel creates a high-entropy, expiring purchase-link token. Store only a cryptographic hash of the token; never expose database IDs or provider credentials in the URL.
3. Customer opens the link and sees the VIN (masked by default, with an option to reveal), year/make/model when verified, report provider, price, applicable taxes/fees, refund terms, and report availability disclaimer.
4. Customer signs in or creates an individual customer account. The purchase link is bound to the intended vehicle and issuing organization; it does not grant access to unrelated customer or dealer records.
5. Customer accepts the terms and completes checkout using a hosted payment page from the configured payment processor. Do not collect or store card data in AutoIntel.
6. Only a verified payment webhook marks the order paid. The browser return URL is not proof of payment.
7. AutoIntel requests the report from an authorized provider adapter. Show clear pending, available, unavailable, and failed states. Do not fabricate reports or show a report as ready before provider confirmation.
8. Once available, the report is attached to the customer's account and can be viewed/downloaded from the Customer Portal, subject to provider display, retention, and redistribution rules.
9. Dealer staff can see order status and permitted fulfillment metadata in their own organization. They must not see another organization's purchases.

## Roles and access

- Customer: view their own orders and purchased reports; manage their own account.
- Dealer owner/admin: create/revoke purchase links and view orders issued by their organization.
- Authorized dealer employee: create links only if granted the specific report-sales permission; view only permitted organization orders.
- Platform admin: support access only through audited, least-privilege procedures.

A customer account may be linked to multiple businesses, but each business relationship is separately authorized. A purchase does not automatically link the customer to the dealer's entire CRM profile.

## Data model proposal

- `report_purchase_links`: organization_id, vehicle_id, created_by, token_hash, product_key, quoted_amount, currency, expires_at, max_redemptions, redemption_count, status, created_at, revoked_at. Never store raw token after link generation.
- `report_orders`: organization_id, customer_user_id, vehicle_id, purchase_link_id, provider_key, product_key, amount, currency, payment_status, provider_status, payment_processor_reference, provider_request_reference, report_storage_reference, created_at, paid_at, fulfilled_at, failure_code. Keep secrets out of this table.
- `report_order_events`: append-only audit trail for link redemption, checkout creation, verified payment, provider submission, fulfillment, refund, and support actions.

All tables require RLS. Customers may read only orders whose customer_user_id matches auth.uid(). Business members may read only their organization's orders. Link redemption must use a server-side function that validates token hash, expiry, revocation, redemption limits, organization state, and vehicle scope. Do not rely on client-side filtering.

## Payment and provider requirements

- Use the platform's configured hosted checkout and signed webhook verification. Never trust client-supplied price, payment status, provider response, or report URL.
- Keep payment and provider secrets in server-side secret storage only; never in frontend bundles, public tables, logs, or purchase-link URLs.
- Do not activate paid report products until the relevant provider contract and product rights are confirmed.
- CARFAX, AutoCheck, and NMVTIS are distinct products and may have different pricing, eligibility, report presentation, caching, retention, and redistribution terms. A dealer's existing subscription is not proof that AutoIntel can resell reports to the public.
- For NMVTIS, use an authorized provider and follow its commercial-access rules. Do not imply AutoIntel itself is an approved NMVTIS provider unless that status is formally obtained.
- A report is delivered only after the provider confirms successful fulfillment. If payment succeeds but the provider cannot fulfill, place the order into a visible exception/refund workflow.
- Define taxes, fees, cancellations, refunds, chargebacks, and provider failure handling before launch.

## Acceptance and security tests

- Valid, expired, revoked, already-redeemed, and over-limit purchase links.
- Customer cannot change VIN, organization, product, or amount through request tampering.
- Customer A cannot read Customer B's orders or report files.
- Dealer A cannot read Dealer B's orders, links, or report files.
- Employees without report-sales permission cannot issue links or view restricted order data.
- Duplicate webhook delivery is idempotent; forged/unsigned webhooks do not mark orders paid.
- Payment success followed by provider timeout, no-record, auth failure, rate limit, or rejection produces an accurate pending/exception state and supported refund path.
- Report storage is private; downloads use short-lived authorized access and are audited.
- Link tokens, provider credentials, payment secrets, and full report contents are excluded from analytics and application logs.
- Verify provider-approved report display, retention, and customer redistribution before enabling each product.

## Current implementation boundary

This document specifies the workflow only. It does not create purchase links, charge customers, call report providers, or make any report available. Those functions require confirmed payment configuration, provider contracts/API documentation and sandbox access, server-side implementation, RLS policies, webhook verification, and end-to-end testing. Keep this feature in private development; do not deploy to production until launch checks pass.
