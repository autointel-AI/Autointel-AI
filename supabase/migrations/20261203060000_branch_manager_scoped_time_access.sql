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
