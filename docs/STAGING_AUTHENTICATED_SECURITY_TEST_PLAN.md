# AutoIntel staging authenticated security test plan

Date updated: 2026-12-04
Target: approved staging Supabase project `nucesjqlrtejvotqyhch`
Code branch: `feature/provider-adapter-foundation`

## Safety and test rules

- Run all identity, RLS, and Edge Function tests against staging only.
- Never insert users directly into `auth.users`; create test identities through Supabase Auth signup/admin tooling.
- Do not use production customer, employee, payment, or vehicle data.
- Do not send real customer emails, create live Stripe charges, or invoke live provider APIs.
- Use distinct organizations and branches with synthetic records.
- Record expected and actual results, request identity, table/function, and timestamp.
- A policy-definition inspection is not an authenticated RLS pass. Mark a test PASS only after executing it as the intended authenticated identity and verifying returned/affected rows.

## Staging readiness

- Schema baseline and feature migrations are applied in staging.
- Eight Edge Functions were confirmed ACTIVE in staging during the latest inventory: supplier-provider-connections, stripe-payments, customer-notifications, parts-inventory, organization-employees, autointel-ai-assistant, collision-damage-assessment, and vehicle-website-feed.
- Latest fixture inventory: **1 Auth user, 1 organization membership, 0 branches, 0 branch memberships, 0 customers, and 1 vehicle**.
- Owner-level smoke checks and rollback-only simulated staff/branch RLS tests have been executed. Persistent branches and separate Auth identities are still absent, so full browser-based multi-role tests remain BLOCKED.

## Identity fixture matrix

Create test identities through the staging Auth signup/admin flow, then link them to synthetic records:

| Identity | Organization | Role | Branch membership |
|---|---|---|---|
| Dealer owner | Dealer A | owner | all branches |
| Dealer admin | Dealer A | admin | Branch North |
| Branch manager | Dealer A | staff (temporary proxy only) | Branch North, management |
| Technician | Dealer A | technician | Branch North, service |
| Other-branch employee | Dealer A | technician | Branch South, service |
| Body-shop owner | Body Shop B | owner | all branches |
| Customer A | Dealer A | customer portal | customer A only |
| Customer B | Dealer A | customer portal | customer B only |
| Outsider | no membership | authenticated | none |

Current membership role constraint allows only `owner`, `admin`, `dealer`, `body_shop`, `fleet`, `technician`, `staff`, `dispatcher`, and `driver`. There is no `manager` or `customer` membership role. Customer portal identities are represented through `customer_portal_access`, not organization membership. Do not add a broad `manager` organization role. Branch manager is an explicit, owner/admin-assigned capability on `organization_branch_memberships.is_branch_manager`, scoped to one branch. It does not grant organization-wide membership, financial, invitation, or branch-assignment administration.

## Test cases

### Organization isolation
1. Dealer A owner can read Dealer A organization-scoped fixtures.
2. Dealer A owner cannot read or mutate Body Shop B fixtures.
3. Body Shop B owner cannot read or mutate Dealer A fixtures.
4. Authenticated outsider sees no organization-scoped rows and cannot insert/update/delete them.
5. A user cannot add themselves to an unrelated organization as owner.

### Employee and role permissions
1. Owner can perform owner-only membership and branch administration.
2. Admin can manage permitted team roles but cannot promote another member to owner.
3. Non-admin employee cannot view the full organization team or change team roles.
4. A designated branch manager can read employee time entries, breaks, and audit history for their assigned branch only.
5. A branch manager cannot read other branches or workspace-wide time entries belonging to other employees.
6. A branch manager cannot correct their own time record, cannot correct a branchless entry, and cannot correct another branch's record.
7. A branch manager correction must include a reason and create an audit row.
8. A branch manager cannot grant branch access, invite users, change organization roles, or access owner/admin-only supplier and finance operations.
9. Technician can perform only the operational actions granted by the relevant table policies.
10. Technician cannot create supplier quotes or supplier-provider requests where owner/admin is required.
11. Verify delete permissions independently; do not infer them from update permissions.

### Branch isolation
1. North employee can access North branch records within allowed department scope.
2. North employee cannot read, insert, update, or delete South branch records.
3. South employee cannot read, insert, update, or delete North branch records.
4. Admin/owner branch override works only within their own organization.
5. A branch ID from another organization is rejected by composite organization/branch constraints.
6. Service, collision/body-shop, and parts departments are tested separately against repair orders and collision estimates.

### Customer portal
1. Customer A sees only repair orders, repair updates, estimates, and invoices explicitly linked to Customer A's active portal access.
2. Customer A cannot see Customer B's data, even when both customers belong to the same organization.
3. Revoked/inactive portal access immediately removes visibility.
4. Customer identities cannot insert staff repair updates, edit estimates, or alter invoice balances.
5. Staff-side access is tested separately for owner/admin and permitted operational roles.
6. Cross-organization customer/repair-order linkage is rejected by composite foreign keys.

### Supplier and parts
1. Owner/admin can read and create supplier quotes for their organization.
2. Technician and manager cannot read/create/update supplier quotes unless a deliberate policy grants it.
3. Supplier-provider requests are limited to owner/admin.
4. Cross-organization quote/request reads and writes are denied.
5. Part inventory operations require a valid user token and organization membership.
6. Invalid, expired, and missing bearer tokens are rejected.

### Payments and notifications
1. Stripe Edge Function rejects missing/invalid user authentication on user-scoped operations.
2. Stripe webhook rejects missing/invalid signatures; no real payment is attempted.
3. Customer notification function rejects missing/invalid user tokens.
4. Automation notification path rejects missing/invalid automation secret.
5. Email consent is required before customer-facing email is sent.
6. Use provider test/sandbox credentials only after they are deliberately configured; until then, test validation paths that do not send or charge.

### AI assistant
1. Missing/invalid bearer token is rejected.
2. Valid user without organization membership is rejected.
3. User cannot request data for an organization they do not belong to.
4. Assistant cannot trigger payment, email, destructive, or external-provider actions without explicit authorization and confirmation.
5. With no AI provider secret configured, verify a safe, explicit unavailable response rather than a false success.

## Initial policy inspection notes (not authenticated test results)

- `collision_estimates` has permissive organization-membership policies plus restrictive branch and module-entitlement policies. Test both organization and branch boundaries for every command.
- Collision estimate branch scope allows branchless records through the branch predicate; verify whether branchless records are intended for all authorized organization members.
- `repair_orders` has separate permissive staff and customer-portal SELECT policies, plus restrictive branch/department predicates. Test the combined policy behavior, especially branchless records and users without a branch membership.
- `customer_repair_updates` SELECT is limited to organization owner/admin or active customer-portal access. Confirm whether branch managers and technicians need a staff read policy; do not broaden access without a product decision.
- `parts_supplier_quotes` and `supplier_provider_requests` are owner/admin scoped. Confirm that this is the intended purchasing approval boundary.
- Policy inspection cannot prove runtime RLS behavior. No authenticated pass is claimed.

## Execution report template

For each test record:
- Test ID and scenario
- Identity/role/organization/branch
- Operation and target record
- Expected result
- Actual result and row count/error
- PASS / FAIL / BLOCKED
- Follow-up issue or remediation

## Release gate

Do not merge the draft PR, apply feature migrations to production, deploy production Edge Functions, or publish a Vercel production deployment until:
1. Authenticated organization and branch isolation tests pass.
2. Customer portal isolation tests pass.
3. Edge Function auth/webhook negative tests pass.
4. Any role-policy gaps are fixed and retested in staging.
5. CI is green and Vercel preview can be verified.
6. The user explicitly approves the production release.


## 2026-12-04 security follow-up

- Added a restrictive branch-scope policy for invoice child records that do not store their own `branch_id`: `ar_ap_adjustments`, `ar_ap_vendor_approvals`, and `ar_ap_reminder_events`. Each policy derives access from the parent `ar_ap_documents` row and validates both organization and branch on reads and writes.
- Applied the finance-child branch-scope migration to staging project `nucesjqlrtejvotqyhch` only. A catalog query confirmed all three tables have restrictive `FOR ALL` policies with both `USING` and `WITH CHECK` branch predicates.
- Tightened employee invitation redirect validation. Redirect hosts are limited to AutoIntel's custom domains and known AutoIntel Vercel project/preview hostname patterns; arbitrary `*.vercel.app` destinations are rejected.
- Added regression coverage for branch scope, department restrictions, finance child records, and the invitation redirect allowlist. GitHub Actions build verification completed successfully on the latest checked branch head; the build, application smoke tests, Vercel API TypeScript validation, and all listed Edge Function type checks passed. The companion Node test workflow also passed on the latest reviewed code commit.
- Applied `20261204000100_atomic_customer_reminder_claims.sql` to staging after finding it missing from the staging migration history. Verified the function exists with `SECURITY DEFINER`, a fixed `search_path`, and execution granted only to `service_role`; `anon` and `authenticated` have no execute privilege. A rollback-free negative test confirmed authenticated invocation is rejected and invalid reminder stages are rejected.
- Latest staging fixture inventory: 1 Auth user, 1 organization membership, 0 organization branches, 0 branch memberships, 0 customers, and 1 vehicle. This supports owner-level smoke checks only. Cross-branch and multi-role authenticated tests remain **BLOCKED** until synthetic identities and at least two branches are provisioned through the approved staging Auth flow.
- Latest Vercel preview is READY but was built from commit `1d952c7aa5409c5e977240d9299a99df2363eb32`, not current branch head `0ce89a3c0db49c45ba4b7a4e357814eb328882fa`. No preview was found for the current head, and its Vercel checks remain failed/rate-limited. Do not use the older preview to claim current-commit browser verification.

- Audited the deployed Edge Functions with `verify_jwt=false`: Stripe payments performs explicit user-token validation for user actions and validates Stripe webhook signatures; the public dealer website feed requires a 64-character feed token and checks its SHA-256 hash against an active connection. These are deliberate function-level authentication paths, not anonymous access to workspace operations.
- Found and fixed a manual-reminder consent gap: manual billing reminders now require both `email_consent_at` and `email_consent_source`, in addition to an active customer and the email-notifications toggle. Added a regression test. Deployed customer-notifications version 9 to staging and verified the deployed source contains both the recorded-consent guard and atomic scheduled-reminder claim.
- Executed an authenticated RLS smoke test in a rolled-back transaction using the existing staging owner identity. The authenticated role resolved to the expected user and saw exactly 1 membership, 1 vehicle, 0 invoices, 0 reminder events, and 0 parts rows in its organization. This is an actual owner-level read test, not a cross-branch or multi-role test.
- GitHub Actions passed for commit `275be6a2198fe5e2f97d9fda0903f584e29e6222`: complete Node test suite, app build, application smoke tests, Vercel API type checks, and all configured Edge Function type checks.

- Supabase security advisors still report leaked-password protection disabled and the intentionally policy-less service-only `billing_webhook_events` table. Enable leaked-password protection in staging before release; retain the no-client-policy design for the service-only webhook table.


## 2026-12-04 branch RLS regression and retest

- A transaction-scoped authenticated staff test exposed a defect in the older restrictive `AR AP document branch scope select` policy: it allowed organization admins and customer-portal users but omitted employees explicitly assigned to a branch. This caused assigned staff to see zero branch invoices even when their finance permission and branch assignment were valid.
- Added migration `20261204200000_fix_ar_ap_branch_visibility.sql` and applied it to staging only. The restrictive SELECT policy now also permits a matching organization/branch assignment with department `general`, `finance`, or `management`; the independent branch helper and finance entitlement gates remain in force.
- Retested in a rolled-back transaction as the authenticated staging identity with its membership temporarily changed to `staff`, temporary North/South-style branches, and synthetic records. Read results: assigned-branch helper **true**; unassigned-branch helper **false**; visible test vehicles **1** (assigned branch only); visible other-organization vehicles **0**; visible finance documents **1** (assigned branch only). A separate update test changed **1** assigned-branch vehicle and **0** unassigned-branch vehicles.
- Finance child tables returned zero rows to the simulated staff identity because their separate permissive SELECT policies are owner/admin-only (with a limited customer-portal policy for applied adjustments). This was not treated as a failed branch test or broadened without a product authorization decision. The branch RLS correction did not alter those child-table role boundaries.
- All temporary roles, permissions, branches, organizations, invoices, vehicles, and child records were rolled back. Staging still has no persistent test branches or synthetic users.
- The exact current commit still needs a fresh Vercel Preview. The latest preview lookup returned no deployment for the branch head; do not claim browser-level validation.
- Supabase leaked-password protection remains disabled. The available project tools do not expose an Auth security-settings mutation, so this remains a dashboard-owner action before release. The service-only `billing_webhook_events` table remains intentionally without client policies.


## 2026-12-04 finance query-path performance follow-up

- Supabase performance advisors reported 136 unindexed foreign keys across the staging schema. Rather than indiscriminately indexing every foreign key, added 12 indexes for high-value finance workflow joins and branch lookups in migration `20261204201000_finance_workflow_fk_indexes.sql`.
- Applied the migration to staging and verified all 12 index definitions in `pg_indexes`. The advisor count decreased from **136 to 124**; remaining findings require workload-specific prioritization and were not blindly indexed.
- No production database changes were made.
- Vercel deployment context confirms the team is on the **Hobby** plan with four Git-linked projects for this same repository (`autointel-ai`, `autointel-ai-r9ge`, `autointelai_freedeploy`, and `autointel-ai-mgqr`). The current branch head has no Preview deployment; all four Vercel status checks are blocked by the team's deployment build-rate limit. No project links or production settings were changed to work around the limit.


## 2026-12-05 release-preparation continuation

- Confirmed the staging API URL is `https://nucesjqlrtejvotqyhch.supabase.co`, matching the staging target named in this plan. The separate project `iseyjqytytbsdzshsqpz` was not modified.
- Applied migration `20261205010000_set_active_plan_trials_to_30_days.sql` to staging project `nucesjqlrtejvotqyhch`. Supabase confirmed success and recorded migration `20261205070848` (`set_active_plan_trials_to_30_days`). The `subscription_plans.trial_days` column default is now 30.
- A post-migration query returned **zero rows** from `subscription_plans`. Therefore the migration establishes a default for future plan rows but does not create or update any current plan offerings. No active plans can currently be confirmed as offering 30 days.
- Signup implementation in `src/AuthGate.jsx` calls Supabase Auth signup with metadata only. No auth trigger was found in the staging schema to create an organization, membership, subscription plan, or trial. Staging has no deployed `billing-checkout` or `billing-portal` Edge Functions; the Subscription Center references those names. Automatic trial activation, expiry, paid conversion, and cancellation are therefore **BLOCKED / NOT IMPLEMENTED** as a complete tested customer journey.
- The only staging payment Edge Function found is `stripe-payments`; the billing setup guide still requires Stripe test credentials, Connect webhook configuration, and Resend secrets. No live payment or email test was attempted.
- Latest reviewed branch commit before this documentation update: `f587cac68a5c826850b3b7d4d16280655037b6ee`. Both GitHub Actions workflows passed (build verification run #1107; build/test run #537).
- Vercel deployment lookup for that exact commit returned no deployment. The newest branch preview record found was built from older commit `8f6a0f47ecb897d7245ce21f6c3e17fbe08301a`; it is not accepted as release-candidate browser evidence.
- No Auth users, organizations, memberships, customer records, branches, or payment records were added or changed as part of this continuation. No production project, live deployment, provider API, payment processor, or customer email was touched.
