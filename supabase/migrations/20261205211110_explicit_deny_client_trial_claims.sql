CREATE POLICY organization_trial_claims_deny_client_access
ON public.organization_trial_claims
FOR ALL
TO anon, authenticated
USING (false)
WITH CHECK (false);
