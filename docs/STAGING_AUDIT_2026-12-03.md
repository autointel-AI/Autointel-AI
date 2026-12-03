# AutoIntel staging security and performance snapshot

Snapshot: 2026-12-03 UTC  
Project: staging only (`nucesjqlrtejvotqyhch`)  
Branch under review: `feature/collections-hardening`  
Reviewed commit: `be09df9ad99d14214c0a19e12aad375682437675`

## Verification

- GitHub Actions run #246 completed successfully.
- Production bundle build: PASS.
- Application smoke tests: PASS.
- Vercel API TypeScript validation: PASS.
- Parts inventory, Stripe payments, customer notifications, and organization employees Edge Function type checks: PASS.
- This is static/build verification, not authenticated end-to-end verification.

## Supabase staging advisors

### Security

- One INFO finding: `public.billing_webhook_events` has RLS enabled and no policies.
- This table is intended for trusted server-side webhook processing, not direct browser access. Keep it inaccessible to `anon` and `authenticated`; do not add a broad policy just to silence the advisor.
- Confirm service-role/backend-only access when webhook processing is tested.

### Performance

- 109 unindexed foreign-key findings remain across the staging schema.
- 23 multiple-permissive-policy warnings remain. Several are deliberate combinations of staff and customer-portal read policies, or admin and member policies. Review each table's combined policy semantics before consolidating; do not mechanically merge policies.
- Newly added indexes for the service scheduling and vehicle inspection features are reported unused. Staging currently has no representative business workload, so this is expected. Do not drop them based only on an empty staging workload.

### Health

- No health advisor findings were returned.

## Authenticated test readiness

The last recorded staging identity inventory had zero Auth users and zero organizations, memberships, branches, appointments, or inspection fixtures. Therefore the following remain BLOCKED, not passed:

- Cross-organization isolation.
- Cross-branch read/write/delete isolation.
- Owner/admin/staff/technician/branch-manager permission boundaries.
- Customer portal isolation and revocation.
- Edge Function authorization with real user JWTs.
- Storage media access boundaries.

Create synthetic identities through Supabase Auth, not direct inserts into `auth.users`. Use only staging identities and records. Do not send real customer messages or create live payments.

## Next actions

1. Create a small synthetic staging fixture set using the supported Auth admin/signup flow.
2. Execute the identity matrix in `docs/STAGING_AUTHENTICATED_SECURITY_TEST_PLAN.md` and record actual row counts and errors for each identity.
3. Fix any demonstrated policy or function authorization failures, then rerun CI and staging advisors.
4. Keep production unchanged. Do not merge the draft PR or deploy a production release without explicit release approval.


## Owner Command Center hardening addendum

- Renamed the existing Executive Manager navigation entry and page heading to **Owner Command Center**; this reuses the existing owner/admin-only dashboard rather than creating a duplicate.
- Replaced default PostgREST result-window assumptions with 1,000-row pagination for organization-wide task, financial transaction, AR/AP document, payment, adjustment, parts, and core workspace records.
- Kept the recent activity feed intentionally limited to the latest 30 events.
- Corrected overdue AR/AP dashboard balances to account for applied credit notes and payment reversals, consistent with the Profit Leak Detector's balance calculation.
- Added source-level smoke-test coverage for the pagination and adjustment calculations.
- Latest code commit at the time of this addendum: `b740d11909d2e0dad18a02d9627b832f37048cc8`.
- Latest combined commit status still reports Vercel deployment/build-rate-limit failures. No new GitHub Actions workflow run was returned for this commit, so the new changes are **not yet CI-verified**. The earlier successful CI run applies to the earlier commit only.
