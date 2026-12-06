CREATE OR REPLACE FUNCTION private.has_org_module_access(
  p_organization_id uuid,
  p_product_codes text[]
)
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  enforcement_enabled boolean;
  founding_owner boolean;
BEGIN
  SELECT o.subscription_enforcement_enabled, o.is_founding_owner
    INTO enforcement_enabled, founding_owner
  FROM public.organizations o
  WHERE o.id = p_organization_id;

  IF NOT FOUND THEN
    RETURN false;
  END IF;

  -- The founding-owner exemption waives AutoIntel platform module fees only.
  -- Existing membership, branch, role and tenant RLS policies still apply.
  IF COALESCE(founding_owner, false) THEN
    RETURN true;
  END IF;

  IF NOT enforcement_enabled THEN
    RETURN true;
  END IF;

  IF NOT EXISTS (
    SELECT 1
    FROM public.organization_plan_subscriptions ps
    WHERE ps.organization_id = p_organization_id
      AND ps.status IN ('active', 'trialing')
      AND (ps.starts_at IS NULL OR ps.starts_at <= now())
      AND (ps.ends_at IS NULL OR ps.ends_at > now())
  ) THEN
    RETURN false;
  END IF;

  RETURN EXISTS (
    SELECT 1
    FROM public.organization_subscriptions os
    JOIN public.subscription_catalog sc ON sc.id = os.catalog_product_id
    WHERE os.organization_id = p_organization_id
      AND os.status IN ('active', 'trialing')
      AND sc.product_code = ANY(p_product_codes)
      AND (os.starts_at IS NULL OR os.starts_at <= now())
      AND (os.ends_at IS NULL OR os.ends_at > now())
  );
END;
$function$;
