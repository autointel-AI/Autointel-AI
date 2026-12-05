# Supplier provider connection security

## Purpose

This layer manages the lifecycle and visibility of RepairLink, PartsTech, and Nexpart connections without enabling a provider or accepting credentials prematurely.

## Credential boundary

- Provider passwords, API keys, access tokens, refresh tokens, and OAuth client secrets must never be written to application tables, onboarding notes, logs, browser storage, or Git.
- The connection row stores only a credential_secret_id reference to a secret held separately in Supabase Vault.
- Decrypted Vault access must remain server-side and narrowly scoped. Do not grant authenticated or anon users access to vault.decrypted_secrets.
- A connection cannot enter connected state unless it has a Vault secret reference and a successful verification timestamp.
- The current provider adapters remain disabled by default. A metadata row does not activate an adapter or authorize external calls.

## Lifecycle

1. Requested
2. Contract review
3. Approved for build
4. Sandbox testing
5. Connected (only after approved credentials are securely provisioned and a sandbox verification succeeds)
6. Paused or revoked

The application must not allow a client-side status update to bypass these gates. Connection metadata writes and audit events are server-controlled. Organization owners and admins can read connection status and lifecycle history; ordinary employees cannot.

## Scope

Connections may be organization-wide or limited to one branch. The composite branch/organization foreign key prevents attaching a branch from another organization. A provider subscription entitlement remains a separate prerequisite for search and ordering.

## Audit requirements

Record lifecycle events without secrets, request headers, provider response bodies, or token fragments. Log only the actor, organization, connection, event type, status transition, and a short non-sensitive note.

## Activation gates

Do not enable a live provider adapter until all of the following are verified:
- Written provider agreement and permitted use rights
- Official sandbox credentials and technical documentation
- Secure server-side Vault provisioning and rotation procedure
- Successful sandbox authentication, search, fitment, price, availability, and order tests
- Tenant/branch isolation and idempotent order tests
- Security review and explicit operator activation


## Internal approval workflow

The connection-management Edge Function also supports an internal-only `transition` action. It is separate from organization-owner/admin request and read access.

- Configure `SUPPLIER_PLATFORM_ADMIN_USER_IDS` as a server-side Edge Function secret containing a comma-separated allowlist of trusted AutoIntel platform administrator Auth user UUIDs.
- Do not put this variable in Vite, browser configuration, GitHub source, or customer-facing settings.
- If the variable is absent or the authenticated user is not listed, all lifecycle transitions fail closed.
- The allowed path is `requested → contract_review → approved_for_build → sandbox_testing`; a connection may also be paused or revoked.
- The transition endpoint deliberately cannot set `connected`. That status remains reserved for the later Vault credential-provisioning and successful sandbox-verification flow.
- Every successful transition writes an actor, previous/new status, event type, and optional non-sensitive note to the audit table. Never put credentials or provider response bodies in the note.

## Vault credential provisioning and rotation

- Only an authenticated user in the server-side `SUPPLIER_PLATFORM_ADMIN_USER_IDS` allowlist can invoke `provision_credential` or `rotate_credential`.
- Credential payloads must be JSON objects containing string values, are size-limited, and are passed directly from the authenticated HTTPS request to a service-role-only database function. They are never logged or returned.
- The database function is executable only by `service_role`, uses a fixed search path, locks the organization-scoped connection row, and only accepts connections in `sandbox_testing`.
- First-time provisioning uses `vault.create_secret`; rotation updates the same Vault secret with `vault.update_secret`. The application row stores only the Vault UUID and a version number.
- Every provisioning/rotation event records the platform administrator, status, and a non-sensitive audit note. The endpoint returns only the version and a pending-verification result.
- Provisioning and rotation reset `last_verified_at`. Neither action marks the provider connected. A separate real sandbox authentication and capability test is still required.
- The Vault migration is staged in the private Git branch only. It must not be applied to the connected Supabase project until a separate development database is available and the migration has been reviewed.
