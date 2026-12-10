# AutoIntel AI release-gate audit — 2026-12-09

**Scope:** development Supabase project only (`iseyjqytytbsdzshsqpz`) and the existing guided-onboarding development branch. Read-only inspection; no schema, Auth, billing, or production settings changed.

## 30-day trial — verified configuration

- The active `business` row in `subscription_plans` currently has `trial_days = 30`.
- The active Starter, Professional, Business, and Enterprise plan rows currently each show a 30-day trial.
- An `AFTER INSERT` trigger on `organization_memberships` invokes `start_first_workspace_trial()` for the organization creator's owner membership.
- The trigger currently sets `starts_at = now()` and `ends_at = now() + interval '30 days'`, enables subscription enforcement, and inserts a claim with `ON CONFLICT (user_id) DO NOTHING`.
- The first claim receives the Business plan plus active first-party platform modules and service add-ons. Third-party integrations are excluded pending vendor contracts, credentials, and entitlements.
- `create-workspace-with-trial` validates the caller's bearer token server-side, validates the company name and business type, checks membership, and verifies the resulting trial before returning success.
- There are currently zero rows in `organization_trial_claims` in the inspected development project. No test organization or trial was created during this audit.

## Onboarding design issue to resolve before launch

The current `create-workspace-with-trial` function returns HTTP 409 when a user already has any organization membership. The app supports selecting among multiple existing memberships, but this creation endpoint does not let an existing owner create another company workspace. Separately, the trial claim is unique per user, so additional workspaces for the same owner would not receive another free trial.

Before implementing multi-company owner setup, product policy must define whether one owner can create multiple workspaces under a group, how those workspaces share or separate billing, and whether the 30-day trial is one-time per user or per legal company. Do not bypass the existing one-trial claim or grant repeated trials as a shortcut.

## Security findings

- The `organization_trial_claims` table has RLS enabled and no client policies. Its inspected table grants are limited to `postgres` and `service_role`; this is a deliberate server-only boundary, not a reason to add broad authenticated policies.
- Supabase's security advisor currently reports **Leaked Password Protection Disabled**. This should be treated as a public-release security blocker. It was not enabled during this review because it changes authentication acceptance behavior and requires owner approval.
- The advisor also reports the server-only trial-claims table as RLS-enabled-without-policy. Keep it inaccessible to `anon` and `authenticated`; document/confirm the intentional server-only access model rather than opening it.
- The trial trigger currently hardcodes 30 days while the plan table also stores `trial_days`. These values match today, but can drift if the plan configuration changes. A reviewed migration should make the configured duration the single source of truth or add an invariant that prevents mismatch.

## Next release gates

1. Decide and document the multi-company owner/group and one-time-trial policy.
2. Align the trial trigger's duration with the plan configuration and add tests for first claim, repeat claim, rollback, and missing plan.
3. Obtain explicit approval to enable leaked-password protection in the development Auth project, then verify signup, login, password reset, and existing-user behavior.
4. Test company isolation with two organizations and owner/admin/employee/customer roles; do not rely only on the client-side organization filter.
5. Keep production untouched until every gate passes and the owner approves release.



## Owner multi-company decision resolved (2026-12-09)

The owner approved four separate Prestige company workspaces under one owner account, sharing one original 30-day trial window. The trial start and expiration dates must be identical across all workspaces; adding a workspace never restarts the trial. Each company remains a separate organization with its own records, roles, permissions, branches, and provider connections. Billing after the shared trial remains separate per workspace for now; group invoicing is not part of this change.

Implementation is now on the development branch:
- Owner-only add-company flow in the app, with refreshed explicit workspace choices.
- Server-side creation allows another workspace only if all existing memberships are owner memberships and each organization was created by the same authenticated user.
- Development migration updates the owner-trial trigger so each additional organization gets its own plan/module rows with the original claim's exact start/end timestamps. The claim remains one-per-user and is row-locked to serialize concurrent creation.
- No Prestige workspace was created and no trial was consumed for testing. A real end-to-end test still needs an explicitly approved owner login or test account.
