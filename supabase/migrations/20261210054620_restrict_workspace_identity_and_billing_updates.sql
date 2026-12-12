revoke update on public.organizations from authenticated;
grant update (name, organization_type) on public.organizations to authenticated;
revoke update on public.organization_memberships from authenticated;
grant update (role, job_title) on public.organization_memberships to authenticated;
