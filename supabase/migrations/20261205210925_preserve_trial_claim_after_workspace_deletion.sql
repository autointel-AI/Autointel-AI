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
