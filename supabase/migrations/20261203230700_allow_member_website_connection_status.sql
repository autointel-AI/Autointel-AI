drop policy if exists "Owners and admins view website connections" on public.vehicle_website_connections;
create policy "Organization members view website connections" on public.vehicle_website_connections for select to authenticated
 using(exists(select 1 from public.organization_memberships m where m.organization_id=vehicle_website_connections.organization_id and m.user_id=(select auth.uid())));
