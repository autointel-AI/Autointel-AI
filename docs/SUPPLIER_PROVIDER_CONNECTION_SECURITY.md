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
