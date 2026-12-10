# AI usage logging cutover

Candidate backend commit: 2400ceff273b3d6ed49acf7e4d9bd74922039733.

1. Inventory all ai_usage_events writers, including external agents. Verify no client-side writer remains necessary.
2. Configure preview-only SUPABASE_SERVICE_ROLE_KEY securely for the development project. Never use a VITE_ prefix or production credential.
3. Deploy both updated backends to development and verify successful and failed provider requests create correct usage events. Verify employee read scope and model response storage.
4. Only after all writers are verified, apply `revoke insert on public.ai_usage_events from authenticated;` in development. Verify authenticated INSERT denied and service_role INSERT allowed. Save actual migration version.
5. Recheck usage limit and concurrent requests; current count-based limit is not atomic and mobile parity remains unverified.
6. Rollback if needed: restore authenticated INSERT grant (existing RLS still applies) and revert backend together. Do not apply to production without explicit approval.

Blocked: preview deployment daily limit, server credential configuration, runtime tests. This document does not apply SQL or approve release.
