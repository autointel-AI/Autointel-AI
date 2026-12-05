-- Organization branch foundation. Branch assignment to operational records is a separate rollout.
create table if not exists public.organization_branches (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  name text not null check (length(btrim(name)) between 2 and 120),
  branch_code text check (branch_code is null or length(btrim(branch_code)) between 1 and 24),
  phone text,
  email text,
  address_line_1 text,
  address_line_2 text,
  city text,
  region text,
  postal_code text,
  country_code text not null default 'US' check (length(country_code) = 2),
  timezone text,
  is_primary boolean not null default false,
  is_active boolean not null default true,
  notes text,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index if not exists organization_branches_org_name_uidx
  on public.organization_branches (organization_id, lower(name));
create unique index if not exists organization_branches_org_code_uidx
  on public.organization_branches (organization_id, lower(branch_code))
  where branch_code is not null;
create unique index if not exists organization_branches_one_primary_uidx
  on public.organization_branches (organization_id) where is_primary;
create index if not exists organization_branches_org_active_idx
  on public.organization_branches (organization_id, is_active, name);
alter table public.organization_branches enable row level security;
drop policy if exists "Workspace members view organization branches" on public.organization_branches;
create policy "Workspace members view organization branches"
  on public.organization_branches for select to authenticated
  using (exists (
    select 1 from public.organization_memberships m
    where m.organization_id = organization_branches.organization_id
      and m.user_id = (select auth.uid())
  ));
drop policy if exists "Workspace admins create organization branches" on public.organization_branches;
create policy "Workspace admins create organization branches"
  on public.organization_branches for insert to authenticated
  with check (private.is_org_admin(organization_id)
    and (created_by is null or created_by = (select auth.uid())));
drop policy if exists "Workspace admins update organization branches" on public.organization_branches;
create policy "Workspace admins update organization branches"
  on public.organization_branches for update to authenticated
  using (private.is_org_admin(organization_id))
  with check (private.is_org_admin(organization_id)
    and (created_by is null or created_by = (select auth.uid())));
drop policy if exists "Workspace owners delete organization branches" on public.organization_branches;
create policy "Workspace owners delete organization branches"
  on public.organization_branches for delete to authenticated
  using (private.is_org_owner(organization_id));
grant select, insert, update, delete on public.organization_branches to authenticated;
