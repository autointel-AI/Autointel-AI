-- Add a dedicated organization type for automotive finance companies.
-- The company still receives its own isolated organization/workspace and normal owner controls.

ALTER TABLE public.organizations
  DROP CONSTRAINT IF EXISTS organizations_organization_type_check;

ALTER TABLE public.organizations
  ADD CONSTRAINT organizations_organization_type_check
  CHECK (organization_type = ANY (ARRAY[
    'dealer',
    'body_shop',
    'mechanic_shop',
    'rental_company',
    'fleet',
    'platform',
    'towing_company',
    'finance_company'
  ]::text[]));
