# Staging schema recovery — verification record

Date checked: 2026-12-02
Repository branch: `feature/collections-hardening`
Reference Supabase project: `iseyjqytytbsdzshsqpz` (read-only inspection only)
Approved empty staging project: `nucesjqlrtejvotqyhch`

## Safety boundary

- The reference project was inspected read-only.
- No production/reference migrations, SQL writes, Edge Function deployments, secrets, or settings were changed.
- The staging project remains empty; no migrations or Edge Functions have been applied/deployed.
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

## Next safe steps

1. Continue read-only catalog extraction in manageable, verifiable sections.
2. Recover original SQL from a schema-only backup/export if available; otherwise reconstruct only after all dependent objects and policies have been captured.
3. Build the baseline and migration-history reconciliation on this development branch.
4. Apply to the approved empty staging project only after static review.
5. Apply the remaining migrations in order, deploy test-only Edge Functions, and run integration/security checks.
6. Keep production untouched until a separate, explicit release approval.

## Current status

**Not ready to apply migrations.** This record documents the verified inventory and the unresolved migration-history gap; it is not a schema dump or a claim that the baseline has been reconstructed.


## Additional schema-only extraction completed

A read-only schema snapshot is now committed under `docs/schema-baseline/`:

- 61 public table definitions (columns, defaults, nullability, and non-FK constraints), split across four SQL files.
- 198 foreign-key definitions.
- 129 non-constraint-backed indexes.
- 9 view definitions, with `security_invoker=true` preserved where present.
- 43 user-defined trigger definitions.
- RLS enablement for all 61 tables and all 223 public policies.
- All 39 public/private function definitions, with function ownership/security metadata.
- Table/view, column-level, and function grant restoration statements plus an ACL inventory.
- Environment inventory: `pgcrypto`, `uuid-ossp`, `supabase_vault`, `pg_stat_statements`, and `plpgsql` are installed in the reference project. The new staging project already has the Supabase-managed schemas and required standard roles; `private` is not yet present and must be created by the baseline.

The staging project was rechecked and remains empty: 0 public tables, 0 migration records, 0 Edge Functions. The staging project has the required standard roles and installed extensions.

## Build verification

GitHub Actions build verification passed for the schema inventory/documentation commits:
- [Latest successful run](https://github.com/autointel-AI/Autointel-AI/actions/runs/47029920942)

## Still deliberately not done

No baseline migration has been applied. The snapshot is schema-only and contains no customer/business data. The next step is to assemble a dependency-ordered baseline candidate, verify its grants and function/view dependencies, and then test it only on the approved empty staging project. The development PR remains unmerged and production remains untouched.
