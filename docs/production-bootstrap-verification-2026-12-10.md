# Production bootstrap verification — December 10, 2026

- 104 development migrations, 329998 original SQL bytes.
- 14 ordered bootstrap files; all 104 version markers match manifest order exactly.
- Only historical migration 20261207193812 contains literal UUIDs; use the prepared clean-install override, never copy development owner identity.
- Development baseline: 73 public tables, all RLS enabled, 342 public policies.
- No isolated branch currently exists. No paid resources created.

## Acceptance gates
1. Replay all 14 files in order in an isolated clean Supabase environment, stopping on first error.
2. Compare tables, columns, constraints, indexes, grants, RLS policies, functions, triggers and storage policies to development; investigate differences.
3. Verify ordinary 30-day trial, tenant separation, owner provisioning by verified identity, employee permissions and payment integrity with synthetic fixtures.
4. Verify backup restoration and rollback before production authorization.

Inventory and development baseline checks are not clean replay or full security acceptance. No production changes or release approval.
