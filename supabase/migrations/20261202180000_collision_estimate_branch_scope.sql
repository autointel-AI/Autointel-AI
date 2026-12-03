-- Add branch ownership to collision estimates.
-- Existing estimates remain workspace-wide (branch_id IS NULL).
ALTER TABLE public.collision_estimates
  ADD COLUMN IF NOT EXISTS branch_id uuid
  REFERENCES public.organization_branches(id)
  ON DELETE SET NULL;

CREATE INDEX IF NOT EXISTS collision_estimates_org_branch_created_idx
  ON public.collision_estimates (organization_id, branch_id, created_at DESC);

COMMENT ON COLUMN public.collision_estimates.branch_id IS
  'Optional organization branch responsible for this collision estimate; NULL means workspace-wide.';
