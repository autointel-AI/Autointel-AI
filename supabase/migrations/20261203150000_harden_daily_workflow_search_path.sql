-- Harden the SECURITY DEFINER daily workflow runner against temporary-schema shadowing.
-- Built-ins resolve from pg_catalog first; application objects are schema-qualified.
ALTER FUNCTION public.run_autointel_daily_workflows()
  SET search_path = pg_catalog, public, pg_temp;
