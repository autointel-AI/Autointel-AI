-- Keep the database workspace types aligned with the public signup options.
-- This permits mechanical repair and rental businesses to create their own
-- isolated organization workspaces without changing membership or RLS rules.
alter table public.organizations
  drop constraint if exists organizations_organization_type_check;

alter table public.organizations
  add constraint organizations_organization_type_check
  check (
    organization_type = any (
      array[
        'dealer'::text,
        'body_shop'::text,
        'mechanic_shop'::text,
        'rental_company'::text,
        'fleet'::text,
        'platform'::text,
        'towing_company'::text
      ]
    )
  );
