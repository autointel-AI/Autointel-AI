-- Customer Hub and Customer Portal both use a shared, customer-scoped repair progress timeline.
create table if not exists public.customer_repair_updates (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  customer_id uuid not null,
  repair_order_id uuid not null,
  stage text not null,
  message text not null,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  constraint customer_repair_updates_customer_org_fk
    foreign key (customer_id, organization_id)
    references public.customers(id, organization_id) on delete cascade,
  constraint customer_repair_updates_repair_org_fk
    foreign key (repair_order_id, organization_id)
    references public.repair_orders(id, organization_id) on delete cascade,
  constraint customer_repair_updates_stage_check
    check (stage = any (array[
      'checked_in','diagnosis','estimate_pending','waiting_customer_approval',
      'waiting_insurance_approval','waiting_for_parts','repairs_in_progress',
      'quality_check','ready_for_pickup','completed','on_hold'
    ])),
  constraint customer_repair_updates_message_check
    check (length(trim(message)) between 1 and 2000)
);

create index if not exists customer_repair_updates_org_customer_created_idx
  on public.customer_repair_updates(organization_id, customer_id, created_at desc);
create index if not exists customer_repair_updates_org_repair_created_idx
  on public.customer_repair_updates(organization_id, repair_order_id, created_at desc);

alter table public.customer_repair_updates enable row level security;
revoke all on public.customer_repair_updates from anon, authenticated;
grant select, insert on public.customer_repair_updates to authenticated;

drop policy if exists customer_repair_updates_scoped_select on public.customer_repair_updates;
create policy customer_repair_updates_scoped_select
  on public.customer_repair_updates
  for select
  to authenticated
  using (
    private.is_org_admin(organization_id)
    or (
      private.is_customer_portal_customer(organization_id, customer_id)
      and exists (
        select 1
        from public.repair_orders ro
        where ro.id = customer_repair_updates.repair_order_id
          and ro.organization_id = customer_repair_updates.organization_id
          and ro.customer_id = customer_repair_updates.customer_id
      )
    )
  );

drop policy if exists customer_repair_updates_admin_insert on public.customer_repair_updates;
create policy customer_repair_updates_admin_insert
  on public.customer_repair_updates
  for insert
  to authenticated
  with check (
    private.is_org_admin(organization_id)
    and created_by = (select auth.uid())
    and exists (
      select 1
      from public.repair_orders ro
      where ro.id = customer_repair_updates.repair_order_id
        and ro.organization_id = customer_repair_updates.organization_id
        and ro.customer_id = customer_repair_updates.customer_id
    )
  );

-- Customer Hub must be able to list and disable/re-enable the access links
-- that its owner/admin just granted. Customers can still see only their own link.
drop policy if exists customer_portal_access_admin_select on public.customer_portal_access;
create policy customer_portal_access_admin_select
  on public.customer_portal_access
  for select
  to authenticated
  using (private.is_org_admin(organization_id));
