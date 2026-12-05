-- Restrict authenticated listing-profile privileges to the operations used by the UI.
revoke all on public.vehicle_listing_profiles from authenticated;
grant select,insert,update on public.vehicle_listing_profiles to authenticated;
