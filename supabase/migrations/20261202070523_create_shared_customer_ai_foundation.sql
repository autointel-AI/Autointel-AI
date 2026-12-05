-- AutoIntel AI shared CRM, activity, AI agent and task foundation.
-- Applied to Supabase as 20261202070523_create_shared_customer_ai_foundation.

create table public.customers (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  customer_type text not null default 'individual' check (customer_type in ('individual','business','fleet','insurance','other')),
  first_name text, last_name text, display_name text not null, company_name text,
  email text, phone text, alternate_phone text,
  street_address text, city text, state text, postal_code text,
  preferred_contact_method text not null default 'phone' check (preferred_contact_method in ('phone','sms','email','none')),
  status text not null default 'active' check (status in ('active','inactive','do_not_contact')),
  notes text, created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  unique (id, organization_id)
);
create index customers_org_name_idx on public.customers (organization_id, lower(display_name));
create index customers_org_phone_idx on public.customers (organization_id, phone);
create index customers_org_email_idx on public.customers (organization_id, lower(email));

alter table public.vehicles add column customer_id uuid;
alter table public.vehicles add constraint vehicles_id_org_unique unique (id, organization_id);
alter table public.vehicles add constraint vehicles_customer_org_fk foreign key (customer_id, organization_id) references public.customers(id, organization_id);
alter table public.repair_orders add column customer_id uuid;
alter table public.repair_orders add constraint repair_orders_customer_org_fk foreign key (customer_id, organization_id) references public.customers(id, organization_id);
alter table public.repair_estimates add column customer_id uuid;
alter table public.repair_estimates add constraint repair_estimates_customer_org_fk foreign key (customer_id, organization_id) references public.customers(id, organization_id);
alter table public.collision_estimates add column customer_id uuid;
alter table public.collision_estimates add constraint collision_estimates_customer_org_fk foreign key (customer_id, organization_id) references public.customers(id, organization_id);
alter table public.rental_contracts add column customer_id uuid;
alter table public.rental_contracts add constraint rental_contracts_customer_org_fk foreign key (customer_id, organization_id) references public.customers(id, organization_id);
alter table public.tow_jobs add column customer_id uuid;
alter table public.tow_jobs add constraint tow_jobs_customer_org_fk foreign key (customer_id, organization_id) references public.customers(id, organization_id);

create index vehicles_org_customer_idx on public.vehicles(organization_id, customer_id);
create index repair_orders_org_customer_idx on public.repair_orders(organization_id, customer_id);
create index repair_estimates_org_customer_idx on public.repair_estimates(organization_id, customer_id);
create index collision_estimates_org_customer_idx on public.collision_estimates(organization_id, customer_id);
create index rental_contracts_org_customer_idx on public.rental_contracts(organization_id, customer_id);
create index tow_jobs_org_customer_idx on public.tow_jobs(organization_id, customer_id);

create table public.activity_events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  customer_id uuid, vehicle_id uuid, event_type text not null,
  source_module text not null, entity_type text not null, entity_id uuid,
  summary text not null, details jsonb not null default '{}'::jsonb,
  actor_user_id uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  constraint activity_events_customer_org_fk foreign key (customer_id, organization_id) references public.customers(id, organization_id),
  constraint activity_events_vehicle_org_fk foreign key (vehicle_id, organization_id) references public.vehicles(id, organization_id)
);
create index activity_events_org_created_idx on public.activity_events(organization_id, created_at desc);
create index activity_events_customer_idx on public.activity_events(organization_id, customer_id, created_at desc);
create index activity_events_vehicle_idx on public.activity_events(organization_id, vehicle_id, created_at desc);

create table public.ai_agent_profiles (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null unique references public.organizations(id) on delete cascade,
  agent_name text not null default 'AutoIntel AI Assistant', business_name text, greeting text,
  enabled boolean not null default true,
  enabled_channels text[] not null default array['web']::text[],
  supported_languages text[] not null default array['en']::text[],
  voice_style text not null default 'professional_friendly',
  business_hours jsonb not null default '{}'::jsonb,
  allowed_modules text[] not null default array['dealer_management','service_management','collision_suite','rental_fleet','tow_center']::text[],
  allowed_actions text[] not null default array['read_records','summarize','draft_message','create_followup_task']::text[],
  require_approval_for text[] not null default array['send_external_message','change_price','issue_refund','approve_financing','submit_insurance_claim','dispatch_tow','book_paid_service']::text[],
  handoff_phone text, system_instructions text,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);

create table public.ai_conversations (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  customer_id uuid,
  channel text not null default 'web' check (channel in ('web','voice','sms','email','whatsapp','internal')),
  direction text not null default 'internal' check (direction in ('inbound','outbound','internal')),
  agent_type text not null default 'executive_assistant',
  status text not null default 'open' check (status in ('open','waiting','handed_off','closed','failed')),
  subject text, external_reference text,
  assigned_to uuid references auth.users(id) on delete set null,
  started_at timestamptz not null default now(), ended_at timestamptz,
  metadata jsonb not null default '{}'::jsonb,
  created_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  constraint ai_conversations_customer_org_fk foreign key (customer_id, organization_id) references public.customers(id, organization_id)
);
create index ai_conversations_org_recent_idx on public.ai_conversations(organization_id, created_at desc);
create index ai_conversations_customer_idx on public.ai_conversations(organization_id, customer_id, created_at desc);

create table public.ai_messages (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  conversation_id uuid not null references public.ai_conversations(id) on delete cascade,
  role text not null check (role in ('system','user','assistant','tool')),
  content text not null default '', parts jsonb not null default '[]'::jsonb,
  provider_message_id text, usage jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index ai_messages_conversation_idx on public.ai_messages(organization_id, conversation_id, created_at);

create table public.ai_action_approvals (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  conversation_id uuid references public.ai_conversations(id) on delete set null,
  requested_by uuid not null references auth.users(id) on delete restrict,
  action_type text not null, action_payload jsonb not null default '{}'::jsonb,
  status text not null default 'pending' check (status in ('pending','approved','rejected','executed','failed','expired')),
  reviewed_by uuid references auth.users(id) on delete set null, reviewed_at timestamptz,
  executed_at timestamptz, execution_result jsonb not null default '{}'::jsonb,
  expires_at timestamptz, created_at timestamptz not null default now()
);
create index ai_action_approvals_org_status_idx on public.ai_action_approvals(organization_id, status, created_at desc);

create table public.business_tasks (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  title text not null, description text, department text not null default 'general',
  priority text not null default 'normal' check (priority in ('low','normal','high','urgent')),
  status text not null default 'open' check (status in ('open','in_progress','blocked','completed','cancelled')),
  due_at timestamptz, assigned_to uuid references auth.users(id) on delete set null,
  related_customer_id uuid, related_vehicle_id uuid,
  source text not null default 'manual' check (source in ('manual','ai','workflow','integration')),
  created_by uuid references auth.users(id) on delete set null, completed_at timestamptz,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  constraint business_tasks_customer_org_fk foreign key (related_customer_id, organization_id) references public.customers(id, organization_id),
  constraint business_tasks_vehicle_org_fk foreign key (related_vehicle_id, organization_id) references public.vehicles(id, organization_id)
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

create policy "Organization members can view customers" on public.customers for select to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=customers.organization_id and m.user_id=(select auth.uid()))
);
create policy "Authorized staff can create customers" on public.customers for insert to authenticated with check (
  created_by=(select auth.uid()) and exists (select 1 from public.organization_memberships m where m.organization_id=customers.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin','dealer','body_shop','fleet','staff'))
);
create policy "Authorized staff can update customers" on public.customers for update to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=customers.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin','dealer','body_shop','fleet','staff'))
) with check (
  exists (select 1 from public.organization_memberships m where m.organization_id=customers.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin','dealer','body_shop','fleet','staff'))
);

create policy "Organization members can view activity events" on public.activity_events for select to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=activity_events.organization_id and m.user_id=(select auth.uid()))
);
create policy "Organization members can append activity events" on public.activity_events for insert to authenticated with check (
  actor_user_id=(select auth.uid()) and exists (select 1 from public.organization_memberships m where m.organization_id=activity_events.organization_id and m.user_id=(select auth.uid()))
);

create policy "Organization members can view AI agent profile" on public.ai_agent_profiles for select to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=ai_agent_profiles.organization_id and m.user_id=(select auth.uid()))
);
create policy "Organization admins manage AI agent profile" on public.ai_agent_profiles for insert to authenticated with check (private.is_org_admin(organization_id));
create policy "Organization admins update AI agent profile" on public.ai_agent_profiles for update to authenticated using (private.is_org_admin(organization_id)) with check (private.is_org_admin(organization_id));

create policy "Organization members can view AI conversations" on public.ai_conversations for select to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=ai_conversations.organization_id and m.user_id=(select auth.uid()))
);
create policy "Organization members can create AI conversations" on public.ai_conversations for insert to authenticated with check (
  (created_by is null or created_by=(select auth.uid())) and exists (select 1 from public.organization_memberships m where m.organization_id=ai_conversations.organization_id and m.user_id=(select auth.uid()))
);
create policy "Organization members can update AI conversations" on public.ai_conversations for update to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=ai_conversations.organization_id and m.user_id=(select auth.uid()))
) with check (
  exists (select 1 from public.organization_memberships m where m.organization_id=ai_conversations.organization_id and m.user_id=(select auth.uid()))
);

create policy "Organization members can view AI messages" on public.ai_messages for select to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=ai_messages.organization_id and m.user_id=(select auth.uid()))
);
create policy "Organization members can add AI messages" on public.ai_messages for insert to authenticated with check (
  exists (select 1 from public.organization_memberships m where m.organization_id=ai_messages.organization_id and m.user_id=(select auth.uid()))
  and exists (select 1 from public.ai_conversations c where c.id=ai_messages.conversation_id and c.organization_id=ai_messages.organization_id)
);

create policy "Requesters and admins can view AI action approvals" on public.ai_action_approvals for select to authenticated using (
  requested_by=(select auth.uid()) or private.is_org_admin(organization_id)
);
create policy "Organization members can request AI actions" on public.ai_action_approvals for insert to authenticated with check (
  requested_by=(select auth.uid()) and exists (select 1 from public.organization_memberships m where m.organization_id=ai_action_approvals.organization_id and m.user_id=(select auth.uid()))
);
create policy "Organization admins can review AI actions" on public.ai_action_approvals for update to authenticated using (private.is_org_admin(organization_id)) with check (private.is_org_admin(organization_id));

create policy "Organization members can view business tasks" on public.business_tasks for select to authenticated using (
  exists (select 1 from public.organization_memberships m where m.organization_id=business_tasks.organization_id and m.user_id=(select auth.uid()))
);
create policy "Organization members can create business tasks" on public.business_tasks for insert to authenticated with check (
  created_by=(select auth.uid()) and exists (select 1 from public.organization_memberships m where m.organization_id=business_tasks.organization_id and m.user_id=(select auth.uid()))
);
create policy "Assignees and admins can update business tasks" on public.business_tasks for update to authenticated using (
  assigned_to=(select auth.uid()) or private.is_org_admin(organization_id)
) with check (assigned_to=(select auth.uid()) or private.is_org_admin(organization_id));
