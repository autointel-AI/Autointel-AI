# AutoIntel Vehicle Fitment & OEM Catalog Integration Plan

## Current experience
- Vehicle fitment profile accepts manual year, make, model, trim and engine details.
- Optional VIN decode uses the public NHTSA vPIC VIN Decode Values endpoint.
- The existing interactive vehicle diagram remains an inventory category navigator.
- NHTSA vPIC is a basic VIN/specification decoder, not an OEM parts fitment or exploded-diagram catalog. Its dataset is manufacturer-submitted and its API has automated rate controls. See https://vpic.nhtsa.dot.gov/api/ and https://vpic.nhtsa.dot.gov/about/.

## Provider adapter contract
Implement provider-specific connectors behind one normalized interface:
- `decodeVehicle({ vin, year })` -> normalized vehicle identity and source metadata.
- `searchParts({ vehicle, category, query })` -> catalog parts.
- `getAssemblyTree({ vehicle, assemblyId })` -> assembly hierarchy.
- `getExplodedDiagram({ vehicle, assemblyId })` -> licensed diagram/media and callout mapping.
- `getPartDetails({ providerPartId })` -> OEM/aftermarket number, description, brand, supersession chain, availability and price.
- `verifyFitment({ vehicle, partId })` -> explicit fitment result, qualifiers, exclusions and source reference.

Normalized part records should retain provider, catalog edition, market/region, source IDs, retrieval timestamp, fitment notes, supersession history, and license/usage restrictions. Do not flatten away engine, drivetrain, production-date, body, option-package or market qualifiers.

## Security and licensing gates
- Keep paid provider credentials in Supabase Edge Function secrets; never expose keys in browser code.
- Proxy requests through authenticated Edge Functions; enforce organization membership, role permissions, per-tenant quotas and audit logs.
- Persist provider entitlements per organization and feature plan. Disable catalog access until contract, allowed display/storage, image caching, derivative use, and multi-tenant resale rights are confirmed.
- Cache only what the provider contract permits; apply TTLs and deletion rules.
- Never scrape OEM portals or reuse diagrams/part data outside the provider license.
- A VIN decode is not a fitment confirmation. Display “verified fitment” only when the licensed catalog provider returns a positive, qualified match.
- Keep manual selection and current inventory-category diagram as fallbacks, visibly labeled as unverified.

## Suggested rollout
1. Pilot one catalog provider with one dealership/body-shop workspace and a written license review.
2. Validate VIN-to-modification selection, production breaks, engine/drive options, supersessions, diagram callouts and part sourcing.
3. Add a second provider adapter only after measuring coverage, cost per lookup, latency and data rights.
4. Connect confirmed catalog parts to branch inventory, purchase orders, repair estimates and supplements.
5. Meter catalog lookups by subscription tier and expose usage/cost controls to workspace admins.

## Important limitations
The NHTSA vPIC decoder can populate basic identity/specification fields; it does not supply OEM parts diagrams, OEM part numbers, pricing, supersession data or guaranteed fitment. The new UI therefore does not claim that a part fits a selected vehicle until a licensed catalog connector is implemented and returns a positive result.
