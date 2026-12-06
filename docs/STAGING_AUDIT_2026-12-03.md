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


## Verification update — 2026-12-03 UTC

- Fresh GitHub Actions run **#255** for commit `b740d11909d2e0dad18a02d9627b832f37048cc8` completed successfully.
- Verified job steps: production bundle build, application smoke tests, Vercel API TypeScript validation, and type checks for parts inventory, Stripe payments, customer notifications, and organization employees Edge Functions all passed.
- This verifies the current Owner Command Center pagination and AR/AP adjustment smoke-test additions at build/static-test level. It does **not** replace authenticated runtime testing.
- A fresh read-only inventory of the staging project still reports: 0 Auth users, 0 organizations, 0 organization memberships, 0 branches, and 0 service appointments.
- The connected Supabase toolset currently exposes database/schema and project operations but no Auth Admin user-provisioning action. Do not insert rows directly into `auth.users`, and do not invoke the invitation function with real email addresses just to manufacture fixtures. Authenticated tests remain BLOCKED until synthetic staging identities can be created through the supported Supabase Auth signup/Admin flow.
- Vercel preview remains blocked by the previously observed deployment-rate limit. Do not retry before the limit window resets; production remains untouched.
- No merge, production migration, production Edge Function deployment, or production release has occurred.


## Follow-up verification — CI run #257

- The audit documentation commit `d38246914d294eb2161f095f35f5b6ad728a3a2a` completed GitHub Actions run **#257** successfully.
- All workflow steps passed: production bundle build, application smoke tests, Vercel API TypeScript validation, and type checks for parts inventory, Stripe payments, customer notifications, and organization employees Edge Functions.
- Staging project status is `ACTIVE_HEALTHY` on PostgreSQL 17.12.
- A fresh read-only fixture inventory again returned 0 Auth users, 0 organizations, 0 memberships, 0 branches, and 0 service appointments. Authenticated runtime tests therefore remain blocked.
- Staging advisor checks completed for security, performance, and health. No security or health warning findings were returned at the warning threshold. The performance linter still reports 23 multiple-permissive-policy warnings; inspect each policy combination in context rather than consolidating mechanically. The existing INFO-only server-side `billing_webhook_events` note remains as documented above.
- The connected Supabase MCP actions still expose no Auth Admin user-provisioning method. Do not create Auth users by direct SQL. A supported Auth signup/Admin path is still required before identity-based RLS and Edge Function tests can run.
- PR #2 remains open and draft. No merge, production migration, production deployment, or production release was performed.


## Static RLS policy review — organization and branch foundations

Read-only inspection of `pg_policies` and the relevant private helper definitions was completed against staging. These are policy-definition observations only; they are not authenticated execution results.

- Organization creation is constrained by `created_by = auth.uid()`. The creator can add only their own membership as `owner`, and the helper checks that the organization row's `created_by` matches the current user.
- Organization membership reads are limited to the user's own memberships or organization admins. Membership updates prevent changing an existing owner role; promoting a member to admin additionally requires owner status.
- Branch creation and branch assignment changes require organization admin capability; branch deletion is owner-only. Ordinary members can read their own branch assignments, while admins can inspect assignments for their organization.
- Branch manager remains an explicit per-branch capability rather than a new organization-wide role. The test matrix must verify manager access is restricted to the assigned branch and does not grant team, finance, invite, or branch-administration powers.
- The 23 multiple-permissive-policy warnings include several intentional intersections (for example, staff/admin access combined with customer-portal self-access, and public-to-authenticated subscription catalog reads combined with platform-admin management). PostgreSQL combines permissive policies with OR semantics, while restrictive policies further constrain access. Each table still requires runtime tests with distinct authenticated identities; no blanket consolidation is recommended.
- No policy changes or migrations were made during this review because no authenticated failing case has yet been demonstrated and the existing static definitions do not justify a broad change.

## Synthetic identity creation path

- Supabase's current hosted Auth documentation supports client-side `auth.signUp({ email, password })` for a user-controlled test mailbox, followed by email verification when confirmations are enabled. Redirect URLs must be allowlisted.
- The connected Supabase project tools do not expose Auth Admin user creation, and the staging project has no Auth users. Therefore no test identity was created in this review. Do not use SQL to insert into `auth.users` or turn off email verification as a workaround.
- Next safe route: use the staging app's supported signup flow with dedicated test mailboxes controlled by the project owner, then use the resulting authenticated sessions to create synthetic organization/branch fixtures through the app or a tightly scoped staging-only setup process.


## Additional review: inherited inspection branch scope and preview bundle

A deeper static review of the inspection RLS policies found an edge case: older inspection rows can have a NULL `branch_id` while the linked vehicle is assigned to a branch. The SELECT policy already inherited the vehicle branch, but the UPDATE policy's new-row check originally treated any NULL inspection branch as workspace-wide. This could allow a branch member to update a legacy inspection outside their assigned branch if the existing permissive organization-member policy also allowed the operation.

- Added migration `20261203090000_fix_legacy_inspection_update_branch_scope.sql` to apply the inherited vehicle branch to both UPDATE `USING` and `WITH CHECK` expressions.
- Applied the migration to staging and verified the resulting restrictive UPDATE policy through `pg_policies`. The verified policy now checks `coalesce(inspection.branch_id, vehicle.branch_id)` for both old and new row visibility.
- Added a smoke test for the regression. Authenticated negative/positive runtime cases remain pending because staging still has no test identities.

## Preview build performance follow-up

- The successful preview build log showed the original main JavaScript bundle at approximately 794 kB minified, above Vite's 500 kB warning threshold.
- Converted workspace modules to React lazy-loaded imports and added Suspense boundaries for the customer portal and selected workspace content, so users download feature modules when they open them rather than all at initial load.
- Updated the service scheduling smoke test to recognize lazy loading. The latest CI run is in progress; the bundle-size improvement is not yet verified until the next preview build completes.
- The prior preview is READY and available for inspection, but Vercel runtime logs showed no requests in the latest 30-minute window. No browser-based authenticated workflow has been claimed as tested.


## Customer portal rental visibility review

Read-only inspection of the staging `rental_contracts` policies found that customer portal users had a permissive self-access policy, but a separate restrictive rental-department SELECT policy could still block customers when a rental contract was assigned to a branch. The restrictive policy previously allowed only workspace-wide rows, organization admins, or branch members in general/rental departments.

- Added `20261203052949_allow_customer_portal_rental_contract_read.sql` to permit an active `customer_portal_access` mapping to satisfy the restrictive SELECT scope only when its organization, customer, and user match the rental contract.
- Applied the migration to staging and verified the resulting policy definition in `pg_policies`.
- The existing permissive `rental_contracts_portal_self_select` policy remains in place, so this restrictive exception does not grant customers access to other customers' contracts. INSERT and UPDATE department restrictions were not changed.
- Added a regression smoke test. Authenticated customer-vs-customer runtime verification is still pending synthetic test identities.

## Migration history alignment

The two staging-only policy migrations are recorded in Supabase staging as versions `20261203052910` and `20261203052949`; the repository migration filenames were aligned to those exact versions so CLI migration history remains consistent.


## CI follow-up for lazy loading and regression tests

- CI run #263 (commit `689a02e5`) built the application successfully and confirmed the main JavaScript chunk fell from about 794 kB to about 328 kB minified; feature modules now emit separate chunks. The smoke-test stage failed because one source-level test still expected a static `ProfitLeakCenter` import after that component was converted to lazy loading.
- Updated that remaining assertion in commit `b053458e`. The next workflow run was queued at the time of this audit update; final CI status is pending. The later customer-portal rental regression test and final migration filename alignment are included in the current branch head and need to be included in a passing run.
