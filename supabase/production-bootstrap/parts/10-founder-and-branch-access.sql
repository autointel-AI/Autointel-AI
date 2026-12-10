-- AutoIntel clean-install bootstrap, ordered migration group 10-founder-and-branch-access.
-- Review and test before production use.

-- Migration 20261207182501 employee_branch_scope_vehicle_children

-- Extend the branch boundary to vehicle-linked records that do not carry
-- branch_id themselves; the owning vehicle is the source of branch ownership.
do $$
declare item record;
begin
  for item in select * from (values
    ('vehicle_recall_records','vehicles'),
    ('vehicle_service_reminders','vehicles'),
    ('vehicle_reports','vehicles'),
    ('vehicle_lifecycle_events','vehicles'),
    ('vehicle_maintenance','service'),
    ('vehicle_ownership_events','vehicles'),
    ('vehicle_inspection_photos','vehicles'),
    ('dealer_vehicle_media','vehicles'),
    ('vehicle_appraisals','sales'),
    ('vehicle_deal_records','sales'),
    ('vehicle_listing_profiles','vehicles')
  ) as x(table_name,permission_key)
  loop
    if to_regclass('public.'||item.table_name) is not null
       and exists(select 1 from information_schema.columns c where c.table_schema='public' and c.table_name=item.table_name and c.column_name='vehicle_id') then
      execute format('drop policy if exists employee_branch_scope_vehicle_parent_%I on public.%I',item.table_name,item.table_name);
      execute format(
        'create policy %I on public.%I as restrictive for all to authenticated using (exists (select 1 from public.vehicles v where v.id=%I.vehicle_id and v.organization_id=%I.organization_id and private.has_org_branch_access(v.organization_id,v.branch_id,null))) with check (exists (select 1 from public.vehicles v where v.id=%I.vehicle_id and v.organization_id=%I.organization_id and private.has_org_branch_access(v.organization_id,v.branch_id,null)))',
        'employee_branch_scope_vehicle_parent_'||item.table_name,item.table_name,item.table_name,item.table_name,item.table_name,item.table_name
      );
    end if;
  end loop;
end $$;


-- Migration 20261207182504 restrict_vehicle_branch_permission_bypass

-- Enforce vehicle module permissions and branch scope even when legacy
-- permissive policies overlap. PostgreSQL permissive policies OR together;
-- these restrictive policies make the access requirements conjunctive.
-- Customer portal users retain read-only access to their own linked vehicles.

create policy vehicles_release_select_guard
  on public.vehicles
  as restrictive
  for select
  to authenticated
  using (
    (
      private.has_org_permission(organization_id, 'vehicles')
      and private.has_org_branch_access(organization_id, branch_id, null)
    )
    or (
      customer_id is not null
      and exists (
        select 1
        from public.customer_portal_access a
        where a.organization_id = vehicles.organization_id
          and a.customer_id = vehicles.customer_id
          and a.user_id = (select auth.uid())
          and a.is_active
      )
    )
  );

create policy vehicles_release_insert_guard
  on public.vehicles
  as restrictive
  for insert
  to authenticated
  with check (
    created_by = (select auth.uid())
    and private.has_org_permission(organization_id, 'vehicles')
    and private.has_org_branch_access(organization_id, branch_id, null)
  );

create policy vehicles_release_update_guard
  on public.vehicles
  as restrictive
  for update
  to authenticated
  using (
    private.has_org_permission(organization_id, 'vehicles')
    and private.has_org_branch_access(organization_id, branch_id, null)
  )
  with check (
    private.has_org_permission(organization_id, 'vehicles')
    and private.has_org_branch_access(organization_id, branch_id, null)
  );

create policy vehicles_release_delete_guard
  on public.vehicles
  as restrictive
  for delete
  to authenticated
  using (
    private.has_org_permission(organization_id, 'vehicles')
    and private.has_org_branch_access(organization_id, branch_id, null)
  );

-- Sales child records inherit the vehicle's organization and branch boundary.
create policy vehicle_appraisals_release_guard
  on public.vehicle_appraisals
  as restrictive
  for all
  to authenticated
  using (
    private.has_org_permission(organization_id, 'sales')
    and exists (
      select 1 from public.vehicles v
      where v.id = vehicle_appraisals.vehicle_id
        and v.organization_id = vehicle_appraisals.organization_id
        and private.has_org_branch_access(v.organization_id, v.branch_id, 'sales')
    )
  )
  with check (
    private.has_org_permission(organization_id, 'sales')
    and exists (
      select 1 from public.vehicles v
      where v.id = vehicle_appraisals.vehicle_id
        and v.organization_id = vehicle_appraisals.organization_id
        and private.has_org_branch_access(v.organization_id, v.branch_id, 'sales')
    )
  );

create policy vehicle_deal_records_release_guard
  on public.vehicle_deal_records
  as restrictive
  for all
  to authenticated
  using (
    private.has_org_permission(organization_id, 'sales')
    and exists (
      select 1 from public.vehicles v
      where v.id = vehicle_deal_records.vehicle_id
        and v.organization_id = vehicle_deal_records.organization_id
        and private.has_org_branch_access(v.organization_id, v.branch_id, 'sales')
    )
  )
  with check (
    private.has_org_permission(organization_id, 'sales')
    and exists (
      select 1 from public.vehicles v
      where v.id = vehicle_deal_records.vehicle_id
        and v.organization_id = vehicle_deal_records.organization_id
        and private.has_org_branch_access(v.organization_id, v.branch_id, 'sales')
    )
  );

create policy vehicle_reports_release_guard
  on public.vehicle_reports
  as restrictive
  for all
  to authenticated
  using (
    private.has_org_permission(organization_id, 'vehicles')
    and exists (
      select 1 from public.vehicles v
      where v.id = vehicle_reports.vehicle_id
        and v.organization_id = vehicle_reports.organization_id
        and private.has_org_branch_access(v.organization_id, v.branch_id, null)
    )
  )
  with check (
    private.has_org_permission(organization_id, 'vehicles')
    and exists (
      select 1 from public.vehicles v
      where v.id = vehicle_reports.vehicle_id
        and v.organization_id = vehicle_reports.organization_id
        and private.has_org_branch_access(v.organization_id, v.branch_id, null)
    )
  );


-- Migration 20261207193203 create_user_preferences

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

-- Migration 20261207193506 create_dealer_provider_connections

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


-- Migration 20261207193812 add_founding_owner_access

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
