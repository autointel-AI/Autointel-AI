# Staging schema recovery — verification record

Date checked: 2026-12-02
Repository branch: `feature/collections-hardening`
Reference Supabase project: `iseyjqytytbsdzshsqpz` (read-only inspection only)
Approved empty staging project: `nucesjqlrtejvotqyhch`

## Safety boundary

- The reference project was inspected read-only.
- No production/reference migrations, SQL writes, Edge Function deployments, secrets, or settings were changed.
- The staging project is a schema-and-feature test environment. Its baseline, feature migrations, hardening migrations, and four Edge Functions have been applied/deployed; business tables remain empty and no production data was copied.
- No customer, employee, payment, or other business records were copied.
- Do not merge the development PR or deploy production as part of this recovery work.

## Inventory findings

- The reference project's `public` schema reports 61 tables.
- All 61 listed public tables report row-level security enabled.
- The schema inventory includes 223 public RLS policies, 481 table constraints, 39 public/private functions, 61 trigger-event rows, 9 customer-portal views, and 227 indexes.
- No public-schema enum types were reported by the catalog query.
- The reference migration history contains 44 entries.
- The development branch contains 78 SQL migration files.
- 11 migration-history entries have no exact versioned SQL file in the development branch.
- 45 development-branch migration files do not have an exact matching version in the reference project's migration history. Two of those are renamed/re-versioned equivalents of recorded migration names (the collections transition guard and customer estimate approval). The remaining branch-only files include branch/time-clock/parts work and later collision/payment/supplier features. This is migration-history drift and must be reconciled rather than assumed to mean the SQL is absent or applied.

## Missing migration files from the development branch

The following recorded migrations do not have matching files on `feature/collections-hardening`:

| Version | Recorded name |
|---|---|
| 20261201122730 | create_autointel_multitenant_core |
| 20261202042027 | add_foreign_key_indexes |
| 20261202042054 | restrict_rls_auto_enable_function |
| 20261202042248 | add_fleet_membership_role_and_vehicle_access |
| 20261202042409 | create_fleet_rentals_and_maintenance |
| 20261202062821 | add_towing_company_management |
| 20261202065759 | add_stripe_billing_foundation |
| 20261202065811 | tighten_billing_profile_and_payment_rls |
| 20261202065858 | add_stripe_price_mapping_to_catalog |
| 20261202074319 | guard_collections_server_managed_transitions |
| 20261202074909 | apply_customer_estimate_approval |

A GitHub commit-history lookup for the exact missing file paths returned no commits on the inspected development branch. The original SQL has not yet been recovered.

## Recovery requirements

Before writing a baseline migration, recover or independently reconstruct and review:

1. Table definitions, column defaults, generated/identity behavior, and custom types.
2. Primary, unique, foreign-key, check, and exclusion constraints.
3. RLS enable/force state and every policy, including role and command scope.
4. Index definitions, including partial and expression indexes.
5. Functions and procedures, including arguments, return types, security-definer status, grants, and safe search paths.
6. Triggers and trigger functions.
7. Views and their security-invoker/definer behavior.
8. Extensions, sequences, grants, and schema privileges.
9. A migration-history reconciliation explaining the 45 branch-only versions and 11 missing history files.

A current-schema snapshot alone is not automatically a safe substitute for the missing ordered migrations: later branch migrations may duplicate or alter objects. The baseline must be designed so the remaining migrations apply cleanly and predictably.

## Completed recovery and staging validation

A schema-only baseline candidate is committed at:
`supabase/staging-baseline/20261203000000_current_schema_snapshot.sql`.

The approved staging project now has the production baseline plus the 12 pending feature migrations from the development branch, followed by three staging hardening migrations. Staging inventory:
- 67 public tables, all 67 with RLS enabled.
- 240 RLS policies.
- 42 functions and 44 triggers.
- 264 indexes and 522 constraints.
- 0 nonempty application tables; no customer/business records were copied.
- 0 SECURITY DEFINER functions missing an explicit search_path.
- 19 staging migration records; four Edge Functions deployed and ACTIVE.

The 61-table production baseline was compared against staging. Table names/columns, constraints, indexes, policies, functions, triggers, view definitions/options, RLS settings, and table/column/routine grants match after normalizing view-option ordering. The baseline migration required three corrections during staging validation: function statement terminators, index-before-FK dependency ordering, and preservation of both security_barrier and security_invoker view options. These were corrected before final verification.

The 12 pending feature migrations were then applied to staging. Additional hardening added same-organization composite foreign keys for collision branch assignment and repair progress updates, collision branch-level RLS, least-privilege grants for new tables, 17 foreign-key indexes, and a consolidated customer repair-update read policy.

## Staging advisor findings

- Security: one INFO finding for `billing_webhook_events`, which intentionally has RLS enabled with no client policies because it is server-only.
- Performance: 114 unindexed foreign keys remain, all from the older baseline; the new feature tables have no remaining unindexed-FK findings.
- Performance: 23 multiple-permissive-policy warnings remain in older existing tables; the new customer repair-update overlap was consolidated.
- The unused-index advisor reports indexes unused because staging contains no workload/data yet. Do not delete indexes based on this empty-stage result.
- Health advisor: no findings.

## Safety boundary and next steps

Production was used read-only and remains untouched. The development PR remains unmerged. No Vercel deployment, production migration, or live Edge Function deployment has occurred.

Four Edge Functions are deployed to staging: `autointel-ai-assistant` (JWT verification on), `parts-inventory` (JWT verification on), `customer-notifications` (self-validates user tokens and automation secret), and `stripe-payments` (self-validates user tokens and Stripe webhook signatures). No third-party AI, Resend, or Stripe credentials were added; real provider calls remain untested. At the latest check, staging has zero Auth users. The authenticated security test matrix is documented in `docs/STAGING_AUTHENTICATED_SECURITY_TEST_PLAN.md`; identity-dependent tests remain blocked until test users are created through Supabase Auth and linked to synthetic organizations/branches. Next: run application-level integration tests against staging, verify authentication/RLS with real test accounts, and resolve remaining legacy migration-history drift. Production release still requires separate explicit approval.

## Latest staging verification — 2026-12-03

- Added and applied `20261203050000_expand_organization_business_types.sql` (recorded in staging as `20261203042155_expand_organization_business_types`). Organization types now include `dealer`, `body_shop`, `mechanic_shop`, `rental_company`, `fleet`, `platform`, and `towing_company`.
- Signup and workspace setup now offer distinct mechanical-repair and rental-company categories; signup metadata only prefills the editable setup form and does not grant permissions.
- GitHub Actions build verification run #183 completed successfully for commit `3533a1872ea92c0bf571cb4c31fd38c3bfe9e30c`.
- Staging now records 20 migrations. The latest inventory reports 67 public base tables, all 67 with RLS enabled, 240 policies across 66 tables, 23 public functions, and 64 trigger-event rows.
- Latest security advisor: one INFO item for the intentionally server-only `billing_webhook_events` table; no health-advisor findings.
- Latest performance advisor: 114 legacy unindexed-FK findings and 23 multiple-permissive-policy warnings remain. These are not automatically rewritten: each requires policy semantics/index coverage review before changing it. Unused-index findings are not actionable while staging has no representative workload.
- Authenticated test gate remains blocked: staging has 0 Auth users, 0 organizations, 0 memberships, 0 branches, and 0 branch memberships. Do not claim RLS isolation or role-based runtime tests have passed until actual authenticated tests run.
- PR #2 remains open and draft. No production migrations, secrets, Edge Function updates, or deployments were made.
## Branch-manager capability verification — 2026-12-03

- Added and applied staging migrations `20261203060000_branch_manager_scoped_time_access.sql` and `20261203061000_branch_manager_rpc_security_boundary.sql`.
- `organization_branch_memberships.is_branch_manager` is an explicit branch-level capability. Existing owner/admin-only RLS on branch assignments remains the only way to grant or revoke it.
- Designated branch managers can read time entries, breaks, and audit history for their assigned branch. Employees retain access to their own time records. Workspace-wide entries and other branches are not granted to branch managers.
- Branch managers can correct another employee's entry only within their assigned branch. They cannot correct their own entry or a branchless entry. Corrections require a reason and write to the existing audit table.
- The PostgREST-facing correction RPC is now SECURITY INVOKER; the guarded SECURITY DEFINER implementation is in the non-exposed `private` schema. This removed the authenticated SECURITY DEFINER advisor warning.
- Latest staging schema migration inventory: 23 entries. Staging still has zero Auth users, organizations, memberships, branches, or branch assignments, so branch-manager runtime isolation is **not yet authenticated-tested**.
- Security advisor: only the existing INFO for server-only `billing_webhook_events`; health advisor: no findings.
- GitHub Actions run #202 passed for commit `62e87f70f868579fc9b048c5c6b35f47a8832f73`, and latest run #206 passed for commit `dab6fc130f3ec301025a375d363805f0913d6349`, including production bundle, smoke tests, Vercel API TypeScript validation, and all three Edge Function typechecks.
- PR #2 remains open/draft. No production schema, Edge Functions, secrets, or deployments were changed.
- Added and applied `20261203062000_admin_manage_branch_manager_flags.sql`; any organization owner/admin can now grant or revoke the branch-manager flag on an assignment, even when another admin originally created the assignment. Non-admin users remain excluded by RLS. Latest inventory confirms 23 staging migrations.
## Employee invitation service recovery — 2026-12-03

- Found that `EmployeeManagement.jsx` called `organization-employees`, but the function was absent from both the development repository and staging deployment.
- Added `supabase/functions/organization-employees/index.ts` and deployed it to staging as ACTIVE (self-validates bearer tokens; gateway JWT verification is disabled to match the function's explicit token validation).
- Implemented authenticated membership listing, owner/admin-only invitations, role restrictions (admins cannot invite admins), seven-day invite expiry, invitation acceptance tied to the signed-in user's email and invite metadata, and idempotent membership creation.
- Updated the app to surface invitation-acceptance failures for invited accounts while preserving normal sign-in when no invitation metadata is present.
- Added smoke coverage and a Deno type-check step for this Edge Function.
- Invite email delivery requires Supabase Auth email delivery to be configured and the request's trusted HTTPS origin to be included in Supabase Auth redirect URLs. Existing-account invitations are not yet supported by the invite endpoint; it returns a clear error rather than silently granting membership.
- The staging Auth project still has zero users. No invitation emails were sent and no Auth identities or synthetic business records were created during this work.
- Latest GitHub Actions run #216 passed for commit `01a75212f1be745f07d8ffe12946bfe586ac38ce`, including app build, smoke tests, and the new `organization-employees` Deno type-check.
- Vercel Preview environment variables `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY` are configured only for branch `feature/collections-hardening`, targeting the staging Supabase project. Production environment variables were not changed.
- A Preview deployment was attempted for the verified branch commit but Vercel rejected it with the account's `api-deployments-free-per-day` limit (more than 100 deployment requests; retry after 24 hours). No deployment was created and no production target was requested.
- Authenticated runtime testing remains blocked until Vercel allows a staging-backed Preview deployment and test identities can be created through Supabase Auth. No passwords, synthetic Auth rows, or test business data were fabricated.
