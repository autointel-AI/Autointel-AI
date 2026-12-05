-- Track insurer responses to collision estimate supplements.
ALTER TABLE public.collision_estimates
  ADD COLUMN IF NOT EXISTS supplement_status text,
  ADD COLUMN IF NOT EXISTS insurer_approved_amount numeric(12,2),
  ADD COLUMN IF NOT EXISTS insurer_response_date date,
  ADD COLUMN IF NOT EXISTS insurer_response_notes text;

CREATE INDEX IF NOT EXISTS collision_estimates_org_supplement_status_idx
  ON public.collision_estimates (organization_id, supplement_status, created_at DESC)
  WHERE estimate_type = 'supplement';

COMMENT ON COLUMN public.collision_estimates.supplement_status IS
  'Internal tracking of an insurer supplement response; does not indicate an external system submission.';
COMMENT ON COLUMN public.collision_estimates.insurer_approved_amount IS
  'Amount recorded by staff from an insurer response; must be verified against insurer documentation.';
