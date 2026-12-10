-- AutoIntel clean-install bootstrap, ordered migration group 12-policy-and-auction.
-- Review and test before production use.

-- Migration 20261208054521 add_missing_foreign_key_indexes


do $$
declare
  fk record;
  cols text;
  idx_name text;
begin
  for fk in
    select c.oid, c.conname, c.conrelid, c.conkey
    from pg_constraint c
    where c.contype='f'
      and c.connamespace='public'::regnamespace
      and not exists (
        select 1
        from pg_index i
        where i.indrelid=c.conrelid
          and i.indisvalid
          and i.indpred is null
          and (
            select array_agg(k.attnum::smallint order by k.ord)
            from unnest(i.indkey::smallint[]) with ordinality k(attnum,ord)
            where k.ord <= cardinality(c.conkey)
          ) = c.conkey
      )
  loop
    select string_agg(format('%I', a.attname), ', ' order by k.ord)
      into cols
    from unnest(fk.conkey) with ordinality k(attnum,ord)
    join pg_attribute a on a.attrelid=fk.conrelid and a.attnum=k.attnum;
    idx_name := 'idx_fk_' || substr(md5(fk.conname),1,16);
    execute format('create index if not exists %I on %s (%s)', idx_name, fk.conrelid::regclass, cols);
  end loop;
end $$;


-- Migration 20261208054712 consolidate_ai_usage_select_policy

begin;
drop policy if exists "Organization admins can view AI usage" on public.ai_usage_events;
drop policy if exists "Users can view their own AI usage" on public.ai_usage_events;
create policy "Users and organization admins can view AI usage"
on public.ai_usage_events
for select
to authenticated
using (
  private.is_org_admin(organization_id)
  or (
    user_id = (select auth.uid())
    and exists (
      select 1
      from public.organization_memberships m
      where m.organization_id = ai_usage_events.organization_id
        and m.user_id = (select auth.uid())
    )
  )
);
commit;

-- Migration 20261208054732 consolidate_customer_and_membership_select_policies

begin;

drop policy if exists customer_portal_access_admin_select on public.customer_portal_access;
drop policy if exists customer_portal_access_customer_select on public.customer_portal_access;
create policy customer_portal_access_combined_select
on public.customer_portal_access for select to authenticated
using (
  private.is_org_admin(organization_id)
  or user_id = (select auth.uid())
  or exists (
    select 1 from public.organization_memberships m
    where m.organization_id = customer_portal_access.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text, 'admin'::text])
  )
);

drop policy if exists customer_portal_actions_admin_select on public.customer_portal_actions;
drop policy if exists customer_portal_actions_customer_select on public.customer_portal_actions;
create policy customer_portal_actions_combined_select
on public.customer_portal_actions for select to authenticated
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

drop policy if exists "Organization members can view customers" on public.customers;
drop policy if exists customers_portal_self_select on public.customers;
create policy customers_combined_select
on public.customers for select to authenticated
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

drop policy if exists "Org admins view organization team" on public.organization_memberships;
drop policy if exists "users can view their own memberships" on public.organization_memberships;
create policy organization_memberships_combined_select
on public.organization_memberships for select to authenticated
using (
  private.is_org_admin(organization_id)
  or user_id = (select auth.uid())
);

commit;

-- Migration 20261208054747 consolidate_ar_ap_select_policies

begin;

drop policy if exists ar_ap_adjustments_owner_admin_select on public.ar_ap_adjustments;
drop policy if exists ar_ap_adjustments_portal_self_select on public.ar_ap_adjustments;
create policy ar_ap_adjustments_combined_select
on public.ar_ap_adjustments for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = ar_ap_adjustments.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text, 'admin'::text])
  )
  or (
    status = 'applied'::text
    and private.is_customer_portal_document(organization_id, document_id)
  )
);

drop policy if exists "Owners and admins can view AR AP documents" on public.ar_ap_documents;
drop policy if exists ar_ap_documents_portal_self_select on public.ar_ap_documents;
create policy ar_ap_documents_combined_select
on public.ar_ap_documents for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = ar_ap_documents.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text, 'admin'::text])
  )
  or (
    direction = 'receivable'::text
    and customer_id is not null
    and exists (
      select 1 from public.customer_portal_access a
      where a.organization_id = ar_ap_documents.organization_id
        and a.customer_id = ar_ap_documents.customer_id
        and a.user_id = (select auth.uid())
        and a.is_active
    )
  )
);

drop policy if exists ar_ap_payment_links_owner_admin_select on public.ar_ap_payment_links;
drop policy if exists ar_ap_payment_links_portal_self_select on public.ar_ap_payment_links;
create policy ar_ap_payment_links_combined_select
on public.ar_ap_payment_links for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = ar_ap_payment_links.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text, 'admin'::text])
  )
  or (
    status = 'active'::text
    and exists (
      select 1
      from public.ar_ap_documents d
      join public.customer_portal_access a
        on a.organization_id = d.organization_id
       and a.customer_id = d.customer_id
      where d.id = ar_ap_payment_links.document_id
        and d.organization_id = ar_ap_payment_links.organization_id
        and d.direction = 'receivable'::text
        and a.user_id = (select auth.uid())
        and a.is_active
    )
  )
);

drop policy if exists "Owners and admins can view AR AP payments" on public.ar_ap_payments;
drop policy if exists ar_ap_payments_portal_self_select on public.ar_ap_payments;
create policy ar_ap_payments_combined_select
on public.ar_ap_payments for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = ar_ap_payments.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text, 'admin'::text])
  )
  or exists (
    select 1
    from public.ar_ap_documents d
    join public.customer_portal_access a
      on a.organization_id = d.organization_id
     and a.customer_id = d.customer_id
    where d.id = ar_ap_payments.document_id
      and d.organization_id = ar_ap_payments.organization_id
      and d.direction = 'receivable'::text
      and a.user_id = (select auth.uid())
      and a.is_active
  )
);

commit;

-- Migration 20261208054925 consolidate_rental_repair_vehicle_select_policies

begin;

drop policy if exists "fleet roles can view rental contracts" on public.rental_contracts;
drop policy if exists rental_contracts_portal_self_select on public.rental_contracts;
create policy rental_contracts_combined_select
on public.rental_contracts for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = rental_contracts.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text, 'admin'::text, 'fleet'::text])
  )
  or (
    customer_id is not null
    and exists (
      select 1 from public.customer_portal_access a
      where a.organization_id = rental_contracts.organization_id
        and a.customer_id = rental_contracts.customer_id
        and a.user_id = (select auth.uid())
        and a.is_active
    )
  )
);

drop policy if exists "members can view estimates" on public.repair_estimates;
drop policy if exists repair_estimates_portal_self_select on public.repair_estimates;
create policy repair_estimates_combined_select
on public.repair_estimates for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = repair_estimates.organization_id
      and m.user_id = (select auth.uid())
  )
  or (
    customer_id is not null
    and exists (
      select 1 from public.customer_portal_access a
      where a.organization_id = repair_estimates.organization_id
        and a.customer_id = repair_estimates.customer_id
        and a.user_id = (select auth.uid())
        and a.is_active
    )
  )
);

drop policy if exists "members can view repair orders" on public.repair_orders;
drop policy if exists repair_orders_portal_self_select on public.repair_orders;
create policy repair_orders_combined_select
on public.repair_orders for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = repair_orders.organization_id
      and m.user_id = (select auth.uid())
  )
  or (
    customer_id is not null
    and exists (
      select 1 from public.customer_portal_access a
      where a.organization_id = repair_orders.organization_id
        and a.customer_id = repair_orders.customer_id
        and a.user_id = (select auth.uid())
        and a.is_active
    )
  )
);

drop policy if exists "members can view organization vehicles" on public.vehicles;
drop policy if exists vehicles_portal_self_select on public.vehicles;
create policy vehicles_combined_select
on public.vehicles for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = vehicles.organization_id
      and m.user_id = (select auth.uid())
  )
  or (
    customer_id is not null
    and exists (
      select 1 from public.customer_portal_access a
      where a.organization_id = vehicles.organization_id
        and a.customer_id = vehicles.customer_id
        and a.user_id = (select auth.uid())
        and a.is_active
    )
  )
);

commit;

-- Migration 20261208054940 consolidate_workspace_subscription_and_tow_select_policies

begin;

-- Preserve administrator write access while merging the overlapping SELECT rules.
drop policy if exists "Workspace admins manage follow-up schedules" on public.follow_up_schedules;
drop policy if exists "Workspace members can view follow-up schedules" on public.follow_up_schedules;
create policy follow_up_schedules_admin_insert on public.follow_up_schedules
for insert to authenticated with check (private.is_org_admin(organization_id));
create policy follow_up_schedules_admin_update on public.follow_up_schedules
for update to authenticated using (private.is_org_admin(organization_id))
with check (private.is_org_admin(organization_id));
create policy follow_up_schedules_admin_delete on public.follow_up_schedules
for delete to authenticated using (private.is_org_admin(organization_id));
create policy follow_up_schedules_combined_select on public.follow_up_schedules
for select to authenticated using (
  private.is_org_admin(organization_id)
  or exists (
    select 1 from public.organization_memberships m
    where m.organization_id = follow_up_schedules.organization_id
      and m.user_id = (select auth.uid())
  )
);

drop policy if exists "Platform admins manage plan subscriptions" on public.organization_plan_subscriptions;
drop policy if exists "Members view organization plan subscriptions" on public.organization_plan_subscriptions;
create policy organization_plan_subscriptions_admin_insert on public.organization_plan_subscriptions
for insert to authenticated with check (private.is_platform_admin());
create policy organization_plan_subscriptions_admin_update on public.organization_plan_subscriptions
for update to authenticated using (private.is_platform_admin())
with check (private.is_platform_admin());
create policy organization_plan_subscriptions_admin_delete on public.organization_plan_subscriptions
for delete to authenticated using (private.is_platform_admin());
create policy organization_plan_subscriptions_combined_select on public.organization_plan_subscriptions
for select to authenticated using (
  private.is_platform_admin()
  or exists (
    select 1 from public.organization_memberships m
    where m.organization_id = organization_plan_subscriptions.organization_id
      and m.user_id = (select auth.uid())
  )
);

drop policy if exists "Platform admins manage catalog" on public.subscription_catalog;
create policy subscription_catalog_admin_insert on public.subscription_catalog
for insert to authenticated with check (private.is_platform_admin());
create policy subscription_catalog_admin_update on public.subscription_catalog
for update to authenticated using (private.is_platform_admin())
with check (private.is_platform_admin());
create policy subscription_catalog_admin_delete on public.subscription_catalog
for delete to authenticated using (private.is_platform_admin());

drop policy if exists "Platform admins manage plans" on public.subscription_plans;
drop policy if exists "Authenticated users can view active subscription plans" on public.subscription_plans;
create policy subscription_plans_admin_insert on public.subscription_plans
for insert to authenticated with check (private.is_platform_admin());
create policy subscription_plans_admin_update on public.subscription_plans
for update to authenticated using (private.is_platform_admin())
with check (private.is_platform_admin());
create policy subscription_plans_admin_delete on public.subscription_plans
for delete to authenticated using (private.is_platform_admin());
create policy subscription_plans_combined_select on public.subscription_plans
for select to authenticated using (
  private.is_platform_admin() or is_active = true
);

drop policy if exists "members can manage own tow company profile" on public.tow_company_profiles;
drop policy if exists "members can view tow company profiles" on public.tow_company_profiles;
create policy tow_company_profiles_member_insert on public.tow_company_profiles
for insert to authenticated with check (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = tow_company_profiles.organization_id
      and m.user_id = (select auth.uid())
  )
);
create policy tow_company_profiles_member_update on public.tow_company_profiles
for update to authenticated using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = tow_company_profiles.organization_id
      and m.user_id = (select auth.uid())
  )
) with check (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = tow_company_profiles.organization_id
      and m.user_id = (select auth.uid())
  )
);
create policy tow_company_profiles_member_delete on public.tow_company_profiles
for delete to authenticated using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = tow_company_profiles.organization_id
      and m.user_id = (select auth.uid())
  )
);
create policy tow_company_profiles_combined_select on public.tow_company_profiles
for select to authenticated using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = tow_company_profiles.organization_id
      and m.user_id = (select auth.uid())
  )
  or (is_network_listed = true and verification_status = 'verified'::text)
);

commit;

-- Migration 20261208054954 consolidate_subscription_request_and_org_subscription_policies

begin;

drop policy if exists "Platform admins manage subscription requests" on public.organization_subscription_requests;
drop policy if exists "Owners and admins create subscription requests" on public.organization_subscription_requests;
drop policy if exists "Members view own subscription requests" on public.organization_subscription_requests;

create policy subscription_requests_combined_insert
on public.organization_subscription_requests for insert to authenticated
with check (
  private.is_platform_admin()
  or (
    created_by = (select auth.uid())
    and exists (
      select 1 from public.organization_memberships m
      where m.organization_id = organization_subscription_requests.organization_id
        and m.user_id = (select auth.uid())
        and m.role = any (array['owner'::text, 'admin'::text])
    )
  )
);
create policy subscription_requests_admin_update
on public.organization_subscription_requests for update to authenticated
using (private.is_platform_admin())
with check (private.is_platform_admin());
create policy subscription_requests_admin_delete
on public.organization_subscription_requests for delete to authenticated
using (private.is_platform_admin());
create policy subscription_requests_combined_select
on public.organization_subscription_requests for select to authenticated
using (
  private.is_platform_admin()
  or exists (
    select 1 from public.organization_memberships m
    where m.organization_id = organization_subscription_requests.organization_id
      and m.user_id = (select auth.uid())
  )
);

drop policy if exists "Platform admins manage module subscriptions" on public.organization_subscriptions;
drop policy if exists "organization owners manage subscriptions" on public.organization_subscriptions;
drop policy if exists "organization members view subscriptions" on public.organization_subscriptions;

create policy organization_subscriptions_combined_insert
on public.organization_subscriptions for insert to authenticated
with check (
  private.is_platform_admin()
  or exists (
    select 1 from public.organization_memberships m
    where m.organization_id = organization_subscriptions.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text, 'admin'::text])
  )
);
create policy organization_subscriptions_combined_update
on public.organization_subscriptions for update to authenticated
using (
  private.is_platform_admin()
  or exists (
    select 1 from public.organization_memberships m
    where m.organization_id = organization_subscriptions.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text, 'admin'::text])
  )
)
with check (
  private.is_platform_admin()
  or exists (
    select 1 from public.organization_memberships m
    where m.organization_id = organization_subscriptions.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text, 'admin'::text])
  )
);
create policy organization_subscriptions_combined_delete
on public.organization_subscriptions for delete to authenticated
using (
  private.is_platform_admin()
  or exists (
    select 1 from public.organization_memberships m
    where m.organization_id = organization_subscriptions.organization_id
      and m.user_id = (select auth.uid())
      and m.role = any (array['owner'::text, 'admin'::text])
  )
);
create policy organization_subscriptions_combined_select
on public.organization_subscriptions for select to authenticated
using (
  private.is_platform_admin()
  or exists (
    select 1 from public.organization_memberships m
    where m.organization_id = organization_subscriptions.organization_id
      and m.user_id = (select auth.uid())
  )
);

commit;

-- Migration 20261208182017 create_dealer_auction_center

-- Auction Center storage. Provider sync writes inventory with the service role only.
create table if not exists public.dealer_auction_connections (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  auction_key text not null,
  auction_name text not null,
  status text not null default 'requested'
    check (status in ('requested','approval_pending','sandbox_testing','connected','paused','rejected')),
  connection_method text not null default 'provider_api',
  requested_by uuid references auth.users(id) on delete set null,
  account_label text,
  enabled_for_search boolean not null default true,
  last_sync_at timestamptz,
  last_sync_status text,
  last_sync_message text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id, auction_key)
);
create index if not exists dealer_auction_connections_org_idx
  on public.dealer_auction_connections (organization_id);

create table if not exists public.dealer_auction_inventory (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  auction_key text not null,
  external_listing_id text not null,
  auction_location text,
  sale_type text,
  vin text,
  year integer,
  make text,
  model text,
  trim text,
  mileage integer,
  announced_condition text,
  current_bid numeric(12,2),
  buy_now_price numeric(12,2),
  sale_end_at timestamptz,
  listing_url text,
  photo_urls text[] not null default '{}',
  last_seen_at timestamptz not null default now(),
  purchase_status text not null default 'listing',
  purchase_price numeric(12,2),
  auction_fees numeric(12,2),
  transport_cost numeric(12,2),
  purchased_at timestamptz,
  title_status text,
  purchase_reference text,
  imported_vehicle_id uuid references public.vehicles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id, auction_key, external_listing_id)
);
create index if not exists dealer_auction_inventory_org_seen_idx
  on public.dealer_auction_inventory (organization_id, last_seen_at desc);
create index if not exists dealer_auction_inventory_org_vin_idx
  on public.dealer_auction_inventory (organization_id, vin);

alter table public.dealer_auction_connections enable row level security;
alter table public.dealer_auction_inventory enable row level security;

drop policy if exists "Auction connection members can view their organization" on public.dealer_auction_connections;
create policy "Auction connection members can view their organization"
on public.dealer_auction_connections for select to authenticated
using (exists (
  select 1 from public.organization_memberships m
  where m.organization_id = dealer_auction_connections.organization_id
    and m.user_id = (select auth.uid())
));

drop policy if exists "Auction owners and admins can request connections" on public.dealer_auction_connections;
create policy "Auction owners and admins can request connections"
on public.dealer_auction_connections for insert to authenticated
with check (
  status = 'requested'
  and requested_by = (select auth.uid())
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = dealer_auction_connections.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
);

drop policy if exists "Auction owners and admins can update pending requests" on public.dealer_auction_connections;
create policy "Auction owners and admins can update pending requests"
on public.dealer_auction_connections for update to authenticated
using (
  status = 'requested'
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = dealer_auction_connections.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
)
with check (
  status = 'requested'
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = dealer_auction_connections.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
);

drop policy if exists "Auction inventory members can view their organization" on public.dealer_auction_inventory;
create policy "Auction inventory members can view their organization"
on public.dealer_auction_inventory for select to authenticated
using (exists (
  select 1 from public.organization_memberships m
  where m.organization_id = dealer_auction_inventory.organization_id
    and m.user_id = (select auth.uid())
));

grant select, insert, update on public.dealer_auction_connections to authenticated;
grant select on public.dealer_auction_inventory to authenticated;


-- Migration 20261208182318 fix_dealer_auction_connection_permissions

-- Keep provider-controlled connection status server-owned while allowing
-- dealership admins to maintain their account label and search preference.
drop policy if exists "Auction owners and admins can update pending requests" on public.dealer_auction_connections;
create policy "Auction owners and admins can update connection preferences"
on public.dealer_auction_connections for update to authenticated
using (
  status in ('requested','connected')
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = dealer_auction_connections.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
)
with check (
  status in ('requested','connected')
  and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = dealer_auction_connections.organization_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner','admin')
  )
);

revoke update on public.dealer_auction_connections from authenticated;
grant update (account_label, enabled_for_search, updated_at)
  on public.dealer_auction_connections to authenticated;


-- Migration 20261208182339 index_auction_center_foreign_keys

-- Cover the foreign keys used by Auction Center row maintenance.
create index if not exists dealer_auction_connections_requested_by_idx
  on public.dealer_auction_connections (requested_by);
create index if not exists dealer_auction_inventory_imported_vehicle_idx
  on public.dealer_auction_inventory (imported_vehicle_id);


-- Migration 20261209051624 harden_auction_center_writes

revoke all privileges on table public.dealer_auction_connections from anon, authenticated;
grant select on table public.dealer_auction_connections to authenticated;
grant insert (organization_id, auction_key, auction_name, requested_by, account_label)
  on public.dealer_auction_connections to authenticated;
grant update (account_label, enabled_for_search, updated_at)
  on public.dealer_auction_connections to authenticated;
revoke all privileges on table public.dealer_auction_inventory from anon, authenticated;
grant select on table public.dealer_auction_inventory to authenticated;
