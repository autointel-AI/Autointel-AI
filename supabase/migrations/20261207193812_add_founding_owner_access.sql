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

-- Assign the entitlement only when exactly one matching founding workspace exists.
-- If production has not yet been provisioned with the workspace, this is a safe no-op.
do $$
declare
  matching_count integer;
begin
  select count(*) into matching_count
  from public.organizations
  where name = 'Prestige Auto Finance Inc'
    and organization_type = 'dealer';

  if matching_count = 1 then
    update public.organizations
    set is_founding_owner = true,
        updated_at = now()
    where name = 'Prestige Auto Finance Inc'
      and organization_type = 'dealer';
  elsif matching_count > 1 then
    raise exception 'Multiple Prestige Auto Finance Inc workspaces found; refusing ambiguous founding-owner assignment.';
  end if;
end;
$$;
