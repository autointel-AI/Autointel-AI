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
