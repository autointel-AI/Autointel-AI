-- The trial initializer is trigger-only. It must not be callable through PostgREST RPC.
REVOKE ALL ON FUNCTION public.start_first_workspace_trial() FROM PUBLIC, anon, authenticated;
