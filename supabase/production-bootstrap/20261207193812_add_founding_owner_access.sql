-- Clean-install replacement for historical development migration 20261207193812.
-- Provision verified founder separately; no entitlement assigned here.
alter table public.organizations
  add column if not exists is_founding_owner boolean not null default false;

comment on column public.organizations.is_founding_owner is
  'Platform-controlled founding-owner entitlement. This flag cannot be set or changed by authenticated client sessions.';

create or replace function public.guard_founding_owner_flag()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
begin
  if coalesce(auth.role(), '') in ('anon', 'authenticated') then
    if tg_op = 'INSERT' and new.is_founding_owner then
      raise exception using
        errcode = '42501',
        message = 'Founding-owner status is controlled by AutoIntel platform administrators.';
    end if;

    if tg_op = 'UPDATE' and new.is_founding_owner is distinct from old.is_founding_owner then
      raise exception using
        errcode = '42501',
        message = 'Founding-owner status is controlled by AutoIntel platform administrators.';
    end if;
  end if;

  return new;
end;
$$;

revoke all on function public.guard_founding_owner_flag() from public, anon, authenticated;

drop trigger if exists organizations_guard_founding_owner_flag on public.organizations;
create trigger organizations_guard_founding_owner_flag
before insert or update of is_founding_owner
on public.organizations
for each row
execute function public.guard_founding_owner_flag();