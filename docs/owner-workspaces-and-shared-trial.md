# Owner company workspaces and shared 30-day trial

**Approved product decision (2026-12-09):** one Prestige owner account can create and switch between separate workspaces for Prestige Auto Works, Prestige Auto Body, Prestige Auto Rental, and Prestige Auto Finance. Each workspace keeps its own organization ID, records, employee memberships, roles, permissions, branches, and integrations. The onboarding catalog now includes a dedicated `finance_company` type so Prestige Auto Finance can have its own finance-oriented workspace alongside the dealer, body-shop, and rental workspaces. The owner account has access to each workspace.

## Trial policy

- The first owner-created workspace establishes one 30-day trial claim for the owner account.
- Every additional owner-created workspace receives its own organization-level Business plan and first-party module entitlements, but uses the exact same `started_at` and `ends_at` timestamps from the original owner claim.
- Creating another workspace never restarts or extends the trial clock.
- Third-party integrations remain excluded from the included first-party trial until the provider account, licensing, credentials, and entitlements are approved.
- When the shared trial expires, each workspace's trial plan and included modules are suspended against the same expiration date. Each workspace remains separately billable after the trial; consolidated group invoicing is a separate product decision and is not implied by this implementation.

## Owner and membership safeguards

- The server validates the signed-in user from the bearer token.
- A user may add another company workspace only when every existing membership is an `owner` membership and each corresponding organization's `created_by` matches that same authenticated user.
- Employee, admin, and customer accounts cannot use the add-workspace flow to create owner workspaces.
- A user who is an owner of a workspace created by a different account cannot combine that unrelated workspace into their owner group through this endpoint.
- Each new organization is created independently and receives a new owner membership. Existing workspaces and their data are not copied or merged.
- The app refreshes the membership list after creation and exposes explicit company switching. The selected workspace is cleared before switching to avoid stale cross-company UI state.

## Implementation

- `create-workspace-with-trial` now permits additional owner-created workspaces after checking every existing membership and its organization creator.
- The `start_first_workspace_trial()` trigger now creates a per-workspace plan and first-party module entitlements using the one existing owner trial claim. It locks the claim row while reusing its timestamps to avoid race conditions.
- The trial duration is read from the active Business plan's `trial_days` setting; the configured development value is 30 days.
- The development migration is `20261210010000_share_owner_trial_across_company_workspaces.sql`.
- The app provides an owner-only **Add company workspace** action and refreshes the account's workspace choices after creation.

## Verification boundary

The development Supabase migration has been applied and its function definition/security settings inspected. No company workspace or trial claim was created for testing. End-to-end verification still requires an explicitly approved test owner account or approved Prestige owner login. The CI workflow must pass before this is considered release-ready. Production remains untouched.
