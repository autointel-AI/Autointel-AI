-- Only platform administrators may create a request already adjudicated.
-- Preserve ordinary owner/admin request submission and existing update policies.
create policy subscription_requests_initial_status_guard
on public.organization_subscription_requests
as restrictive for insert to authenticated
with check (status = 'pending' or private.is_platform_admin());
