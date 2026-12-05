-- Any organization owner/admin may update branch assignment metadata,
-- including the branch-manager capability. Non-admin users remain excluded.
DROP POLICY IF EXISTS "Admins update branch assignments" ON public.organization_branch_memberships;
CREATE POLICY "Admins update branch assignments"
ON public.organization_branch_memberships
FOR UPDATE TO authenticated
USING (private.is_org_admin(organization_id))
WITH CHECK (private.is_org_admin(organization_id));
