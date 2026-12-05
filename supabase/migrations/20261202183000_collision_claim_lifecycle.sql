-- Extend collision estimates with insurance claim workflow metadata.
ALTER TABLE public.collision_estimates
  ADD COLUMN IF NOT EXISTS claim_status text NOT NULL DEFAULT 'intake',
  ADD COLUMN IF NOT EXISTS date_of_loss date,
  ADD COLUMN IF NOT EXISTS adjuster_name text,
  ADD COLUMN IF NOT EXISTS adjuster_email text,
  ADD COLUMN IF NOT EXISTS adjuster_phone text,
  ADD COLUMN IF NOT EXISTS deductible numeric(12,2) NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS authorization_status text NOT NULL DEFAULT 'pending';

CREATE INDEX IF NOT EXISTS collision_estimates_org_claim_status_idx
  ON public.collision_estimates (organization_id, claim_status, created_at DESC);

COMMENT ON COLUMN public.collision_estimates.claim_status IS
  'Operational claim stage managed by the repair business; not an insurer-system status.';
COMMENT ON COLUMN public.collision_estimates.authorization_status IS
  'Customer/insurer repair authorization tracking; does not constitute external approval.';
