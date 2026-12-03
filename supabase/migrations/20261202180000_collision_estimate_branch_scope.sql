-- Add branch ownership to collision estimates.
-- Existing estimates remain workspace-wide (branch_id IS NULL).
ALTER TABLE public.collision_estimates
  ADD COLUMN IF NOT EXISTS branch_id uuid;

-- Enforce same-organization branch ownership at the database layer.
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname='collision_estimates_branch_org_fk'
      AND conrelid='public.collision_estimates'::regclass
  ) THEN
    ALTER TABLE public.collision_estimates
      ADD CONSTRAINT collision_estimates_branch_org_fk
      FOREIGN KEY (branch_id,organization_id)
      REFERENCES public.organization_branches(id,organization_id)
      ON DELETE RESTRICT;
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS collision_estimates_org_branch_created_idx
  ON public.collision_estimates (organization_id, branch_id, created_at DESC);

COMMENT ON COLUMN public.collision_estimates.branch_id IS
  'Optional organization branch responsible for this collision estimate; NULL means workspace-wide.';
