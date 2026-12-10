# Production migration replay blocker — 2026-12-10

Development migration inventory: 104 applied migrations, each with stored SQL.
Production public application tables: 0 (read-only inspection).

Migration 20261207193812_add_founding_owner_access contains a mandatory assertion for a specific development organization and creator UUID, followed by an entitlement update. A clean database cannot satisfy this assertion.

Required production bootstrap:
1. Preserve the original development migration history.
2. Prepare a reviewed clean-install variant of this migration containing the column, comment, guard function, execution restrictions and trigger, but not the development-only assertion or entitlement update.
3. Replay the complete ordered migration set in an isolated authorized environment; compare schema, constraints, grants, policies and functions against development.
4. Verify the production owner identity and workspace membership, then grant founding-owner access via a separately approved, audited provisioning transaction. Never grant based on company name alone.
5. Verify all four Prestige divisions and ordinary 30-day trial behavior before pilot.
6. Review all remaining migrations for environment-specific DML and dependency ordering.

No production writes performed. Clean replay and entitlement provisioning are not yet verified.
