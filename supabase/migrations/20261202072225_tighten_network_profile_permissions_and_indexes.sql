revoke insert on public.network_provider_profiles from authenticated;
grant insert (
  organization_id, company_name, categories, description, contact_phone,
  contact_email, website_url, street_address, city, state, postal_code,
  service_radius_miles, accepts_referrals, created_by
) on public.network_provider_profiles to authenticated;

create index if not exists network_provider_created_by_idx
  on public.network_provider_profiles(created_by);
create index if not exists network_provider_verified_by_idx
  on public.network_provider_profiles(verified_by);
