create table if not exists public.dealer_provider_connections (
  organization_id uuid not null references public.organizations (id) on delete cascade,
  provider_key text not null,
  status text not null default 'requested',
  connection_mode text not null default 'partner_api',
  created_by uuid references auth.users (id) on delete set null,
  updated_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (organization_id, provider_key),
  constraint dealer_provider_connections_provider_key_check
    check (provider_key in ('carfax', 'autocheck', 'nmvtis', 'repairlink')),
  constraint dealer_provider_connections_status_check
    check (status in ('not_connected', 'requested', 'approval_pending', 'sandbox_testing', 'connected', 'paused', 'rejected')),
  constraint dealer_provider_connections_mode_check
    check (connection_mode in ('external_web', 'partner_api', 'oauth'))
);

comment on table public.dealer_provider_connections is
  'Organization-scoped vendor onboarding metadata only. Never store vendor passwords, API keys, OAuth tokens, or other provider secrets in this table. A requested status is not a verified connection.';

alter table public.dealer_provider_connections enable row level security;

revoke all on table public.dealer_provider_connections from anon, public;
grant select, insert, update on table public.dealer_provider_connections to authenticated;

create policy "Organization members can view provider connection status"
  on public.dealer_provider_connections
  for select
  to authenticated
  using (
    exists (
      select 1
      from public.organization_memberships m
      where m.organization_id = dealer_provider_connections.organization_id
        and m.user_id = (select auth.uid())
    )
  );

create policy "Organization owners and admins can request provider connections"
  on public.dealer_provider_connections
  for insert
  to authenticated
  with check (
    status = 'requested'
    and created_by = (select auth.uid())
    and updated_by = (select auth.uid())
    and exists (
      select 1
      from public.organization_memberships m
      where m.organization_id = dealer_provider_connections.organization_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin')
    )
  );

create policy "Organization owners and admins can update pending provider requests"
  on public.dealer_provider_connections
  for update
  to authenticated
  using (
    status = 'requested'
    and exists (
      select 1
      from public.organization_memberships m
      where m.organization_id = dealer_provider_connections.organization_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin')
    )
  )
  with check (
    status = 'requested'
    and updated_by = (select auth.uid())
    and exists (
      select 1
      from public.organization_memberships m
      where m.organization_id = dealer_provider_connections.organization_id
        and m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin')
    )
  );
