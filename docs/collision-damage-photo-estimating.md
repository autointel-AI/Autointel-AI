# AutoIntel AI Collision Photo Intake

## Dealer and shop workflow

1. A collision-enabled shop opens **Collision Center → AI-Assisted Damage Intake**.
2. The employee selects the branch, customer and vehicle (or enters vehicle details), captures up to eight photos from multiple angles, and confirms permission to submit the images for AI review.
3. Large images and iPhone HEIC photos are converted/compressed in the browser to JPEG before upload.
4. Photos are stored in the private `collision-damage` Supabase Storage bucket. Object paths include organization and case IDs.
5. The authenticated `collision-damage-assessment` Edge Function checks the user's organization role and row-level access, downloads only that case's private photos, and sends them to Vercel AI Gateway.
6. The model returns a structured visual review: visible damage areas, severity, conservative planning hours, safety/inspection notes and candidate parts to check.
7. AutoIntel searches the shop's own parts inventory for likely matches and calculates a preliminary planning total using the shop's current body, paint, mechanical and tax rates.
8. The estimator can transfer the suggested operations and candidate parts into the existing collision estimate builder, review/edit each line and save the estimate linked to the photo case.

## Costing rules

The displayed preliminary total is not a customer quote. It uses:
- Shop-configured body, paint and mechanical hourly rates from the Collision Suite form.
- The first-ranked matching on-hand inventory item cost as a reference for a candidate part.
- The shop's configured tax rate applied to matched parts only.

Unmatched parts remain unpriced and require a supplier quote. The estimate builder remains editable. Materials, shop supplies, supplements, calibration operations, insurer-specific rules, discounts, labor overlap and final retail parts pricing must be reviewed and entered by the estimator.

## AI limitations and human review

Photos cannot establish hidden structural damage, frame measurements, airbag status, exact OEM part fitment, ADAS calibration requirements, repair procedures, or insurer approval. The AI must not invent a part number or claim a final repair decision. A qualified estimator must inspect the vehicle and approve the estimate before it is presented or submitted to an insurer.

## Security

- Damage cases and photo metadata have RLS enabled.
- Case, photo, vehicle, customer, branch and estimate links use organization-scoped composite foreign keys.
- Photo storage is private and requires organization membership, collision module access, and matching branch access.
- The Edge Function requires a valid Supabase JWT and owner/admin/body-shop/technician role.
- The AI request does not include customer name or phone number.
- No sample customer or damage-photo records were inserted during setup.

## Required staging configuration

The Edge Function reads `AI_GATEWAY_API_KEY` from Supabase Edge Function secrets. It defaults to the currently catalogued vision-capable `meta/muse-ember` model; `AUTOINTEL_DAMAGE_MODEL` can override it with another verified image-input model. If the gateway key is missing, the function returns a clear configuration error and the shop can still use the manual estimate workflow.

## Release status

The schema and function are installed in the staging Supabase project. Source code and tests live on `feature/collections-hardening`. No production migration, main-branch merge, or production deployment is performed by this workflow.
