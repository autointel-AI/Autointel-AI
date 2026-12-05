-- Enforce branch membership on branch-assigned collision estimates.
-- NULL branch_id continues to represent workspace-wide estimates.
DROP POLICY IF EXISTS "Collision estimates branch scope select" ON public.collision_estimates;
CREATE POLICY "Collision estimates branch scope select"
ON public.collision_estimates AS RESTRICTIVE FOR SELECT TO authenticated
USING (
  branch_id IS NULL
  OR private.is_org_admin(organization_id)
  OR EXISTS (
    SELECT 1 FROM public.organization_branch_memberships bm
    WHERE bm.organization_id=collision_estimates.organization_id
      AND bm.branch_id=collision_estimates.branch_id
      AND bm.user_id=(SELECT auth.uid())
      AND COALESCE(bm.department,'general') IN ('general','service','collision','body_shop','parts')
  )
);

DROP POLICY IF EXISTS "Collision estimates branch scope insert" ON public.collision_estimates;
CREATE POLICY "Collision estimates branch scope insert"
ON public.collision_estimates AS RESTRICTIVE FOR INSERT TO authenticated
WITH CHECK (
  branch_id IS NULL
  OR private.is_org_admin(organization_id)
  OR EXISTS (
    SELECT 1 FROM public.organization_branch_memberships bm
    WHERE bm.organization_id=collision_estimates.organization_id
      AND bm.branch_id=collision_estimates.branch_id
      AND bm.user_id=(SELECT auth.uid())
      AND COALESCE(bm.department,'general') IN ('general','service','collision','body_shop')
  )
);

DROP POLICY IF EXISTS "Collision estimates branch scope update" ON public.collision_estimates;
CREATE POLICY "Collision estimates branch scope update"
ON public.collision_estimates AS RESTRICTIVE FOR UPDATE TO authenticated
USING (
  branch_id IS NULL
  OR private.is_org_admin(organization_id)
  OR EXISTS (
    SELECT 1 FROM public.organization_branch_memberships bm
    WHERE bm.organization_id=collision_estimates.organization_id
      AND bm.branch_id=collision_estimates.branch_id
      AND bm.user_id=(SELECT auth.uid())
      AND COALESCE(bm.department,'general') IN ('general','service','collision','body_shop')
  )
)
WITH CHECK (
  branch_id IS NULL
  OR private.is_org_admin(organization_id)
  OR EXISTS (
    SELECT 1 FROM public.organization_branch_memberships bm
    WHERE bm.organization_id=collision_estimates.organization_id
      AND bm.branch_id=collision_estimates.branch_id
      AND bm.user_id=(SELECT auth.uid())
      AND COALESCE(bm.department,'general') IN ('general','service','collision','body_shop')
  )
);

DROP POLICY IF EXISTS "Collision estimates branch scope delete" ON public.collision_estimates;
CREATE POLICY "Collision estimates branch scope delete"
ON public.collision_estimates AS RESTRICTIVE FOR DELETE TO authenticated
USING (
  branch_id IS NULL
  OR private.is_org_admin(organization_id)
  OR EXISTS (
    SELECT 1 FROM public.organization_branch_memberships bm
    WHERE bm.organization_id=collision_estimates.organization_id
      AND bm.branch_id=collision_estimates.branch_id
      AND bm.user_id=(SELECT auth.uid())
      AND COALESCE(bm.department,'general') IN ('general','service','collision','body_shop')
  )
);
