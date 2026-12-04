-- Keep listing records private to authenticated organization members.
revoke all on public.vehicle_listing_profiles from anon;
revoke all on public.vehicle_website_connections from anon;
