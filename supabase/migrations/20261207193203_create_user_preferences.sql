create table if not exists public.user_preferences (
  user_id uuid primary key references auth.users (id) on delete cascade,
  preferred_locale text not null default 'en',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint user_preferences_preferred_locale_check
    check (preferred_locale in ('en', 'es', 'ar', 'fr', 'de', 'pt'))
);

comment on table public.user_preferences is
  'Per-user interface preferences. Organization currency, tax, country, and legal settings remain organization-scoped.';

alter table public.user_preferences enable row level security;

revoke all on table public.user_preferences from anon, public;
grant select, insert, update on table public.user_preferences to authenticated;

create policy "Users can read their own preferences"
  on public.user_preferences
  for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users can insert their own preferences"
  on public.user_preferences
  for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Users can update their own preferences"
  on public.user_preferences
  for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
