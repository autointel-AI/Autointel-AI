-- Set the default and active platform plans to a 30-day free trial.
-- This migration is intentionally applied only when the verified development
-- Supabase project is migrated; do not run it against production before release approval.

ALTER TABLE public.subscription_plans
  ALTER COLUMN trial_days SET DEFAULT 30;

UPDATE public.subscription_plans
SET trial_days = 30,
    updated_at = now()
WHERE is_active = true
  AND trial_days <> 30;
