-- Expand supported organization categories for separate rental and mechanical businesses.
-- Signup metadata is only used to prefill the editable workspace form; it never grants access.
alter table public.organizations
  drop constraint if exists organizations_organization_type_check;

alter table public.organizations
  add constraint organizations_organization_type_check
  check (organization_type = any (array[
    'dealer',
    'body_shop',
    'mechanic_shop',
    'rental_company',
    'fleet',
    'platform',
    'towing_company'
  ]::text[]));
