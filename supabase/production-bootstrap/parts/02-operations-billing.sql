-- AutoIntel clean-install bootstrap, ordered migration group 02.
-- Clean-install prerequisite from the reviewed schema and function grants.
create schema if not exists private;
CREATE OR REPLACE FUNCTION private.is_org_admin(p_organization_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$ select exists(select 1 from public.organization_memberships m where m.organization_id=p_organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')); $function$;
revoke all on function private.is_org_admin(uuid) from public, anon, service_role;
grant usage on schema private to authenticated;
grant execute on function private.is_org_admin(uuid) to authenticated;

-- Review and test before production use.

-- Migration 20261202062821 add_towing_company_management

alter table public.organizations
  drop constraint if exists organizations_organization_type_check;
alter table public.organizations
  add constraint organizations_organization_type_check
  check (organization_type = any (array['dealer','body_shop','fleet','platform','towing_company']::text[]));

alter table public.organization_memberships
  drop constraint if exists organization_memberships_role_check;
alter table public.organization_memberships
  add constraint organization_memberships_role_check
  check (role = any (array['owner','admin','dealer','body_shop','fleet','technician','staff','dispatcher','driver']::text[]));

create table if not exists public.tow_company_profiles (
  organization_id uuid primary key references public.organizations(id) on delete cascade,
  company_name text not null,
  phone text,
  email text,
  street_address text,
  city text,
  state text,
  postal_code text,
  latitude double precision,
  longitude double precision,
  service_radius_miles integer not null default 25 check (service_radius_miles between 1 and 500),
  service_types text[] not null default array['flatbed','wheel_lift','roadside']::text[],
  is_network_listed boolean not null default false,
  verification_status text not null default 'pending'
    check (verification_status in ('pending','under_review','verified','rejected')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.tow_drivers (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  full_name text not null,
  phone text,
  email text,
  driver_status text not null default 'available'
    check (driver_status in ('available','on_job','off_duty','inactive')),
  notes text,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);

create table if not exists public.tow_trucks (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  unit_number text not null,
  truck_type text not null
    check (truck_type in ('flatbed','wheel_lift','heavy_duty','rotator','roadside','other')),
  license_plate text,
  vin text,
  truck_status text not null default 'available'
    check (truck_status in ('available','on_job','maintenance','out_of_service')),
  capacity_notes text,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  unique (organization_id, unit_number)
);

create table if not exists public.tow_jobs (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  job_number text,
  customer_name text not null,
  customer_phone text,
  pickup_address text not null,
  delivery_address text,
  vehicle_year integer,
  vehicle_make text,
  vehicle_model text,
  vehicle_vin text,
  tow_type text not null default 'flatbed'
    check (tow_type in ('flatbed','wheel_lift','heavy_duty','rotator','roadside','other')),
  job_status text not null default 'requested'
    check (job_status in ('requested','dispatched','en_route','arrived','loaded','completed','cancelled')),
  quoted_price numeric(12,2) not null default 0 check (quoted_price >= 0),
  assigned_driver_id uuid references public.tow_drivers(id) on delete set null,
  assigned_truck_id uuid references public.tow_trucks(id) on delete set null,
  scheduled_at timestamptz,
  notes text,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists tow_drivers_org_idx on public.tow_drivers(organization_id);
create index if not exists tow_trucks_org_idx on public.tow_trucks(organization_id);
create index if not exists tow_jobs_org_created_idx on public.tow_jobs(organization_id, created_at desc);
create index if not exists tow_profiles_directory_idx on public.tow_company_profiles(is_network_listed, verification_status, city, state);

alter table public.tow_company_profiles enable row level security;
alter table public.tow_drivers enable row level security;
alter table public.tow_trucks enable row level security;
alter table public.tow_jobs enable row level security;

drop policy if exists "members can view tow company profiles" on public.tow_company_profiles;
create policy "members can view tow company profiles"
on public.tow_company_profiles for select to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = tow_company_profiles.organization_id
      and m.user_id = (select auth.uid())
  )
  or (is_network_listed = true and verification_status = 'verified')
);

drop policy if exists "members can manage own tow company profile" on public.tow_company_profiles;
create policy "members can manage own tow company profile"
on public.tow_company_profiles for all to authenticated
using (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = tow_company_profiles.organization_id
      and m.user_id = (select auth.uid())
  )
)
with check (
  exists (
    select 1 from public.organization_memberships m
    where m.organization_id = tow_company_profiles.organization_id
      and m.user_id = (select auth.uid())
  )
);

drop policy if exists "members can manage own tow drivers" on public.tow_drivers;
create policy "members can manage own tow drivers"
on public.tow_drivers for all to authenticated
using (
  exists (select 1 from public.organization_memberships m
    where m.organization_id = tow_drivers.organization_id and m.user_id = (select auth.uid()))
)
with check (
  exists (select 1 from public.organization_memberships m
    where m.organization_id = tow_drivers.organization_id and m.user_id = (select auth.uid()))
);

drop policy if exists "members can manage own tow trucks" on public.tow_trucks;
create policy "members can manage own tow trucks"
on public.tow_trucks for all to authenticated
using (
  exists (select 1 from public.organization_memberships m
    where m.organization_id = tow_trucks.organization_id and m.user_id = (select auth.uid()))
)
with check (
  exists (select 1 from public.organization_memberships m
    where m.organization_id = tow_trucks.organization_id and m.user_id = (select auth.uid()))
);

drop policy if exists "members can manage own tow jobs" on public.tow_jobs;
create policy "members can manage own tow jobs"
on public.tow_jobs for all to authenticated
using (
  exists (select 1 from public.organization_memberships m
    where m.organization_id = tow_jobs.organization_id and m.user_id = (select auth.uid()))
)
with check (
  exists (select 1 from public.organization_memberships m
    where m.organization_id = tow_jobs.organization_id and m.user_id = (select auth.uid()))
);

grant select, insert, update, delete on public.tow_company_profiles, public.tow_drivers, public.tow_trucks, public.tow_jobs to authenticated;


-- Migration 20261202065759 add_stripe_billing_foundation
create table if not exists public.billing_customer_profiles (
    id uuid primary key default gen_random_uuid(),
    organization_id uuid not null unique references public.organizations(id) on delete cascade,
    stripe_customer_id text unique,
    billing_email text,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
  );

  create table if not exists public.billing_webhook_events (
    id uuid primary key default gen_random_uuid(),
    stripe_event_id text not null unique,
    event_type text not null,
    processed_at timestamptz,
    processing_status text not null default 'received' check (processing_status in ('received','processed','failed')),
    error_message text,
    created_at timestamptz not null default now()
  );

  create table if not exists public.billing_payment_records (
    id uuid primary key default gen_random_uuid(),
    organization_id uuid not null references public.organizations(id) on delete cascade,
    stripe_customer_id text,
    stripe_checkout_session_id text unique,
    stripe_invoice_id text unique,
    stripe_payment_intent_id text unique,
    amount_paid_cents integer not null default 0 check (amount_paid_cents >= 0),
    currency text not null default 'usd',
    payment_status text not null default 'pending',
    description text,
    paid_at timestamptz,
    created_at timestamptz not null default now()
  );

  create index if not exists billing_payment_records_org_created_idx
    on public.billing_payment_records(organization_id, created_at desc);

  alter table public.billing_customer_profiles enable row level security;
  alter table public.billing_webhook_events enable row level security;
  alter table public.billing_payment_records enable row level security;

  drop policy if exists "Org members can view billing customer profile" on public.billing_customer_profiles;
  create policy "Org members can view billing customer profile"
    on public.billing_customer_profiles for select to authenticated
    using (exists (
      select 1 from public.organization_memberships m
      where m.organization_id = billing_customer_profiles.organization_id
        and m.user_id = auth.uid()
    ));

  drop policy if exists "Org owners and admins can view payment history" on public.billing_payment_records;
  create policy "Org owners and admins can view payment history"
    on public.billing_payment_records for select to authenticated
    using (exists (
      select 1 from public.organization_memberships m
      where m.organization_id = billing_payment_records.organization_id
        and m.user_id = auth.uid()
        and m.role in ('owner','admin')
    ));

  comment on table public.billing_webhook_events is 'Stripe webhook idempotency ledger. Service-role only; never expose to client roles.';
  comment on table public.billing_customer_profiles is 'Stripe customer mapping per AutoIntel AI organization. Stripe IDs are server-managed.';
  comment on table public.billing_payment_records is 'Read-only payment history for organization owners/admins; records are server-managed.';

-- Migration 20261202065811 tighten_billing_profile_and_payment_rls
drop policy if exists "Org members can view billing customer profile" on public.billing_customer_profiles;
create policy "Org admins can view billing customer profile"
on public.billing_customer_profiles for select to authenticated
using (private.is_org_admin(organization_id));

drop policy if exists "Org owners and admins can view payment history" on public.billing_payment_records;
create policy "Org admins can view payment history"
on public.billing_payment_records for select to authenticated
using (private.is_org_admin(organization_id));

-- Clean-install prerequisite reconstructed from the development baseline.
create table if not exists public.subscription_catalog (
  id uuid default gen_random_uuid() not null,
  product_code text not null,
  product_name text not null,
  product_type text not null,
  description text,
  monthly_price_cents integer,
  annual_price_cents integer,
  vendor_name text,
  requires_vendor_account boolean default false not null,
  pricing_status text default 'needs_configuration'::text not null,
  is_active boolean default true not null,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  stripe_monthly_price_id text,
  stripe_annual_price_id text,
  constraint subscription_catalog_pkey PRIMARY KEY (id),
  constraint subscription_catalog_pricing_status_check CHECK (pricing_status = ANY (ARRAY['needs_configuration'::text, 'configured'::text, 'quote_required'::text])),
  constraint subscription_catalog_product_code_key UNIQUE (product_code),
  constraint subscription_catalog_product_type_check CHECK (product_type = ANY (ARRAY['platform_module'::text, 'software_integration'::text, 'service_addon'::text]))
);
alter table public.subscription_catalog enable row level security;
-- Keep client access closed until the final baseline policies are installed.
revoke all on public.subscription_catalog from public, anon, authenticated;

-- Migration 20261202065858 add_stripe_price_mapping_to_catalog
alter table public.subscription_catalog
 add column if not exists stripe_monthly_price_id text,
 add column if not exists stripe_annual_price_id text;
create unique index if not exists subscription_catalog_stripe_monthly_price_uidx
 on public.subscription_catalog(stripe_monthly_price_id)
 where stripe_monthly_price_id is not null;
create unique index if not exists subscription_catalog_stripe_annual_price_uidx
 on public.subscription_catalog(stripe_annual_price_id)
 where stripe_annual_price_id is not null;
comment on column public.subscription_catalog.stripe_monthly_price_id is 'Stripe Price ID for monthly billing; configured by platform administrator only.';
comment on column public.subscription_catalog.stripe_annual_price_id is 'Stripe Price ID for annual billing; configured by platform administrator only.';

-- Migration 20261202070523 create_shared_customer_ai_foundation

create table public.customers (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  customer_type text not null default 'individual' check (customer_type in ('individual','business','fleet','insurance','other')),
  first_name text,
  last_name text,
  display_name text not null,
  company_name text,
  email text,
  phone text,
  alternate_phone text,
  street_address text,
  city text,
  state text,
  postal_code text,
  preferred_contact_method text not null default 'phone' check (preferred_contact_method in ('phone','sms','email','none')),
  status text not null default 'active' check (status in ('active','inactive','do_not_contact')),
  notes text,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, organization_id)
);

create index customers_org_name_idx on public.customers (organization_id, lower(display_name));
create index customers_org_phone_idx on public.customers (organization_id, phone);
create index customers_org_email_idx on public.customers (organization_id, lower(email));

alter table public.vehicles
  add column customer_id uuid,
  add constraint vehicles_id_org_unique unique (id, organization_id),
  add constraint vehicles_customer_org_fk foreign key (customer_id, organization_id)
    references public.customers(id, organization_id);

alter table public.repair_orders add column customer_id uuid;
alter table public.repair_orders add constraint repair_orders_customer_org_fk
  foreign key (customer_id, organization_id) references public.customers(id, organization_id);

alter table public.repair_estimates add column customer_id uuid;
alter table public.repair_estimates add constraint repair_estimates_customer_org_fk
  foreign key (customer_id, organization_id) references public.customers(id, organization_id);

alter table public.collision_estimates add column customer_id uuid;
alter table public.collision_estimates add constraint collision_estimates_customer_org_fk
  foreign key (customer_id, organization_id) references public.customers(id, organization_id);

alter table public.rental_contracts add column customer_id uuid;
alter table public.rental_contracts add constraint rental_contracts_customer_org_fk
  foreign key (customer_id, organization_id) references public.customers(id, organization_id);

alter table public.tow_jobs add column customer_id uuid;
alter table public.tow_jobs add constraint tow_jobs_customer_org_fk
  foreign key (customer_id, organization_id) references public.customers(id, organization_id);

create index vehicles_org_customer_idx on public.vehicles(organization_id, customer_id);
create index repair_orders_org_customer_idx on public.repair_orders(organization_id, customer_id);
create index repair_estimates_org_customer_idx on public.repair_estimates(organization_id, customer_id);
create index collision_estimates_org_customer_idx on public.collision_estimates(organization_id, customer_id);
create index rental_contracts_org_customer_idx on public.rental_contracts(organization_id, customer_id);
create index tow_jobs_org_customer_idx on public.tow_jobs(organization_id, customer_id);

create table public.activity_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  customer_id uuid,
  vehicle_id uuid,
  event_type text not null,
  source_module text not null,
  entity_type text not null,
  entity_id uuid,
  summary text not null,
  details jsonb not null default '{}'::jsonb,
  actor_user_id uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  constraint activity_events_customer_org_fk foreign key (customer_id, organization_id)
    references public.customers(id, organization_id),
  constraint activity_events_vehicle_org_fk foreign key (vehicle_id, organization_id)
    references public.vehicles(id, organization_id)
);
create index activity_events_org_created_idx on public.activity_events(organization_id, created_at desc);
create index activity_events_customer_idx on public.activity_events(organization_id, customer_id, created_at desc);
create index activity_events_vehicle_idx on public.activity_events(organization_id, vehicle_id, created_at desc);

create table public.ai_agent_profiles (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null unique references public.organizations(id) on delete cascade,
  agent_name text not null default 'AutoIntel AI Assistant',
  business_name text,
  greeting text,
  enabled boolean not null default true,
  enabled_channels text[] not null default array['web']::text[],
  supported_languages text[] not null default array['en']::text[],
  voice_style text not null default 'professional_friendly',
  business_hours jsonb not null default '{}'::jsonb,
  allowed_modules text[] not null default array['dealer_management','service_management','collision_suite','rental_fleet','tow_center']::text[],
  allowed_actions text[] not null default array['read_records','summarize','draft_message','create_followup_task']::text[],
  require_approval_for text[] not null default array['send_external_message','change_price','issue_refund','approve_financing','submit_insurance_claim','dispatch_tow','book_paid_service']::text[],
  handoff_phone text,
  system_instructions text,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.ai_conversations (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  customer_id uuid,
  channel text not null default 'web' check (channel in ('web','voice','sms','email','whatsapp','internal')),
  direction text not null default 'internal' check (direction in ('inbound','outbound','internal')),
  agent_type text not null default 'executive_assistant',
  status text not null default 'open' check (status in ('open','waiting','handed_off','closed','failed')),
  subject text,
  external_reference text,
  assigned_to uuid references auth.users(id) on delete set null,
  started_at timestamptz not null default now(),
  ended_at timestamptz,
  metadata jsonb not null default '{}'::jsonb,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  constraint ai_conversations_customer_org_fk foreign key (customer_id, organization_id)
    references public.customers(id, organization_id)
);
create index ai_conversations_org_recent_idx on public.ai_conversations(organization_id, created_at desc);
create index ai_conversations_customer_idx on public.ai_conversations(organization_id, customer_id, created_at desc);

create table public.ai_messages (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  conversation_id uuid not null references public.ai_conversations(id) on delete cascade,
  role text not null check (role in ('system','user','assistant','tool')),
  content text not null default '',
  parts jsonb not null default '[]'::jsonb,
  provider_message_id text,
  usage jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index ai_messages_conversation_idx on public.ai_messages(organization_id, conversation_id, created_at);

create table public.ai_action_approvals (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  conversation_id uuid references public.ai_conversations(id) on delete set null,
  requested_by uuid not null references auth.users(id) on delete restrict,
  action_type text not null,
  action_payload jsonb not null default '{}'::jsonb,
  status text not null default 'pending' check (status in ('pending','approved','rejected','executed','failed','expired')),
  reviewed_by uuid references auth.users(id) on delete set null,
  reviewed_at timestamptz,
  executed_at timestamptz,
  execution_result jsonb not null default '{}'::jsonb,
  expires_at timestamptz,
  created_at timestamptz not null default now()
);
create index ai_action_approvals_org_status_idx on public.ai_action_approvals(organization_id, status, created_at desc);

create table public.business_tasks (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  title text not null,
  description text,
  department text not null default 'general',
  priority text not null default 'normal' check (priority in ('low','normal','high','urgent')),
  status text not null default 'open' check (status in ('open','in_progress','blocked','completed','cancelled')),
  due_at timestamptz,
  assigned_to uuid references auth.users(id) on delete set null,
  related_customer_id uuid,
  related_vehicle_id uuid,
  source text not null default 'manual' check (source in ('manual','ai','workflow','integration')),
  created_by uuid references auth.users(id) on delete set null,
  completed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint business_tasks_customer_org_fk foreign key (related_customer_id, organization_id)
    references public.customers(id, organization_id),
  constraint business_tasks_vehicle_org_fk foreign key (related_vehicle_id, organization_id)
    references public.vehicles(id, organization_id)
);
create index business_tasks_org_status_idx on public.business_tasks(organization_id, status, due_at);
create index business_tasks_assignee_idx on public.business_tasks(organization_id, assigned_to, status);

alter table public.customers enable row level security;
alter table public.activity_events enable row level security;
alter table public.ai_agent_profiles enable row level security;
alter table public.ai_conversations enable row level security;
alter table public.ai_messages enable row level security;
alter table public.ai_action_approvals enable row level security;
alter table public.business_tasks enable row level security;

grant select, insert, update on public.customers to authenticated;
grant select, insert on public.activity_events to authenticated;
grant select, insert, update on public.ai_agent_profiles to authenticated;
grant select, insert, update on public.ai_conversations to authenticated;
grant select, insert on public.ai_messages to authenticated;
grant select, insert, update on public.ai_action_approvals to authenticated;
grant select, insert, update on public.business_tasks to authenticated;

create policy "Organization members can view customers" on public.customers
for select to authenticated using (
  exists (select 1 from public.organization_memberships m
    where m.organization_id = customers.organization_id and m.user_id = (select auth.uid()))
);
create policy "Authorized staff can create customers" on public.customers
for insert to authenticated with check (
  created_by = (select auth.uid()) and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = customers.organization_id and m.user_id = (select auth.uid())
      and m.role in ('owner','admin','dealer','body_shop','fleet','staff')
  )
);
create policy "Authorized staff can update customers" on public.customers
for update to authenticated using (
  exists (select 1 from public.organization_memberships m
    where m.organization_id = customers.organization_id and m.user_id = (select auth.uid())
      and m.role in ('owner','admin','dealer','body_shop','fleet','staff')
) ) with check (
  exists (select 1 from public.organization_memberships m
    where m.organization_id = customers.organization_id and m.user_id = (select auth.uid())
      and m.role in ('owner','admin','dealer','body_shop','fleet','staff')
  )
);

create policy "Organization members can view activity events" on public.activity_events
for select to authenticated using (
  exists (select 1 from public.organization_memberships m
    where m.organization_id = activity_events.organization_id and m.user_id = (select auth.uid()))
);
create policy "Organization members can append activity events" on public.activity_events
for insert to authenticated with check (
  actor_user_id = (select auth.uid()) and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = activity_events.organization_id and m.user_id = (select auth.uid())
  )
);

create policy "Organization members can view AI agent profile" on public.ai_agent_profiles
for select to authenticated using (
  exists (select 1 from public.organization_memberships m
    where m.organization_id = ai_agent_profiles.organization_id and m.user_id = (select auth.uid()))
);
create policy "Organization admins manage AI agent profile" on public.ai_agent_profiles
for insert to authenticated with check (
  private.is_org_admin(organization_id)
);
create policy "Organization admins update AI agent profile" on public.ai_agent_profiles
for update to authenticated using (private.is_org_admin(organization_id))
with check (private.is_org_admin(organization_id));

create policy "Organization members can view AI conversations" on public.ai_conversations
for select to authenticated using (
  exists (select 1 from public.organization_memberships m
    where m.organization_id = ai_conversations.organization_id and m.user_id = (select auth.uid()))
);
create policy "Organization members can create AI conversations" on public.ai_conversations
for insert to authenticated with check (
  (created_by is null or created_by = (select auth.uid())) and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = ai_conversations.organization_id and m.user_id = (select auth.uid())
  )
);
create policy "Organization members can update AI conversations" on public.ai_conversations
for update to authenticated using (
  exists (select 1 from public.organization_memberships m
    where m.organization_id = ai_conversations.organization_id and m.user_id = (select auth.uid()))
) with check (
  exists (select 1 from public.organization_memberships m
    where m.organization_id = ai_conversations.organization_id and m.user_id = (select auth.uid()))
);

create policy "Organization members can view AI messages" on public.ai_messages
for select to authenticated using (
  exists (select 1 from public.organization_memberships m
    where m.organization_id = ai_messages.organization_id and m.user_id = (select auth.uid()))
);
create policy "Organization members can add AI messages" on public.ai_messages
for insert to authenticated with check (
  exists (select 1 from public.organization_memberships m
    where m.organization_id = ai_messages.organization_id and m.user_id = (select auth.uid()))
  and exists (select 1 from public.ai_conversations c
    where c.id = ai_messages.conversation_id and c.organization_id = ai_messages.organization_id)
);

create policy "Requesters and admins can view AI action approvals" on public.ai_action_approvals
for select to authenticated using (
  requested_by = (select auth.uid()) or private.is_org_admin(organization_id)
);
create policy "Organization members can request AI actions" on public.ai_action_approvals
for insert to authenticated with check (
  requested_by = (select auth.uid()) and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = ai_action_approvals.organization_id and m.user_id = (select auth.uid())
  )
);
create policy "Organization admins can review AI actions" on public.ai_action_approvals
for update to authenticated using (private.is_org_admin(organization_id))
with check (private.is_org_admin(organization_id));

create policy "Organization members can view business tasks" on public.business_tasks
for select to authenticated using (
  exists (select 1 from public.organization_memberships m
    where m.organization_id = business_tasks.organization_id and m.user_id = (select auth.uid()))
);
create policy "Organization members can create business tasks" on public.business_tasks
for insert to authenticated with check (
  created_by = (select auth.uid()) and exists (
    select 1 from public.organization_memberships m
    where m.organization_id = business_tasks.organization_id and m.user_id = (select auth.uid())
  )
);
create policy "Assignees and admins can update business tasks" on public.business_tasks
for update to authenticated using (
  assigned_to = (select auth.uid()) or private.is_org_admin(organization_id)
) with check (
  assigned_to = (select auth.uid()) or private.is_org_admin(organization_id)
);

