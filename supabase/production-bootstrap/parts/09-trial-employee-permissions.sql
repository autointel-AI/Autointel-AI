-- AutoIntel clean-install bootstrap, ordered migration group 09-trial-employee-permissions.
-- Review and test before production use.

-- Migration 20261205154737 preserve_trial_claim_after_workspace_deletion

-- Preserve the one-trial-per-user claim even if the original workspace is deleted.
ALTER TABLE public.organization_trial_claims
  ALTER COLUMN organization_id DROP NOT NULL;

ALTER TABLE public.organization_trial_claims
  DROP CONSTRAINT IF EXISTS organization_trial_claims_organization_id_fkey;

ALTER TABLE public.organization_trial_claims
  ADD CONSTRAINT organization_trial_claims_organization_id_fkey
  FOREIGN KEY (organization_id)
  REFERENCES public.organizations(id)
  ON DELETE SET NULL;


-- Migration 20261205155647 gate_parts_purchasing_by_subscription

-- Enforce the Parts Inventory subscription at the database boundary.
-- These restrictive policies compose with existing organization, role, and branch policies.
CREATE POLICY module_entitlement_gate_parts_inventory
  ON public.parts_inventory
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (private.has_org_module_access(organization_id, ARRAY['parts_inventory']::text[]))
  WITH CHECK (private.has_org_module_access(organization_id, ARRAY['parts_inventory']::text[]));

CREATE POLICY module_entitlement_gate_parts_inventory_movements
  ON public.parts_inventory_movements
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (private.has_org_module_access(organization_id, ARRAY['parts_inventory']::text[]))
  WITH CHECK (private.has_org_module_access(organization_id, ARRAY['parts_inventory']::text[]));

CREATE POLICY module_entitlement_gate_purchase_orders
  ON public.purchase_orders
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (private.has_org_module_access(organization_id, ARRAY['parts_inventory']::text[]))
  WITH CHECK (private.has_org_module_access(organization_id, ARRAY['parts_inventory']::text[]));

CREATE POLICY module_entitlement_gate_purchase_order_lines
  ON public.purchase_order_lines
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (private.has_org_module_access(organization_id, ARRAY['parts_inventory']::text[]))
  WITH CHECK (private.has_org_module_access(organization_id, ARRAY['parts_inventory']::text[]));

-- Migration 20261205163356 configure_dealer_and_service_module_pricing

update public.subscription_catalog
set monthly_price_cents = 14900,
    annual_price_cents = 151980,
    pricing_status = 'configured',
    updated_at = now()
where product_code = 'dealer_management'
  and product_type = 'platform_module'
  and monthly_price_cents is null
  and annual_price_cents is null
  and pricing_status = 'needs_configuration';

update public.subscription_catalog
set monthly_price_cents = 8900,
    annual_price_cents = 90780,
    pricing_status = 'configured',
    updated_at = now()
where product_code = 'service_management'
  and product_type = 'platform_module'
  and monthly_price_cents is null
  and annual_price_cents is null
  and pricing_status = 'needs_configuration';

-- Migration 20261207182256 employee_job_titles_and_role_profiles

-- Separate the employee's job title from the security role used for access control.
alter table public.organization_memberships
  add column if not exists job_title text not null default 'Employee';
alter table public.organization_employee_invites
  add column if not exists job_title text not null default 'Employee';

alter table public.organization_memberships
  drop constraint if exists organization_memberships_job_title_check,
  add constraint organization_memberships_job_title_check
  check (job_title = any (array[
    'Owner','General Manager','Sales Manager','Sales Representative',
    'Finance Manager','Finance Specialist','Service Manager','Service Advisor',
    'Technician','Parts Manager','Parts Specialist','Collision Manager',
    'Estimator','Collision Technician','Rental Manager','Rental Agent',
    'Dispatcher','Tow Operator','Branch Manager','Employee'
  ]::text[]));

alter table public.organization_employee_invites
  drop constraint if exists organization_employee_invites_job_title_check,
  add constraint organization_employee_invites_job_title_check
  check (job_title = any (array[
    'General Manager','Sales Manager','Sales Representative',
    'Finance Manager','Finance Specialist','Service Manager','Service Advisor',
    'Technician','Parts Manager','Parts Specialist','Collision Manager',
    'Estimator','Collision Technician','Rental Manager','Rental Agent',
    'Dispatcher','Tow Operator','Branch Manager','Employee'
  ]::text[]));

update public.organization_memberships
set job_title = case
  when role='owner' then 'Owner'
  when role='admin' then 'General Manager'
  when role='technician' then 'Technician'
  when role='dispatcher' then 'Dispatcher'
  when role='driver' then 'Tow Operator'
  else 'Employee'
end
where job_title='Employee';


-- Migration 20261207182258 employee_module_permissions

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


-- Migration 20261207182444 branch_manager_scoped_time_access

-- Explicit branch-manager capability. This is separate from organization admin.
-- Only owners/admins can grant or revoke this flag through the existing assignment RLS.
ALTER TABLE public.organization_branch_memberships
  ADD COLUMN IF NOT EXISTS is_branch_manager boolean NOT NULL DEFAULT false;

CREATE OR REPLACE FUNCTION private.is_branch_manager(
  p_organization_id uuid,
  p_branch_id uuid
) RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.organization_branch_memberships bm
    WHERE bm.organization_id = p_organization_id
      AND bm.branch_id = p_branch_id
      AND bm.user_id = (SELECT auth.uid())
      AND bm.is_branch_manager = true
  );
$$;

REVOKE ALL ON FUNCTION private.is_branch_manager(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION private.is_branch_manager(uuid, uuid) TO authenticated;

-- Team time records: employees retain access to their own records, admins see
-- the organization, and a designated branch manager sees only their branch.
DROP POLICY IF EXISTS "Employees and admins view time entries" ON public.employee_time_entries;
CREATE POLICY "Employees admins and branch managers view time entries"
ON public.employee_time_entries FOR SELECT TO authenticated
USING (
  user_id = (SELECT auth.uid())
  OR private.is_org_admin(organization_id)
  OR (branch_id IS NOT NULL AND private.is_branch_manager(organization_id, branch_id))
);

DROP POLICY IF EXISTS "Employees and admins view time breaks" ON public.employee_time_breaks;
CREATE POLICY "Employees admins and branch managers view time breaks"
ON public.employee_time_breaks FOR SELECT TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM public.employee_time_entries e
    WHERE e.id = employee_time_breaks.time_entry_id
      AND e.organization_id = employee_time_breaks.organization_id
      AND (
        e.user_id = (SELECT auth.uid())
        OR private.is_org_admin(e.organization_id)
        OR (e.branch_id IS NOT NULL AND private.is_branch_manager(e.organization_id, e.branch_id))
      )
  )
);

DROP POLICY IF EXISTS "Employees and admins view time audit" ON public.employee_time_entry_audit;
CREATE POLICY "Employees admins and branch managers view time audit"
ON public.employee_time_entry_audit FOR SELECT TO authenticated
USING (
  EXISTS (
    SELECT 1
    FROM public.employee_time_entries e
    WHERE e.id = employee_time_entry_audit.time_entry_id
      AND e.organization_id = employee_time_entry_audit.organization_id
      AND (
        e.user_id = (SELECT auth.uid())
        OR private.is_org_admin(e.organization_id)
        OR (e.branch_id IS NOT NULL AND private.is_branch_manager(e.organization_id, e.branch_id))
      )
  )
);

-- Preserve the audited correction RPC, but allow a designated manager to
-- correct only another employee's time entry in their assigned branch.
CREATE OR REPLACE FUNCTION public.employee_manager_correct_time(
  p_time_entry_id uuid,
  p_clocked_in_at timestamptz,
  p_clocked_out_at timestamptz,
  p_reason text
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, private, pg_temp
AS $$
DECLARE
  v_user uuid := auth.uid();
  v_org uuid;
  v_branch uuid;
  v_employee uuid;
  v_before jsonb;
  v_is_admin boolean;
BEGIN
  IF v_user IS NULL OR length(btrim(coalesce(p_reason, ''))) < 8 THEN
    RAISE EXCEPTION 'Authentication and a correction reason of at least 8 characters are required';
  END IF;

  SELECT organization_id, branch_id, user_id,
         jsonb_build_object('clocked_in_at', clocked_in_at, 'clocked_out_at', clocked_out_at)
    INTO v_org, v_branch, v_employee, v_before
  FROM public.employee_time_entries
  WHERE id = p_time_entry_id
  FOR UPDATE;

  IF v_org IS NULL THEN
    RAISE EXCEPTION 'Time entry not found';
  END IF;

  SELECT private.is_org_admin(v_org) INTO v_is_admin;

  IF NOT coalesce(v_is_admin, false) THEN
    IF v_branch IS NULL
       OR v_employee = v_user
       OR NOT private.is_branch_manager(v_org, v_branch) THEN
      RAISE EXCEPTION 'Only an organization owner/admin or the assigned branch manager can correct this time entry';
    END IF;
  END IF;

  IF p_clocked_in_at IS NULL
     OR (p_clocked_out_at IS NOT NULL AND p_clocked_out_at <= p_clocked_in_at) THEN
    RAISE EXCEPTION 'Invalid corrected time range';
  END IF;

  UPDATE public.employee_time_entries
  SET clocked_in_at = p_clocked_in_at,
      clocked_out_at = p_clocked_out_at,
      updated_at = now()
  WHERE id = p_time_entry_id;

  INSERT INTO public.employee_time_entry_audit(
    organization_id, time_entry_id, actor_user_id, action,
    before_data, after_data, reason
  )
  VALUES (
    v_org, p_time_entry_id, v_user, 'manager_correction',
    v_before,
    jsonb_build_object('clocked_in_at', p_clocked_in_at, 'clocked_out_at', p_clocked_out_at),
    btrim(p_reason)
  );
END;
$$;

REVOKE ALL ON FUNCTION public.employee_manager_correct_time(uuid, timestamptz, timestamptz, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.employee_manager_correct_time(uuid, timestamptz, timestamptz, text) TO authenticated;


-- Migration 20261207182447 branch_manager_rpc_security_boundary

-- Keep the PostgREST-facing RPC SECURITY INVOKER. The guarded implementation
-- lives in the non-exposed private schema and enforces its own role/branch checks.
CREATE OR REPLACE FUNCTION private.employee_manager_correct_time(
  p_time_entry_id uuid,
  p_clocked_in_at timestamptz,
  p_clocked_out_at timestamptz,
  p_reason text
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_user uuid := auth.uid();
  v_org uuid;
  v_branch uuid;
  v_employee uuid;
  v_before jsonb;
  v_is_admin boolean;
BEGIN
  IF v_user IS NULL OR length(btrim(coalesce(p_reason, ''))) < 8 THEN
    RAISE EXCEPTION 'Authentication and a correction reason of at least 8 characters are required';
  END IF;

  SELECT organization_id, branch_id, user_id,
         jsonb_build_object('clocked_in_at', clocked_in_at, 'clocked_out_at', clocked_out_at)
    INTO v_org, v_branch, v_employee, v_before
  FROM public.employee_time_entries
  WHERE id = p_time_entry_id
  FOR UPDATE;

  IF v_org IS NULL THEN
    RAISE EXCEPTION 'Time entry not found';
  END IF;

  SELECT private.is_org_admin(v_org) INTO v_is_admin;

  IF NOT coalesce(v_is_admin, false) THEN
    IF v_branch IS NULL
       OR v_employee = v_user
       OR NOT private.is_branch_manager(v_org, v_branch) THEN
      RAISE EXCEPTION 'Only an organization owner/admin or the assigned branch manager can correct this time entry';
    END IF;
  END IF;

  IF p_clocked_in_at IS NULL
     OR (p_clocked_out_at IS NOT NULL AND p_clocked_out_at <= p_clocked_in_at) THEN
    RAISE EXCEPTION 'Invalid corrected time range';
  END IF;

  UPDATE public.employee_time_entries
  SET clocked_in_at = p_clocked_in_at,
      clocked_out_at = p_clocked_out_at,
      updated_at = now()
  WHERE id = p_time_entry_id;

  INSERT INTO public.employee_time_entry_audit(
    organization_id, time_entry_id, actor_user_id, action,
    before_data, after_data, reason
  )
  VALUES (
    v_org, p_time_entry_id, v_user, 'manager_correction',
    v_before,
    jsonb_build_object('clocked_in_at', p_clocked_in_at, 'clocked_out_at', p_clocked_out_at),
    btrim(p_reason)
  );
END;
$$;

REVOKE ALL ON FUNCTION private.employee_manager_correct_time(uuid, timestamptz, timestamptz, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION private.employee_manager_correct_time(uuid, timestamptz, timestamptz, text) TO authenticated;

CREATE OR REPLACE FUNCTION public.employee_manager_correct_time(
  p_time_entry_id uuid,
  p_clocked_in_at timestamptz,
  p_clocked_out_at timestamptz,
  p_reason text
) RETURNS void
LANGUAGE sql
SECURITY INVOKER
SET search_path = ''
AS $$
  SELECT private.employee_manager_correct_time(
    p_time_entry_id, p_clocked_in_at, p_clocked_out_at, p_reason
  );
$$;

REVOKE ALL ON FUNCTION public.employee_manager_correct_time(uuid, timestamptz, timestamptz, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.employee_manager_correct_time(uuid, timestamptz, timestamptz, text) TO authenticated;


-- Migration 20261207182450 admin_manage_branch_manager_flags

-- Any organization owner/admin may update branch assignment metadata,
-- including the branch-manager capability. Non-admin users remain excluded.
DROP POLICY IF EXISTS "Admins update branch assignments" ON public.organization_branch_memberships;
CREATE POLICY "Admins update branch assignments"
ON public.organization_branch_memberships
FOR UPDATE TO authenticated
USING (private.is_org_admin(organization_id))
WITH CHECK (private.is_org_admin(organization_id));


-- Migration 20261207182455 employee_branch_scope_enforcement

-- Branch scoping is a restrictive layer: existing permissive organization
-- policies cannot accidentally expose another branch's records to employees.
create or replace function private.has_org_branch_access(
  p_organization_id uuid,
  p_branch_id uuid,
  p_department text default null
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when not exists (
      select 1 from public.organization_memberships m
      where m.organization_id=p_organization_id and m.user_id=(select auth.uid())
    ) then true
    when private.is_org_owner(p_organization_id) or private.is_org_admin(p_organization_id) then true
    when p_branch_id is null then not exists (
      select 1 from public.organization_branches b where b.organization_id=p_organization_id
    )
    else exists (
      select 1 from public.organization_branch_memberships bm
      where bm.organization_id=p_organization_id
        and bm.branch_id=p_branch_id
        and bm.user_id=(select auth.uid())
        and (
          coalesce(bm.is_branch_manager,false)
          or coalesce(bm.department,'general')='general'
          or p_department is null
          or bm.department=p_department
        )
    )
  end;
$$;
revoke all on function private.has_org_branch_access(uuid,uuid,text) from public;
grant execute on function private.has_org_branch_access(uuid,uuid,text) to authenticated;

-- Restrict branch-bearing business records to the employee's assigned branch.
do $$
declare item record;
begin
  for item in select * from (values
    ('vehicles'),
    ('repair_orders'),
    ('collision_damage_cases'),
    ('collision_estimates'),
    ('rental_contracts'),
    ('tow_jobs'),
    ('service_appointments'),
    ('vehicle_inspections'),
    ('parts_inventory'),
    ('parts_supplier_quotes'),
    ('purchase_orders'),
    ('ar_ap_documents'),
    ('ar_ap_recurring_bills'),
    ('financial_transactions')
  ) as x(table_name)
  loop
    if to_regclass('public.'||item.table_name) is not null
       and exists(select 1 from information_schema.columns c where c.table_schema='public' and c.table_name=item.table_name and c.column_name='branch_id') then
      execute format('drop policy if exists employee_branch_scope_gate_%I on public.%I',item.table_name,item.table_name);
      execute format(
        'create policy %I on public.%I as restrictive for all to authenticated using (private.has_org_branch_access(organization_id,branch_id,null)) with check (private.has_org_branch_access(organization_id,branch_id,null))',
        'employee_branch_scope_gate_'||item.table_name,item.table_name
      );
    end if;
  end loop;
end $$;

-- Tasks are scoped to both the assigned branch and the employee's assigned
-- department unless they are a general or branch manager.
drop policy if exists employee_branch_scope_gate_business_tasks on public.business_tasks;
create policy employee_branch_scope_gate_business_tasks on public.business_tasks
as restrictive for all to authenticated
using (private.has_org_branch_access(organization_id,branch_id,department))
with check (private.has_org_branch_access(organization_id,branch_id,department));

-- Child records inherit the branch boundary from their parent vehicle, repair
-- order, appointment, collision case or payable document.
drop policy if exists employee_branch_scope_gate_vehicle_maintenance on public.vehicle_maintenance;
create policy employee_branch_scope_gate_vehicle_maintenance on public.vehicle_maintenance
as restrictive for all to authenticated using (
  exists(select 1 from public.vehicles v where v.id=vehicle_maintenance.vehicle_id
    and v.organization_id=vehicle_maintenance.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
) with check (
  exists(select 1 from public.vehicles v where v.id=vehicle_maintenance.vehicle_id
    and v.organization_id=vehicle_maintenance.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
);

drop policy if exists employee_branch_scope_gate_vehicle_ownership_events on public.vehicle_ownership_events;
create policy employee_branch_scope_gate_vehicle_ownership_events on public.vehicle_ownership_events
as restrictive for all to authenticated using (
  exists(select 1 from public.vehicles v where v.id=vehicle_ownership_events.vehicle_id
    and v.organization_id=vehicle_ownership_events.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
) with check (
  exists(select 1 from public.vehicles v where v.id=vehicle_ownership_events.vehicle_id
    and v.organization_id=vehicle_ownership_events.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
);

drop policy if exists employee_branch_scope_gate_vehicle_lifecycle_events on public.vehicle_lifecycle_events;
create policy employee_branch_scope_gate_vehicle_lifecycle_events on public.vehicle_lifecycle_events
as restrictive for all to authenticated using (
  exists(select 1 from public.vehicles v where v.id=vehicle_lifecycle_events.vehicle_id
    and v.organization_id=vehicle_lifecycle_events.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
) with check (
  exists(select 1 from public.vehicles v where v.id=vehicle_lifecycle_events.vehicle_id
    and v.organization_id=vehicle_lifecycle_events.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
);

drop policy if exists employee_branch_scope_gate_vehicle_reports on public.vehicle_reports;
create policy employee_branch_scope_gate_vehicle_reports on public.vehicle_reports
as restrictive for all to authenticated using (
  exists(select 1 from public.vehicles v where v.id=vehicle_reports.vehicle_id
    and v.organization_id=vehicle_reports.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
) with check (
  exists(select 1 from public.vehicles v where v.id=vehicle_reports.vehicle_id
    and v.organization_id=vehicle_reports.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
);

drop policy if exists employee_branch_scope_gate_vehicle_inspection_photos on public.vehicle_inspection_photos;
create policy employee_branch_scope_gate_vehicle_inspection_photos on public.vehicle_inspection_photos
as restrictive for all to authenticated using (
  exists(select 1 from public.vehicles v where v.id=vehicle_inspection_photos.vehicle_id
    and v.organization_id=vehicle_inspection_photos.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
) with check (
  exists(select 1 from public.vehicles v where v.id=vehicle_inspection_photos.vehicle_id
    and v.organization_id=vehicle_inspection_photos.organization_id
    and private.has_org_branch_access(v.organization_id,v.branch_id,null))
);

drop policy if exists employee_branch_scope_gate_repair_estimates on public.repair_estimates;
create policy employee_branch_scope_gate_repair_estimates on public.repair_estimates
as restrictive for all to authenticated using (
  (repair_order_id is not null and exists(select 1 from public.repair_orders ro
    where ro.id=repair_estimates.repair_order_id and ro.organization_id=repair_estimates.organization_id
      and private.has_org_branch_access(ro.organization_id,ro.branch_id,null)))
  or (repair_order_id is null and vehicle_id is not null and exists(select 1 from public.vehicles v
    where v.id=repair_estimates.vehicle_id and v.organization_id=repair_estimates.organization_id
      and private.has_org_branch_access(v.organization_id,v.branch_id,null)))
  or (repair_order_id is null and vehicle_id is null and private.has_org_branch_access(organization_id,null,null))
) with check (
  (repair_order_id is not null and exists(select 1 from public.repair_orders ro
    where ro.id=repair_estimates.repair_order_id and ro.organization_id=repair_estimates.organization_id
      and private.has_org_branch_access(ro.organization_id,ro.branch_id,null)))
  or (repair_order_id is null and vehicle_id is not null and exists(select 1 from public.vehicles v
    where v.id=repair_estimates.vehicle_id and v.organization_id=repair_estimates.organization_id
      and private.has_org_branch_access(v.organization_id,v.branch_id,null)))
  or (repair_order_id is null and vehicle_id is null and private.has_org_branch_access(organization_id,null,null))
);

do $$
begin
  if to_regclass('public.collision_damage_photos') is not null then
    execute 'drop policy if exists employee_branch_scope_gate_collision_damage_photos on public.collision_damage_photos';
    execute $policy$
create policy employee_branch_scope_gate_collision_damage_photos on public.collision_damage_photos
as restrictive for all to authenticated using (
  exists(select 1 from public.collision_damage_cases c where c.id=collision_damage_photos.damage_case_id
    and c.organization_id=collision_damage_photos.organization_id
    and private.has_org_branch_access(c.organization_id,c.branch_id,null))
) with check (
  exists(select 1 from public.collision_damage_cases c where c.id=collision_damage_photos.damage_case_id
    and c.organization_id=collision_damage_photos.organization_id
    and private.has_org_branch_access(c.organization_id,c.branch_id,null))
);
    $policy$;
  end if;
end $$;

do $$
begin
  if to_regclass('public.service_appointment_events') is not null then
    execute 'drop policy if exists employee_branch_scope_gate_service_appointment_events on public.service_appointment_events';
    execute $policy$
create policy employee_branch_scope_gate_service_appointment_events on public.service_appointment_events
as restrictive for all to authenticated using (
  exists(select 1 from public.service_appointments a where a.id=service_appointment_events.appointment_id
    and a.organization_id=service_appointment_events.organization_id
    and private.has_org_branch_access(a.organization_id,a.branch_id,null))
) with check (
  exists(select 1 from public.service_appointments a where a.id=service_appointment_events.appointment_id
    and a.organization_id=service_appointment_events.organization_id
    and private.has_org_branch_access(a.organization_id,a.branch_id,null))
);
    $policy$;
  end if;
end $$;

drop policy if exists employee_branch_scope_gate_ar_ap_payments on public.ar_ap_payments;
create policy employee_branch_scope_gate_ar_ap_payments on public.ar_ap_payments
as restrictive for all to authenticated using (
  exists(select 1 from public.ar_ap_documents d where d.id=ar_ap_payments.document_id
    and d.organization_id=ar_ap_payments.organization_id
    and private.has_org_branch_access(d.organization_id,d.branch_id,null))
) with check (
  exists(select 1 from public.ar_ap_documents d where d.id=ar_ap_payments.document_id
    and d.organization_id=ar_ap_payments.organization_id
    and private.has_org_branch_access(d.organization_id,d.branch_id,null))
);

drop policy if exists employee_branch_scope_gate_ar_ap_payment_links on public.ar_ap_payment_links;
create policy employee_branch_scope_gate_ar_ap_payment_links on public.ar_ap_payment_links
as restrictive for all to authenticated using (
  exists(select 1 from public.ar_ap_documents d where d.id=ar_ap_payment_links.document_id
    and d.organization_id=ar_ap_payment_links.organization_id
    and private.has_org_branch_access(d.organization_id,d.branch_id,null))
) with check (
  exists(select 1 from public.ar_ap_documents d where d.id=ar_ap_payment_links.document_id
    and d.organization_id=ar_ap_payment_links.organization_id
    and private.has_org_branch_access(d.organization_id,d.branch_id,null))
);

drop policy if exists employee_branch_scope_gate_purchase_order_lines on public.purchase_order_lines;
create policy employee_branch_scope_gate_purchase_order_lines on public.purchase_order_lines
as restrictive for all to authenticated using (
  exists(select 1 from public.purchase_orders po where po.id=purchase_order_lines.purchase_order_id
    and po.organization_id=purchase_order_lines.organization_id
    and private.has_org_branch_access(po.organization_id,po.branch_id,null))
) with check (
  exists(select 1 from public.purchase_orders po where po.id=purchase_order_lines.purchase_order_id
    and po.organization_id=purchase_order_lines.organization_id
    and private.has_org_branch_access(po.organization_id,po.branch_id,null))
);

-- Branch selectors and reports only reveal branches assigned to the current
-- employee; owners and company admins retain organization-wide visibility.
drop policy if exists "Workspace members view organization branches" on public.organization_branches;
create policy "Workspace members view organization branches"
on public.organization_branches for select to authenticated
using (
  private.is_org_owner(organization_id)
  or private.is_org_admin(organization_id)
  or exists(select 1 from public.organization_branch_memberships bm
    where bm.organization_id=organization_branches.organization_id
      and bm.branch_id=organization_branches.id and bm.user_id=(select auth.uid()))
);

