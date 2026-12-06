-- Defense in depth: the founding-owner registry is server-managed only.
-- Existing table grants already exclude anon/authenticated; this explicit deny
-- policy keeps client access closed even if grants are changed accidentally.
DROP POLICY IF EXISTS founding_owner_registry_deny_client_access
  ON public.platform_founding_owner_users;

CREATE POLICY founding_owner_registry_deny_client_access
  ON public.platform_founding_owner_users
  FOR ALL
  TO anon, authenticated
  USING (false)
  WITH CHECK (false);

COMMENT ON POLICY founding_owner_registry_deny_client_access
  ON public.platform_founding_owner_users IS
  'Explicitly denies all client-role access. Only trusted service-role/platform administration may manage founding-owner entitlements.';
