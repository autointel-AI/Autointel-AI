-- Store an internal total-loss valuation worksheet with each collision claim.
ALTER TABLE public.collision_estimates
  ADD COLUMN IF NOT EXISTS total_loss_analysis jsonb NOT NULL DEFAULT '{}'::jsonb;

COMMENT ON COLUMN public.collision_estimates.total_loss_analysis IS
  'Internal editable total-loss worksheet; values are estimates and are not insurer valuations or settlement determinations.';
