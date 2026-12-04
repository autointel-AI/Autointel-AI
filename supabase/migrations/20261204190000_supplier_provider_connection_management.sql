-- Provider connection metadata only. Provider credentials remain in Supabase Vault;
-- this table stores only the Vault secret UUID and never the credential itself.
create table if not exists public.supplier_provider_connections (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete restrict,
  branch_id uuid,
  provider_key text not null check (provider_key in ('repairlink','partstech','nexpart')),
  connection_label text not null check (length(btrim(connection_label)) between 2 and 120),
  status text not null default 'requested'
    check (status in ('requested','contract_review','approved_for_build','sandbox_testing','connected','paused','revoked')),
  external_account_ref text,
  credential_secret_id uuid,
  credential_version integer not null default 0 check (credential_version >= 0),
  granted_scopes text[] not null default '{}'::text[],
  last_verified_at timestamptz,
  expires_at timestamptz,
  created_by uuid references auth.users(id) on delete set null,
  updated_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint supplier_provider_connections_connected_guard
    check (status <> 'connected' or (credential_secret_id is not null and last_verified_at is not null)),
  constraint supplier_provider_connections_branch_org_fk
    foreign key (branch_id, organization_id)
    references public.organization_branches(id, organization_id)
    on delete restrict
);

create unique index if not exists supplier_provider_connections_scope_label_uidx
  on public.supplier_provider_connections (
    organization_id,
    coalesce(branch_id, '00000000-0000-0000-0000-000000000000'::uuid),
    provider_key,
    lower(connection_label)
  );
create index if not exists supplier_provider_connections_org_provider_idx
  on public.supplier_provider_connections (organization_id, provider_key, status);

alter table public.supplier_provider_connections enable row level security;
revoke all on public.supplier_provider_connections from public, anon, authenticated;
grant select on public.supplier_provider_connections to authenticated;
grant all on public.supplier_provider_connections to service_role;

create policy supplier_provider_connections_admin_read
  on public.supplier_provider_connections
  for select to authenticated
  using (
    exists (
      select 1
      from public.organization_memberships m
      where m.organization_id = supplier_provider_connections.organization_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner','admin')
    )
  );

comment on table public.supplier_provider_connections is
  'Admin-visible supplier connection metadata. Credentials are stored separately in Supabase Vault; this table contains only a Vault secret UUID.';
comment on column public.supplier_provider_connections.credential_secret_id is
  'Reference to a secret managed in Supabase Vault. Never store tokens, passwords, API keys, or credential payloads in this column.';
comment on column public.supplier_provider_connections.granted_scopes is
  'Non-secret provider permission scope names returned by the authorized provider connection flow.';

create table if not exists public.supplier_provider_connection_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete restrict,
  connection_id uuid not null references public.supplier_provider_connections(id) on delete restrict,
  actor_user_id uuid references auth.users(id) on delete set null,
  event_type text not null check (event_type in ('requested','contract_review_started','approved_for_build','sandbox_started','connected','verification_failed','paused','revoked','credential_rotated')),
  previous_status text,
  new_status text,
  event_note text check (event_note is null or length(event_note) <= 1000),
  created_at timestamptz not null default now()
);

create index if not exists supplier_provider_connection_events_connection_idx
  on public.supplier_provider_connection_events (connection_id, created_at desc);

alter table public.supplier_provider_connection_events enable row level security;
revoke all on public.supplier_provider_connection_events from public, anon, authenticated;
grant select on public.supplier_provider_connection_events to authenticated;
grant insert, select on public.supplier_provider_connection_events to service_role;

create policy supplier_provider_connection_events_admin_read
  on public.supplier_provider_connection_events
  for select to authenticated
  using (
    exists (
      select 1
      from public.organization_memberships m
      where m.organization_id = supplier_provider_connection_events.organization_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner','admin')
    )
  );

comment on table public.supplier_provider_connection_events is
  'Append-only audit trail for supplier connection lifecycle changes. Never include credentials, tokens, or provider response bodies.';
