-- Customer progress share links: opaque tokens, strict server-only access.
create table if not exists public.customer_progress_links (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  customer_id uuid not null,
  repair_order_id uuid not null,
  branch_id uuid,
  token_hash text not null unique check (length(token_hash) = 64),
  expires_at timestamptz not null,
  revoked_at timestamptz,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  last_accessed_at timestamptz,
  constraint customer_progress_links_customer_org_fk
    foreign key (customer_id, organization_id)
    references public.customers(id, organization_id) on delete cascade,
  constraint customer_progress_links_repair_org_fk
    foreign key (repair_order_id, organization_id)
    references public.repair_orders(id, organization_id) on delete cascade,
  constraint customer_progress_links_expiry_check
    check (expires_at > created_at and expires_at <= created_at + interval '31 days')
);
create index if not exists customer_progress_links_org_repair_idx
  on public.customer_progress_links(organization_id, repair_order_id);
create index if not exists customer_progress_links_expiry_idx
  on public.customer_progress_links(expires_at) where revoked_at is null;

create table if not exists public.customer_progress_link_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  link_id uuid not null references public.customer_progress_links(id) on delete cascade,
  event_type text not null check (event_type in ('created','viewed','revoked','expired','rate_limited')),
  actor_user_id uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);
create index if not exists customer_progress_link_events_link_time_idx
  on public.customer_progress_link_events(link_id, created_at desc);

alter table public.customer_progress_links enable row level security;
alter table public.customer_progress_links force row level security;
alter table public.customer_progress_link_events enable row level security;
alter table public.customer_progress_link_events force row level security;

-- All reads/writes go through the audited Edge Function using service_role.
revoke all on public.customer_progress_links from anon, authenticated;
revoke all on public.customer_progress_link_events from anon, authenticated;
grant all on public.customer_progress_links to service_role;
grant all on public.customer_progress_link_events to service_role;

-- Serialize each link's rolling-window counter to prevent concurrent requests
-- from bypassing the public-view limit. Only service_role may execute this RPC.
create or replace function public.consume_customer_progress_view(
  p_link_id uuid,
  p_organization_id uuid,
  p_max_per_minute integer default 30
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_link public.customer_progress_links%rowtype;
  v_count integer;
begin
  select * into v_link
  from public.customer_progress_links
  where id = p_link_id
    and organization_id = p_organization_id
  for update;

  if not found or v_link.revoked_at is not null or v_link.expires_at <= pg_catalog.now() then
    return false;
  end if;

  select pg_catalog.count(*) into v_count
  from public.customer_progress_link_events
  where link_id = p_link_id
    and organization_id = p_organization_id
    and event_type = 'viewed'
    and created_at >= pg_catalog.now() - interval '1 minute';

  if v_count >= greatest(1, least(coalesce(p_max_per_minute, 30), 120)) then
    insert into public.customer_progress_link_events (organization_id, link_id, event_type)
    values (p_organization_id, p_link_id, 'rate_limited');
    return false;
  end if;

  insert into public.customer_progress_link_events (organization_id, link_id, event_type)
  values (p_organization_id, p_link_id, 'viewed');

  update public.customer_progress_links
  set last_accessed_at = pg_catalog.now()
  where id = p_link_id
    and organization_id = p_organization_id;

  return true;
end;
$$;

revoke all on function public.consume_customer_progress_view(uuid, uuid, integer) from public, anon, authenticated;
grant execute on function public.consume_customer_progress_view(uuid, uuid, integer) to service_role;
