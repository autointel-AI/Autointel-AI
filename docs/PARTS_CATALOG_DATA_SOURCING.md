# Parts catalog data sourcing policy

Status: research and ingestion guardrails only. No third-party catalog feed is connected and no catalog records are seeded.

## Product requirement

AutoIntel must show the actual manufacturer/dealer part number for a selected vehicle and component. A generic part label, AI-generated number, aftermarket interchange number, or illustrative diagram must never be presented as an OEM/dealer part number.

## Source review (December 2026)

| Source | What it appears to provide | Commercial-use finding | AutoIntel decision |
|---|---|---|---|
| NHTSA vPIC | Vehicle identification and decode data | Public government vehicle data; not an OEM parts catalog | Use for vehicle identification only, not parts numbers or exploded diagrams |
| FAPI sample repositories | SQL schemas and sample OE/aftermarket records | The repositories explicitly restrict sample data to evaluation; no redistribution or use in a product/service | Do not import sample records into AutoIntel |
| Open Car Parts | Community 3D-printable replacement-part designs | CC BY-NC-SA 4.0, non-commercial | Do not use in the commercial catalog |
| Automotive Dataset Part Catalogue API | Advertises OEM numbers, fitment, assembly hierarchy and part images; 25 sandbox credits advertised | Commercial API terms/pricing and redistribution/display rights require direct confirmation | Candidate for technical evaluation only; do not connect or incur charges without approval |
| plan.parts | Advertises OEM/aftermarket cross references and selected OEM catalogs/diagrams | Describes third-party data rights holders; confirm the exact subscription, sublicensing and display rights | Candidate only; no import until written rights are confirmed |
| Vinalfa OEM Catalog API | Advertises VIN/frame lookup, catalog trees, diagrams and part numbers | Subscription-bound access; downstream display, storage and redistribution rights need confirmation | Candidate only; no import until written rights are confirmed |

## Mandatory acceptance gates

Before a source is enabled for shared AutoIntel catalog use, record and verify all of the following:

1. Exact source/provider and product/plan.
2. Written license or contract version and effective date.
3. Explicit rights for commercial SaaS use, end-user display, caching/storage, derivative normalization, and any customer exports.
4. Geographic, brand, model-year, request-volume and user-seat restrictions.
5. Required attribution and source-link display.
6. Whether OEM part numbers, supersession chains, fitment records, diagrams and image assets each have the same rights; do not assume they do.
7. Source freshness/update cadence and a process to revoke or expire records when rights end.
8. A sample response validated against the source's own vehicle-specific result.

If any required right is unclear, keep the source disabled and records hidden. Publicly reachable content is not automatically reusable.

## Data integrity rules

- Keep OEM/dealer part numbers distinct from aftermarket brand numbers and cross-references.
- Store source name, source reference/URL, rights status, license, commercial reuse flag, attribution, verification status and verification time.
- Only records explicitly verified and approved for commercial reuse may be exposed from shared catalog tables.
- Do not synthesize, infer, or fill missing OEM numbers or fitment from AI.
- Do not expose customer-uploaded/private catalog data as shared catalog data. Store it under the owning organization with tenant-scoped access.
- Diagrams and callouts require separate rights checks from text/part-number records.
- A catalog search with no approved match must say that no verified catalog match is available; it must not silently fall back to a guessed number.

## Implementation status

- Shared catalog schema, fitments, diagram/callout tables and provenance fields exist in staging.
- Rights-aware read policies expose only verified, commercially reusable records from approved rights statuses.
- Inventory creation requires a nonblank dealer/OEM part-number field.
- The inventory field requirement prevents blanks; it does not independently prove that a manually entered number is authentic.
- The catalog is currently empty. Therefore real OEM part lookup and vehicle-specific diagrams are not yet populated.
- No paid provider has been connected, no paid credits have been consumed, and no catalog data has been imported.

## Next safe integration sequence

1. Obtain and review the provider's complete terms and written commercial display/storage rights.
2. Test a limited set of vehicles against the provider's sandbox without importing results into production.
3. Verify sample part numbers and fitments against the provider's authoritative response.
4. Implement a server-side connector with secrets held only in staging environment variables; never expose provider keys in the browser.
5. Add an approval-controlled ingestion job that stores source provenance and starts every new record as unverified.
6. Run duplicate, fitment, supersession, rights and attribution checks before a human/authorized verifier marks records approved.
7. Enable the connector only after the user approves any paid plan or usage charges.

This document is an engineering control, not a representation that any provider has granted AutoIntel a license.
