-- Track AutoIntel AI Gateway usage and permit each user to see their own quota.
create table public.ai_usage_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  conversation_id uuid references public.ai_conversations(id) on delete set null,
  provider text not null default 'vercel_ai_gateway',
  model text not null,
  input_tokens integer not null default 0,
  output_tokens integer not null default 0,
  total_tokens integer not null default 0,
  request_status text not null default 'success' check (request_status in ('success','failed','rate_limited')),
  created_at timestamptz not null default now()
);
create index ai_usage_events_org_created_idx on public.ai_usage_events(organization_id,created_at desc);
create index ai_usage_events_user_created_idx on public.ai_usage_events(user_id,created_at desc);
alter table public.ai_usage_events enable row level security;
grant select, insert on public.ai_usage_events to authenticated;
create policy "Organization admins can view AI usage" on public.ai_usage_events
for select to authenticated using (private.is_org_admin(organization_id));
create policy "Users can view their own AI usage" on public.ai_usage_events
for select to authenticated using (
  user_id=(select auth.uid()) and exists (
    select 1 from public.organization_memberships m
    where m.organization_id=ai_usage_events.organization_id and m.user_id=(select auth.uid())
  )
);
create policy "Users can log their own AI usage" on public.ai_usage_events
for insert to authenticated with check (
  user_id=(select auth.uid()) and exists (
    select 1 from public.organization_memberships m
    where m.organization_id=ai_usage_events.organization_id and m.user_id=(select auth.uid())
  )
);
