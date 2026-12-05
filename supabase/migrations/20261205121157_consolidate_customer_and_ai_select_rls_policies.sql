-- Consolidate equivalent SELECT access paths into one permissive policy per table.
-- The OR predicates preserve the prior policy semantics exactly; restrictive
-- tenant/branch gates continue to apply independently.

drop policy if exists "Organization members can view customers" on public.customers;
drop policy if exists customers_portal_self_select on public.customers;
create policy customers_authenticated_select
on public.customers
for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = customers.organization_id
      and m.user_id = (select auth.uid())
  )
  or exists (
    select 1 from public.customer_portal_access a
    where a.organization_id = customers.organization_id
      and a.customer_id = customers.id
      and a.user_id = (select auth.uid())
      and a.is_active
  )
);

drop policy if exists "Organization admins can view AI usage" on public.ai_usage_events;
drop policy if exists "Users can view their own AI usage" on public.ai_usage_events;
create policy ai_usage_events_authenticated_select
on public.ai_usage_events
for select to authenticated
using (
  private.is_org_admin(organization_id)
  or (
    user_id = (select auth.uid())
    and exists (
      select 1 from public.organization_memberships m
      where m.organization_id = ai_usage_events.organization_id
        and m.user_id = (select auth.uid())
    )
  )
);

drop policy if exists customer_portal_actions_admin_select on public.customer_portal_actions;
drop policy if exists customer_portal_actions_customer_select on public.customer_portal_actions;
create policy customer_portal_actions_authenticated_select
on public.customer_portal_actions
for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = customer_portal_actions.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text, 'admin'::text])
  )
  or exists (
    select 1 from public.customer_portal_access a
    where a.organization_id = customer_portal_actions.organization_id
      and a.customer_id = customer_portal_actions.customer_id
      and a.user_id = (select auth.uid())
      and a.is_active
  )
);
