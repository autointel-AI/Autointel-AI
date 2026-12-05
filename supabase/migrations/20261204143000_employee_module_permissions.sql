-- Per-employee module permissions. Owner retains full control; company admins
-- retain operational access, while sensitive billing/ownership actions remain owner-only.
create table if not exists public.organization_member_permissions (
  organization_id uuid not null,
  user_id uuid not null,
  permissions jsonb not null default '{}'::jsonb,
  updated_by uuid,
  updated_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  primary key (organization_id,user_id),
  constraint organization_member_permissions_permissions_object
    check (jsonb_typeof(permissions) = 'object'),
  constraint organization_member_permissions_member_fk
    foreign key (organization_id,user_id)
    references public.organization_memberships (organization_id,user_id)
    on delete cascade
);
create index if not exists organization_member_permissions_user_idx
  on public.organization_member_permissions(user_id,organization_id);
alter table public.organization_member_permissions enable row level security;
revoke all on public.organization_member_permissions from anon, authenticated;
grant select on public.organization_member_permissions to authenticated;

drop policy if exists "Members can read their own permission profile" on public.organization_member_permissions;
create policy "Members can read their own permission profile"
on public.organization_member_permissions for select to authenticated
using (user_id = (select auth.uid()) or private.is_org_admin(organization_id));

create or replace function private.has_org_permission(p_organization_id uuid,p_permission text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when p_permission is null or p_permission = '' then false
    when private.is_org_owner(p_organization_id) then true
    when private.is_org_admin(p_organization_id)
      then p_permission not in ('financials','subscriptions','manage_roles','delete_records')
    else coalesce((
      select (p.permissions ->> p_permission)::boolean
      from public.organization_member_permissions p
      where p.organization_id = p_organization_id
        and p.user_id = (select auth.uid())
    ), false)
  end;
$$;
revoke all on function private.has_org_permission(uuid,text) from public;
grant execute on function private.has_org_permission(uuid,text) to authenticated;

-- Existing team members receive a conservative job-title-based starting profile.
insert into public.organization_member_permissions(organization_id,user_id,permissions,updated_by)
select m.organization_id,m.user_id,
  case
    when m.role in ('owner','admin') then '{"dashboard":true,"tasks":true,"vehicles":true,"customers":true,"sales":true,"service":true,"collision":true,"parts":true,"rentals":true,"tow":true,"reports":true,"manage_team":true,"financials":true,"subscriptions":true}'::jsonb
    when m.job_title in ('General Manager') then '{"dashboard":true,"tasks":true,"vehicles":true,"customers":true,"sales":true,"service":true,"collision":true,"parts":true,"rentals":true,"tow":true,"reports":true,"manage_team":true}'::jsonb
    when m.job_title in ('Sales Manager','Sales Representative') then '{"dashboard":true,"tasks":true,"vehicles":true,"customers":true,"sales":true,"reports":true}'::jsonb
    when m.job_title in ('Finance Manager','Finance Specialist') then '{"dashboard":true,"tasks":true,"customers":true,"sales":true,"financials":true,"reports":true}'::jsonb
    when m.job_title in ('Service Manager','Service Advisor') then '{"dashboard":true,"tasks":true,"vehicles":true,"customers":true,"service":true,"parts":true,"reports":true}'::jsonb
    when m.job_title in ('Technician') then '{"dashboard":true,"tasks":true,"vehicles":true,"service":true}'::jsonb
    when m.job_title in ('Parts Manager','Parts Specialist') then '{"dashboard":true,"tasks":true,"vehicles":true,"parts":true,"reports":true}'::jsonb
    when m.job_title in ('Collision Manager','Estimator','Collision Technician') then '{"dashboard":true,"tasks":true,"vehicles":true,"customers":true,"collision":true,"parts":true,"reports":true}'::jsonb
    when m.job_title in ('Rental Manager','Rental Agent') then '{"dashboard":true,"tasks":true,"vehicles":true,"customers":true,"rentals":true,"reports":true}'::jsonb
    when m.job_title in ('Dispatcher','Tow Operator') then '{"dashboard":true,"tasks":true,"tow":true}'::jsonb
    when m.job_title in ('Branch Manager') then '{"dashboard":true,"tasks":true,"vehicles":true,"customers":true,"service":true,"collision":true,"parts":true,"rentals":true,"tow":true,"reports":true}'::jsonb
    else '{"dashboard":true,"tasks":true}'::jsonb
  end,
  null
from public.organization_memberships m
on conflict (organization_id,user_id) do nothing;

-- Database-enforced module gates, in addition to existing tenant and branch rules.
do $$
declare item record;
begin
  for item in select * from (values
    ('vehicles','vehicles'),
    ('customers','customers'),
    ('repair_orders','service'),
    ('repair_estimates','service'),
    ('parts_inventory','parts'),
    ('collision_damage_cases','collision'),
    ('collision_damage_photos','collision'),
    ('collision_estimates','collision'),
    ('rental_contracts','rentals'),
    ('ar_ap_payments','financials')
  ) as x(table_name,permission_key)
  loop
    if to_regclass('public.'||item.table_name) is not null then
      execute format('drop policy if exists %I on public.%I','member_permission_gate_'||item.table_name,item.table_name);
      execute format(
        'create policy %I on public.%I as restrictive for all to authenticated using (private.has_org_permission(organization_id,%L)) with check (private.has_org_permission(organization_id,%L))',
        'member_permission_gate_'||item.table_name,item.table_name,item.permission_key,item.permission_key
      );
    end if;
  end loop;
end $$;
