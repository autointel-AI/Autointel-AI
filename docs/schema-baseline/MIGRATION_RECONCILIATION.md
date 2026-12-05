# Migration reconciliation — production reference vs development branch

Checked 2026-12-02. This is a schema-history comparison, not an instruction to replay production history blindly.

## Current staging state

The approved staging project `nucesjqlrtejvotqyhch` now contains the schema-only production baseline and 12 pending feature migrations, plus three staging hardening migrations:
- 67 public tables, all 67 with RLS enabled.
- 240 policies, 42 functions, 44 triggers, 264 indexes, 522 constraints.
- 0 application rows; no customer/business records were copied.
- 0 SECURITY DEFINER functions without explicit search_path.
- 19 staging migration records; four Edge Functions deployed and ACTIVE.

The 61-table baseline matches the reference project for table/column definitions, constraints, indexes, policies, functions, triggers, view definitions/options, RLS state, and table/column/routine grants. Three extraction/apply defects were caught and corrected during staging tests (function semicolons, unique-index ordering before foreign keys, and security-barrier view options).

The 12 later feature migrations were applied and validated on staging. New hardening includes composite same-organization foreign keys, collision-estimate branch RLS, least-privilege table grants, 17 new-FK indexes, and consolidation of the customer repair-update SELECT policy. Four Edge Functions are deployed to staging: AI assistant and parts inventory with gateway JWT verification; customer notifications and Stripe payments with their own token/automation-secret or webhook-signature validation. No third-party provider credentials were added, so live AI/email/payment calls remain untested.

## History counts

- Reference project applied migration records: 44.
- Development branch SQL files: 78.
- 11 applied-history entries have no exact matching SQL filename on `feature/collections-hardening`.
- 45 branch SQL files have no exact version match in the reference project's migration history.

## Missing SQL files for applied-history entries

| Version | Migration name |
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

GitHub path history for the exact missing files on the checked development branch did not reveal recoverable commits. The `feature/supabase-auth` branch contains a subset of later migrations but not the missing initial foundation files.

## Branch-only migration classification

### Likely represented in the current production schema, but history is not reconciled

The 31 early branch files named `202612020001_...` through `202612020031_...` cover follow-up schedules, daily notifications, branches, employee timekeeping, branch scope, and parts purchasing controls. Production catalog inventory confirms many of their target objects are present (including `follow_up_schedules`, `user_notifications`, `organization_branches`, `organization_branch_memberships`, employee time tables, and branch-scoped parts/PO records).

This is evidence that their effects are represented in the current schema, **not proof of the exact SQL or order that was applied**. The files must be reviewed for idempotency and semantic equivalence before being treated as replayable migrations.

### Renamed/re-versioned migration pairs

- Branch file `20261202074400_guard_collections_server_managed_transitions.sql` corresponds by name to applied history `20261202074319_guard_collections_server_managed_transitions`.
- Branch file `20261202074930_apply_customer_estimate_approval.sql` corresponds by name to applied history `20261202074909_apply_customer_estimate_approval`.

Do not replay both variants without reviewing their SQL and current object definitions.

### Later feature migrations not present in applied history

The later branch files from `20261202180000` onward cover collision claims, supplements, total-loss analysis, customer authorization, final repair invoices, repair updates, Stripe Connect, customer email consent/receipts, portal balances, supplier quote comparison, and supplier onboarding.

The current production schema inventory is missing several of these expected objects/columns (including repair progress updates, supplier quote/provider request tables, and collision claim/supplement/final-invoice structures). Treat these as pending development work, not production-applied features.

## Recovered schema-only snapshot files

The following files were generated from read-only production catalog queries. They contain schema metadata and function source only; no business records:

1. `00_environment_inventory.md` — installed extensions and object counts.
2. `01_tables_01.sql` through `01_tables_04.sql` — 61 table definitions with columns/defaults/nullability and non-FK constraints.
3. `02_foreign_keys.sql` — 198 foreign-key definitions.
4. `03_indexes.sql` — 129 non-constraint-backed index definitions.
5. `04_views.sql` — 9 view definitions, preserving security-invoker options where present.
6. `05_triggers.sql` — 43 user-defined trigger definitions.
7. `06_rls.sql` — RLS enable/force statements for 61 tables.
8. `07_policies.sql` — 223 RLS policy definitions.
9. `08_functions_01.sql` through `08_functions_05.sql` — 39 public/private function definitions.
10. `09_grants_inventory.md` — object grant inventory.
11. `10_function_security_and_other_objects.md` — function owners/security modes and remaining relation/type inventory.

## Important limitations before baseline assembly

The snapshot is substantially more complete, but is **not yet a verified executable baseline**. Before staging apply, the baseline assembly must:
- Create all tables first, then apply foreign keys (to avoid forward-reference ordering failures).
- Create the `private` schema and verify its grants.
- Confirm required platform-managed Supabase schemas, roles, and extensions exist in staging; do not recreate `auth`, `storage`, `vault`, or Supabase roles.
- Restore table/view/function grants deliberately; the grant inventory is not yet a replay script.
- Confirm function ownership, security-definer search paths, and ACLs are correct for staging.
- Check views, triggers, and functions for dependency ordering and referenced objects.
- Compare generated baseline objects against the live schema after apply.
- Decide how to handle the 31 branch-only early migrations and 2 renamed migrations so the same DDL is not replayed twice.

**Baseline applied to staging only.** Production remains read-only and untouched.
