create unique index organizations_founding_owner_unique_name on public.organizations (created_by, lower(btrim(name))) where is_founding_owner is true;
