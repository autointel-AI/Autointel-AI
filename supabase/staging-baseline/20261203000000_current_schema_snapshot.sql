-- AutoIntel AI staging-only current-schema baseline candidate.
-- GENERATED FROM READ-ONLY PRODUCTION CATALOG METADATA.
-- Contains no business/customer records. DO NOT apply to production.
-- Intended only for the approved empty staging project.
-- Order: schema -> tables -> indexes (including alternate unique keys) -> foreign keys
-- -> functions -> views (all reloptions) -> triggers -> RLS -> policies -> exact grants.
create schema if not exists private authorization postgres;
grant usage on schema private to authenticated;

-- ===== SOURCE: docs/schema-baseline/01_tables_01.sql =====
-- READ-ONLY schema snapshot generated from production catalog.
-- No business data. Table constraints except foreign keys are included.
-- Do not apply until full baseline and dependency review is complete.

create table public.activity_events (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  customer_id uuid,
  vehicle_id uuid,
  event_type text not null,
  source_module text not null,
  entity_type text not null,
  entity_id uuid,
  summary text not null,
  details jsonb default '{}'::jsonb not null,
  actor_user_id uuid,
  created_at timestamp with time zone default now() not null,
  constraint activity_events_pkey PRIMARY KEY (id)
);

create table public.ai_action_approvals (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  conversation_id uuid,
  requested_by uuid not null,
  action_type text not null,
  action_payload jsonb default '{}'::jsonb not null,
  status text default 'pending'::text not null,
  reviewed_by uuid,
  reviewed_at timestamp with time zone,
  executed_at timestamp with time zone,
  execution_result jsonb default '{}'::jsonb not null,
  expires_at timestamp with time zone,
  created_at timestamp with time zone default now() not null,
  constraint ai_action_approvals_pkey PRIMARY KEY (id),
  constraint ai_action_approvals_status_check CHECK (status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text, 'executed'::text, 'failed'::text, 'expired'::text]))
);

create table public.ai_agent_profiles (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  agent_name text default 'AutoIntel AI Assistant'::text not null,
  business_name text,
  greeting text,
  enabled boolean default true not null,
  enabled_channels text[] default ARRAY['web'::text] not null,
  supported_languages text[] default ARRAY['en'::text] not null,
  voice_style text default 'professional_friendly'::text not null,
  business_hours jsonb default '{}'::jsonb not null,
  allowed_modules text[] default ARRAY['dealer_management'::text, 'service_management'::text, 'collision_suite'::text, 'rental_fleet'::text, 'tow_center'::text] not null,
  allowed_actions text[] default ARRAY['read_records'::text, 'summarize'::text, 'draft_message'::text, 'create_followup_task'::text] not null,
  require_approval_for text[] default ARRAY['send_external_message'::text, 'change_price'::text, 'issue_refund'::text, 'approve_financing'::text, 'submit_insurance_claim'::text, 'dispatch_tow'::text, 'book_paid_service'::text] not null,
  handoff_phone text,
  system_instructions text,
  created_by uuid,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  constraint ai_agent_profiles_organization_id_key UNIQUE (organization_id),
  constraint ai_agent_profiles_pkey PRIMARY KEY (id)
);

create table public.ai_conversations (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  customer_id uuid,
  channel text default 'web'::text not null,
  direction text default 'internal'::text not null,
  agent_type text default 'executive_assistant'::text not null,
  status text default 'open'::text not null,
  subject text,
  external_reference text,
  assigned_to uuid,
  started_at timestamp with time zone default now() not null,
  ended_at timestamp with time zone,
  metadata jsonb default '{}'::jsonb not null,
  created_by uuid,
  created_at timestamp with time zone default now() not null,
  constraint ai_conversations_channel_check CHECK (channel = ANY (ARRAY['web'::text, 'voice'::text, 'sms'::text, 'email'::text, 'whatsapp'::text, 'internal'::text])),
  constraint ai_conversations_direction_check CHECK (direction = ANY (ARRAY['inbound'::text, 'outbound'::text, 'internal'::text])),
  constraint ai_conversations_pkey PRIMARY KEY (id),
  constraint ai_conversations_status_check CHECK (status = ANY (ARRAY['open'::text, 'waiting'::text, 'handed_off'::text, 'closed'::text, 'failed'::text]))
);

create table public.ai_messages (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  conversation_id uuid not null,
  role text not null,
  content text default ''::text not null,
  parts jsonb default '[]'::jsonb not null,
  provider_message_id text,
  usage jsonb default '{}'::jsonb not null,
  created_at timestamp with time zone default now() not null,
  constraint ai_messages_pkey PRIMARY KEY (id),
  constraint ai_messages_role_check CHECK (role = ANY (ARRAY['system'::text, 'user'::text, 'assistant'::text, 'tool'::text]))
);

create table public.ai_usage_events (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  user_id uuid not null,
  conversation_id uuid,
  provider text default 'vercel_ai_gateway'::text not null,
  model text not null,
  input_tokens integer default 0 not null,
  output_tokens integer default 0 not null,
  total_tokens integer default 0 not null,
  request_status text default 'success'::text not null,
  created_at timestamp with time zone default now() not null,
  constraint ai_usage_events_pkey PRIMARY KEY (id),
  constraint ai_usage_events_request_status_check CHECK (request_status = ANY (ARRAY['success'::text, 'failed'::text, 'rate_limited'::text]))
);

create table public.ar_ap_adjustments (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  document_id uuid not null,
  payment_id uuid,
  adjustment_type text not null,
  amount numeric(12,2) not null,
  reason text not null,
  reference_number text,
  status text default 'pending'::text not null,
  approved_by uuid,
  approved_at timestamp with time zone,
  created_by uuid default auth.uid() not null,
  created_at timestamp with time zone default now() not null,
  constraint ar_ap_adjustment_payment_required CHECK (adjustment_type = 'credit_note'::text AND payment_id IS NULL OR adjustment_type = 'payment_reversal'::text AND payment_id IS NOT NULL),
  constraint ar_ap_adjustments_adjustment_type_check CHECK (adjustment_type = ANY (ARRAY['credit_note'::text, 'payment_reversal'::text])),
  constraint ar_ap_adjustments_amount_check CHECK (amount > 0::numeric),
  constraint ar_ap_adjustments_pkey PRIMARY KEY (id),
  constraint ar_ap_adjustments_status_check CHECK (status = ANY (ARRAY['pending'::text, 'applied'::text, 'rejected'::text]))
);

create table public.ar_ap_documents (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  direction text not null,
  document_number text,
  party_name text not null,
  customer_id uuid,
  issue_date date default CURRENT_DATE not null,
  due_date date not null,
  department text default 'general'::text not null,
  description text not null,
  subtotal numeric(12,2) not null,
  tax_amount numeric(12,2) default 0 not null,
  total_amount numeric(12,2) not null,
  document_status text default 'open'::text not null,
  vehicle_id uuid,
  repair_order_id uuid,
  rental_contract_id uuid,
  tow_job_id uuid,
  reference_number text,
  notes text,
  created_by uuid default auth.uid() not null,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  branch_id uuid,
  constraint ar_ap_documents_check CHECK (total_amount > 0::numeric AND total_amount = (subtotal + tax_amount)),
  constraint ar_ap_documents_department_check CHECK (department = ANY (ARRAY['dealership'::text, 'service'::text, 'collision'::text, 'rental'::text, 'towing'::text, 'transport'::text, 'parts'::text, 'general'::text])),
  constraint ar_ap_documents_description_check CHECK (length(TRIM(BOTH FROM description)) > 0),
  constraint ar_ap_documents_direction_check CHECK (direction = ANY (ARRAY['receivable'::text, 'payable'::text])),
  constraint ar_ap_documents_document_status_check CHECK (document_status = ANY (ARRAY['open'::text, 'void'::text])),
  constraint ar_ap_documents_id_org_unique UNIQUE (id, organization_id),
  constraint ar_ap_documents_party_name_check CHECK (length(TRIM(BOTH FROM party_name)) >= 1 AND length(TRIM(BOTH FROM party_name)) <= 200),
  constraint ar_ap_documents_pkey PRIMARY KEY (id),
  constraint ar_ap_documents_subtotal_check CHECK (subtotal >= 0::numeric),
  constraint ar_ap_documents_tax_amount_check CHECK (tax_amount >= 0::numeric)
);

create table public.ar_ap_payment_links (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  document_id uuid not null,
  provider text default 'unconfigured'::text not null,
  provider_reference text,
  checkout_url text,
  status text default 'draft'::text not null,
  amount numeric(12,2) not null,
  currency text default 'USD'::text not null,
  expires_at timestamp with time zone,
  created_by uuid default auth.uid() not null,
  created_at timestamp with time zone default now() not null,
  constraint ar_ap_payment_links_amount_check CHECK (amount > 0::numeric),
  constraint ar_ap_payment_links_currency_check CHECK (currency = 'USD'::text),
  constraint ar_ap_payment_links_pkey PRIMARY KEY (id),
  constraint ar_ap_payment_links_provider_check CHECK (provider = ANY (ARRAY['unconfigured'::text, 'stripe'::text, 'square'::text, 'other'::text])),
  constraint ar_ap_payment_links_status_check CHECK (status = ANY (ARRAY['draft'::text, 'active'::text, 'paid'::text, 'expired'::text, 'cancelled'::text, 'failed'::text]))
);

create table public.ar_ap_payments (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  document_id uuid not null,
  payment_date date default CURRENT_DATE not null,
  amount numeric(12,2) not null,
  payment_method text,
  reference_number text,
  notes text,
  created_by uuid default auth.uid() not null,
  created_at timestamp with time zone default now() not null,
  constraint ar_ap_payments_amount_check CHECK (amount > 0::numeric),
  constraint ar_ap_payments_id_org_unique UNIQUE (id, organization_id),
  constraint ar_ap_payments_payment_method_check CHECK (payment_method IS NULL OR (payment_method = ANY (ARRAY['cash'::text, 'card'::text, 'ach'::text, 'check'::text, 'wire'::text, 'other'::text]))),
  constraint ar_ap_payments_pkey PRIMARY KEY (id)
);

create table public.ar_ap_recurring_bills (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  vendor_name text not null,
  description text not null,
  department text default 'general'::text not null,
  subtotal numeric(12,2) not null,
  tax_amount numeric(12,2) default 0 not null,
  "interval" text not null,
  next_issue_date date not null,
  payment_terms_days integer default 30 not null,
  reference_number text,
  notes text,
  is_active boolean default true not null,
  last_generated_at timestamp with time zone,
  created_by uuid default auth.uid() not null,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  branch_id uuid,
  constraint ar_ap_recurring_bills_interval_check CHECK ("interval" = ANY (ARRAY['weekly'::text, 'monthly'::text, 'quarterly'::text, 'yearly'::text])),
  constraint ar_ap_recurring_bills_payment_terms_days_check CHECK (payment_terms_days >= 0 AND payment_terms_days <= 365),
  constraint ar_ap_recurring_bills_pkey PRIMARY KEY (id),
  constraint ar_ap_recurring_bills_subtotal_check CHECK (subtotal >= 0::numeric),
  constraint ar_ap_recurring_bills_tax_amount_check CHECK (tax_amount >= 0::numeric)
);

create table public.ar_ap_reminder_events (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  document_id uuid not null,
  channel text not null,
  reminder_stage text not null,
  scheduled_for timestamp with time zone default now() not null,
  status text default 'queued'::text not null,
  recipient text,
  message_preview text,
  provider_reference text,
  sent_at timestamp with time zone,
  error_message text,
  created_by uuid default auth.uid() not null,
  created_at timestamp with time zone default now() not null,
  constraint ar_ap_reminder_events_channel_check CHECK (channel = ANY (ARRAY['email'::text, 'sms'::text, 'phone'::text, 'manual'::text])),
  constraint ar_ap_reminder_events_pkey PRIMARY KEY (id),
  constraint ar_ap_reminder_events_reminder_stage_check CHECK (reminder_stage = ANY (ARRAY['before_due'::text, 'due_today'::text, '1_30_days'::text, '31_60_days'::text, '61_90_days'::text, '90_plus'::text, 'custom'::text])),
  constraint ar_ap_reminder_events_status_check CHECK (status = ANY (ARRAY['queued'::text, 'sent'::text, 'failed'::text, 'cancelled'::text]))
);

create table public.ar_ap_vendor_approvals (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  document_id uuid not null,
  requested_by uuid default auth.uid() not null,
  requested_at timestamp with time zone default now() not null,
  status text default 'pending'::text not null,
  approved_by uuid,
  approved_at timestamp with time zone,
  rejection_reason text,
  approval_notes text,
  created_by uuid default auth.uid() not null,
  constraint ar_ap_vendor_approval_one_per_document UNIQUE (document_id),
  constraint ar_ap_vendor_approvals_pkey PRIMARY KEY (id),
  constraint ar_ap_vendor_approvals_status_check CHECK (status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text, 'paid'::text, 'cancelled'::text]))
);

create table public.billing_customer_profiles (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  stripe_customer_id text,
  billing_email text,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  constraint billing_customer_profiles_organization_id_key UNIQUE (organization_id),
  constraint billing_customer_profiles_pkey PRIMARY KEY (id),
  constraint billing_customer_profiles_stripe_customer_id_key UNIQUE (stripe_customer_id)
);

create table public.billing_payment_records (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  stripe_customer_id text,
  stripe_checkout_session_id text,
  stripe_invoice_id text,
  stripe_payment_intent_id text,
  amount_paid_cents integer default 0 not null,
  currency text default 'usd'::text not null,
  payment_status text default 'pending'::text not null,
  description text,
  paid_at timestamp with time zone,
  created_at timestamp with time zone default now() not null,
  constraint billing_payment_records_amount_paid_cents_check CHECK (amount_paid_cents >= 0),
  constraint billing_payment_records_pkey PRIMARY KEY (id),
  constraint billing_payment_records_stripe_checkout_session_id_key UNIQUE (stripe_checkout_session_id),
  constraint billing_payment_records_stripe_invoice_id_key UNIQUE (stripe_invoice_id),
  constraint billing_payment_records_stripe_payment_intent_id_key UNIQUE (stripe_payment_intent_id)
);

create table public.billing_webhook_events (
  id uuid default gen_random_uuid() not null,
  stripe_event_id text not null,
  event_type text not null,
  processed_at timestamp with time zone,
  processing_status text default 'received'::text not null,
  error_message text,
  created_at timestamp with time zone default now() not null,
  constraint billing_webhook_events_pkey PRIMARY KEY (id),
  constraint billing_webhook_events_processing_status_check CHECK (processing_status = ANY (ARRAY['received'::text, 'processed'::text, 'failed'::text])),
  constraint billing_webhook_events_stripe_event_id_key UNIQUE (stripe_event_id)
);


-- ===== SOURCE: docs/schema-baseline/01_tables_02.sql =====
-- READ-ONLY schema snapshot generated from production catalog.
-- No business data. Table constraints except foreign keys are included.
-- Do not apply until full baseline and dependency review is complete.

create table public.business_tasks (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  title text not null,
  description text,
  department text default 'general'::text not null,
  priority text default 'normal'::text not null,
  status text default 'open'::text not null,
  due_at timestamp with time zone,
  assigned_to uuid,
  related_customer_id uuid,
  related_vehicle_id uuid,
  source text default 'manual'::text not null,
  created_by uuid,
  completed_at timestamp with time zone,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  branch_id uuid,
  constraint business_tasks_pkey PRIMARY KEY (id),
  constraint business_tasks_priority_check CHECK (priority = ANY (ARRAY['low'::text, 'normal'::text, 'high'::text, 'urgent'::text])),
  constraint business_tasks_source_check CHECK (source = ANY (ARRAY['manual'::text, 'ai'::text, 'workflow'::text, 'integration'::text])),
  constraint business_tasks_status_check CHECK (status = ANY (ARRAY['open'::text, 'in_progress'::text, 'blocked'::text, 'completed'::text, 'cancelled'::text]))
);

create table public.collision_estimates (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  created_by uuid not null,
  vehicle_id uuid,
  parent_estimate_id uuid,
  estimate_number text,
  estimate_type text default 'initial'::text not null,
  version_number integer default 1 not null,
  customer_name text not null,
  customer_phone text,
  insurer_name text,
  claim_number text,
  vin text,
  vehicle_year integer,
  vehicle_make text,
  vehicle_model text,
  vehicle_trim text,
  mileage integer,
  labor_hours numeric(10,2) default 0 not null,
  body_labor_rate numeric(10,2) default 0 not null,
  paint_labor_rate numeric(10,2) default 0 not null,
  mechanical_labor_rate numeric(10,2) default 0 not null,
  labor_total numeric(12,2) default 0 not null,
  parts_total numeric(12,2) default 0 not null,
  materials_total numeric(12,2) default 0 not null,
  other_charges numeric(12,2) default 0 not null,
  tax_total numeric(12,2) default 0 not null,
  grand_total numeric(12,2) default 0 not null,
  line_items jsonb default '[]'::jsonb not null,
  notes text,
  status text default 'draft'::text not null,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  customer_id uuid,
  constraint collision_estimates_estimate_type_check CHECK (estimate_type = ANY (ARRAY['initial'::text, 'supplement'::text, 'reinspection'::text])),
  constraint collision_estimates_pkey PRIMARY KEY (id),
  constraint collision_estimates_status_check CHECK (status = ANY (ARRAY['draft'::text, 'submitted'::text, 'approved'::text, 'supplement_requested'::text, 'completed'::text, 'cancelled'::text]))
);

create table public.customer_portal_access (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  customer_id uuid not null,
  user_id uuid not null,
  is_active boolean default true not null,
  granted_by uuid default auth.uid() not null,
  granted_at timestamp with time zone default now() not null,
  created_at timestamp with time zone default now() not null,
  constraint customer_portal_access_one_user_per_customer UNIQUE (organization_id, customer_id, user_id),
  constraint customer_portal_access_pkey PRIMARY KEY (id)
);

create table public.customer_portal_actions (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  customer_id uuid not null,
  estimate_id uuid,
  vehicle_id uuid,
  action_type text not null,
  message text,
  preferred_at timestamp with time zone,
  status text default 'submitted'::text not null,
  business_response text,
  responded_by uuid,
  responded_at timestamp with time zone,
  created_by uuid default auth.uid() not null,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  constraint customer_portal_actions_action_type_check CHECK (action_type = ANY (ARRAY['estimate_approval'::text, 'estimate_question'::text, 'appointment_request'::text, 'general_message'::text])),
  constraint customer_portal_actions_estimate_type_check CHECK ((action_type = ANY (ARRAY['estimate_approval'::text, 'estimate_question'::text])) AND estimate_id IS NOT NULL OR (action_type = ANY (ARRAY['appointment_request'::text, 'general_message'::text]))),
  constraint customer_portal_actions_pkey PRIMARY KEY (id),
  constraint customer_portal_actions_status_check CHECK (status = ANY (ARRAY['submitted'::text, 'reviewing'::text, 'accepted'::text, 'declined'::text, 'completed'::text, 'cancelled'::text]))
);

create table public.customers (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  customer_type text default 'individual'::text not null,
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
  preferred_contact_method text default 'phone'::text not null,
  status text default 'active'::text not null,
  notes text,
  created_by uuid,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  constraint customers_customer_type_check CHECK (customer_type = ANY (ARRAY['individual'::text, 'business'::text, 'fleet'::text, 'insurance'::text, 'other'::text])),
  constraint customers_id_organization_id_key UNIQUE (id, organization_id),
  constraint customers_pkey PRIMARY KEY (id),
  constraint customers_preferred_contact_method_check CHECK (preferred_contact_method = ANY (ARRAY['phone'::text, 'sms'::text, 'email'::text, 'none'::text])),
  constraint customers_status_check CHECK (status = ANY (ARRAY['active'::text, 'inactive'::text, 'do_not_contact'::text]))
);

create table public.employee_time_breaks (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  time_entry_id uuid not null,
  break_type text default 'unpaid'::text not null,
  started_at timestamp with time zone default now() not null,
  ended_at timestamp with time zone,
  created_at timestamp with time zone default now() not null,
  constraint employee_time_breaks_break_type_check CHECK (break_type = ANY (ARRAY['paid'::text, 'unpaid'::text])),
  constraint employee_time_breaks_pkey PRIMARY KEY (id),
  constraint employee_time_breaks_time_check CHECK (ended_at IS NULL OR ended_at > started_at)
);

create table public.employee_time_entries (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  user_id uuid not null,
  branch_id uuid,
  department text,
  clocked_in_at timestamp with time zone default now() not null,
  clocked_out_at timestamp with time zone,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  constraint employee_time_entries_department_check CHECK (department IS NULL OR (department = ANY (ARRAY['general'::text, 'sales'::text, 'service'::text, 'collision'::text, 'finance'::text, 'parts'::text, 'rental'::text, 'towing'::text, 'transportation'::text, 'management'::text, 'tow'::text, 'transport'::text]))),
  constraint employee_time_entries_id_org_unique UNIQUE (id, organization_id),
  constraint employee_time_entries_pkey PRIMARY KEY (id),
  constraint employee_time_entries_time_check CHECK (clocked_out_at IS NULL OR clocked_out_at > clocked_in_at)
);

create table public.employee_time_entry_audit (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  time_entry_id uuid not null,
  actor_user_id uuid,
  action text not null,
  before_data jsonb,
  after_data jsonb,
  reason text,
  created_at timestamp with time zone default now() not null,
  constraint employee_time_entry_audit_action_check CHECK (action = ANY (ARRAY['clock_in'::text, 'clock_out'::text, 'break_start'::text, 'break_end'::text, 'manager_correction'::text])),
  constraint employee_time_entry_audit_pkey PRIMARY KEY (id)
);

create table public.financial_transactions (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  transaction_date date default CURRENT_DATE not null,
  direction text not null,
  department text not null,
  category text not null,
  amount numeric(14,2) not null,
  currency text default 'USD'::text not null,
  description text not null,
  reference_number text,
  counterparty text,
  payment_method text,
  vehicle_id uuid,
  repair_order_id uuid,
  rental_contract_id uuid,
  tow_job_id uuid,
  status text default 'posted'::text not null,
  notes text,
  created_by uuid default auth.uid() not null,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  branch_id uuid,
  constraint financial_transaction_category_nonempty CHECK (length(TRIM(BOTH FROM category)) > 0),
  constraint financial_transaction_description_nonempty CHECK (length(TRIM(BOTH FROM description)) > 0),
  constraint financial_transactions_amount_check CHECK (amount > 0::numeric),
  constraint financial_transactions_currency_check CHECK (currency = 'USD'::text),
  constraint financial_transactions_department_check CHECK (department = ANY (ARRAY['dealership'::text, 'service'::text, 'collision'::text, 'rental'::text, 'towing'::text, 'transport'::text, 'parts'::text, 'general'::text])),
  constraint financial_transactions_direction_check CHECK (direction = ANY (ARRAY['income'::text, 'expense'::text])),
  constraint financial_transactions_pkey PRIMARY KEY (id),
  constraint financial_transactions_status_check CHECK (status = ANY (ARRAY['posted'::text, 'void'::text]))
);

create table public.follow_up_schedules (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  title text not null,
  description text,
  department text default 'general'::text not null,
  priority text default 'normal'::text not null,
  assigned_to uuid,
  frequency text not null,
  next_run_at timestamp with time zone not null,
  is_active boolean default true not null,
  last_generated_at timestamp with time zone,
  created_by uuid not null,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  constraint follow_up_schedules_frequency_check CHECK (frequency = ANY (ARRAY['weekly'::text, 'monthly'::text, 'quarterly'::text])),
  constraint follow_up_schedules_pkey PRIMARY KEY (id),
  constraint follow_up_schedules_priority_check CHECK (priority = ANY (ARRAY['low'::text, 'normal'::text, 'high'::text, 'urgent'::text])),
  constraint follow_up_schedules_title_check CHECK (length(btrim(title)) >= 1 AND length(btrim(title)) <= 180)
);

create table public.network_provider_profiles (
  organization_id uuid not null,
  company_name text not null,
  categories text[] default '{}'::text[] not null,
  description text,
  contact_phone text,
  contact_email text,
  website_url text,
  street_address text,
  city text,
  state text,
  postal_code text,
  service_radius_miles integer default 25 not null,
  accepts_referrals boolean default false not null,
  verification_status text default 'pending'::text not null,
  is_listed boolean default false not null,
  verified_at timestamp with time zone,
  verified_by uuid,
  created_by uuid,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  constraint network_provider_categories_valid CHECK (cardinality(categories) > 0 AND categories <@ ARRAY['dealership'::text, 'body_shop'::text, 'mechanic'::text, 'parts_supplier'::text, 'towing'::text, 'rental'::text, 'transport'::text, 'insurance_support'::text, 'finance_provider'::text]),
  constraint network_provider_profiles_company_name_check CHECK (length(TRIM(BOTH FROM company_name)) >= 2 AND length(TRIM(BOTH FROM company_name)) <= 160),
  constraint network_provider_profiles_pkey PRIMARY KEY (organization_id),
  constraint network_provider_profiles_service_radius_miles_check CHECK (service_radius_miles >= 1 AND service_radius_miles <= 1000),
  constraint network_provider_profiles_verification_status_check CHECK (verification_status = ANY (ARRAY['pending'::text, 'verified'::text, 'rejected'::text, 'suspended'::text]))
);

create table public.organization_branch_memberships (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  branch_id uuid not null,
  user_id uuid not null,
  department text,
  assigned_by uuid,
  created_at timestamp with time zone default now() not null,
  constraint organization_branch_memberships_department_check CHECK (department IS NULL OR (department = ANY (ARRAY['general'::text, 'sales'::text, 'service'::text, 'collision'::text, 'finance'::text, 'parts'::text, 'rental'::text, 'towing'::text, 'transportation'::text, 'management'::text]))),
  constraint organization_branch_memberships_pkey PRIMARY KEY (id),
  constraint organization_branch_memberships_unique UNIQUE (organization_id, branch_id, user_id)
);

create table public.organization_branches (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  name text not null,
  branch_code text,
  phone text,
  email text,
  address_line_1 text,
  address_line_2 text,
  city text,
  region text,
  postal_code text,
  country_code text default 'US'::text not null,
  timezone text,
  is_primary boolean default false not null,
  is_active boolean default true not null,
  notes text,
  created_by uuid,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  constraint organization_branches_branch_code_check CHECK (branch_code IS NULL OR length(btrim(branch_code)) >= 1 AND length(btrim(branch_code)) <= 24),
  constraint organization_branches_country_code_check CHECK (length(country_code) = 2),
  constraint organization_branches_id_org_unique UNIQUE (id, organization_id),
  constraint organization_branches_name_check CHECK (length(btrim(name)) >= 2 AND length(btrim(name)) <= 120),
  constraint organization_branches_pkey PRIMARY KEY (id)
);

create table public.organization_employee_invites (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  email text not null,
  role text not null,
  status text default 'pending'::text not null,
  invited_by uuid,
  auth_invite_id uuid,
  expires_at timestamp with time zone default (now() + '7 days'::interval) not null,
  accepted_at timestamp with time zone,
  created_at timestamp with time zone default now() not null,
  constraint organization_employee_invites_organization_id_email_key UNIQUE (organization_id, email),
  constraint organization_employee_invites_pkey PRIMARY KEY (id),
  constraint organization_employee_invites_role_check CHECK (role = ANY (ARRAY['admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text, 'staff'::text, 'dispatcher'::text, 'driver'::text])),
  constraint organization_employee_invites_status_check CHECK (status = ANY (ARRAY['pending'::text, 'accepted'::text, 'revoked'::text, 'expired'::text]))
);

create table public.organization_memberships (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  user_id uuid not null,
  role text not null,
  created_at timestamp with time zone default now() not null,
  constraint organization_memberships_organization_id_user_id_key UNIQUE (organization_id, user_id),
  constraint organization_memberships_pkey PRIMARY KEY (id),
  constraint organization_memberships_role_check CHECK (role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text, 'staff'::text, 'dispatcher'::text, 'driver'::text]))
);

create table public.organization_plan_subscriptions (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  plan_id uuid not null,
  status text default 'pending'::text not null,
  billing_interval text default 'monthly'::text not null,
  agreed_price_cents integer,
  currency text default 'USD'::text not null,
  external_subscription_id text,
  starts_at timestamp with time zone,
  renews_at timestamp with time zone,
  ends_at timestamp with time zone,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  constraint organization_plan_subscriptions_billing_interval_check CHECK (billing_interval = ANY (ARRAY['monthly'::text, 'annual'::text, 'custom'::text])),
  constraint organization_plan_subscriptions_org_plan_unique UNIQUE (organization_id, plan_id),
  constraint organization_plan_subscriptions_pkey PRIMARY KEY (id),
  constraint organization_plan_subscriptions_price_nonnegative CHECK (agreed_price_cents IS NULL OR agreed_price_cents >= 0),
  constraint organization_plan_subscriptions_status_check CHECK (status = ANY (ARRAY['pending'::text, 'trialing'::text, 'active'::text, 'past_due'::text, 'cancelled'::text, 'suspended'::text]))
);


-- ===== SOURCE: docs/schema-baseline/01_tables_03.sql =====
-- READ-ONLY schema snapshot generated from production catalog.
-- No business data. Table constraints except foreign keys are included.
-- Do not apply until full baseline and dependency review is complete.

create table public.organization_subscription_requests (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  request_type text not null,
  plan_id uuid,
  catalog_product_id uuid,
  billing_interval text default 'monthly'::text not null,
  requested_price_cents integer,
  status text default 'pending'::text not null,
  notes text,
  created_by uuid,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  constraint organization_subscription_requests_billing_interval_check CHECK (billing_interval = ANY (ARRAY['monthly'::text, 'annual'::text])),
  constraint organization_subscription_requests_pkey PRIMARY KEY (id),
  constraint organization_subscription_requests_request_type_check CHECK (request_type = ANY (ARRAY['plan'::text, 'module'::text, 'integration'::text])),
  constraint organization_subscription_requests_status_check CHECK (status = ANY (ARRAY['pending'::text, 'approved'::text, 'declined'::text, 'cancelled'::text])),
  constraint subscription_request_price_nonnegative CHECK (requested_price_cents IS NULL OR requested_price_cents >= 0),
  constraint subscription_request_target_check CHECK (request_type = 'plan'::text AND plan_id IS NOT NULL AND catalog_product_id IS NULL OR (request_type = ANY (ARRAY['module'::text, 'integration'::text])) AND catalog_product_id IS NOT NULL AND plan_id IS NULL)
);

create table public.organization_subscriptions (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  catalog_product_id uuid not null,
  status text default 'pending'::text not null,
  billing_interval text default 'monthly'::text not null,
  agreed_price_cents integer,
  currency text default 'USD'::text not null,
  external_subscription_id text,
  starts_at timestamp with time zone,
  renews_at timestamp with time zone,
  ends_at timestamp with time zone,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  constraint organization_subscriptions_billing_interval_check CHECK (billing_interval = ANY (ARRAY['monthly'::text, 'annual'::text, 'custom'::text])),
  constraint organization_subscriptions_organization_id_catalog_product__key UNIQUE (organization_id, catalog_product_id),
  constraint organization_subscriptions_pkey PRIMARY KEY (id),
  constraint organization_subscriptions_status_check CHECK (status = ANY (ARRAY['pending'::text, 'trialing'::text, 'active'::text, 'past_due'::text, 'cancelled'::text, 'suspended'::text]))
);

create table public.organizations (
  id uuid default gen_random_uuid() not null,
  name text not null,
  organization_type text not null,
  created_by uuid not null,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  subscription_enforcement_enabled boolean default false not null,
  constraint organizations_name_check CHECK (length(TRIM(BOTH FROM name)) >= 2 AND length(TRIM(BOTH FROM name)) <= 160),
  constraint organizations_organization_type_check CHECK (organization_type = ANY (ARRAY['dealer'::text, 'body_shop'::text, 'fleet'::text, 'platform'::text, 'towing_company'::text])),
  constraint organizations_pkey PRIMARY KEY (id)
);

create table public.parts_inventory (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  sku text not null,
  part_number text,
  description text not null,
  category text,
  unit_cost numeric(12,2) default 0 not null,
  on_hand numeric(12,2) default 0 not null,
  reorder_point numeric(12,2) default 0 not null,
  location text,
  is_active boolean default true not null,
  created_by uuid default auth.uid() not null,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  branch_id uuid,
  constraint parts_inventory_finite_values_check CHECK ((unit_cost::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text])) AND (on_hand::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text])) AND (reorder_point::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text]))),
  constraint parts_inventory_id_org_unique UNIQUE (id, organization_id),
  constraint parts_inventory_on_hand_check CHECK (on_hand >= 0::numeric),
  constraint parts_inventory_org_sku_unique UNIQUE (organization_id, sku),
  constraint parts_inventory_pkey PRIMARY KEY (id),
  constraint parts_inventory_reorder_point_check CHECK (reorder_point >= 0::numeric),
  constraint parts_inventory_unit_cost_check CHECK (unit_cost >= 0::numeric)
);

create table public.parts_inventory_movements (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  inventory_item_id uuid not null,
  purchase_order_line_id uuid,
  movement_type text not null,
  quantity_delta numeric(12,2) not null,
  unit_cost numeric(12,2) default 0 not null,
  notes text,
  created_by uuid default auth.uid() not null,
  created_at timestamp with time zone default now() not null,
  constraint parts_inventory_movements_finite_values_check CHECK ((quantity_delta::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text])) AND (unit_cost::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text]))),
  constraint parts_inventory_movements_movement_type_check CHECK (movement_type = ANY (ARRAY['purchase_receipt'::text, 'adjustment'::text, 'usage'::text, 'return'::text])),
  constraint parts_inventory_movements_pkey PRIMARY KEY (id),
  constraint parts_inventory_movements_quantity_delta_check CHECK (quantity_delta <> 0::numeric),
  constraint parts_inventory_movements_unit_cost_check CHECK (unit_cost >= 0::numeric)
);

create table public.platform_admins (
  user_id uuid not null,
  admin_role text default 'super_admin'::text not null,
  created_at timestamp with time zone default now() not null,
  constraint platform_admins_admin_role_check CHECK (admin_role = ANY (ARRAY['super_admin'::text, 'support'::text, 'billing'::text])),
  constraint platform_admins_pkey PRIMARY KEY (user_id)
);

create table public.purchase_order_lines (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  purchase_order_id uuid not null,
  inventory_item_id uuid,
  part_number text,
  description text not null,
  quantity numeric(12,2) not null,
  received_quantity numeric(12,2) default 0 not null,
  unit_cost numeric(12,2) not null,
  created_by uuid default auth.uid() not null,
  created_at timestamp with time zone default now() not null,
  constraint po_line_id_org_unique UNIQUE (id, organization_id),
  constraint po_line_received_not_over_ordered CHECK (received_quantity <= quantity),
  constraint purchase_order_lines_finite_values_check CHECK ((quantity::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text])) AND (received_quantity::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text])) AND (unit_cost::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text]))),
  constraint purchase_order_lines_pkey PRIMARY KEY (id),
  constraint purchase_order_lines_quantity_check CHECK (quantity > 0::numeric),
  constraint purchase_order_lines_received_quantity_check CHECK (received_quantity >= 0::numeric),
  constraint purchase_order_lines_unit_cost_check CHECK (unit_cost >= 0::numeric)
);

create table public.purchase_orders (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  po_number text not null,
  vendor_name text not null,
  order_date date default CURRENT_DATE not null,
  expected_date date,
  status text default 'draft'::text not null,
  subtotal numeric(12,2) default 0 not null,
  tax_amount numeric(12,2) default 0 not null,
  notes text,
  requested_by uuid default auth.uid() not null,
  approved_by uuid,
  approved_at timestamp with time zone,
  created_by uuid default auth.uid() not null,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  branch_id uuid,
  constraint purchase_orders_finite_totals_check CHECK ((subtotal::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text])) AND (tax_amount::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text]))),
  constraint purchase_orders_id_org_unique UNIQUE (id, organization_id),
  constraint purchase_orders_org_number_unique UNIQUE (organization_id, po_number),
  constraint purchase_orders_pkey PRIMARY KEY (id),
  constraint purchase_orders_status_check CHECK (status = ANY (ARRAY['draft'::text, 'pending_approval'::text, 'approved'::text, 'ordered'::text, 'partially_received'::text, 'received'::text, 'cancelled'::text])),
  constraint purchase_orders_subtotal_check CHECK (subtotal >= 0::numeric),
  constraint purchase_orders_tax_amount_check CHECK (tax_amount >= 0::numeric)
);

create table public.rental_contracts (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  vehicle_id uuid not null,
  customer_name text not null,
  customer_email text,
  customer_phone text,
  start_at timestamp with time zone not null,
  due_at timestamp with time zone not null,
  returned_at timestamp with time zone,
  daily_rate numeric(12,2) default 0 not null,
  deposit_amount numeric(12,2) default 0 not null,
  total_amount numeric(12,2),
  odometer_out integer,
  odometer_in integer,
  status text default 'active'::text not null,
  notes text,
  created_by uuid not null,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  customer_id uuid,
  branch_id uuid,
  constraint rental_contracts_daily_rate_check CHECK (daily_rate >= 0::numeric),
  constraint rental_contracts_dates_check CHECK (due_at > start_at),
  constraint rental_contracts_deposit_amount_check CHECK (deposit_amount >= 0::numeric),
  constraint rental_contracts_id_org_unique UNIQUE (id, organization_id),
  constraint rental_contracts_odometer_in_check CHECK (odometer_in IS NULL OR odometer_in >= 0),
  constraint rental_contracts_odometer_out_check CHECK (odometer_out IS NULL OR odometer_out >= 0),
  constraint rental_contracts_pkey PRIMARY KEY (id),
  constraint rental_contracts_status_check CHECK (status = ANY (ARRAY['reserved'::text, 'active'::text, 'completed'::text, 'cancelled'::text, 'overdue'::text])),
  constraint rental_contracts_total_amount_check CHECK (total_amount IS NULL OR total_amount >= 0::numeric)
);

create table public.repair_estimates (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  repair_order_id uuid,
  vehicle_id uuid,
  estimate_number text,
  labor_total numeric(12,2) default 0 not null,
  parts_total numeric(12,2) default 0 not null,
  materials_total numeric(12,2) default 0 not null,
  tax_total numeric(12,2) default 0 not null,
  grand_total numeric(12,2) default 0 not null,
  status text default 'draft'::text not null,
  line_items jsonb default '[]'::jsonb not null,
  created_by uuid not null,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  customer_id uuid,
  constraint repair_estimates_grand_total_check CHECK (grand_total >= 0::numeric),
  constraint repair_estimates_id_org_unique UNIQUE (id, organization_id),
  constraint repair_estimates_labor_total_check CHECK (labor_total >= 0::numeric),
  constraint repair_estimates_materials_total_check CHECK (materials_total >= 0::numeric),
  constraint repair_estimates_parts_total_check CHECK (parts_total >= 0::numeric),
  constraint repair_estimates_pkey PRIMARY KEY (id),
  constraint repair_estimates_status_check CHECK (status = ANY (ARRAY['draft'::text, 'submitted'::text, 'approved'::text, 'declined'::text, 'completed'::text])),
  constraint repair_estimates_tax_total_check CHECK (tax_total >= 0::numeric)
);

create table public.repair_orders (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  vehicle_id uuid,
  repair_order_number text,
  customer_name text,
  customer_email text,
  customer_phone text,
  complaint text,
  diagnosis text,
  status text default 'open'::text not null,
  opened_at timestamp with time zone default now() not null,
  completed_at timestamp with time zone,
  created_by uuid not null,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  customer_id uuid,
  branch_id uuid,
  constraint repair_orders_id_org_unique UNIQUE (id, organization_id),
  constraint repair_orders_pkey PRIMARY KEY (id),
  constraint repair_orders_status_check CHECK (status = ANY (ARRAY['open'::text, 'in_progress'::text, 'waiting_parts'::text, 'completed'::text, 'closed'::text, 'cancelled'::text]))
);

create table public.subscription_catalog (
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

create table public.subscription_plans (
  id uuid default gen_random_uuid() not null,
  plan_code text not null,
  plan_name text not null,
  description text,
  monthly_price_cents integer,
  annual_price_cents integer,
  trial_days integer default 14 not null,
  included_modules jsonb default '[]'::jsonb not null,
  included_locations integer,
  included_users integer,
  pricing_status text default 'configured'::text not null,
  is_active boolean default true not null,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  constraint subscription_plans_annual_nonnegative CHECK (annual_price_cents IS NULL OR annual_price_cents >= 0),
  constraint subscription_plans_pkey PRIMARY KEY (id),
  constraint subscription_plans_plan_code_key UNIQUE (plan_code),
  constraint subscription_plans_price_nonnegative CHECK (monthly_price_cents IS NULL OR monthly_price_cents >= 0),
  constraint subscription_plans_trial_nonnegative CHECK (trial_days >= 0)
);

create table public.tow_company_profiles (
  organization_id uuid not null,
  company_name text not null,
  phone text,
  email text,
  street_address text,
  city text,
  state text,
  postal_code text,
  latitude double precision,
  longitude double precision,
  service_radius_miles integer default 25 not null,
  service_types text[] default ARRAY['flatbed'::text, 'wheel_lift'::text, 'roadside'::text] not null,
  is_network_listed boolean default false not null,
  verification_status text default 'pending'::text not null,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  constraint tow_company_profiles_pkey PRIMARY KEY (organization_id),
  constraint tow_company_profiles_service_radius_miles_check CHECK (service_radius_miles >= 1 AND service_radius_miles <= 500),
  constraint tow_company_profiles_verification_status_check CHECK (verification_status = ANY (ARRAY['pending'::text, 'under_review'::text, 'verified'::text, 'rejected'::text]))
);

create table public.tow_drivers (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  full_name text not null,
  phone text,
  email text,
  driver_status text default 'available'::text not null,
  notes text,
  created_by uuid,
  created_at timestamp with time zone default now() not null,
  constraint tow_drivers_driver_status_check CHECK (driver_status = ANY (ARRAY['available'::text, 'on_job'::text, 'off_duty'::text, 'inactive'::text])),
  constraint tow_drivers_pkey PRIMARY KEY (id)
);

create table public.tow_jobs (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  job_number text,
  customer_name text not null,
  customer_phone text,
  pickup_address text not null,
  delivery_address text,
  vehicle_year integer,
  vehicle_make text,
  vehicle_model text,
  vehicle_vin text,
  tow_type text default 'flatbed'::text not null,
  job_status text default 'requested'::text not null,
  quoted_price numeric(12,2) default 0 not null,
  assigned_driver_id uuid,
  assigned_truck_id uuid,
  scheduled_at timestamp with time zone,
  notes text,
  created_by uuid,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  customer_id uuid,
  branch_id uuid,
  constraint tow_jobs_job_status_check CHECK (job_status = ANY (ARRAY['requested'::text, 'dispatched'::text, 'en_route'::text, 'arrived'::text, 'loaded'::text, 'completed'::text, 'cancelled'::text])),
  constraint tow_jobs_pkey PRIMARY KEY (id),
  constraint tow_jobs_quoted_price_check CHECK (quoted_price >= 0::numeric),
  constraint tow_jobs_tow_type_check CHECK (tow_type = ANY (ARRAY['flatbed'::text, 'wheel_lift'::text, 'heavy_duty'::text, 'rotator'::text, 'roadside'::text, 'other'::text]))
);


-- ===== SOURCE: docs/schema-baseline/01_tables_04.sql =====
-- READ-ONLY schema snapshot generated from production catalog.
-- No business data. Table constraints except foreign keys are included.
-- Do not apply until full baseline and dependency review is complete.

create table public.tow_trucks (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  unit_number text not null,
  truck_type text not null,
  license_plate text,
  vin text,
  truck_status text default 'available'::text not null,
  capacity_notes text,
  created_by uuid,
  created_at timestamp with time zone default now() not null,
  constraint tow_trucks_organization_id_unit_number_key UNIQUE (organization_id, unit_number),
  constraint tow_trucks_pkey PRIMARY KEY (id),
  constraint tow_trucks_truck_status_check CHECK (truck_status = ANY (ARRAY['available'::text, 'on_job'::text, 'maintenance'::text, 'out_of_service'::text])),
  constraint tow_trucks_truck_type_check CHECK (truck_type = ANY (ARRAY['flatbed'::text, 'wheel_lift'::text, 'heavy_duty'::text, 'rotator'::text, 'roadside'::text, 'other'::text]))
);

create table public.user_notifications (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  user_id uuid not null,
  notification_type text not null,
  title text not null,
  message text not null,
  entity_type text default 'business_task'::text not null,
  entity_id uuid,
  dedupe_key text not null,
  read_at timestamp with time zone,
  created_at timestamp with time zone default now() not null,
  constraint user_notifications_dedupe_key_key UNIQUE (dedupe_key),
  constraint user_notifications_message_check CHECK (length(btrim(message)) >= 1 AND length(btrim(message)) <= 1000),
  constraint user_notifications_notification_type_check CHECK (notification_type = ANY (ARRAY['task_created'::text, 'task_escalation'::text])),
  constraint user_notifications_pkey PRIMARY KEY (id),
  constraint user_notifications_title_check CHECK (length(btrim(title)) >= 1 AND length(btrim(title)) <= 180)
);

create table public.vehicle_appraisals (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  vehicle_id uuid not null,
  appraisal_date date default CURRENT_DATE not null,
  valuation_source text default 'manual'::text not null,
  condition_grade text default 'unknown'::text not null,
  odometer integer,
  retail_market_value numeric(12,2),
  wholesale_market_value numeric(12,2),
  trade_in_value numeric(12,2),
  exit_channel text default 'retail'::text not null,
  buyer_fee_percent numeric(6,3) default 0 not null,
  buyer_fee_fixed numeric(12,2) default 0 not null,
  transportation_cost numeric(12,2) default 0 not null,
  reconditioning_cost numeric(12,2) default 0 not null,
  title_registration_cost numeric(12,2) default 0 not null,
  other_costs numeric(12,2) default 0 not null,
  contingency_reserve numeric(12,2) default 0 not null,
  target_gross_profit numeric(12,2) default 0 not null,
  estimated_max_bid numeric(12,2),
  source_notes text,
  comparables jsonb default '[]'::jsonb not null,
  created_by uuid default auth.uid() not null,
  created_at timestamp with time zone default now() not null,
  constraint vehicle_appraisals_buyer_fee_fixed_check CHECK (buyer_fee_fixed >= 0::numeric),
  constraint vehicle_appraisals_buyer_fee_percent_check CHECK (buyer_fee_percent >= 0::numeric AND buyer_fee_percent <= 100::numeric),
  constraint vehicle_appraisals_comparables_check CHECK (jsonb_typeof(comparables) = 'array'::text),
  constraint vehicle_appraisals_condition_grade_check CHECK (condition_grade = ANY (ARRAY['excellent'::text, 'good'::text, 'fair'::text, 'poor'::text, 'unknown'::text])),
  constraint vehicle_appraisals_contingency_reserve_check CHECK (contingency_reserve >= 0::numeric),
  constraint vehicle_appraisals_estimated_max_bid_check CHECK (estimated_max_bid IS NULL OR estimated_max_bid >= 0::numeric),
  constraint vehicle_appraisals_exit_channel_check CHECK (exit_channel = ANY (ARRAY['retail'::text, 'wholesale'::text])),
  constraint vehicle_appraisals_has_value CHECK (retail_market_value IS NOT NULL OR wholesale_market_value IS NOT NULL OR trade_in_value IS NOT NULL),
  constraint vehicle_appraisals_odometer_check CHECK (odometer IS NULL OR odometer >= 0),
  constraint vehicle_appraisals_other_costs_check CHECK (other_costs >= 0::numeric),
  constraint vehicle_appraisals_pkey PRIMARY KEY (id),
  constraint vehicle_appraisals_reconditioning_cost_check CHECK (reconditioning_cost >= 0::numeric),
  constraint vehicle_appraisals_retail_market_value_check CHECK (retail_market_value IS NULL OR retail_market_value >= 0::numeric),
  constraint vehicle_appraisals_target_gross_profit_check CHECK (target_gross_profit >= 0::numeric),
  constraint vehicle_appraisals_title_registration_cost_check CHECK (title_registration_cost >= 0::numeric),
  constraint vehicle_appraisals_trade_in_value_check CHECK (trade_in_value IS NULL OR trade_in_value >= 0::numeric),
  constraint vehicle_appraisals_transportation_cost_check CHECK (transportation_cost >= 0::numeric),
  constraint vehicle_appraisals_valuation_source_check CHECK (valuation_source = ANY (ARRAY['manual'::text, 'market_comparables'::text, 'external_report'::text, 'auction_estimate'::text, 'trade_in_offer'::text])),
  constraint vehicle_appraisals_wholesale_market_value_check CHECK (wholesale_market_value IS NULL OR wholesale_market_value >= 0::numeric)
);

create table public.vehicle_deal_records (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  vehicle_id uuid not null,
  acquisition_method text default 'auction'::text not null,
  auction_name text,
  auction_lot_number text,
  seller_name text,
  purchased_at date,
  purchase_odometer integer,
  sale_channel text,
  buyer_name text,
  sold_at date,
  sale_odometer integer,
  notes text,
  created_by uuid default auth.uid() not null,
  updated_by uuid default auth.uid() not null,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  constraint vehicle_deal_records_acquisition_method_check CHECK (acquisition_method = ANY (ARRAY['auction'::text, 'dealer'::text, 'private'::text, 'trade_in'::text, 'other'::text])),
  constraint vehicle_deal_records_org_vehicle_unique UNIQUE (organization_id, vehicle_id),
  constraint vehicle_deal_records_pkey PRIMARY KEY (id),
  constraint vehicle_deal_records_purchase_odometer_check CHECK (purchase_odometer IS NULL OR purchase_odometer >= 0),
  constraint vehicle_deal_records_purchase_sale_date_check CHECK (sold_at IS NULL OR purchased_at IS NULL OR sold_at >= purchased_at),
  constraint vehicle_deal_records_sale_channel_check CHECK (sale_channel IS NULL OR (sale_channel = ANY (ARRAY['retail'::text, 'wholesale'::text, 'auction'::text, 'private'::text, 'other'::text]))),
  constraint vehicle_deal_records_sale_odometer_check CHECK (sale_odometer IS NULL OR sale_odometer >= 0)
);

create table public.vehicle_inspection_photos (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  vehicle_id uuid not null,
  inspection_id uuid not null,
  storage_path text not null,
  photo_category text default 'other'::text not null,
  caption text,
  captured_at timestamp with time zone default now() not null,
  created_by uuid default auth.uid() not null,
  created_at timestamp with time zone default now() not null,
  constraint vehicle_inspection_photos_path_check CHECK (storage_path ~~ (((((organization_id::text || '/'::text) || vehicle_id::text) || '/'::text) || inspection_id::text) || '/%'::text)),
  constraint vehicle_inspection_photos_photo_category_check CHECK (photo_category = ANY (ARRAY['front'::text, 'rear'::text, 'driver_side'::text, 'passenger_side'::text, 'interior'::text, 'odometer'::text, 'damage'::text, 'documents'::text, 'other'::text])),
  constraint vehicle_inspection_photos_pkey PRIMARY KEY (id),
  constraint vehicle_inspection_photos_storage_path_key UNIQUE (storage_path)
);

create table public.vehicle_inspections (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  vehicle_id uuid not null,
  inspection_type text default 'intake'::text not null,
  inspection_date date default CURRENT_DATE not null,
  odometer integer,
  overall_condition text default 'unknown'::text not null,
  status text default 'draft'::text not null,
  checklist jsonb default '{}'::jsonb not null,
  damage_summary text,
  notes text,
  completed_at timestamp with time zone,
  completed_by uuid,
  created_by uuid default auth.uid() not null,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  constraint vehicle_inspections_checklist_check CHECK (jsonb_typeof(checklist) = 'object'::text),
  constraint vehicle_inspections_completed_fields_check CHECK (status <> 'completed'::text OR completed_at IS NOT NULL AND completed_by IS NOT NULL),
  constraint vehicle_inspections_id_org_vehicle_unique UNIQUE (id, organization_id, vehicle_id),
  constraint vehicle_inspections_inspection_type_check CHECK (inspection_type = ANY (ARRAY['intake'::text, 'pre_purchase'::text, 'delivery'::text, 'rental_return'::text, 'service'::text, 'collision'::text, 'other'::text])),
  constraint vehicle_inspections_odometer_check CHECK (odometer IS NULL OR odometer >= 0),
  constraint vehicle_inspections_overall_condition_check CHECK (overall_condition = ANY (ARRAY['excellent'::text, 'good'::text, 'fair'::text, 'poor'::text, 'unsafe'::text, 'unknown'::text])),
  constraint vehicle_inspections_pkey PRIMARY KEY (id),
  constraint vehicle_inspections_status_check CHECK (status = ANY (ARRAY['draft'::text, 'completed'::text, 'cancelled'::text]))
);

create table public.vehicle_lifecycle_events (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  vehicle_id uuid not null,
  event_type text not null,
  lifecycle_stage text not null,
  event_date date default CURRENT_DATE not null,
  odometer integer,
  counterparty text,
  amount numeric(12,2),
  amount_kind text,
  currency text default 'USD'::text not null,
  linked_entity_type text,
  linked_entity_id uuid,
  source text default 'manual'::text not null,
  notes text,
  created_by uuid default auth.uid() not null,
  created_at timestamp with time zone default now() not null,
  constraint vehicle_lifecycle_events_amount_check CHECK (amount IS NULL OR amount >= 0::numeric),
  constraint vehicle_lifecycle_events_amount_kind_check CHECK (amount_kind IS NULL OR (amount_kind = ANY (ARRAY['acquisition_cost'::text, 'reconditioning_cost'::text, 'sale_proceeds'::text, 'rental_revenue'::text, 'service_revenue'::text, 'operating_expense'::text, 'other_income'::text, 'other_expense'::text]))),
  constraint vehicle_lifecycle_events_check CHECK (amount IS NULL AND amount_kind IS NULL OR amount IS NOT NULL AND amount_kind IS NOT NULL),
  constraint vehicle_lifecycle_events_currency_check CHECK (currency = 'USD'::text),
  constraint vehicle_lifecycle_events_event_type_check CHECK (event_type = ANY (ARRAY['auction_acquired'::text, 'inventory_received'::text, 'recon_started'::text, 'recon_completed'::text, 'retail_listed'::text, 'retail_sold'::text, 'service_opened'::text, 'service_completed'::text, 'rental_started'::text, 'rental_returned'::text, 'wholesale_sold'::text, 'disposed'::text, 'transported'::text, 'status_update'::text, 'tow_requested'::text, 'tow_completed'::text, 'tow_status_update'::text, 'estimate_created'::text, 'estimate_status_update'::text, 'financial_transaction_posted'::text, 'appraisal_created'::text, 'inspection_created'::text, 'inspection_completed'::text])),
  constraint vehicle_lifecycle_events_lifecycle_stage_check CHECK (lifecycle_stage = ANY (ARRAY['acquisition'::text, 'inventory'::text, 'reconditioning'::text, 'retail'::text, 'service'::text, 'rental'::text, 'wholesale'::text, 'disposed'::text])),
  constraint vehicle_lifecycle_events_linked_entity_type_check CHECK (linked_entity_type IS NULL OR (linked_entity_type = ANY (ARRAY['vehicle'::text, 'repair_order'::text, 'rental_contract'::text, 'tow_job'::text, 'maintenance'::text, 'estimate'::text, 'sale'::text, 'purchase_order'::text, 'financial_transaction'::text, 'vehicle_appraisal'::text, 'vehicle_inspection'::text, 'other'::text]))),
  constraint vehicle_lifecycle_events_odometer_check CHECK (odometer IS NULL OR odometer >= 0),
  constraint vehicle_lifecycle_events_pkey PRIMARY KEY (id)
);

create table public.vehicle_maintenance (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  vehicle_id uuid not null,
  service_date date default CURRENT_DATE not null,
  mileage integer,
  category text default 'general'::text not null,
  description text not null,
  vendor text,
  cost numeric(12,2) default 0 not null,
  status text default 'completed'::text not null,
  next_service_date date,
  notes text,
  created_by uuid not null,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  constraint vehicle_maintenance_cost_check CHECK (cost >= 0::numeric),
  constraint vehicle_maintenance_mileage_check CHECK (mileage IS NULL OR mileage >= 0),
  constraint vehicle_maintenance_pkey PRIMARY KEY (id),
  constraint vehicle_maintenance_status_check CHECK (status = ANY (ARRAY['planned'::text, 'in_progress'::text, 'completed'::text, 'cancelled'::text]))
);

create table public.vehicle_ownership_events (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  vehicle_id uuid not null,
  event_type text not null,
  event_date date default CURRENT_DATE not null,
  owner_name text,
  counterparty text,
  odometer integer,
  title_state text,
  title_status text,
  source text default 'manual'::text not null,
  notes text,
  created_by uuid default auth.uid() not null,
  created_at timestamp with time zone default now() not null,
  constraint vehicle_ownership_events_event_type_check CHECK (event_type = ANY (ARRAY['acquired'::text, 'ownership_transfer'::text, 'sold'::text, 'title_update'::text, 'trade_in'::text, 'other'::text])),
  constraint vehicle_ownership_events_odometer_check CHECK (odometer IS NULL OR odometer >= 0),
  constraint vehicle_ownership_events_pkey PRIMARY KEY (id)
);

create table public.vehicle_recall_records (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  vehicle_id uuid not null,
  campaign_number text not null,
  component text,
  summary text,
  consequence text,
  remedy text,
  report_date date,
  status text default 'open'::text not null,
  source text default 'NHTSA'::text not null,
  source_url text,
  last_checked_at timestamp with time zone,
  verified_at timestamp with time zone,
  notes text,
  created_by uuid default auth.uid() not null,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  constraint vehicle_recall_records_organization_id_vehicle_id_campaign__key UNIQUE (organization_id, vehicle_id, campaign_number),
  constraint vehicle_recall_records_pkey PRIMARY KEY (id),
  constraint vehicle_recall_records_status_check CHECK (status = ANY (ARRAY['open'::text, 'repaired'::text, 'not_applicable'::text]))
);

create table public.vehicle_reports (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  vehicle_id uuid,
  vin text not null,
  provider text not null,
  report_status text default 'pending'::text not null,
  provider_reference text,
  report_data jsonb,
  requested_by uuid not null,
  created_at timestamp with time zone default now() not null,
  report_type text default 'history'::text not null,
  provider_order_id text,
  imported_at timestamp with time zone,
  source_url text,
  report_notes text,
  constraint vehicle_reports_pkey PRIMARY KEY (id),
  constraint vehicle_reports_provider_check CHECK (provider = ANY (ARRAY['nhtsa'::text, 'carfax'::text, 'autocheck'::text, 'other'::text])),
  constraint vehicle_reports_report_status_check CHECK (report_status = ANY (ARRAY['pending'::text, 'available'::text, 'failed'::text, 'not_connected'::text]))
);

create table public.vehicle_service_reminders (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  vehicle_id uuid not null,
  reminder_type text default 'maintenance'::text not null,
  description text not null,
  due_date date,
  due_mileage integer,
  status text default 'pending'::text not null,
  completed_at timestamp with time zone,
  completed_by uuid,
  created_by uuid default auth.uid() not null,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  constraint vehicle_service_reminders_check CHECK (due_date IS NOT NULL OR due_mileage IS NOT NULL),
  constraint vehicle_service_reminders_description_check CHECK (length(TRIM(BOTH FROM description)) >= 2 AND length(TRIM(BOTH FROM description)) <= 500),
  constraint vehicle_service_reminders_due_mileage_check CHECK (due_mileage IS NULL OR due_mileage >= 0),
  constraint vehicle_service_reminders_pkey PRIMARY KEY (id),
  constraint vehicle_service_reminders_status_check CHECK (status = ANY (ARRAY['pending'::text, 'completed'::text, 'dismissed'::text]))
);

create table public.vehicles (
  id uuid default gen_random_uuid() not null,
  organization_id uuid not null,
  vin text not null,
  year integer,
  make text,
  model text,
  "trim" text,
  mileage integer,
  stock_number text,
  status text default 'in_stock'::text not null,
  notes text,
  created_by uuid not null,
  created_at timestamp with time zone default now() not null,
  updated_at timestamp with time zone default now() not null,
  exterior_color text,
  interior_color text,
  body_style text,
  drivetrain text,
  engine text,
  transmission text,
  customer_id uuid,
  branch_id uuid,
  constraint vehicles_mileage_check CHECK (mileage IS NULL OR mileage >= 0),
  constraint vehicles_organization_id_vin_key UNIQUE (organization_id, vin),
  constraint vehicles_pkey PRIMARY KEY (id),
  constraint vehicles_status_check CHECK (status = ANY (ARRAY['in_stock'::text, 'in_repair'::text, 'sold'::text, 'rented'::text, 'archived'::text])),
  constraint vehicles_vin_check CHECK (length(regexp_replace(upper(vin), '[^A-HJ-NPR-Z0-9]'::text, ''::text, 'g'::text)) = 17),
  constraint vehicles_year_check CHECK (year >= 1886 AND year <= 2100)
);


-- ===== SOURCE: docs/schema-baseline/03_indexes.sql =====
-- READ-ONLY schema snapshot generated from production catalog.
-- Includes non-constraint-backed indexes, including indexes referenced by foreign keys.
-- Review redundant/unused indexes separately; do not remove them blindly.

CREATE INDEX activity_events_customer_idx ON public.activity_events USING btree (organization_id, customer_id, created_at DESC);

CREATE INDEX activity_events_org_created_idx ON public.activity_events USING btree (organization_id, created_at DESC);

CREATE INDEX activity_events_vehicle_idx ON public.activity_events USING btree (organization_id, vehicle_id, created_at DESC);

CREATE INDEX ai_action_approvals_org_status_idx ON public.ai_action_approvals USING btree (organization_id, status, created_at DESC);

CREATE INDEX ai_conversations_customer_idx ON public.ai_conversations USING btree (organization_id, customer_id, created_at DESC);

CREATE INDEX ai_conversations_org_recent_idx ON public.ai_conversations USING btree (organization_id, created_at DESC);

CREATE INDEX ai_messages_conversation_idx ON public.ai_messages USING btree (organization_id, conversation_id, created_at);

CREATE INDEX ai_usage_events_org_created_idx ON public.ai_usage_events USING btree (organization_id, created_at DESC);

CREATE INDEX ai_usage_events_user_created_idx ON public.ai_usage_events USING btree (user_id, created_at DESC);

CREATE INDEX ar_ap_adjustments_org_doc_idx ON public.ar_ap_adjustments USING btree (organization_id, document_id, status);

CREATE INDEX ar_ap_documents_customer_idx ON public.ar_ap_documents USING btree (customer_id) WHERE (customer_id IS NOT NULL);

CREATE INDEX ar_ap_documents_org_branch_due_idx ON public.ar_ap_documents USING btree (organization_id, branch_id, due_date) WHERE (document_status = 'open'::text);

CREATE UNIQUE INDEX ar_ap_documents_org_direction_number_uidx ON public.ar_ap_documents USING btree (organization_id, direction, document_number) WHERE ((document_number IS NOT NULL) AND (length(TRIM(BOTH FROM document_number)) > 0));

CREATE INDEX ar_ap_documents_org_due_idx ON public.ar_ap_documents USING btree (organization_id, direction, due_date) WHERE (document_status = 'open'::text);

CREATE INDEX ar_ap_payment_links_org_status_idx ON public.ar_ap_payment_links USING btree (organization_id, status, created_at DESC);

CREATE INDEX ar_ap_payments_document_idx ON public.ar_ap_payments USING btree (document_id);

CREATE INDEX ar_ap_payments_org_date_idx ON public.ar_ap_payments USING btree (organization_id, payment_date DESC);

CREATE INDEX ar_ap_recurring_bills_due_idx ON public.ar_ap_recurring_bills USING btree (organization_id, is_active, next_issue_date);

CREATE INDEX ar_ap_recurring_bills_org_branch_active_idx ON public.ar_ap_recurring_bills USING btree (organization_id, branch_id, is_active, next_issue_date);

CREATE INDEX ar_ap_reminders_document_idx ON public.ar_ap_reminder_events USING btree (document_id, created_at DESC);

CREATE INDEX ar_ap_reminders_org_schedule_idx ON public.ar_ap_reminder_events USING btree (organization_id, status, scheduled_for);

CREATE INDEX ar_ap_vendor_approvals_org_status_idx ON public.ar_ap_vendor_approvals USING btree (organization_id, status, requested_at DESC);

CREATE INDEX billing_payment_records_org_created_idx ON public.billing_payment_records USING btree (organization_id, created_at DESC);

CREATE INDEX business_tasks_assignee_idx ON public.business_tasks USING btree (organization_id, assigned_to, status);

CREATE INDEX business_tasks_daily_escalation_due_idx ON public.business_tasks USING btree (due_at) WHERE ((due_at IS NOT NULL) AND (lower(status) <> ALL (ARRAY['completed'::text, 'complete'::text, 'cancelled'::text, 'canceled'::text, 'closed'::text])));

CREATE INDEX business_tasks_org_branch_due_idx ON public.business_tasks USING btree (organization_id, branch_id, due_at) WHERE (branch_id IS NOT NULL);

CREATE INDEX business_tasks_org_status_idx ON public.business_tasks USING btree (organization_id, status, due_at);

CREATE INDEX collision_estimates_org_created_idx ON public.collision_estimates USING btree (organization_id, created_at DESC);

CREATE INDEX collision_estimates_org_customer_idx ON public.collision_estimates USING btree (organization_id, customer_id);

CREATE INDEX collision_estimates_vin_idx ON public.collision_estimates USING btree (vin);

CREATE INDEX customer_portal_access_customer_idx ON public.customer_portal_access USING btree (organization_id, customer_id);

CREATE INDEX customer_portal_access_user_idx ON public.customer_portal_access USING btree (user_id, is_active);

CREATE INDEX customer_portal_actions_customer_idx ON public.customer_portal_actions USING btree (organization_id, customer_id, created_at DESC);

CREATE INDEX customer_portal_actions_org_status_idx ON public.customer_portal_actions USING btree (organization_id, status, created_at DESC);

CREATE INDEX customers_org_email_idx ON public.customers USING btree (organization_id, lower(email));

CREATE INDEX customers_org_name_idx ON public.customers USING btree (organization_id, lower(display_name));

CREATE INDEX customers_org_phone_idx ON public.customers USING btree (organization_id, phone);

CREATE UNIQUE INDEX employee_time_breaks_one_open_uidx ON public.employee_time_breaks USING btree (time_entry_id) WHERE (ended_at IS NULL);

CREATE INDEX employee_time_breaks_org_entry_idx ON public.employee_time_breaks USING btree (organization_id, time_entry_id, started_at);

CREATE UNIQUE INDEX employee_time_entries_one_open_shift_uidx ON public.employee_time_entries USING btree (organization_id, user_id) WHERE (clocked_out_at IS NULL);

CREATE INDEX employee_time_entries_org_branch_time_idx ON public.employee_time_entries USING btree (organization_id, branch_id, clocked_in_at DESC);

CREATE INDEX employee_time_entries_org_user_time_idx ON public.employee_time_entries USING btree (organization_id, user_id, clocked_in_at DESC);

CREATE INDEX employee_time_entry_audit_entry_idx ON public.employee_time_entry_audit USING btree (organization_id, time_entry_id, created_at DESC);

CREATE INDEX financial_transactions_created_by_idx ON public.financial_transactions USING btree (created_by);

CREATE INDEX financial_transactions_org_branch_date_idx ON public.financial_transactions USING btree (organization_id, branch_id, transaction_date DESC);

CREATE INDEX financial_transactions_org_date_idx ON public.financial_transactions USING btree (organization_id, transaction_date DESC);

CREATE INDEX financial_transactions_org_department_date_idx ON public.financial_transactions USING btree (organization_id, department, transaction_date DESC);

CREATE INDEX financial_transactions_org_rental_idx ON public.financial_transactions USING btree (organization_id, rental_contract_id) WHERE (rental_contract_id IS NOT NULL);

CREATE INDEX financial_transactions_org_repair_idx ON public.financial_transactions USING btree (organization_id, repair_order_id) WHERE (repair_order_id IS NOT NULL);

CREATE INDEX financial_transactions_org_tow_idx ON public.financial_transactions USING btree (organization_id, tow_job_id) WHERE (tow_job_id IS NOT NULL);

CREATE INDEX financial_transactions_org_vehicle_idx ON public.financial_transactions USING btree (organization_id, vehicle_id) WHERE (vehicle_id IS NOT NULL);

CREATE INDEX financial_transactions_rental_contract_id_idx ON public.financial_transactions USING btree (rental_contract_id) WHERE (rental_contract_id IS NOT NULL);

CREATE INDEX financial_transactions_repair_order_id_idx ON public.financial_transactions USING btree (repair_order_id) WHERE (repair_order_id IS NOT NULL);

CREATE INDEX financial_transactions_tow_job_id_idx ON public.financial_transactions USING btree (tow_job_id) WHERE (tow_job_id IS NOT NULL);

CREATE INDEX financial_transactions_vehicle_id_idx ON public.financial_transactions USING btree (vehicle_id) WHERE (vehicle_id IS NOT NULL);

CREATE INDEX follow_up_schedules_org_due_idx ON public.follow_up_schedules USING btree (organization_id, is_active, next_run_at);

CREATE INDEX network_provider_categories_gin_idx ON public.network_provider_profiles USING gin (categories);

CREATE INDEX network_provider_created_by_idx ON public.network_provider_profiles USING btree (created_by);

CREATE INDEX network_provider_listing_idx ON public.network_provider_profiles USING btree (is_listed, verification_status);

CREATE INDEX network_provider_location_idx ON public.network_provider_profiles USING btree (state, city);

CREATE INDEX network_provider_verified_by_idx ON public.network_provider_profiles USING btree (verified_by);

CREATE INDEX organization_branch_memberships_user_idx ON public.organization_branch_memberships USING btree (organization_id, user_id);

CREATE UNIQUE INDEX organization_branches_one_primary_uidx ON public.organization_branches USING btree (organization_id) WHERE is_primary;

CREATE INDEX organization_branches_org_active_idx ON public.organization_branches USING btree (organization_id, is_active, name);

CREATE UNIQUE INDEX organization_branches_org_code_uidx ON public.organization_branches USING btree (organization_id, lower(branch_code)) WHERE (branch_code IS NOT NULL);

CREATE UNIQUE INDEX organization_branches_org_name_uidx ON public.organization_branches USING btree (organization_id, lower(name));

CREATE INDEX organization_employee_invites_email_idx ON public.organization_employee_invites USING btree (lower(email), status);

CREATE INDEX organization_employee_invites_org_status_idx ON public.organization_employee_invites USING btree (organization_id, status);

CREATE INDEX organization_memberships_user_id_idx ON public.organization_memberships USING btree (user_id);

CREATE INDEX organization_plan_subscriptions_org_status_idx ON public.organization_plan_subscriptions USING btree (organization_id, status);

CREATE INDEX organization_subscription_requests_created_by_idx ON public.organization_subscription_requests USING btree (created_by);

CREATE INDEX organization_subscription_requests_org_created_idx ON public.organization_subscription_requests USING btree (organization_id, created_at DESC);

CREATE INDEX organization_subscription_requests_plan_id_idx ON public.organization_subscription_requests USING btree (plan_id);

CREATE INDEX organization_subscription_requests_product_id_idx ON public.organization_subscription_requests USING btree (catalog_product_id);

CREATE INDEX org_subscriptions_org_idx ON public.organization_subscriptions USING btree (organization_id);

CREATE INDEX organization_subscriptions_org_status_idx ON public.organization_subscriptions USING btree (organization_id, status);

CREATE INDEX organizations_created_by_idx ON public.organizations USING btree (created_by);

CREATE INDEX parts_inventory_org_branch_active_idx ON public.parts_inventory USING btree (organization_id, branch_id, is_active);

CREATE INDEX parts_inventory_org_desc_idx ON public.parts_inventory USING btree (organization_id, description);

CREATE INDEX parts_movements_inventory_idx ON public.parts_inventory_movements USING btree (organization_id, inventory_item_id, created_at DESC);

CREATE INDEX po_lines_order_idx ON public.purchase_order_lines USING btree (purchase_order_id);

CREATE INDEX purchase_orders_org_branch_status_idx ON public.purchase_orders USING btree (organization_id, branch_id, status);

CREATE INDEX purchase_orders_org_status_idx ON public.purchase_orders USING btree (organization_id, status, order_date DESC);

CREATE INDEX rental_contracts_org_branch_due_idx ON public.rental_contracts USING btree (organization_id, branch_id, due_at);

CREATE INDEX rental_contracts_org_customer_idx ON public.rental_contracts USING btree (organization_id, customer_id);

CREATE INDEX rental_contracts_org_status_idx ON public.rental_contracts USING btree (organization_id, status, start_at);

CREATE INDEX rental_contracts_vehicle_idx ON public.rental_contracts USING btree (vehicle_id, start_at DESC);

CREATE INDEX repair_estimates_created_by_idx ON public.repair_estimates USING btree (created_by);

CREATE INDEX repair_estimates_org_created_idx ON public.repair_estimates USING btree (organization_id, created_at DESC);

CREATE INDEX repair_estimates_org_customer_idx ON public.repair_estimates USING btree (organization_id, customer_id);

CREATE INDEX repair_estimates_repair_order_id_idx ON public.repair_estimates USING btree (repair_order_id);

CREATE INDEX repair_estimates_vehicle_id_idx ON public.repair_estimates USING btree (vehicle_id);

CREATE INDEX repair_orders_created_by_idx ON public.repair_orders USING btree (created_by);

CREATE INDEX repair_orders_org_branch_status_idx ON public.repair_orders USING btree (organization_id, branch_id, status);

CREATE INDEX repair_orders_org_customer_idx ON public.repair_orders USING btree (organization_id, customer_id);

CREATE INDEX repair_orders_org_status_idx ON public.repair_orders USING btree (organization_id, status, created_at DESC);

CREATE INDEX repair_orders_vehicle_id_idx ON public.repair_orders USING btree (vehicle_id);

CREATE UNIQUE INDEX subscription_catalog_stripe_annual_price_uidx ON public.subscription_catalog USING btree (stripe_annual_price_id) WHERE (stripe_annual_price_id IS NOT NULL);

CREATE UNIQUE INDEX subscription_catalog_stripe_monthly_price_uidx ON public.subscription_catalog USING btree (stripe_monthly_price_id) WHERE (stripe_monthly_price_id IS NOT NULL);

CREATE INDEX tow_profiles_directory_idx ON public.tow_company_profiles USING btree (is_network_listed, verification_status, city, state);

CREATE INDEX tow_drivers_org_idx ON public.tow_drivers USING btree (organization_id);

CREATE INDEX tow_jobs_org_branch_status_idx ON public.tow_jobs USING btree (organization_id, branch_id, job_status);

CREATE INDEX tow_jobs_org_created_idx ON public.tow_jobs USING btree (organization_id, created_at DESC);

CREATE INDEX tow_jobs_org_customer_idx ON public.tow_jobs USING btree (organization_id, customer_id);

CREATE INDEX tow_trucks_org_idx ON public.tow_trucks USING btree (organization_id);

CREATE INDEX user_notifications_unread_idx ON public.user_notifications USING btree (user_id, created_at DESC) WHERE (read_at IS NULL);

CREATE INDEX user_notifications_user_created_idx ON public.user_notifications USING btree (user_id, created_at DESC);

CREATE INDEX vehicle_appraisals_org_vehicle_date_idx ON public.vehicle_appraisals USING btree (organization_id, vehicle_id, appraisal_date DESC, created_at DESC);

CREATE INDEX vehicle_deal_records_org_purchase_idx ON public.vehicle_deal_records USING btree (organization_id, purchased_at DESC);

CREATE INDEX vehicle_deal_records_org_sale_idx ON public.vehicle_deal_records USING btree (organization_id, sold_at DESC);

CREATE INDEX vehicle_inspection_photos_org_inspection_idx ON public.vehicle_inspection_photos USING btree (organization_id, inspection_id, created_at);

CREATE INDEX vehicle_inspections_org_vehicle_date_idx ON public.vehicle_inspections USING btree (organization_id, vehicle_id, inspection_date DESC, created_at DESC);

CREATE UNIQUE INDEX vehicle_lifecycle_auto_event_dedupe_idx ON public.vehicle_lifecycle_events USING btree (linked_entity_type, linked_entity_id, event_type, event_date, source) WHERE ((linked_entity_id IS NOT NULL) AND (source ~~ 'auto:%'::text));

CREATE INDEX vehicle_lifecycle_events_stage_idx ON public.vehicle_lifecycle_events USING btree (organization_id, lifecycle_stage, event_date DESC);

CREATE INDEX vehicle_lifecycle_events_vehicle_date_idx ON public.vehicle_lifecycle_events USING btree (organization_id, vehicle_id, event_date DESC, created_at DESC);

CREATE INDEX vehicle_maintenance_org_date_idx ON public.vehicle_maintenance USING btree (organization_id, service_date DESC);

CREATE INDEX vehicle_maintenance_vehicle_idx ON public.vehicle_maintenance USING btree (vehicle_id, service_date DESC);

CREATE INDEX vehicle_ownership_events_vehicle_date_idx ON public.vehicle_ownership_events USING btree (organization_id, vehicle_id, event_date DESC);

CREATE INDEX vehicle_recall_records_vehicle_status_idx ON public.vehicle_recall_records USING btree (organization_id, vehicle_id, status);

CREATE INDEX vehicle_reports_org_vin_idx ON public.vehicle_reports USING btree (organization_id, vin, created_at DESC);

CREATE INDEX vehicle_reports_requested_by_idx ON public.vehicle_reports USING btree (requested_by);

CREATE INDEX vehicle_reports_vehicle_id_idx ON public.vehicle_reports USING btree (vehicle_id);

CREATE INDEX vehicle_service_reminders_due_idx ON public.vehicle_service_reminders USING btree (organization_id, status, due_date, due_mileage);

CREATE INDEX vehicles_created_by_idx ON public.vehicles USING btree (created_by);

CREATE UNIQUE INDEX vehicles_id_organization_id_uidx ON public.vehicles USING btree (id, organization_id);

CREATE INDEX vehicles_org_branch_status_idx ON public.vehicles USING btree (organization_id, branch_id, status);

CREATE INDEX vehicles_org_created_idx ON public.vehicles USING btree (organization_id, created_at DESC);

CREATE INDEX vehicles_org_customer_idx ON public.vehicles USING btree (organization_id, customer_id);

CREATE UNIQUE INDEX vehicles_organization_id_id_unique ON public.vehicles USING btree (organization_id, id);

CREATE INDEX vehicles_vin_idx ON public.vehicles USING btree (vin);


-- ===== SOURCE: docs/schema-baseline/02_foreign_keys.sql =====
-- READ-ONLY schema snapshot generated from production catalog.
-- No business data. Review dependency order and privileges before applying.

alter table public.activity_events add constraint activity_events_actor_user_id_fkey FOREIGN KEY (actor_user_id) REFERENCES auth.users(id) ON DELETE SET NULL;

alter table public.activity_events add constraint activity_events_customer_org_fk FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id);

alter table public.activity_events add constraint activity_events_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.activity_events add constraint activity_events_vehicle_org_fk FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id);

alter table public.ai_action_approvals add constraint ai_action_approvals_conversation_id_fkey FOREIGN KEY (conversation_id) REFERENCES ai_conversations(id) ON DELETE SET NULL;

alter table public.ai_action_approvals add constraint ai_action_approvals_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.ai_action_approvals add constraint ai_action_approvals_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES auth.users(id) ON DELETE RESTRICT;

alter table public.ai_action_approvals add constraint ai_action_approvals_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES auth.users(id) ON DELETE SET NULL;

alter table public.ai_agent_profiles add constraint ai_agent_profiles_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;

alter table public.ai_agent_profiles add constraint ai_agent_profiles_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.ai_conversations add constraint ai_conversations_assigned_to_fkey FOREIGN KEY (assigned_to) REFERENCES auth.users(id) ON DELETE SET NULL;

alter table public.ai_conversations add constraint ai_conversations_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;

alter table public.ai_conversations add constraint ai_conversations_customer_org_fk FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id);

alter table public.ai_conversations add constraint ai_conversations_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.ai_messages add constraint ai_messages_conversation_id_fkey FOREIGN KEY (conversation_id) REFERENCES ai_conversations(id) ON DELETE CASCADE;

alter table public.ai_messages add constraint ai_messages_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.ai_usage_events add constraint ai_usage_events_conversation_id_fkey FOREIGN KEY (conversation_id) REFERENCES ai_conversations(id) ON DELETE SET NULL;

alter table public.ai_usage_events add constraint ai_usage_events_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.ai_usage_events add constraint ai_usage_events_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

alter table public.ar_ap_adjustments add constraint ar_ap_adjustment_document_org_fk FOREIGN KEY (document_id, organization_id) REFERENCES ar_ap_documents(id, organization_id) ON DELETE RESTRICT;

alter table public.ar_ap_adjustments add constraint ar_ap_adjustment_payment_org_fk FOREIGN KEY (payment_id, organization_id) REFERENCES ar_ap_payments(id, organization_id) ON DELETE RESTRICT;

alter table public.ar_ap_adjustments add constraint ar_ap_adjustments_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES auth.users(id);

alter table public.ar_ap_adjustments add constraint ar_ap_adjustments_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.ar_ap_adjustments add constraint ar_ap_adjustments_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;

alter table public.ar_ap_documents add constraint ar_ap_documents_branch_org_fk FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE RESTRICT;

alter table public.ar_ap_documents add constraint ar_ap_documents_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.ar_ap_documents add constraint ar_ap_documents_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES customers(id) ON DELETE RESTRICT;

alter table public.ar_ap_documents add constraint ar_ap_documents_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;

alter table public.ar_ap_documents add constraint ar_ap_documents_rental_contract_id_fkey FOREIGN KEY (rental_contract_id) REFERENCES rental_contracts(id) ON DELETE RESTRICT;

alter table public.ar_ap_documents add constraint ar_ap_documents_repair_order_id_fkey FOREIGN KEY (repair_order_id) REFERENCES repair_orders(id) ON DELETE RESTRICT;

alter table public.ar_ap_documents add constraint ar_ap_documents_tow_job_id_fkey FOREIGN KEY (tow_job_id) REFERENCES tow_jobs(id) ON DELETE RESTRICT;

alter table public.ar_ap_documents add constraint ar_ap_documents_vehicle_id_fkey FOREIGN KEY (vehicle_id) REFERENCES vehicles(id) ON DELETE RESTRICT;

alter table public.ar_ap_payment_links add constraint ar_ap_payment_link_document_org_fk FOREIGN KEY (document_id, organization_id) REFERENCES ar_ap_documents(id, organization_id) ON DELETE RESTRICT;

alter table public.ar_ap_payment_links add constraint ar_ap_payment_links_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.ar_ap_payment_links add constraint ar_ap_payment_links_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;

alter table public.ar_ap_payments add constraint ar_ap_payments_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.ar_ap_payments add constraint ar_ap_payments_document_org_fk FOREIGN KEY (document_id, organization_id) REFERENCES ar_ap_documents(id, organization_id) ON DELETE RESTRICT;

alter table public.ar_ap_payments add constraint ar_ap_payments_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;

alter table public.ar_ap_recurring_bills add constraint ar_ap_recurring_bills_branch_org_fk FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE RESTRICT;

alter table public.ar_ap_recurring_bills add constraint ar_ap_recurring_bills_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.ar_ap_recurring_bills add constraint ar_ap_recurring_bills_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;

alter table public.ar_ap_reminder_events add constraint ar_ap_reminder_document_org_fk FOREIGN KEY (document_id, organization_id) REFERENCES ar_ap_documents(id, organization_id) ON DELETE RESTRICT;

alter table public.ar_ap_reminder_events add constraint ar_ap_reminder_events_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.ar_ap_reminder_events add constraint ar_ap_reminder_events_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;

alter table public.ar_ap_vendor_approvals add constraint ar_ap_approval_document_org_fk FOREIGN KEY (document_id, organization_id) REFERENCES ar_ap_documents(id, organization_id) ON DELETE RESTRICT;

alter table public.ar_ap_vendor_approvals add constraint ar_ap_vendor_approvals_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES auth.users(id);

alter table public.ar_ap_vendor_approvals add constraint ar_ap_vendor_approvals_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.ar_ap_vendor_approvals add constraint ar_ap_vendor_approvals_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;

alter table public.ar_ap_vendor_approvals add constraint ar_ap_vendor_approvals_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES auth.users(id);

alter table public.billing_customer_profiles add constraint billing_customer_profiles_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.billing_payment_records add constraint billing_payment_records_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.business_tasks add constraint business_tasks_assigned_to_fkey FOREIGN KEY (assigned_to) REFERENCES auth.users(id) ON DELETE SET NULL;

alter table public.business_tasks add constraint business_tasks_branch_org_fk FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE RESTRICT;

alter table public.business_tasks add constraint business_tasks_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;

alter table public.business_tasks add constraint business_tasks_customer_org_fk FOREIGN KEY (related_customer_id, organization_id) REFERENCES customers(id, organization_id);

alter table public.business_tasks add constraint business_tasks_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.business_tasks add constraint business_tasks_vehicle_org_fk FOREIGN KEY (related_vehicle_id, organization_id) REFERENCES vehicles(id, organization_id);

alter table public.collision_estimates add constraint collision_estimates_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.collision_estimates add constraint collision_estimates_customer_org_fk FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id);

alter table public.collision_estimates add constraint collision_estimates_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.collision_estimates add constraint collision_estimates_parent_estimate_id_fkey FOREIGN KEY (parent_estimate_id) REFERENCES collision_estimates(id) ON DELETE SET NULL;

alter table public.collision_estimates add constraint collision_estimates_vehicle_id_fkey FOREIGN KEY (vehicle_id) REFERENCES vehicles(id) ON DELETE SET NULL;

alter table public.customer_portal_access add constraint customer_portal_access_customer_org_fk FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id) ON DELETE RESTRICT;

alter table public.customer_portal_access add constraint customer_portal_access_granted_by_fkey FOREIGN KEY (granted_by) REFERENCES auth.users(id);

alter table public.customer_portal_access add constraint customer_portal_access_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;

alter table public.customer_portal_access add constraint customer_portal_access_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

alter table public.customer_portal_actions add constraint customer_portal_actions_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.customer_portal_actions add constraint customer_portal_actions_customer_org_fk FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id) ON DELETE RESTRICT;

alter table public.customer_portal_actions add constraint customer_portal_actions_estimate_org_fk FOREIGN KEY (estimate_id, organization_id) REFERENCES repair_estimates(id, organization_id) ON DELETE RESTRICT;

alter table public.customer_portal_actions add constraint customer_portal_actions_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;

alter table public.customer_portal_actions add constraint customer_portal_actions_responded_by_fkey FOREIGN KEY (responded_by) REFERENCES auth.users(id);

alter table public.customer_portal_actions add constraint customer_portal_actions_vehicle_org_fk FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE RESTRICT;

alter table public.customers add constraint customers_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;

alter table public.customers add constraint customers_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.employee_time_breaks add constraint employee_time_breaks_entry_fk FOREIGN KEY (time_entry_id, organization_id) REFERENCES employee_time_entries(id, organization_id) ON DELETE CASCADE;

alter table public.employee_time_entries add constraint employee_time_entries_branch_fk FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE RESTRICT;

alter table public.employee_time_entries add constraint employee_time_entries_member_fk FOREIGN KEY (organization_id, user_id) REFERENCES organization_memberships(organization_id, user_id) ON DELETE RESTRICT;

alter table public.employee_time_entries add constraint employee_time_entries_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.employee_time_entry_audit add constraint employee_time_entry_audit_actor_user_id_fkey FOREIGN KEY (actor_user_id) REFERENCES auth.users(id) ON DELETE SET NULL;

alter table public.employee_time_entry_audit add constraint employee_time_entry_audit_entry_fk FOREIGN KEY (time_entry_id, organization_id) REFERENCES employee_time_entries(id, organization_id) ON DELETE CASCADE;

alter table public.financial_transactions add constraint financial_transactions_branch_org_fk FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE RESTRICT;

alter table public.financial_transactions add constraint financial_transactions_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.financial_transactions add constraint financial_transactions_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.financial_transactions add constraint financial_transactions_rental_contract_id_fkey FOREIGN KEY (rental_contract_id) REFERENCES rental_contracts(id) ON DELETE RESTRICT;

alter table public.financial_transactions add constraint financial_transactions_repair_order_id_fkey FOREIGN KEY (repair_order_id) REFERENCES repair_orders(id) ON DELETE RESTRICT;

alter table public.financial_transactions add constraint financial_transactions_tow_job_id_fkey FOREIGN KEY (tow_job_id) REFERENCES tow_jobs(id) ON DELETE RESTRICT;

alter table public.financial_transactions add constraint financial_transactions_vehicle_id_fkey FOREIGN KEY (vehicle_id) REFERENCES vehicles(id) ON DELETE RESTRICT;

alter table public.financial_transactions add constraint financial_transactions_vehicle_org_fk FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE RESTRICT;

alter table public.follow_up_schedules add constraint follow_up_schedules_assignee_membership_fk FOREIGN KEY (organization_id, assigned_to) REFERENCES organization_memberships(organization_id, user_id) ON DELETE SET NULL (assigned_to);

alter table public.follow_up_schedules add constraint follow_up_schedules_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.follow_up_schedules add constraint follow_up_schedules_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.network_provider_profiles add constraint network_provider_profiles_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.network_provider_profiles add constraint network_provider_profiles_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.network_provider_profiles add constraint network_provider_profiles_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES auth.users(id);

alter table public.organization_branch_memberships add constraint organization_branch_memberships_assigned_by_fkey FOREIGN KEY (assigned_by) REFERENCES auth.users(id) ON DELETE SET NULL;

alter table public.organization_branch_memberships add constraint organization_branch_memberships_branch_fk FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE CASCADE;

alter table public.organization_branch_memberships add constraint organization_branch_memberships_member_fk FOREIGN KEY (organization_id, user_id) REFERENCES organization_memberships(organization_id, user_id) ON DELETE CASCADE;

alter table public.organization_branches add constraint organization_branches_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;

alter table public.organization_branches add constraint organization_branches_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.organization_employee_invites add constraint organization_employee_invites_invited_by_fkey FOREIGN KEY (invited_by) REFERENCES auth.users(id);

alter table public.organization_employee_invites add constraint organization_employee_invites_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.organization_memberships add constraint organization_memberships_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.organization_memberships add constraint organization_memberships_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

alter table public.organization_plan_subscriptions add constraint organization_plan_subscriptions_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.organization_plan_subscriptions add constraint organization_plan_subscriptions_plan_id_fkey FOREIGN KEY (plan_id) REFERENCES subscription_plans(id);

alter table public.organization_subscription_requests add constraint organization_subscription_requests_catalog_product_id_fkey FOREIGN KEY (catalog_product_id) REFERENCES subscription_catalog(id);

alter table public.organization_subscription_requests add constraint organization_subscription_requests_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.organization_subscription_requests add constraint organization_subscription_requests_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.organization_subscription_requests add constraint organization_subscription_requests_plan_id_fkey FOREIGN KEY (plan_id) REFERENCES subscription_plans(id);

alter table public.organization_subscriptions add constraint organization_subscriptions_catalog_product_id_fkey FOREIGN KEY (catalog_product_id) REFERENCES subscription_catalog(id);

alter table public.organization_subscriptions add constraint organization_subscriptions_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.organizations add constraint organizations_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE RESTRICT;

alter table public.parts_inventory add constraint parts_inventory_branch_org_fk FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE RESTRICT;

alter table public.parts_inventory add constraint parts_inventory_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.parts_inventory add constraint parts_inventory_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;

alter table public.parts_inventory_movements add constraint parts_inventory_movements_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.parts_inventory_movements add constraint parts_inventory_movements_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;

alter table public.parts_inventory_movements add constraint parts_movement_inventory_org_fk FOREIGN KEY (inventory_item_id, organization_id) REFERENCES parts_inventory(id, organization_id) ON DELETE RESTRICT;

alter table public.parts_inventory_movements add constraint parts_movement_po_line_org_fk FOREIGN KEY (purchase_order_line_id, organization_id) REFERENCES purchase_order_lines(id, organization_id) ON DELETE RESTRICT;

alter table public.platform_admins add constraint platform_admins_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

alter table public.purchase_order_lines add constraint po_line_inventory_org_fk FOREIGN KEY (inventory_item_id, organization_id) REFERENCES parts_inventory(id, organization_id) ON DELETE RESTRICT;

alter table public.purchase_order_lines add constraint po_line_order_org_fk FOREIGN KEY (purchase_order_id, organization_id) REFERENCES purchase_orders(id, organization_id) ON DELETE RESTRICT;

alter table public.purchase_order_lines add constraint purchase_order_lines_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.purchase_order_lines add constraint purchase_order_lines_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;

alter table public.purchase_orders add constraint purchase_orders_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES auth.users(id);

alter table public.purchase_orders add constraint purchase_orders_branch_org_fk FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE RESTRICT;

alter table public.purchase_orders add constraint purchase_orders_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.purchase_orders add constraint purchase_orders_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;

alter table public.purchase_orders add constraint purchase_orders_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES auth.users(id);

alter table public.rental_contracts add constraint rental_contracts_branch_org_fk FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE RESTRICT;

alter table public.rental_contracts add constraint rental_contracts_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.rental_contracts add constraint rental_contracts_customer_org_fk FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id);

alter table public.rental_contracts add constraint rental_contracts_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.rental_contracts add constraint rental_contracts_vehicle_org_fk FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE RESTRICT;

alter table public.repair_estimates add constraint repair_estimates_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.repair_estimates add constraint repair_estimates_customer_org_fk FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id);

alter table public.repair_estimates add constraint repair_estimates_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.repair_estimates add constraint repair_estimates_repair_order_id_fkey FOREIGN KEY (repair_order_id) REFERENCES repair_orders(id) ON DELETE SET NULL;

alter table public.repair_estimates add constraint repair_estimates_vehicle_id_fkey FOREIGN KEY (vehicle_id) REFERENCES vehicles(id) ON DELETE SET NULL;

alter table public.repair_orders add constraint repair_orders_branch_org_fk FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE RESTRICT;

alter table public.repair_orders add constraint repair_orders_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.repair_orders add constraint repair_orders_customer_org_fk FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id);

alter table public.repair_orders add constraint repair_orders_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.repair_orders add constraint repair_orders_vehicle_id_fkey FOREIGN KEY (vehicle_id) REFERENCES vehicles(id) ON DELETE SET NULL;

alter table public.tow_company_profiles add constraint tow_company_profiles_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.tow_drivers add constraint tow_drivers_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;

alter table public.tow_drivers add constraint tow_drivers_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.tow_jobs add constraint tow_jobs_assigned_driver_id_fkey FOREIGN KEY (assigned_driver_id) REFERENCES tow_drivers(id) ON DELETE SET NULL;

alter table public.tow_jobs add constraint tow_jobs_assigned_truck_id_fkey FOREIGN KEY (assigned_truck_id) REFERENCES tow_trucks(id) ON DELETE SET NULL;

alter table public.tow_jobs add constraint tow_jobs_branch_org_fk FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE RESTRICT;

alter table public.tow_jobs add constraint tow_jobs_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;

alter table public.tow_jobs add constraint tow_jobs_customer_org_fk FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id);

alter table public.tow_jobs add constraint tow_jobs_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.tow_trucks add constraint tow_trucks_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;

alter table public.tow_trucks add constraint tow_trucks_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.user_notifications add constraint user_notifications_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.user_notifications add constraint user_notifications_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

alter table public.vehicle_appraisals add constraint vehicle_appraisals_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.vehicle_appraisals add constraint vehicle_appraisals_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.vehicle_appraisals add constraint vehicle_appraisals_vehicle_org_fk FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE RESTRICT;

alter table public.vehicle_deal_records add constraint vehicle_deal_records_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.vehicle_deal_records add constraint vehicle_deal_records_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.vehicle_deal_records add constraint vehicle_deal_records_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES auth.users(id);

alter table public.vehicle_deal_records add constraint vehicle_deal_records_vehicle_org_fk FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE RESTRICT;

alter table public.vehicle_inspection_photos add constraint vehicle_inspection_photos_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.vehicle_inspection_photos add constraint vehicle_inspection_photos_inspection_fk FOREIGN KEY (inspection_id, organization_id, vehicle_id) REFERENCES vehicle_inspections(id, organization_id, vehicle_id) ON DELETE RESTRICT;

alter table public.vehicle_inspections add constraint vehicle_inspections_completed_by_fkey FOREIGN KEY (completed_by) REFERENCES auth.users(id);

alter table public.vehicle_inspections add constraint vehicle_inspections_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.vehicle_inspections add constraint vehicle_inspections_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.vehicle_inspections add constraint vehicle_inspections_vehicle_org_fk FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE RESTRICT;

alter table public.vehicle_lifecycle_events add constraint vehicle_lifecycle_events_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.vehicle_lifecycle_events add constraint vehicle_lifecycle_events_org_vehicle_fk FOREIGN KEY (organization_id, vehicle_id) REFERENCES vehicles(organization_id, id) ON DELETE CASCADE;

alter table public.vehicle_lifecycle_events add constraint vehicle_lifecycle_events_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.vehicle_lifecycle_events add constraint vehicle_lifecycle_events_vehicle_id_fkey FOREIGN KEY (vehicle_id) REFERENCES vehicles(id) ON DELETE CASCADE;

alter table public.vehicle_maintenance add constraint vehicle_maintenance_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.vehicle_maintenance add constraint vehicle_maintenance_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.vehicle_maintenance add constraint vehicle_maintenance_vehicle_org_fk FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE RESTRICT;

alter table public.vehicle_ownership_events add constraint vehicle_ownership_events_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.vehicle_ownership_events add constraint vehicle_ownership_events_org_vehicle_fk FOREIGN KEY (organization_id, vehicle_id) REFERENCES vehicles(organization_id, id) ON DELETE CASCADE;

alter table public.vehicle_ownership_events add constraint vehicle_ownership_events_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.vehicle_ownership_events add constraint vehicle_ownership_events_vehicle_id_fkey FOREIGN KEY (vehicle_id) REFERENCES vehicles(id) ON DELETE CASCADE;

alter table public.vehicle_recall_records add constraint vehicle_recall_records_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.vehicle_recall_records add constraint vehicle_recall_records_org_vehicle_fk FOREIGN KEY (organization_id, vehicle_id) REFERENCES vehicles(organization_id, id) ON DELETE CASCADE;

alter table public.vehicle_recall_records add constraint vehicle_recall_records_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.vehicle_recall_records add constraint vehicle_recall_records_vehicle_id_fkey FOREIGN KEY (vehicle_id) REFERENCES vehicles(id) ON DELETE CASCADE;

alter table public.vehicle_reports add constraint vehicle_reports_org_vehicle_fk FOREIGN KEY (organization_id, vehicle_id) REFERENCES vehicles(organization_id, id) ON DELETE CASCADE;

alter table public.vehicle_reports add constraint vehicle_reports_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.vehicle_reports add constraint vehicle_reports_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES auth.users(id);

alter table public.vehicle_reports add constraint vehicle_reports_vehicle_id_fkey FOREIGN KEY (vehicle_id) REFERENCES vehicles(id) ON DELETE SET NULL;

alter table public.vehicle_service_reminders add constraint vehicle_service_reminders_completed_by_fkey FOREIGN KEY (completed_by) REFERENCES auth.users(id);

alter table public.vehicle_service_reminders add constraint vehicle_service_reminders_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.vehicle_service_reminders add constraint vehicle_service_reminders_org_vehicle_fk FOREIGN KEY (organization_id, vehicle_id) REFERENCES vehicles(organization_id, id) ON DELETE CASCADE;

alter table public.vehicle_service_reminders add constraint vehicle_service_reminders_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;

alter table public.vehicle_service_reminders add constraint vehicle_service_reminders_vehicle_id_fkey FOREIGN KEY (vehicle_id) REFERENCES vehicles(id) ON DELETE CASCADE;

alter table public.vehicles add constraint vehicles_branch_org_fk FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE RESTRICT;

alter table public.vehicles add constraint vehicles_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id);

alter table public.vehicles add constraint vehicles_customer_org_fk FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id);

alter table public.vehicles add constraint vehicles_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;


-- ===== SOURCE: docs/schema-baseline/08_functions_01.sql =====
-- READ-ONLY function definitions from production catalog.
-- Includes public/private function source. Review ownership, ACLs, and dependencies before applying.

-- private.apply_customer_estimate_approval()
CREATE OR REPLACE FUNCTION private.apply_customer_estimate_approval()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private'
AS $function$
begin
 if tg_op='UPDATE' and new.action_type='estimate_approval' and new.status='accepted' and old.status is distinct from 'accepted' then
  update public.repair_estimates
    set status='approved',updated_at=now()
    where id=new.estimate_id and organization_id=new.organization_id and customer_id=new.customer_id;
  if not found then raise exception 'Linked estimate could not be approved'; end if;
 end if;
 return new;
end; $function$;


-- private.audit_employee_time_change()
CREATE OR REPLACE FUNCTION private.audit_employee_time_change()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
declare v_action text; v_reason text;
begin
  if tg_table_name='employee_time_entries' then
    if tg_op='INSERT' then
      v_action:='clock_in';
      insert into public.employee_time_entry_audit(organization_id,time_entry_id,actor_user_id,action,after_data)
      values(new.organization_id,new.id,auth.uid(),v_action,jsonb_build_object('clocked_in_at',new.clocked_in_at,'branch_id',new.branch_id,'department',new.department));
      return new;
    end if;
    if old.clocked_in_at is distinct from new.clocked_in_at or old.clocked_out_at is distinct from new.clocked_out_at then
      v_reason:=nullif(current_setting('app.time_correction_reason',true),'');
      if v_reason is not null then
        v_action:='manager_correction';
      elsif old.clocked_out_at is null and new.clocked_out_at is not null then
        v_action:='clock_out';
      else
        raise exception 'Time changes must use the approved clock or manager correction workflow';
      end if;
      insert into public.employee_time_entry_audit(organization_id,time_entry_id,actor_user_id,action,before_data,after_data,reason)
      values(new.organization_id,new.id,auth.uid(),v_action,
        jsonb_build_object('clocked_in_at',old.clocked_in_at,'clocked_out_at',old.clocked_out_at),
        jsonb_build_object('clocked_in_at',new.clocked_in_at,'clocked_out_at',new.clocked_out_at),v_reason);
    end if;
    return new;
  end if;
  if tg_table_name='employee_time_breaks' then
    if tg_op='INSERT' then
      insert into public.employee_time_entry_audit(organization_id,time_entry_id,actor_user_id,action,after_data)
      values(new.organization_id,new.time_entry_id,auth.uid(),'break_start',jsonb_build_object('break_id',new.id,'break_type',new.break_type,'started_at',new.started_at));
    elsif old.ended_at is null and new.ended_at is not null then
      insert into public.employee_time_entry_audit(organization_id,time_entry_id,actor_user_id,action,before_data,after_data)
      values(new.organization_id,new.time_entry_id,auth.uid(),'break_end',jsonb_build_object('break_id',new.id,'break_type',old.break_type,'started_at',old.started_at),jsonb_build_object('ended_at',new.ended_at));
    end if;
    return new;
  end if;
  return coalesce(new,old);
end; $function$;


-- private.enforce_employee_time_changes()
CREATE OR REPLACE FUNCTION private.enforce_employee_time_changes()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
begin
  if tg_table_name='employee_time_entries' and tg_op='UPDATE' then
    new.updated_at:=clock_timestamp();
    if old.clocked_in_at is distinct from new.clocked_in_at or old.clocked_out_at is distinct from new.clocked_out_at then
      if coalesce(current_setting('app.time_operation',true),'') not in ('clock_out','manager_correction') then
        raise exception 'Use the time clock or audited manager correction workflow';
      end if;
      if current_setting('app.time_operation',true)='clock_out' then
        if old.clocked_out_at is not null or new.clocked_in_at is distinct from old.clocked_in_at then
          raise exception 'Invalid clock-out operation';
        end if;
        new.clocked_out_at:=clock_timestamp();
      end if;
      if current_setting('app.time_operation',true)='manager_correction'
        and nullif(current_setting('app.time_correction_reason',true),'') is null then
        raise exception 'Manager correction reason is required';
      end if;
    end if;
  elsif tg_table_name='employee_time_breaks' and tg_op='UPDATE' then
    if old.ended_at is distinct from new.ended_at then
      if old.ended_at is not null or new.ended_at is null then raise exception 'Invalid break end operation'; end if;
      new.ended_at:=clock_timestamp();
    end if;
  end if;
  return new;
end; $function$;


-- private.enforce_parts_inventory_on_hand_change()
CREATE OR REPLACE FUNCTION private.enforce_parts_inventory_on_hand_change()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
begin
  if old.on_hand is distinct from new.on_hand
    and coalesce(current_setting('app.stock_movement_operation',true),'') not in ('movement','po_receipt') then
    raise exception 'Stock quantities must be changed through the audited inventory movement workflow';
  end if;
  return new;
end; $function$;


-- private.fill_parts_inventory_movement_cost()
CREATE OR REPLACE FUNCTION private.fill_parts_inventory_movement_cost()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
begin
  if not exists(select 1 from public.organization_memberships m
    where m.organization_id=new.organization_id and m.user_id=auth.uid() and m.role in ('owner','admin')) then
    select i.unit_cost into new.unit_cost from public.parts_inventory i
      where i.id=new.inventory_item_id and i.organization_id=new.organization_id;
  end if;
  return new;
end; $function$;


-- private.guard_customer_portal_action_insert()
CREATE OR REPLACE FUNCTION private.guard_customer_portal_action_insert()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private'
AS $function$
begin
 if tg_op='INSERT' and auth.uid() is not null and (new.status<>'submitted' or new.responded_by is not null or new.responded_at is not null or new.business_response is not null) then
  raise exception 'Customer portal requests must be submitted for business review';
 end if;
 return new;
end; $function$;


-- private.guard_vehicle_inspection_update()
CREATE OR REPLACE FUNCTION private.guard_vehicle_inspection_update()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
 if old.status in ('completed','cancelled') then
  raise exception 'Completed or cancelled inspections are locked. Create a follow-up inspection instead.';
 end if;
 if new.organization_id is distinct from old.organization_id or new.vehicle_id is distinct from old.vehicle_id or new.created_by is distinct from old.created_by then
  raise exception 'Inspection organization, vehicle and creator cannot be changed.';
 end if;
 return new;
end;
$function$;


-- private.has_org_module_access(p_organization_id uuid, p_product_codes text[])
CREATE OR REPLACE FUNCTION private.has_org_module_access(p_organization_id uuid, p_product_codes text[])
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  enforcement_enabled boolean;
begin
  select o.subscription_enforcement_enabled into enforcement_enabled
  from public.organizations o where o.id=p_organization_id;
  if not found then return false; end if;
  if not enforcement_enabled then return true; end if;
  if not exists (
    select 1 from public.organization_plan_subscriptions ps
    where ps.organization_id=p_organization_id
      and ps.status in ('active','trialing')
      and (ps.starts_at is null or ps.starts_at<=now())
      and (ps.ends_at is null or ps.ends_at>now())
  ) then return false; end if;
  return exists (
    select 1
    from public.organization_subscriptions os
    join public.subscription_catalog sc on sc.id=os.catalog_product_id
    where os.organization_id=p_organization_id
      and os.status in ('active','trialing')
      and sc.product_code=any(p_product_codes)
      and (os.starts_at is null or os.starts_at<=now())
      and (os.ends_at is null or os.ends_at>now())
  );
end;
$function$;



-- ===== SOURCE: docs/schema-baseline/08_functions_02.sql =====
-- READ-ONLY function definitions from production catalog.
-- Includes public/private function source. Review ownership, ACLs, and dependencies before applying.

-- private.is_org_admin(p_organization_id uuid)
CREATE OR REPLACE FUNCTION private.is_org_admin(p_organization_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$ select exists(select 1 from public.organization_memberships m where m.organization_id=p_organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')); $function$;


-- private.is_org_creator_for_membership(p_organization_id uuid)
CREATE OR REPLACE FUNCTION private.is_org_creator_for_membership(p_organization_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (
    select 1 from public.organizations o
    where o.id = p_organization_id
      and o.created_by = (select auth.uid())
  );
$function$;


-- private.is_org_owner(p_organization_id uuid)
CREATE OR REPLACE FUNCTION private.is_org_owner(p_organization_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$ select exists(select 1 from public.organization_memberships m where m.organization_id=p_organization_id and m.user_id=(select auth.uid()) and m.role='owner'); $function$;


-- private.is_platform_admin()
CREATE OR REPLACE FUNCTION private.is_platform_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$ select exists(select 1 from public.platform_admins p where p.user_id=(select auth.uid())); $function$;


-- private.record_activity_event()
CREATE OR REPLACE FUNCTION private.record_activity_event()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
  v jsonb := to_jsonb(new);
  v_org uuid := (v->>'organization_id')::uuid;
  v_customer uuid;
  v_vehicle uuid;
  v_summary text;
  v_details jsonb;
begin
  if tg_table_name = 'customers' then
    v_customer := (v->>'id')::uuid;
  else
    v_customer := nullif(v->>'customer_id','')::uuid;
  end if;

  if tg_table_name = 'vehicles' then
    v_vehicle := (v->>'id')::uuid;
  else
    v_vehicle := nullif(v->>'vehicle_id','')::uuid;
  end if;

  if v_vehicle is null and tg_table_name = 'tow_jobs' and nullif(v->>'vehicle_vin','') is not null then
    select x.id into v_vehicle
    from public.vehicles x
    where x.organization_id = v_org and upper(x.vin) = upper(v->>'vehicle_vin')
    limit 1;
  end if;

  v_summary := case tg_table_name
    when 'customers' then 'Customer profile created: ' || coalesce(v->>'display_name','Customer')
    when 'vehicles' then 'Vehicle added: ' || trim(concat_ws(' ',v->>'year',v->>'make',v->>'model'))
    when 'repair_orders' then 'Repair order created: ' || coalesce(v->>'repair_order_number','Unnumbered')
    when 'repair_estimates' then 'Service estimate created: ' || coalesce(v->>'estimate_number','Unnumbered')
    when 'collision_estimates' then 'Collision estimate created: ' || coalesce(v->>'estimate_number','Unnumbered')
    when 'rental_contracts' then 'Rental contract started for ' || coalesce(v->>'customer_name','customer')
    when 'tow_jobs' then 'Tow job created: ' || coalesce(v->>'job_number','Unnumbered')
    else initcap(replace(tg_table_name,'_',' ')) || ' created'
  end;

  v_details := jsonb_strip_nulls(jsonb_build_object(
    'status',v->>'status',
    'job_status',v->>'job_status',
    'estimate_number',v->>'estimate_number',
    'repair_order_number',v->>'repair_order_number',
    'grand_total',v->>'grand_total',
    'vin',coalesce(v->>'vin',v->>'vehicle_vin')
  ));

  insert into public.activity_events (
    organization_id, customer_id, vehicle_id, event_type, source_module,
    entity_type, entity_id, summary, details, actor_user_id
  ) values (
    v_org, v_customer, v_vehicle, tg_table_name || '_created', tg_argv[0],
    tg_table_name, (v->>'id')::uuid, v_summary, v_details, (select auth.uid())
  );

  return new;
end;
$function$;


-- private.sync_vehicle_appraisal_lifecycle_event()
CREATE OR REPLACE FUNCTION private.sync_vehicle_appraisal_lifecycle_event()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare v_actor uuid := (select auth.uid());
begin
 if v_actor is null then return new; end if;
 insert into public.vehicle_lifecycle_events(organization_id,vehicle_id,event_type,lifecycle_stage,event_date,odometer,linked_entity_type,linked_entity_id,source,notes,created_by)
 values(new.organization_id,new.vehicle_id,'appraisal_created','acquisition',new.appraisal_date,new.odometer,'vehicle_appraisal',new.id,'auto:vehicle_appraisals:'||new.id::text,
 'Appraisal recorded · Source: '||replace(new.valuation_source,'_',' ')||' · Exit channel: '||new.exit_channel,new.created_by)
 on conflict do nothing;
 return new;
end;
$function$;


-- private.sync_vehicle_deal_record_lifecycle_event()
CREATE OR REPLACE FUNCTION private.sync_vehicle_deal_record_lifecycle_event()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
 v_actor uuid := (select auth.uid());
 v_event text;
 v_stage text;
 v_date date;
 v_source text;
 v_notes text;
begin
 if v_actor is null then return new; end if;
 if new.purchased_at is not null and (tg_op='INSERT' or new.purchased_at is distinct from old.purchased_at or new.acquisition_method is distinct from old.acquisition_method) then
  v_event := case when new.acquisition_method='auction' then 'auction_acquired' else 'inventory_received' end;
  v_source := 'auto:vehicle_deal_records:purchase:'||new.id::text||':'||new.purchased_at::text;
  v_notes := 'Acquisition details recorded · Method: '||replace(new.acquisition_method,'_',' ')||coalesce(' · Seller: '||new.seller_name,'')||coalesce(' · Auction: '||new.auction_name,'')||coalesce(' · Lot: '||new.auction_lot_number,'');
  insert into public.vehicle_lifecycle_events(organization_id,vehicle_id,event_type,lifecycle_stage,event_date,odometer,counterparty,linked_entity_type,linked_entity_id,source,notes,created_by)
  values(new.organization_id,new.vehicle_id,v_event,'acquisition',new.purchased_at,new.purchase_odometer,new.seller_name,'other',new.id,v_source,v_notes,v_actor)
  on conflict do nothing;
 end if;
 if new.sold_at is not null and (tg_op='INSERT' or new.sold_at is distinct from old.sold_at or new.sale_channel is distinct from old.sale_channel) then
  v_event := case when new.sale_channel in ('wholesale','auction') then 'wholesale_sold' else 'retail_sold' end;
  v_stage := case when v_event='wholesale_sold' then 'wholesale' else 'retail' end;
  v_source := 'auto:vehicle_deal_records:sale:'||new.id::text||':'||new.sold_at::text;
  v_notes := 'Disposition details recorded · Channel: '||coalesce(replace(new.sale_channel,'_',' '),'not specified')||coalesce(' · Buyer: '||new.buyer_name,'');
  insert into public.vehicle_lifecycle_events(organization_id,vehicle_id,event_type,lifecycle_stage,event_date,odometer,counterparty,linked_entity_type,linked_entity_id,source,notes,created_by)
  values(new.organization_id,new.vehicle_id,v_event,v_stage,new.sold_at,new.sale_odometer,new.buyer_name,'other',new.id,v_source,v_notes,v_actor)
  on conflict do nothing;
 end if;
 return new;
end;
$function$;


-- private.sync_vehicle_estimate_lifecycle_event()
CREATE OR REPLACE FUNCTION private.sync_vehicle_estimate_lifecycle_event()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
 v_new jsonb := to_jsonb(new);
 v_old jsonb;
 v_actor uuid := (select auth.uid());
 v_org uuid;
 v_vehicle uuid;
 v_count integer;
 v_event_type text;
 v_notes text;
 v_source text;
begin
 if v_actor is null then return new; end if;
 v_org := (v_new->>'organization_id')::uuid;
 if tg_op='UPDATE' then
  v_old := to_jsonb(old);
  if v_new->>'status' is not distinct from v_old->>'status' then return new; end if;
 end if;
 v_vehicle := nullif(v_new->>'vehicle_id','')::uuid;
 if v_vehicle is null and tg_table_name='repair_estimates' and nullif(v_new->>'repair_order_id','') is not null then
  select ro.vehicle_id into v_vehicle from public.repair_orders ro
  where ro.id=(v_new->>'repair_order_id')::uuid and ro.organization_id=v_org;
 end if;
 if v_vehicle is null and tg_table_name='collision_estimates' and nullif(v_new->>'vin','') is not null then
  select count(*) into v_count from public.vehicles v where v.organization_id=v_org and upper(v.vin)=upper(v_new->>'vin');
  if v_count=1 then
   select v.id into v_vehicle from public.vehicles v where v.organization_id=v_org and upper(v.vin)=upper(v_new->>'vin') limit 1;
  end if;
 end if;
 if v_vehicle is null then return new; end if;
 v_event_type := case when tg_op='INSERT' then 'estimate_created' else 'estimate_status_update' end;
 v_notes := case when tg_table_name='collision_estimates'
  then 'Collision estimate '||coalesce(v_new->>'estimate_number','(unnumbered)')||' · '||coalesce(v_new->>'estimate_type','estimate')||' · '||coalesce(v_new->>'status','status unknown')
  else 'Repair estimate '||coalesce(v_new->>'estimate_number','(unnumbered)')||' · '||coalesce(v_new->>'status','status unknown') end;
 v_source := 'auto:'||tg_table_name||':'||tg_op||':'||coalesce(v_old->>'status','none')||'->'||coalesce(v_new->>'status','none');
 insert into public.vehicle_lifecycle_events(organization_id,vehicle_id,event_type,lifecycle_stage,event_date,linked_entity_type,linked_entity_id,source,notes,created_by)
 values(v_org,v_vehicle,v_event_type,'service',coalesce((v_new->>'created_at')::timestamptz::date,current_date),'estimate',(v_new->>'id')::uuid,v_source,v_notes,v_actor)
 on conflict do nothing;
 return new;
end;
$function$;



-- ===== SOURCE: docs/schema-baseline/08_functions_03.sql =====
-- READ-ONLY function definitions from production catalog.
-- Includes public/private function source. Review ownership, ACLs, and dependencies before applying.

-- private.sync_vehicle_financial_transaction_lifecycle_event()
CREATE OR REPLACE FUNCTION private.sync_vehicle_financial_transaction_lifecycle_event()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
 v_actor uuid := (select auth.uid());
 v_stage text;
 v_notes text;
begin
 if v_actor is null or new.status<>'posted' or new.vehicle_id is null then return new; end if;
 v_stage := case
  when new.category in ('vehicle_purchase_price','auction_buyer_fee','auction_service_fee','transportation') then 'acquisition'
  when new.category in ('reconditioning','parts','inspection','detailing','repair') then 'reconditioning'
  when new.direction='income' then 'retail'
  else 'inventory' end;
 v_notes := initcap(replace(new.direction,'_',' '))||' posted · '||new.category||' · '||new.description||' · $'||to_char(new.amount,'FM999,999,990.00');
 insert into public.vehicle_lifecycle_events(organization_id,vehicle_id,event_type,lifecycle_stage,event_date,linked_entity_type,linked_entity_id,source,notes,created_by)
 values(new.organization_id,new.vehicle_id,'financial_transaction_posted',v_stage,new.transaction_date,'financial_transaction',new.id,'auto:financial_transactions:posted:'||new.id::text,v_notes,v_actor)
 on conflict do nothing;
 return new;
end;
$function$;


-- private.sync_vehicle_inspection_lifecycle_event()
CREATE OR REPLACE FUNCTION private.sync_vehicle_inspection_lifecycle_event()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare v_actor uuid := (select auth.uid()); v_event text; v_date date;
begin
 if v_actor is null then return new; end if;
 if tg_op='INSERT' then
  v_event:=case when new.status='completed' then 'inspection_completed' else 'inspection_created' end;
  v_date:=coalesce(new.completed_at::date,new.inspection_date);
 elsif old.status is distinct from new.status and new.status='completed' then
  v_event:='inspection_completed'; v_date:=coalesce(new.completed_at::date,new.inspection_date);
 else return new;
 end if;
 insert into public.vehicle_lifecycle_events(organization_id,vehicle_id,event_type,lifecycle_stage,event_date,odometer,linked_entity_type,linked_entity_id,source,notes,created_by)
 values(new.organization_id,new.vehicle_id,v_event,'service',v_date,new.odometer,'vehicle_inspection',new.id,'auto:vehicle_inspections:'||new.id::text||':'||v_event,
 'Vehicle inspection · Type: '||replace(new.inspection_type,'_',' ')||' · Condition: '||new.overall_condition||coalesce(' · Damage: '||new.damage_summary,''),v_actor)
 on conflict do nothing;
 return new;
end;
$function$;


-- private.sync_vehicle_lifecycle_event()
CREATE OR REPLACE FUNCTION private.sync_vehicle_lifecycle_event()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
  v_org uuid;
  v_vehicle uuid;
  v_actor uuid := (select auth.uid());
  v_event_type text;
  v_stage text;
  v_event_date date := current_date;
  v_odometer integer;
  v_counterparty text;
  v_amount numeric;
  v_amount_kind text;
  v_link_type text;
  v_link_id uuid;
  v_notes text;
  v_source text;
  v_status text;
  v_old_status text;
  v_vehicle_status text;
  v_match_count integer;
begin
  if v_actor is null then return new; end if;

  v_org := (to_jsonb(new)->>'organization_id')::uuid;
  v_status := coalesce(to_jsonb(new)->>'status', to_jsonb(new)->>'job_status');
  if tg_op = 'UPDATE' then
    v_old_status := coalesce(to_jsonb(old)->>'status', to_jsonb(old)->>'job_status');
    if v_status is not distinct from v_old_status then return new; end if;
  end if;

  if tg_table_name = 'vehicles' then
    v_vehicle := (to_jsonb(new)->>'id')::uuid;
    v_vehicle_status := v_status;
    v_event_type := case when tg_op = 'INSERT' and v_vehicle_status = 'in_stock' then 'inventory_received' else 'status_update' end;
    v_stage := case v_vehicle_status when 'in_stock' then 'inventory' when 'in_repair' then 'service' when 'sold' then 'retail' when 'rented' then 'rental' when 'archived' then 'disposed' else 'inventory' end;
    v_event_date := coalesce((to_jsonb(new)->>'created_at')::timestamptz::date,current_date);
    v_odometer := nullif(to_jsonb(new)->>'mileage','')::integer;
    v_link_type := 'vehicle'; v_link_id := v_vehicle;
    v_notes := case when tg_op='INSERT' then 'Vehicle added to AutoIntel inventory.' else 'Vehicle status changed from '||coalesce(v_old_status,'unknown')||' to '||coalesce(v_status,'unknown')||'.' end;
    v_source := 'auto:vehicles:'||tg_op||':'||coalesce(v_old_status,'none')||'->'||coalesce(v_status,'none');

  elsif tg_table_name = 'repair_orders' then
    v_vehicle := nullif(to_jsonb(new)->>'vehicle_id','')::uuid;
    if v_vehicle is null then return new; end if;
    v_event_type := case when tg_op='INSERT' then 'service_opened' when v_status in ('completed','closed') then 'service_completed' else 'status_update' end;
    v_stage := 'service';
    v_event_date := case when v_event_type='service_completed' then coalesce((to_jsonb(new)->>'completed_at')::timestamptz::date,current_date) else coalesce((to_jsonb(new)->>'opened_at')::timestamptz::date,current_date) end;
    v_link_type := 'repair_order'; v_link_id := (to_jsonb(new)->>'id')::uuid;
    v_notes := 'Repair order '||coalesce(to_jsonb(new)->>'repair_order_number','(unnumbered)')||' · '||coalesce(v_status,'status updated');
    v_source := 'auto:repair_orders:'||tg_op||':'||coalesce(v_old_status,'none')||'->'||coalesce(v_status,'none');

  elsif tg_table_name = 'rental_contracts' then
    v_vehicle := nullif(to_jsonb(new)->>'vehicle_id','')::uuid;
    if v_vehicle is null then return new; end if;
    v_event_type := case when v_status='completed' then 'rental_returned' when v_status='active' then 'rental_started' else 'status_update' end;
    v_stage := 'rental';
    v_event_date := case when v_event_type='rental_returned' then coalesce((to_jsonb(new)->>'returned_at')::timestamptz::date,current_date) else coalesce((to_jsonb(new)->>'start_at')::timestamptz::date,current_date) end;
    v_odometer := case when v_event_type='rental_returned' then nullif(to_jsonb(new)->>'odometer_in','')::integer else nullif(to_jsonb(new)->>'odometer_out','')::integer end;
    v_counterparty := to_jsonb(new)->>'customer_name';
    v_link_type := 'rental_contract'; v_link_id := (to_jsonb(new)->>'id')::uuid;
    v_notes := 'Rental '||coalesce(v_status,'status updated')||' for '||coalesce(v_counterparty,'customer')||'.';
    v_source := 'auto:rental_contracts:'||tg_op||':'||coalesce(v_old_status,'none')||'->'||coalesce(v_status,'none');

  elsif tg_table_name = 'vehicle_maintenance' then
    v_vehicle := nullif(to_jsonb(new)->>'vehicle_id','')::uuid;
    if v_vehicle is null then return new; end if;
    v_event_type := case when v_status='completed' then 'service_completed' when tg_op='INSERT' then 'service_opened' else 'status_update' end;
    v_stage := 'service';
    v_event_date := coalesce((to_jsonb(new)->>'service_date')::date,current_date);
    v_odometer := nullif(to_jsonb(new)->>'mileage','')::integer;
    v_counterparty := to_jsonb(new)->>'vendor';
    if v_status='completed' then v_amount := nullif(to_jsonb(new)->>'cost','')::numeric; v_amount_kind := 'operating_expense'; end if;
    v_link_type := 'maintenance'; v_link_id := (to_jsonb(new)->>'id')::uuid;
    v_notes := coalesce(to_jsonb(new)->>'category','Service')||': '||coalesce(to_jsonb(new)->>'description','');
    v_source := 'auto:vehicle_maintenance:'||tg_op||':'||coalesce(v_old_status,'none')||'->'||coalesce(v_status,'none');

  elsif tg_table_name = 'tow_jobs' then
    if nullif(to_jsonb(new)->>'vehicle_vin','') is null then return new; end if;
    select count(*) into v_match_count from public.vehicles x where x.organization_id=v_org and upper(x.vin)=upper(to_jsonb(new)->>'vehicle_vin');
    if v_match_count <> 1 then return new; end if;
    select x.id,x.status into v_vehicle,v_vehicle_status from public.vehicles x where x.organization_id=v_org and upper(x.vin)=upper(to_jsonb(new)->>'vehicle_vin') limit 1;
    if v_vehicle is null then return new; end if;
    v_stage := case v_vehicle_status when 'in_stock' then 'inventory' when 'in_repair' then 'service' when 'sold' then 'retail' when 'rented' then 'rental' when 'archived' then 'disposed' else 'inventory' end;
    v_event_type := case when tg_op='INSERT' then 'tow_requested' when v_status='completed' then 'tow_completed' else 'tow_status_update' end;
    v_event_date := coalesce((to_jsonb(new)->>'scheduled_at')::timestamptz::date,(to_jsonb(new)->>'created_at')::timestamptz::date,current_date);
    v_counterparty := to_jsonb(new)->>'customer_name';
    v_link_type := 'tow_job'; v_link_id := (to_jsonb(new)->>'id')::uuid;
    v_notes := 'Tow job '||coalesce(to_jsonb(new)->>'job_number','(unnumbered)')||' · '||coalesce(v_status,'status updated')||' · Pickup: '||coalesce(to_jsonb(new)->>'pickup_address','not recorded')||' · Delivery: '||coalesce(to_jsonb(new)->>'delivery_address','not recorded');
    v_source := 'auto:tow_jobs:'||tg_op||':'||coalesce(v_old_status,'none')||'->'||coalesce(v_status,'none');
  else
    return new;
  end if;

  if v_vehicle is null then return new; end if;
  insert into public.vehicle_lifecycle_events (
    organization_id,vehicle_id,event_type,lifecycle_stage,event_date,odometer,counterparty,
    amount,amount_kind,linked_entity_type,linked_entity_id,source,notes,created_by
  ) values (
    v_org,v_vehicle,v_event_type,v_stage,v_event_date,v_odometer,v_counterparty,
    v_amount,v_amount_kind,v_link_type,v_link_id,v_source,v_notes,v_actor
  ) on conflict do nothing;

  return new;
end;
$function$;


-- public.apply_po_receipt_to_inventory()
CREATE OR REPLACE FUNCTION public.apply_po_receipt_to_inventory()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
declare delta numeric(12,2); v_notes text;
begin
  delta := new.received_quantity - old.received_quantity;
  if delta > 0 and new.inventory_item_id is not null then
    perform set_config('app.stock_movement_operation','po_receipt',true);
    update public.parts_inventory set on_hand=on_hand+delta,updated_at=now()
      where id=new.inventory_item_id and organization_id=new.organization_id;
    v_notes:=nullif(current_setting('app.parts_receipt_notes',true),'');
    insert into public.parts_inventory_movements(organization_id,inventory_item_id,purchase_order_line_id,movement_type,quantity_delta,unit_cost,notes,created_by)
    values(new.organization_id,new.inventory_item_id,new.id,'purchase_receipt',delta,new.unit_cost,coalesce(v_notes,'Received against purchase order'),auth.uid());
  end if;
  return new;
end; $function$;


-- public.create_parts_purchase_order(p_organization_id uuid, p_po_number text, p_vendor_name text, p_expected_date date, p_branch_id uuid, p_tax_amount numeric, p_notes text, p_lines jsonb)
CREATE OR REPLACE FUNCTION public.create_parts_purchase_order(p_organization_id uuid, p_po_number text, p_vendor_name text, p_expected_date date, p_branch_id uuid, p_tax_amount numeric, p_notes text, p_lines jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
declare v_user uuid:=auth.uid(); v_org uuid:=p_organization_id; v_po uuid; v_subtotal numeric; v_line jsonb; v_item record;
  v_qty numeric; v_cost numeric;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if length(btrim(coalesce(p_po_number,'')))=0 or length(btrim(coalesce(p_vendor_name,'')))=0 then raise exception 'PO number and vendor are required'; end if;
  if p_tax_amount is null or p_tax_amount<0 or p_tax_amount::text in ('NaN','Infinity','-Infinity') then raise exception 'Tax amount must be finite and nonnegative'; end if;
  if jsonb_typeof(p_lines)<>'array' or jsonb_array_length(p_lines)=0 then raise exception 'At least one purchase order line is required'; end if;
  if not exists(select 1 from public.organization_memberships m where m.organization_id=v_org and m.user_id=v_user and m.role in ('owner','admin')) then raise exception 'Workspace owner or admin access required'; end if;
  if p_branch_id is not null and not exists(select 1 from public.organization_branches b where b.id=p_branch_id and b.organization_id=v_org and b.is_active) then raise exception 'Select an active branch in this workspace'; end if;
  v_subtotal:=0;
  for v_line in select * from jsonb_array_elements(p_lines) loop
    v_qty:=nullif(v_line->>'quantity','')::numeric; v_cost:=nullif(v_line->>'unit_cost','')::numeric;
    if v_qty is null or v_qty<=0 or v_qty::text in ('NaN','Infinity','-Infinity') or v_cost is null or v_cost<0 or v_cost::text in ('NaN','Infinity','-Infinity') then
      raise exception 'Every PO line needs finite positive quantity and finite nonnegative unit cost';
    end if;
    select id,part_number,description,branch_id into v_item from public.parts_inventory
      where id=(v_line->>'inventory_item_id')::uuid and organization_id=v_org and is_active for share;
    if v_item.id is null then raise exception 'A selected inventory item is unavailable'; end if;
    if v_item.branch_id is distinct from p_branch_id then raise exception 'PO branch must match each linked inventory item branch'; end if;
    v_subtotal:=v_subtotal+(v_qty*v_cost);
  end loop;
  insert into public.purchase_orders(organization_id,branch_id,po_number,vendor_name,order_date,expected_date,status,subtotal,tax_amount,notes,requested_by,created_by)
  values(v_org,p_branch_id,btrim(p_po_number),btrim(p_vendor_name),current_date,p_expected_date,'draft',v_subtotal,p_tax_amount,nullif(btrim(p_notes),''),v_user,v_user)
  returning id into v_po;
  for v_line in select * from jsonb_array_elements(p_lines) loop
    select id,part_number,description into v_item from public.parts_inventory
      where id=(v_line->>'inventory_item_id')::uuid and organization_id=v_org and is_active;
    insert into public.purchase_order_lines(organization_id,purchase_order_id,inventory_item_id,part_number,description,quantity,unit_cost,created_by)
    values(v_org,v_po,v_item.id,v_item.part_number,coalesce(nullif(btrim(v_line->>'description'),''),v_item.description),
      (v_line->>'quantity')::numeric,(v_line->>'unit_cost')::numeric,v_user);
  end loop;
  return v_po;
end; $function$;


-- public.employee_clock_in(p_organization_id uuid, p_branch_id uuid, p_department text)
CREATE OR REPLACE FUNCTION public.employee_clock_in(p_organization_id uuid, p_branch_id uuid DEFAULT NULL::uuid, p_department text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
declare v_user uuid := auth.uid(); v_id uuid;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if not exists(select 1 from public.organization_memberships m where m.organization_id=p_organization_id and m.user_id=v_user) then
    raise exception 'You are not a member of this workspace';
  end if;
  if p_branch_id is not null and not exists(
    select 1 from public.organization_branches b
    where b.id=p_branch_id and b.organization_id=p_organization_id and b.is_active
      and exists(select 1 from public.organization_branch_memberships bm
        where bm.organization_id=p_organization_id and bm.branch_id=p_branch_id and bm.user_id=v_user
          and (coalesce(bm.department,'general')='general'
            or bm.department=nullif(btrim(p_department),'')
            or (bm.department='towing' and p_department='tow')
            or (bm.department='transportation' and p_department='transport')))
  ) and not exists(select 1 from public.organization_memberships m
      where m.organization_id=p_organization_id and m.user_id=v_user and m.role in ('owner','admin')) then
    raise exception 'You are not assigned to this active branch and department';
  end if;
  insert into public.employee_time_entries(organization_id,user_id,branch_id,department)
  values(p_organization_id,v_user,p_branch_id,nullif(btrim(p_department),''))
  returning id into v_id;
  return v_id;
end; $function$;


-- public.employee_clock_out(p_time_entry_id uuid)
CREATE OR REPLACE FUNCTION public.employee_clock_out(p_time_entry_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
declare v_user uuid := auth.uid(); v_org uuid;
begin
  select organization_id into v_org from public.employee_time_entries
    where id=p_time_entry_id and user_id=v_user and clocked_out_at is null for update;
  if v_org is null then raise exception 'No active shift found'; end if;
  perform set_config('app.time_operation','clock_out',true);
  update public.employee_time_breaks set ended_at=clock_timestamp()
    where time_entry_id=p_time_entry_id and ended_at is null;
  update public.employee_time_entries set clocked_out_at=clock_timestamp() where id=p_time_entry_id;
end; $function$;


-- public.employee_end_break(p_time_entry_id uuid)
CREATE OR REPLACE FUNCTION public.employee_end_break(p_time_entry_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
declare v_user uuid := auth.uid(); v_org uuid; v_break uuid;
begin
  select organization_id into v_org from public.employee_time_entries
    where id=p_time_entry_id and user_id=v_user and clocked_out_at is null for update;
  if v_org is null then raise exception 'No active shift found'; end if;
  update public.employee_time_breaks set ended_at=clock_timestamp()
    where time_entry_id=p_time_entry_id and ended_at is null returning id into v_break;
  if v_break is null then raise exception 'No active break found'; end if;
end; $function$;



-- ===== SOURCE: docs/schema-baseline/08_functions_04.sql =====
-- READ-ONLY function definitions from production catalog.
-- Includes public/private function source. Review ownership, ACLs, and dependencies before applying.

-- public.employee_manager_correct_time(p_time_entry_id uuid, p_clocked_in_at timestamp with time zone, p_clocked_out_at timestamp with time zone, p_reason text)
CREATE OR REPLACE FUNCTION public.employee_manager_correct_time(p_time_entry_id uuid, p_clocked_in_at timestamp with time zone, p_clocked_out_at timestamp with time zone, p_reason text)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
declare v_user uuid := auth.uid(); v_org uuid;
begin
  if v_user is null or length(btrim(coalesce(p_reason,''))) < 8 then raise exception 'A correction reason of at least 8 characters is required'; end if;
  select organization_id into v_org from public.employee_time_entries where id=p_time_entry_id for update;
  if v_org is null then raise exception 'Time entry not found'; end if;
  if not exists(select 1 from public.organization_memberships m where m.organization_id=v_org and m.user_id=v_user and m.role in ('owner','admin')) then
    raise exception 'Only workspace owners and admins can correct time entries';
  end if;
  if p_clocked_in_at is null or (p_clocked_out_at is not null and p_clocked_out_at<=p_clocked_in_at) then raise exception 'Invalid corrected time range'; end if;
  perform set_config('app.time_operation','manager_correction',true);
  perform set_config('app.time_correction_reason',btrim(p_reason),true);
  update public.employee_time_entries set clocked_in_at=p_clocked_in_at,clocked_out_at=p_clocked_out_at where id=p_time_entry_id;
end; $function$;


-- public.employee_start_break(p_time_entry_id uuid, p_break_type text)
CREATE OR REPLACE FUNCTION public.employee_start_break(p_time_entry_id uuid, p_break_type text DEFAULT 'unpaid'::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
declare v_user uuid := auth.uid(); v_org uuid; v_break uuid;
begin
  select organization_id into v_org from public.employee_time_entries
    where id=p_time_entry_id and user_id=v_user and clocked_out_at is null for update;
  if v_org is null then raise exception 'No active shift found'; end if;
  if p_break_type not in ('paid','unpaid') then raise exception 'Invalid break type'; end if;
  insert into public.employee_time_breaks(organization_id,time_entry_id,break_type)
    values(v_org,p_time_entry_id,p_break_type) returning id into v_break;
  return v_break;
end; $function$;


-- public.generate_due_follow_up_task(p_schedule_id uuid)
CREATE OR REPLACE FUNCTION public.generate_due_follow_up_task(p_schedule_id uuid)
 RETURNS TABLE(task_id uuid, next_run_at timestamp with time zone)
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_schedule public.follow_up_schedules%rowtype;
  v_next_run_at timestamptz;
  v_task_id uuid;
begin
  select * into v_schedule
  from public.follow_up_schedules
  where id = p_schedule_id
  for update;

  if not found then
    raise exception 'Follow-up schedule not found.';
  end if;
  if not private.is_org_admin(v_schedule.organization_id) then
    raise exception 'Workspace admin access is required.';
  end if;
  if not v_schedule.is_active then
    raise exception 'This follow-up schedule is inactive.';
  end if;
  if v_schedule.next_run_at > now() then
    raise exception 'This follow-up schedule is not due yet.';
  end if;

  insert into public.business_tasks (
    organization_id, title, description, department, priority, status,
    due_at, assigned_to, source, created_by
  ) values (
    v_schedule.organization_id, v_schedule.title, v_schedule.description,
    v_schedule.department, v_schedule.priority, 'open', now(),
    v_schedule.assigned_to, 'workflow', auth.uid()
  ) returning id into v_task_id;

  v_next_run_at := case v_schedule.frequency
    when 'weekly' then v_schedule.next_run_at + interval '7 days'
    when 'monthly' then v_schedule.next_run_at + interval '1 month'
    when 'quarterly' then v_schedule.next_run_at + interval '3 months'
    else null
  end;

  if v_next_run_at is null then
    raise exception 'Unsupported follow-up frequency.';
  end if;

  update public.follow_up_schedules
  set next_run_at = v_next_run_at,
      last_generated_at = now(),
      updated_at = now()
  where id = v_schedule.id;

  return query select v_task_id, v_next_run_at;
end;
$function$;


-- public.guard_collections_client_transitions()
CREATE OR REPLACE FUNCTION public.guard_collections_client_transitions()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
begin
 if tg_table_name='ar_ap_vendor_approvals' then
   if new.status in ('approved','paid') then
     if auth.uid() is not null and new.approved_by is distinct from auth.uid() then
       raise exception 'Approver must match the signed-in user';
     end if;
     if auth.uid() is not null and new.requested_by=auth.uid() and new.status='approved' then
       raise exception 'A requester cannot approve their own vendor payment';
     end if;
   end if;
   if tg_op='INSERT' and new.status<>'pending' then
     raise exception 'Vendor approvals must be created as pending';
   end if;
 elsif tg_table_name='ar_ap_reminder_events' then
   if new.status in ('sent','failed') and auth.uid() is not null then
     raise exception 'Reminder delivery status is server-managed';
   end if;
 elsif tg_table_name='ar_ap_payment_links' then
   if new.status in ('active','paid','failed') and auth.uid() is not null then
     raise exception 'Payment-link activation and payment status are server-managed';
   end if;
 elsif tg_table_name='ar_ap_adjustments' then
   if new.status='applied' and auth.uid() is not null then
     raise exception 'Adjustment posting requires the server-side ledger workflow';
   end if;
   if tg_op='INSERT' and new.status<>'pending' then
     raise exception 'Adjustments must be created as pending';
   end if;
 end if;
 return new;
end;
$function$;


-- public.guard_financial_transaction_update()
CREATE OR REPLACE FUNCTION public.guard_financial_transaction_update()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'public'
AS $function$
begin
  if old.status <> 'posted' or new.status <> 'void' then
    raise exception 'Posted financial transactions can only be voided once';
  end if;
  if (to_jsonb(new) - 'status' - 'updated_at') is distinct from (to_jsonb(old) - 'status' - 'updated_at') then
    raise exception 'Financial transaction details are immutable; void and create a corrected entry';
  end if;
  new.updated_at := now();
  return new;
end;
$function$;


-- public.post_ar_ap_payment_to_ledger()
CREATE OR REPLACE FUNCTION public.post_ar_ap_payment_to_ledger()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'public'
AS $function$
declare
 d public.ar_ap_documents%rowtype;
 paid numeric(12,2);
begin
 select * into d from public.ar_ap_documents
 where id=new.document_id and organization_id=new.organization_id
 for update;
 if not found then raise exception 'Document not found in this organization'; end if;
 if d.document_status <> 'open' then raise exception 'Only open documents can receive payments'; end if;
 select coalesce(sum(p.amount),0) into paid from public.ar_ap_payments p
 where p.document_id=d.id;
 if paid > d.total_amount then raise exception 'Payment exceeds the document balance'; end if;
 insert into public.financial_transactions(
   organization_id,transaction_date,direction,department,category,amount,currency,
   description,reference_number,counterparty,payment_method,vehicle_id,repair_order_id,
   rental_contract_id,tow_job_id,notes,created_by,status
 ) values (
   new.organization_id,new.payment_date,
   case when d.direction='receivable' then 'income' else 'expense' end,
   d.department,
   case when d.direction='receivable' then 'Customer invoice payment' else 'Vendor bill payment' end,
   new.amount,'USD',
   case when d.direction='receivable' then 'Payment received: ' else 'Vendor bill payment: ' end||coalesce(d.document_number,d.id::text)||' — '||d.description,
   coalesce(new.reference_number,'PAY-'||left(new.id::text,8)),
   d.party_name,new.payment_method,d.vehicle_id,d.repair_order_id,d.rental_contract_id,d.tow_job_id,
   new.notes,new.created_by,'posted'
 );
 return new;
end;
$function$;


-- public.prevent_ar_ap_payment_mutation()
CREATE OR REPLACE FUNCTION public.prevent_ar_ap_payment_mutation()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'public'
AS $function$
begin raise exception 'Recorded payments are immutable; payment reversal and correction tools are not available yet'; end;
$function$;


-- public.receive_purchase_order_line(p_purchase_order_line_id uuid, p_quantity_received numeric, p_notes text)
CREATE OR REPLACE FUNCTION public.receive_purchase_order_line(p_purchase_order_line_id uuid, p_quantity_received numeric, p_notes text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
declare v_user uuid:=auth.uid(); v_org uuid; v_po uuid; v_item uuid; v_status text;
  v_order_qty numeric; v_received numeric; v_on_hand numeric; v_movement uuid;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if p_quantity_received is null or p_quantity_received<=0 then raise exception 'Received quantity must be greater than zero'; end if;
  select l.organization_id,l.purchase_order_id,l.inventory_item_id,l.quantity,l.received_quantity,o.status
    into v_org,v_po,v_item,v_order_qty,v_received,v_status
    from public.purchase_order_lines l join public.purchase_orders o
      on o.id=l.purchase_order_id and o.organization_id=l.organization_id
    where l.id=p_purchase_order_line_id for update of l,o;
  if v_org is null then raise exception 'Purchase order line not found'; end if;
  if not exists(select 1 from public.organization_memberships m where m.organization_id=v_org and m.user_id=v_user and m.role in ('owner','admin')) then
    raise exception 'Only workspace owners and admins can receive purchase orders';
  end if;
  if v_status not in ('ordered','partially_received') then raise exception 'Purchase order must be approved and marked ordered before receiving'; end if;
  if v_item is null then raise exception 'Link this PO line to an inventory item before receiving stock'; end if;
  if p_quantity_received>v_order_qty-v_received then raise exception 'Received quantity exceeds the outstanding order quantity'; end if;
  select on_hand into v_on_hand from public.parts_inventory where id=v_item and organization_id=v_org and is_active for update;
  if v_on_hand is null then raise exception 'Linked inventory item is missing or inactive'; end if;
  perform set_config('app.parts_receipt_notes',coalesce(nullif(btrim(p_notes),''),'Received against purchase order'),true);
  update public.purchase_order_lines set received_quantity=received_quantity+p_quantity_received where id=p_purchase_order_line_id;
  select id into v_movement from public.parts_inventory_movements
    where purchase_order_line_id=p_purchase_order_line_id and organization_id=v_org
    order by created_at desc limit 1;
  update public.purchase_orders o set status=case
    when not exists(select 1 from public.purchase_order_lines l where l.purchase_order_id=v_po and l.organization_id=v_org and l.received_quantity<l.quantity) then 'received'
    else 'partially_received' end,
    updated_at=now()
  where o.id=v_po and o.organization_id=v_org;
  return v_movement;
end; $function$;



-- ===== SOURCE: docs/schema-baseline/08_functions_05.sql =====
-- READ-ONLY function definitions from production catalog.
-- Includes public/private function source. Review ownership, ACLs, and dependencies before applying.

-- public.receive_purchase_order_stock(p_line_id uuid, p_quantity numeric)
CREATE OR REPLACE FUNCTION public.receive_purchase_order_stock(p_line_id uuid, p_quantity numeric)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_user_id uuid := auth.uid();
  v_line public.purchase_order_lines%rowtype;
  v_order public.purchase_orders%rowtype;
  v_item public.parts_inventory%rowtype;
  v_new_received numeric;
  v_new_on_hand numeric;
  v_all_received boolean;
begin
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;

  if p_quantity is null or p_quantity <= 0 then
    raise exception 'Received quantity must be greater than zero';
  end if;

  select *
    into v_line
    from public.purchase_order_lines
   where id = p_line_id
   for update;

  if not found then
    raise exception 'Purchase-order line not found';
  end if;

  if not exists (
    select 1
      from public.organization_memberships m
     where m.organization_id = v_line.organization_id
       and m.user_id = v_user_id
       and m.role in ('owner', 'admin')
  ) then
    raise exception 'Owner or admin access is required';
  end if;

  select *
    into v_order
    from public.purchase_orders
   where id = v_line.purchase_order_id
     and organization_id = v_line.organization_id
   for update;

  if not found then
    raise exception 'Purchase order not found';
  end if;

  if v_order.status not in ('ordered', 'partially_received') then
    raise exception 'Purchase order must be ordered before stock can be received';
  end if;

  if v_line.inventory_item_id is null then
    raise exception 'This purchase-order line is not linked to an inventory item';
  end if;

  if p_quantity > (v_line.quantity - v_line.received_quantity) then
    raise exception 'Received quantity exceeds the remaining ordered quantity';
  end if;

  select *
    into v_item
    from public.parts_inventory
   where id = v_line.inventory_item_id
     and organization_id = v_line.organization_id
   for update;

  if not found then
    raise exception 'Linked inventory item not found';
  end if;

  v_new_received := v_line.received_quantity + p_quantity;
  v_new_on_hand := v_item.on_hand + p_quantity;

  update public.purchase_order_lines
     set received_quantity = v_new_received
   where id = v_line.id
     and organization_id = v_line.organization_id;

  update public.parts_inventory
     set on_hand = v_new_on_hand,
         updated_at = now()
   where id = v_item.id
     and organization_id = v_line.organization_id;

  insert into public.parts_inventory_movements (
    organization_id,
    inventory_item_id,
    purchase_order_line_id,
    movement_type,
    quantity_delta,
    unit_cost,
    notes,
    created_by
  ) values (
    v_line.organization_id,
    v_item.id,
    v_line.id,
    'purchase_receipt',
    p_quantity,
    v_line.unit_cost,
    'Received against purchase order ' || v_order.po_number,
    v_user_id
  );

  select coalesce(bool_and(l.received_quantity >= l.quantity), false)
    into v_all_received
    from public.purchase_order_lines l
   where l.purchase_order_id = v_order.id
     and l.organization_id = v_order.organization_id;

  update public.purchase_orders
     set status = case when v_all_received then 'received' else 'partially_received' end,
         updated_at = now()
   where id = v_order.id
     and organization_id = v_order.organization_id;

  return jsonb_build_object(
    'purchase_order_line_id', v_line.id,
    'inventory_item_id', v_item.id,
    'received_quantity', v_new_received,
    'quantity_delta', p_quantity,
    'on_hand', v_new_on_hand,
    'purchase_order_status', case when v_all_received then 'received' else 'partially_received' end
  );
end;
$function$;


-- public.record_parts_inventory_movement(p_inventory_item_id uuid, p_quantity_delta numeric, p_movement_type text, p_unit_cost numeric, p_notes text)
CREATE OR REPLACE FUNCTION public.record_parts_inventory_movement(p_inventory_item_id uuid, p_quantity_delta numeric, p_movement_type text, p_unit_cost numeric DEFAULT 0, p_notes text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
declare v_user uuid:=auth.uid(); v_org uuid; v_on_hand numeric; v_branch uuid; v_id uuid; v_admin boolean;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if p_quantity_delta is null or p_quantity_delta=0 or p_quantity_delta::text in ('NaN','Infinity','-Infinity') then raise exception 'Enter a finite, nonzero quantity change'; end if;
  if p_movement_type not in ('purchase_receipt','adjustment','usage','return') then raise exception 'Invalid inventory movement type'; end if;
  if p_unit_cost is null or p_unit_cost<0 or p_unit_cost::text in ('NaN','Infinity','-Infinity') then raise exception 'Unit cost cannot be negative or non-finite'; end if;
  if p_movement_type in ('purchase_receipt','return') and p_quantity_delta<0 then raise exception 'This movement type requires a positive quantity'; end if;
  if p_movement_type='usage' and p_quantity_delta>0 then raise exception 'Usage requires a negative quantity'; end if;
  select organization_id,on_hand,branch_id into v_org,v_on_hand,v_branch
    from public.parts_inventory where id=p_inventory_item_id and is_active for update;
  if v_org is null then raise exception 'Active inventory item not found'; end if;
  select exists(select 1 from public.organization_memberships m where m.organization_id=v_org and m.user_id=v_user and m.role in ('owner','admin')) into v_admin;
  if not v_admin then
    if v_branch is null or not exists(select 1 from public.organization_branch_memberships bm
      where bm.organization_id=v_org and bm.branch_id=v_branch and bm.user_id=v_user and bm.department='parts') then
      raise exception 'Only owners/admins or employees assigned to this branch Parts department can change stock';
    end if;
    if p_movement_type='purchase_receipt' then raise exception 'Use purchase-order receiving for purchase receipts'; end if;
  end if;
  if v_on_hand+p_quantity_delta<0 then raise exception 'Movement would make on-hand quantity negative'; end if;
  perform set_config('app.stock_movement_operation','movement',true);
  update public.parts_inventory set on_hand=on_hand+p_quantity_delta,updated_at=now() where id=p_inventory_item_id;
  insert into public.parts_inventory_movements(organization_id,inventory_item_id,movement_type,quantity_delta,unit_cost,notes,created_by)
  values(v_org,p_inventory_item_id,p_movement_type,p_quantity_delta,case when v_admin then p_unit_cost else 0 end,nullif(btrim(p_notes),''),v_user)
  returning id into v_id;
  return v_id;
end; $function$;


-- public.rls_auto_enable()
CREATE OR REPLACE FUNCTION public.rls_auto_enable()
 RETURNS event_trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog'
AS $function$
DECLARE
  cmd record;
  tbl name;
BEGIN
  FOR cmd IN
    SELECT *
    FROM pg_event_trigger_ddl_commands()
    WHERE command_tag IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO')
      AND object_type IN ('table','partitioned table')
  LOOP
     IF cmd.schema_name IS NOT NULL AND cmd.schema_name IN ('public') AND cmd.schema_name NOT IN ('pg_catalog','information_schema') AND cmd.schema_name NOT LIKE 'pg_toast%' AND cmd.schema_name NOT LIKE 'pg_temp%' THEN
      BEGIN
        SELECT c.relname INTO tbl FROM pg_catalog.pg_class c WHERE c.oid = cmd.objid;
        EXECUTE format('alter table if exists %I.%I enable row level security', cmd.schema_name, tbl);
        RAISE LOG 'rls_auto_enable: enabled RLS on %', cmd.object_identity;
      EXCEPTION
        WHEN OTHERS THEN
          RAISE LOG 'rls_auto_enable: failed to enable RLS on %', cmd.object_identity;
      END;
     ELSE
        RAISE LOG 'rls_auto_enable: skip % (either system schema or not in enforced list: %.)', cmd.object_identity, cmd.schema_name;
     END IF;
  END LOOP;
END;
$function$;


-- public.run_autointel_daily_workflows()
CREATE OR REPLACE FUNCTION public.run_autointel_daily_workflows()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_schedule public.follow_up_schedules%rowtype;
  v_task public.business_tasks%rowtype;
  v_next_run_at timestamptz;
  v_task_id uuid;
  v_recipient uuid;
  v_now timestamptz := now();
  v_generated integer := 0;
  v_escalations integer := 0;
  v_iterations integer;
begin
  if auth.role() is distinct from 'service_role' then
    raise exception 'Service role access is required for the daily workflow runner.';
  end if;

  for v_schedule in
    select * from public.follow_up_schedules
    where is_active = true and next_run_at <= v_now
    order by next_run_at
    for update skip locked
  loop
    insert into public.business_tasks (
      organization_id,title,description,department,priority,status,
      due_at,assigned_to,source,created_by
    ) values (
      v_schedule.organization_id,v_schedule.title,v_schedule.description,
      v_schedule.department,v_schedule.priority,'open',v_now,
      v_schedule.assigned_to,'workflow',v_schedule.created_by
    ) returning id into v_task_id;

    v_next_run_at := v_schedule.next_run_at;
    v_iterations := 0;
    while v_next_run_at <= v_now and v_iterations < 100 loop
      v_next_run_at := case v_schedule.frequency
        when 'weekly' then v_next_run_at + interval '7 days'
        when 'monthly' then v_next_run_at + interval '1 month'
        when 'quarterly' then v_next_run_at + interval '3 months'
        else null end;
      if v_next_run_at is null then
        raise exception 'Unsupported follow-up frequency for schedule %.', v_schedule.id;
      end if;
      v_iterations := v_iterations + 1;
    end loop;
    if v_next_run_at <= v_now then
      raise exception 'Schedule % is too far behind to safely catch up.', v_schedule.id;
    end if;

    update public.follow_up_schedules
    set next_run_at = v_next_run_at,
        last_generated_at = v_now,
        updated_at = v_now
    where id = v_schedule.id;

    for v_recipient in
      select m.user_id
      from public.organization_memberships m
      where m.organization_id = v_schedule.organization_id
        and (m.role in ('owner','admin') or m.user_id = v_schedule.assigned_to)
    loop
      insert into public.user_notifications (
        organization_id,user_id,notification_type,title,message,
        entity_type,entity_id,dedupe_key
      ) values (
        v_schedule.organization_id,v_recipient,'task_created',
        'Recurring follow-up created',
        'A scheduled task is ready: ' || v_schedule.title,
        'business_task',v_task_id,
        'schedule-task:' || v_task_id::text || ':' || v_recipient::text
      ) on conflict (dedupe_key) do nothing;
    end loop;
    v_generated := v_generated + 1;
  end loop;

  for v_task in
    select * from public.business_tasks
    where due_at is not null
      and due_at <= v_now - interval '24 hours'
      and lower(status) not in ('completed','complete','cancelled','canceled','closed')
    order by due_at
    for update skip locked
  loop
    for v_recipient in
      select m.user_id
      from public.organization_memberships m
      where m.organization_id = v_task.organization_id
        and (m.role in ('owner','admin') or m.user_id = v_task.assigned_to)
    loop
      insert into public.user_notifications (
        organization_id,user_id,notification_type,title,message,
        entity_type,entity_id,dedupe_key
      ) values (
        v_task.organization_id,v_recipient,'task_escalation',
        'Overdue task needs attention',
        'Task "' || v_task.title || '" is more than 24 hours overdue. Please review its owner and next step.',
        'business_task',v_task.id,
        'task-escalation:' || v_task.id::text || ':' || v_recipient::text || ':' || (v_now::date)::text
      ) on conflict (dedupe_key) do nothing;
      if found then v_escalations := v_escalations + 1; end if;
    end loop;
  end loop;

  return jsonb_build_object(
    'ok',true,
    'generated_tasks',v_generated,
    'escalation_notifications',v_escalations,
    'ran_at',v_now
  );
end;
$function$;


-- public.set_updated_at()
CREATE OR REPLACE FUNCTION public.set_updated_at()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
  new.updated_at = now();
  return new;
end;
$function$;


-- public.validate_ar_ap_document()
CREATE OR REPLACE FUNCTION public.validate_ar_ap_document()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'public'
AS $function$
begin
 if new.organization_id is distinct from old.organization_id and tg_op='UPDATE' then raise exception 'Document organization cannot be changed'; end if;
 if new.created_by is distinct from old.created_by and tg_op='UPDATE' then raise exception 'Document creator cannot be changed'; end if;
 if new.customer_id is not null and not exists(select 1 from public.customers c where c.id=new.customer_id and c.organization_id=new.organization_id) then raise exception 'Customer must belong to the same organization'; end if;
 if new.vehicle_id is not null and not exists(select 1 from public.vehicles v where v.id=new.vehicle_id and v.organization_id=new.organization_id) then raise exception 'Vehicle must belong to the same organization'; end if;
 if new.repair_order_id is not null and not exists(select 1 from public.repair_orders r where r.id=new.repair_order_id and r.organization_id=new.organization_id) then raise exception 'Repair order must belong to the same organization'; end if;
 if new.rental_contract_id is not null and not exists(select 1 from public.rental_contracts r where r.id=new.rental_contract_id and r.organization_id=new.organization_id) then raise exception 'Rental contract must belong to the same organization'; end if;
 if new.tow_job_id is not null and not exists(select 1 from public.tow_jobs t where t.id=new.tow_job_id and t.organization_id=new.organization_id) then raise exception 'Tow job must belong to the same organization'; end if;
 if tg_op='UPDATE' then
   if old.document_status='void' and new.document_status<>'void' then raise exception 'Voided documents cannot be reopened'; end if;
   if exists(select 1 from public.ar_ap_payments p where p.document_id=old.id) and (to_jsonb(new)-'due_date'-'notes'-'updated_at') is distinct from (to_jsonb(old)-'due_date'-'notes'-'updated_at') then raise exception 'A document with recorded payments cannot have its financial details changed'; end if;
   if new.document_status='void' and exists(select 1 from public.ar_ap_payments p where p.document_id=old.id) then raise exception 'A document with recorded payments cannot be voided'; end if;
   new.updated_at=now();
 end if;
 return new;
end;
$function$;


-- public.validate_financial_transaction_links()
CREATE OR REPLACE FUNCTION public.validate_financial_transaction_links()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'public'
AS $function$
begin
  if new.vehicle_id is not null and not exists (
    select 1 from public.vehicles v where v.id = new.vehicle_id and v.organization_id = new.organization_id
  ) then raise exception 'Linked vehicle must belong to the same organization'; end if;
  if new.repair_order_id is not null and not exists (
    select 1 from public.repair_orders r where r.id = new.repair_order_id and r.organization_id = new.organization_id
  ) then raise exception 'Linked repair order must belong to the same organization'; end if;
  if new.rental_contract_id is not null and not exists (
    select 1 from public.rental_contracts r where r.id = new.rental_contract_id and r.organization_id = new.organization_id
  ) then raise exception 'Linked rental contract must belong to the same organization'; end if;
  if new.tow_job_id is not null and not exists (
    select 1 from public.tow_jobs t where t.id = new.tow_job_id and t.organization_id = new.organization_id
  ) then raise exception 'Linked tow job must belong to the same organization'; end if;
  return new;
end;
$function$;



-- ===== SOURCE: docs/schema-baseline/04_views.sql =====
-- READ-ONLY schema snapshot. Preserves all view reloptions (including security_barrier and security_invoker).

create or replace view public.customer_portal_estimates with (security_barrier=true, security_invoker=true) as  SELECT e.id,
    e.organization_id,
    e.customer_id,
    e.estimate_number,
    e.status,
    e.labor_total,
    e.parts_total,
    e.materials_total,
    e.tax_total,
    e.grand_total,
    e.created_at,
    e.vehicle_id,
    e.repair_order_id
   FROM repair_estimates e
     JOIN customer_portal_access a ON a.organization_id = e.organization_id AND a.customer_id = e.customer_id
  WHERE a.user_id = (( SELECT auth.uid() AS uid)) AND a.is_active;;

create or replace view public.customer_portal_invoices with (security_barrier=true, security_invoker=true) as  SELECT d.id,
    d.organization_id,
    d.customer_id,
    d.document_number,
    d.description,
    d.issue_date,
    d.due_date,
    d.total_amount,
    d.document_status,
    d.vehicle_id,
    d.repair_order_id,
    d.rental_contract_id
   FROM ar_ap_documents d
     JOIN customer_portal_access a ON a.organization_id = d.organization_id AND a.customer_id = d.customer_id
  WHERE a.user_id = (( SELECT auth.uid() AS uid)) AND a.is_active AND d.direction = 'receivable'::text;;

create or replace view public.customer_portal_payment_links with (security_barrier=true, security_invoker=true) as  SELECT l.id,
    l.organization_id,
    l.document_id,
    l.checkout_url,
    l.amount,
    l.currency,
    l.expires_at,
    l.status
   FROM ar_ap_payment_links l
     JOIN ar_ap_documents d ON d.id = l.document_id AND d.organization_id = l.organization_id
     JOIN customer_portal_access a ON a.organization_id = d.organization_id AND a.customer_id = d.customer_id
  WHERE a.user_id = (( SELECT auth.uid() AS uid)) AND a.is_active AND d.direction = 'receivable'::text AND l.status = 'active'::text;;

create or replace view public.customer_portal_payments with (security_barrier=true, security_invoker=true) as  SELECT p.id,
    p.organization_id,
    p.document_id,
    p.payment_date,
    p.amount,
    p.payment_method,
    p.reference_number
   FROM ar_ap_payments p
     JOIN ar_ap_documents d ON d.id = p.document_id AND d.organization_id = p.organization_id
     JOIN customer_portal_access a ON a.organization_id = d.organization_id AND a.customer_id = d.customer_id
  WHERE a.user_id = (( SELECT auth.uid() AS uid)) AND a.is_active AND d.direction = 'receivable'::text;;

create or replace view public.customer_portal_profile with (security_barrier=true, security_invoker=true) as  SELECT c.id AS customer_id,
    c.organization_id,
    c.display_name,
    c.email,
    c.phone
   FROM customers c
     JOIN customer_portal_access a ON a.organization_id = c.organization_id AND a.customer_id = c.id
  WHERE a.user_id = (( SELECT auth.uid() AS uid)) AND a.is_active;;

create or replace view public.customer_portal_rentals with (security_barrier=true, security_invoker=true) as  SELECT r.id,
    r.organization_id,
    r.customer_id,
    r.status,
    r.start_at,
    r.due_at,
    r.returned_at,
    r.daily_rate,
    r.deposit_amount,
    r.total_amount,
    r.vehicle_id
   FROM rental_contracts r
     JOIN customer_portal_access a ON a.organization_id = r.organization_id AND a.customer_id = r.customer_id
  WHERE a.user_id = (( SELECT auth.uid() AS uid)) AND a.is_active;;

create or replace view public.customer_portal_repairs with (security_barrier=true, security_invoker=true) as  SELECT r.id,
    r.organization_id,
    r.customer_id,
    r.repair_order_number,
    r.status,
    r.opened_at,
    r.completed_at,
    r.vehicle_id
   FROM repair_orders r
     JOIN customer_portal_access a ON a.organization_id = r.organization_id AND a.customer_id = r.customer_id
  WHERE a.user_id = (( SELECT auth.uid() AS uid)) AND a.is_active;;

create or replace view public.customer_portal_requests with (security_barrier=true, security_invoker=true) as  SELECT r.id,
    r.organization_id,
    r.customer_id,
    r.estimate_id,
    r.vehicle_id,
    r.action_type,
    r.message,
    r.preferred_at,
    r.status,
    r.business_response,
    r.created_at
   FROM customer_portal_actions r
     JOIN customer_portal_access a ON a.organization_id = r.organization_id AND a.customer_id = r.customer_id
  WHERE a.user_id = (( SELECT auth.uid() AS uid)) AND a.is_active;;

create or replace view public.customer_portal_vehicles with (security_barrier=true, security_invoker=true) as  SELECT v.id,
    v.organization_id,
    v.customer_id,
    v.year,
    v.make,
    v.model,
    v.vin,
    v.status,
    v.mileage
   FROM vehicles v
     JOIN customer_portal_access a ON a.organization_id = v.organization_id AND a.customer_id = v.customer_id
  WHERE a.user_id = (( SELECT auth.uid() AS uid)) AND a.is_active;;


-- ===== SOURCE: docs/schema-baseline/05_triggers.sql =====
-- READ-ONLY schema snapshot generated from production catalog.
-- No business data. Review dependency order and privileges before applying.

CREATE TRIGGER trg_guard_adjustment_posting BEFORE INSERT OR UPDATE ON ar_ap_adjustments FOR EACH ROW EXECUTE FUNCTION guard_collections_client_transitions();

CREATE TRIGGER ar_ap_documents_validate BEFORE INSERT OR UPDATE ON ar_ap_documents FOR EACH ROW EXECUTE FUNCTION validate_ar_ap_document();

CREATE TRIGGER trg_guard_payment_link_status BEFORE INSERT OR UPDATE ON ar_ap_payment_links FOR EACH ROW EXECUTE FUNCTION guard_collections_client_transitions();

CREATE TRIGGER ar_ap_payment_post_to_ledger AFTER INSERT ON ar_ap_payments FOR EACH ROW EXECUTE FUNCTION post_ar_ap_payment_to_ledger();

CREATE TRIGGER ar_ap_payments_immutable BEFORE DELETE OR UPDATE ON ar_ap_payments FOR EACH ROW EXECUTE FUNCTION prevent_ar_ap_payment_mutation();

CREATE TRIGGER trg_guard_reminder_delivery_status BEFORE INSERT OR UPDATE ON ar_ap_reminder_events FOR EACH ROW EXECUTE FUNCTION guard_collections_client_transitions();

CREATE TRIGGER trg_guard_vendor_approval_transitions BEFORE INSERT OR UPDATE ON ar_ap_vendor_approvals FOR EACH ROW EXECUTE FUNCTION guard_collections_client_transitions();

CREATE TRIGGER activity_collision_estimate_created AFTER INSERT ON collision_estimates FOR EACH ROW EXECUTE FUNCTION private.record_activity_event('collision');

CREATE TRIGGER collision_estimate_lifecycle_sync AFTER INSERT OR UPDATE OF status ON collision_estimates FOR EACH ROW EXECUTE FUNCTION private.sync_vehicle_estimate_lifecycle_event();

CREATE TRIGGER trg_apply_customer_estimate_approval BEFORE UPDATE OF status ON customer_portal_actions FOR EACH ROW EXECUTE FUNCTION private.apply_customer_estimate_approval();

CREATE TRIGGER trg_guard_customer_portal_action_insert BEFORE INSERT ON customer_portal_actions FOR EACH ROW EXECUTE FUNCTION private.guard_customer_portal_action_insert();

CREATE TRIGGER activity_customer_created AFTER INSERT ON customers FOR EACH ROW EXECUTE FUNCTION private.record_activity_event('crm');

CREATE TRIGGER employee_time_breaks_audit AFTER INSERT OR UPDATE ON employee_time_breaks FOR EACH ROW EXECUTE FUNCTION private.audit_employee_time_change();

CREATE TRIGGER employee_time_breaks_enforce BEFORE UPDATE ON employee_time_breaks FOR EACH ROW EXECUTE FUNCTION private.enforce_employee_time_changes();

CREATE TRIGGER employee_time_entries_audit AFTER INSERT OR UPDATE ON employee_time_entries FOR EACH ROW EXECUTE FUNCTION private.audit_employee_time_change();

CREATE TRIGGER employee_time_entries_enforce BEFORE UPDATE ON employee_time_entries FOR EACH ROW EXECUTE FUNCTION private.enforce_employee_time_changes();

CREATE TRIGGER financial_transaction_vehicle_lifecycle_sync AFTER INSERT ON financial_transactions FOR EACH ROW EXECUTE FUNCTION private.sync_vehicle_financial_transaction_lifecycle_event();

CREATE TRIGGER financial_transactions_guard_update BEFORE UPDATE ON financial_transactions FOR EACH ROW EXECUTE FUNCTION guard_financial_transaction_update();

CREATE TRIGGER financial_transactions_validate_links BEFORE INSERT OR UPDATE OF organization_id, vehicle_id, repair_order_id, rental_contract_id, tow_job_id ON financial_transactions FOR EACH ROW EXECUTE FUNCTION validate_financial_transaction_links();

CREATE TRIGGER organizations_set_updated_at BEFORE UPDATE ON organizations FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TRIGGER parts_inventory_on_hand_guard BEFORE UPDATE ON parts_inventory FOR EACH ROW EXECUTE FUNCTION private.enforce_parts_inventory_on_hand_change();

CREATE TRIGGER parts_inventory_movement_cost_guard BEFORE INSERT ON parts_inventory_movements FOR EACH ROW EXECUTE FUNCTION private.fill_parts_inventory_movement_cost();

CREATE TRIGGER trg_apply_po_receipt_to_inventory AFTER UPDATE OF received_quantity ON purchase_order_lines FOR EACH ROW EXECUTE FUNCTION apply_po_receipt_to_inventory();

CREATE TRIGGER activity_rental_contract_created AFTER INSERT ON rental_contracts FOR EACH ROW EXECUTE FUNCTION private.record_activity_event('rental');

CREATE TRIGGER rental_contract_lifecycle_sync AFTER INSERT OR UPDATE OF status ON rental_contracts FOR EACH ROW EXECUTE FUNCTION private.sync_vehicle_lifecycle_event();

CREATE TRIGGER rental_contracts_set_updated_at BEFORE UPDATE ON rental_contracts FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TRIGGER activity_repair_estimate_created AFTER INSERT ON repair_estimates FOR EACH ROW EXECUTE FUNCTION private.record_activity_event('service');

CREATE TRIGGER repair_estimate_lifecycle_sync AFTER INSERT OR UPDATE OF status ON repair_estimates FOR EACH ROW EXECUTE FUNCTION private.sync_vehicle_estimate_lifecycle_event();

CREATE TRIGGER repair_estimates_set_updated_at BEFORE UPDATE ON repair_estimates FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TRIGGER activity_repair_order_created AFTER INSERT ON repair_orders FOR EACH ROW EXECUTE FUNCTION private.record_activity_event('service');

CREATE TRIGGER repair_order_lifecycle_sync AFTER INSERT OR UPDATE OF status ON repair_orders FOR EACH ROW EXECUTE FUNCTION private.sync_vehicle_lifecycle_event();

CREATE TRIGGER repair_orders_set_updated_at BEFORE UPDATE ON repair_orders FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TRIGGER activity_tow_job_created AFTER INSERT ON tow_jobs FOR EACH ROW EXECUTE FUNCTION private.record_activity_event('tow');

CREATE TRIGGER tow_job_lifecycle_sync AFTER INSERT OR UPDATE OF job_status ON tow_jobs FOR EACH ROW EXECUTE FUNCTION private.sync_vehicle_lifecycle_event();

CREATE TRIGGER vehicle_appraisal_lifecycle_sync AFTER INSERT ON vehicle_appraisals FOR EACH ROW EXECUTE FUNCTION private.sync_vehicle_appraisal_lifecycle_event();

CREATE TRIGGER vehicle_deal_record_lifecycle_sync AFTER INSERT OR UPDATE OF purchased_at, acquisition_method, sold_at, sale_channel ON vehicle_deal_records FOR EACH ROW EXECUTE FUNCTION private.sync_vehicle_deal_record_lifecycle_event();

CREATE TRIGGER vehicle_inspection_immutable_after_completion BEFORE UPDATE ON vehicle_inspections FOR EACH ROW EXECUTE FUNCTION private.guard_vehicle_inspection_update();

CREATE TRIGGER vehicle_inspection_lifecycle_sync AFTER INSERT OR UPDATE OF status ON vehicle_inspections FOR EACH ROW EXECUTE FUNCTION private.sync_vehicle_inspection_lifecycle_event();

CREATE TRIGGER vehicle_maintenance_lifecycle_sync AFTER INSERT OR UPDATE OF status ON vehicle_maintenance FOR EACH ROW EXECUTE FUNCTION private.sync_vehicle_lifecycle_event();

CREATE TRIGGER vehicle_maintenance_set_updated_at BEFORE UPDATE ON vehicle_maintenance FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TRIGGER activity_vehicle_created AFTER INSERT ON vehicles FOR EACH ROW EXECUTE FUNCTION private.record_activity_event('dealer');

CREATE TRIGGER vehicle_lifecycle_sync AFTER INSERT OR UPDATE OF status ON vehicles FOR EACH ROW EXECUTE FUNCTION private.sync_vehicle_lifecycle_event();

CREATE TRIGGER vehicles_set_updated_at BEFORE UPDATE ON vehicles FOR EACH ROW EXECUTE FUNCTION set_updated_at();


-- ===== SOURCE: docs/schema-baseline/06_rls.sql =====
-- READ-ONLY schema snapshot generated from production catalog.
-- Review roles and grants before applying to staging.

alter table public.activity_events enable row level security;

alter table public.ai_action_approvals enable row level security;

alter table public.ai_agent_profiles enable row level security;

alter table public.ai_conversations enable row level security;

alter table public.ai_messages enable row level security;

alter table public.ai_usage_events enable row level security;

alter table public.ar_ap_adjustments enable row level security;

alter table public.ar_ap_documents enable row level security;

alter table public.ar_ap_payment_links enable row level security;

alter table public.ar_ap_payments enable row level security;

alter table public.ar_ap_recurring_bills enable row level security;

alter table public.ar_ap_reminder_events enable row level security;

alter table public.ar_ap_vendor_approvals enable row level security;

alter table public.billing_customer_profiles enable row level security;

alter table public.billing_payment_records enable row level security;

alter table public.billing_webhook_events enable row level security;

alter table public.business_tasks enable row level security;

alter table public.collision_estimates enable row level security;

alter table public.customer_portal_access enable row level security;

alter table public.customer_portal_actions enable row level security;

alter table public.customers enable row level security;

alter table public.employee_time_breaks enable row level security;

alter table public.employee_time_entries enable row level security;

alter table public.employee_time_entry_audit enable row level security;

alter table public.financial_transactions enable row level security;

alter table public.follow_up_schedules enable row level security;

alter table public.network_provider_profiles enable row level security;

alter table public.organization_branch_memberships enable row level security;

alter table public.organization_branches enable row level security;

alter table public.organization_employee_invites enable row level security;

alter table public.organization_memberships enable row level security;

alter table public.organization_plan_subscriptions enable row level security;

alter table public.organization_subscription_requests enable row level security;

alter table public.organization_subscriptions enable row level security;

alter table public.organizations enable row level security;

alter table public.parts_inventory enable row level security;

alter table public.parts_inventory_movements enable row level security;

alter table public.platform_admins enable row level security;

alter table public.purchase_order_lines enable row level security;

alter table public.purchase_orders enable row level security;

alter table public.rental_contracts enable row level security;

alter table public.repair_estimates enable row level security;

alter table public.repair_orders enable row level security;

alter table public.subscription_catalog enable row level security;

alter table public.subscription_plans enable row level security;

alter table public.tow_company_profiles enable row level security;

alter table public.tow_drivers enable row level security;

alter table public.tow_jobs enable row level security;

alter table public.tow_trucks enable row level security;

alter table public.user_notifications enable row level security;

alter table public.vehicle_appraisals enable row level security;

alter table public.vehicle_deal_records enable row level security;

alter table public.vehicle_inspection_photos enable row level security;

alter table public.vehicle_inspections enable row level security;

alter table public.vehicle_lifecycle_events enable row level security;

alter table public.vehicle_maintenance enable row level security;

alter table public.vehicle_ownership_events enable row level security;

alter table public.vehicle_recall_records enable row level security;

alter table public.vehicle_reports enable row level security;

alter table public.vehicle_service_reminders enable row level security;

alter table public.vehicles enable row level security;


-- ===== SOURCE: docs/schema-baseline/07_policies.sql =====
-- READ-ONLY schema snapshot generated from production catalog.
-- Review roles and grants before applying to staging.

create policy "Organization members can append activity events" on public.activity_events as permissive for insert to authenticated with check (((actor_user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = activity_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Organization members can view activity events" on public.activity_events as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = activity_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Organization admins can review AI actions" on public.ai_action_approvals as permissive for update to authenticated using (private.is_org_admin(organization_id)) with check (private.is_org_admin(organization_id));

create policy "Organization members can request AI actions" on public.ai_action_approvals as permissive for insert to authenticated with check (((requested_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_action_approvals.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Requesters and admins can view AI action approvals" on public.ai_action_approvals as permissive for select to authenticated using (((requested_by = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(organization_id)));

create policy "Organization admins manage AI agent profile" on public.ai_agent_profiles as permissive for insert to authenticated with check (private.is_org_admin(organization_id));

create policy "Organization admins update AI agent profile" on public.ai_agent_profiles as permissive for update to authenticated using (private.is_org_admin(organization_id)) with check (private.is_org_admin(organization_id));

create policy "Organization members can view AI agent profile" on public.ai_agent_profiles as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_agent_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Organization members can create AI conversations" on public.ai_conversations as permissive for insert to authenticated with check ((((created_by IS NULL) OR (created_by = ( SELECT auth.uid() AS uid))) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_conversations.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Organization members can update AI conversations" on public.ai_conversations as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_conversations.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_conversations.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Organization members can view AI conversations" on public.ai_conversations as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_conversations.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Organization members can add AI messages" on public.ai_messages as permissive for insert to authenticated with check (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_messages.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))) AND (EXISTS ( SELECT 1
   FROM ai_conversations c
  WHERE ((c.id = ai_messages.conversation_id) AND (c.organization_id = ai_messages.organization_id))))));

create policy "Organization members can view AI messages" on public.ai_messages as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_messages.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Organization admins can view AI usage" on public.ai_usage_events as permissive for select to authenticated using (private.is_org_admin(organization_id));

create policy "Users can log their own AI usage" on public.ai_usage_events as permissive for insert to authenticated with check (((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_usage_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Users can view their own AI usage" on public.ai_usage_events as permissive for select to authenticated using (((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_usage_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy ar_ap_adjustments_owner_admin_insert on public.ar_ap_adjustments as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_adjustments.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy ar_ap_adjustments_owner_admin_select on public.ar_ap_adjustments as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_adjustments.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy ar_ap_adjustments_owner_admin_update on public.ar_ap_adjustments as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_adjustments.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_adjustments.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "AR AP document branch scope insert" on public.ar_ap_documents as restrictive for insert to authenticated with check (((branch_id IS NULL) OR private.is_org_admin(organization_id)));

create policy "AR AP document branch scope select" on public.ar_ap_documents as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (NOT (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_documents.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))) OR (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = ar_ap_documents.organization_id) AND (a.customer_id = ar_ap_documents.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active)))));

create policy "AR AP document branch scope update" on public.ar_ap_documents as restrictive for update to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id)));

create policy "Owners and admins can create AR AP documents" on public.ar_ap_documents as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_documents.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy "Owners and admins can update AR AP documents" on public.ar_ap_documents as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_documents.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_documents.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "Owners and admins can view AR AP documents" on public.ar_ap_documents as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_documents.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy ar_ap_documents_portal_self_select on public.ar_ap_documents as permissive for select to authenticated using (((direction = 'receivable'::text) AND (customer_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = ar_ap_documents.organization_id) AND (a.customer_id = ar_ap_documents.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active)))));

create policy ar_ap_payment_links_owner_admin_insert on public.ar_ap_payment_links as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_payment_links.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy ar_ap_payment_links_owner_admin_select on public.ar_ap_payment_links as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_payment_links.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy ar_ap_payment_links_owner_admin_update on public.ar_ap_payment_links as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_payment_links.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_payment_links.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy ar_ap_payment_links_portal_self_select on public.ar_ap_payment_links as permissive for select to authenticated using (((status = 'active'::text) AND (EXISTS ( SELECT 1
   FROM (ar_ap_documents d
     JOIN customer_portal_access a ON (((a.organization_id = d.organization_id) AND (a.customer_id = d.customer_id))))
  WHERE ((d.id = ar_ap_payment_links.document_id) AND (d.organization_id = ar_ap_payment_links.organization_id) AND (d.direction = 'receivable'::text) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active)))));

create policy "Owners and admins can record AR AP payments" on public.ar_ap_payments as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_payments.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy "Owners and admins can view AR AP payments" on public.ar_ap_payments as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_payments.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy ar_ap_payments_portal_self_select on public.ar_ap_payments as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM (ar_ap_documents d
     JOIN customer_portal_access a ON (((a.organization_id = d.organization_id) AND (a.customer_id = d.customer_id))))
  WHERE ((d.id = ar_ap_payments.document_id) AND (d.organization_id = ar_ap_payments.organization_id) AND (d.direction = 'receivable'::text) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active))));

create policy "AR AP recurring bill branch scope insert" on public.ar_ap_recurring_bills as restrictive for insert to authenticated with check (((branch_id IS NULL) OR private.is_org_admin(organization_id)));

create policy "AR AP recurring bill branch scope select" on public.ar_ap_recurring_bills as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id)));

create policy "AR AP recurring bill branch scope update" on public.ar_ap_recurring_bills as restrictive for update to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id)));

create policy ar_ap_recurring_bills_owner_admin_insert on public.ar_ap_recurring_bills as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_recurring_bills.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy ar_ap_recurring_bills_owner_admin_select on public.ar_ap_recurring_bills as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_recurring_bills.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy ar_ap_recurring_bills_owner_admin_update on public.ar_ap_recurring_bills as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_recurring_bills.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_recurring_bills.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy ar_ap_reminder_events_owner_admin_insert on public.ar_ap_reminder_events as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_reminder_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy ar_ap_reminder_events_owner_admin_select on public.ar_ap_reminder_events as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_reminder_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy ar_ap_reminder_events_owner_admin_update on public.ar_ap_reminder_events as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_reminder_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_reminder_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy ar_ap_vendor_approvals_owner_admin_insert on public.ar_ap_vendor_approvals as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_vendor_approvals.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy ar_ap_vendor_approvals_owner_admin_select on public.ar_ap_vendor_approvals as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_vendor_approvals.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy ar_ap_vendor_approvals_owner_admin_update on public.ar_ap_vendor_approvals as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_vendor_approvals.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_vendor_approvals.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "Org admins can view billing customer profile" on public.billing_customer_profiles as permissive for select to authenticated using (private.is_org_admin(organization_id));

create policy "Org admins can view payment history" on public.billing_payment_records as permissive for select to authenticated using (private.is_org_admin(organization_id));

create policy "Assignees and admins can update business tasks" on public.business_tasks as permissive for update to authenticated using (((assigned_to = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(organization_id))) with check (((assigned_to = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(organization_id)));

create policy "Branch department scope delete" on public.business_tasks as restrictive for delete to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND ((COALESCE(bm.department, 'general'::text) = 'general'::text) OR (bm.department = business_tasks.department) OR ((bm.department = 'towing'::text) AND (business_tasks.department = 'tow'::text)) OR ((bm.department = 'transportation'::text) AND (business_tasks.department = 'transport'::text))))))));

create policy "Branch department scope insert" on public.business_tasks as restrictive for insert to authenticated with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND ((COALESCE(bm.department, 'general'::text) = 'general'::text) OR (bm.department = business_tasks.department) OR ((bm.department = 'towing'::text) AND (business_tasks.department = 'tow'::text)) OR ((bm.department = 'transportation'::text) AND (business_tasks.department = 'transport'::text))))))));

create policy "Branch department scope select" on public.business_tasks as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND ((COALESCE(bm.department, 'general'::text) = 'general'::text) OR (bm.department = business_tasks.department) OR ((bm.department = 'towing'::text) AND (business_tasks.department = 'tow'::text)) OR ((bm.department = 'transportation'::text) AND (business_tasks.department = 'transport'::text))))))));

create policy "Branch department scope update" on public.business_tasks as restrictive for update to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND ((COALESCE(bm.department, 'general'::text) = 'general'::text) OR (bm.department = business_tasks.department) OR ((bm.department = 'towing'::text) AND (business_tasks.department = 'tow'::text)) OR ((bm.department = 'transportation'::text) AND (business_tasks.department = 'transport'::text)))))))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND ((COALESCE(bm.department, 'general'::text) = 'general'::text) OR (bm.department = business_tasks.department) OR ((bm.department = 'towing'::text) AND (business_tasks.department = 'tow'::text)) OR ((bm.department = 'transportation'::text) AND (business_tasks.department = 'transport'::text))))))));

create policy "Branch scope delete" on public.business_tasks as restrictive for delete to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope insert" on public.business_tasks as restrictive for insert to authenticated with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope select" on public.business_tasks as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))) OR (NOT (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = business_tasks.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))));

create policy "Branch scope update" on public.business_tasks as restrictive for update to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Organization members can create business tasks" on public.business_tasks as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = business_tasks.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Organization members can view business tasks" on public.business_tasks as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = business_tasks.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "collision estimates authorized roles can delete" on public.collision_estimates as permissive for delete to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = collision_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "collision estimates authorized roles can insert" on public.collision_estimates as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = collision_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text])))))));

create policy "collision estimates authorized roles can update" on public.collision_estimates as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = collision_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = collision_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text]))))));

create policy "collision estimates members can view" on public.collision_estimates as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = collision_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy module_entitlement_gate_collision_estimates on public.collision_estimates as restrictive for all to authenticated using (private.has_org_module_access(organization_id, ARRAY['collision_suite'::text])) with check (private.has_org_module_access(organization_id, ARRAY['collision_suite'::text]));

create policy customer_portal_access_admin_insert on public.customer_portal_access as permissive for insert to authenticated with check (((granted_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customer_portal_access.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy customer_portal_access_admin_update on public.customer_portal_access as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customer_portal_access.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customer_portal_access.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy customer_portal_access_customer_select on public.customer_portal_access as permissive for select to authenticated using (((user_id = ( SELECT auth.uid() AS uid)) OR (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customer_portal_access.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy customer_portal_actions_admin_select on public.customer_portal_actions as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customer_portal_actions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy customer_portal_actions_admin_update on public.customer_portal_actions as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customer_portal_actions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customer_portal_actions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy customer_portal_actions_customer_insert on public.customer_portal_actions as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = customer_portal_actions.organization_id) AND (a.customer_id = customer_portal_actions.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active))) AND ((estimate_id IS NULL) OR (EXISTS ( SELECT 1
   FROM repair_estimates e
  WHERE ((e.id = customer_portal_actions.estimate_id) AND (e.organization_id = customer_portal_actions.organization_id) AND (e.customer_id = customer_portal_actions.customer_id))))) AND ((vehicle_id IS NULL) OR (EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = customer_portal_actions.vehicle_id) AND (v.organization_id = customer_portal_actions.organization_id) AND (v.customer_id = customer_portal_actions.customer_id)))))));

create policy customer_portal_actions_customer_select on public.customer_portal_actions as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = customer_portal_actions.organization_id) AND (a.customer_id = customer_portal_actions.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active))));

create policy "Authorized staff can create customers" on public.customers as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customers.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'staff'::text])))))));

create policy "Authorized staff can update customers" on public.customers as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customers.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'staff'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customers.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'staff'::text]))))));

create policy "Organization members can view customers" on public.customers as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customers.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy customers_portal_self_select on public.customers as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = customers.organization_id) AND (a.customer_id = customers.id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active))));

create policy "Employees and admins view time breaks" on public.employee_time_breaks as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM employee_time_entries e
  WHERE ((e.id = employee_time_breaks.time_entry_id) AND (e.organization_id = employee_time_breaks.organization_id) AND ((e.user_id = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(e.organization_id))))));

create policy "Employees end own breaks" on public.employee_time_breaks as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM employee_time_entries e
  WHERE ((e.id = employee_time_breaks.time_entry_id) AND (e.organization_id = employee_time_breaks.organization_id) AND (e.user_id = ( SELECT auth.uid() AS uid)) AND (e.clocked_out_at IS NULL))))) with check ((EXISTS ( SELECT 1
   FROM employee_time_entries e
  WHERE ((e.id = employee_time_breaks.time_entry_id) AND (e.organization_id = employee_time_breaks.organization_id) AND (e.user_id = ( SELECT auth.uid() AS uid)) AND (e.clocked_out_at IS NULL)))));

create policy "Employees start own breaks" on public.employee_time_breaks as permissive for insert to authenticated with check ((EXISTS ( SELECT 1
   FROM employee_time_entries e
  WHERE ((e.id = employee_time_breaks.time_entry_id) AND (e.organization_id = employee_time_breaks.organization_id) AND (e.user_id = ( SELECT auth.uid() AS uid)) AND (e.clocked_out_at IS NULL)))));

create policy "Employees and admins update time entries" on public.employee_time_entries as permissive for update to authenticated using ((((user_id = ( SELECT auth.uid() AS uid)) AND (clocked_out_at IS NULL)) OR private.is_org_admin(organization_id))) with check (((user_id = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(organization_id)));

create policy "Employees and admins view time entries" on public.employee_time_entries as permissive for select to authenticated using (((user_id = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(organization_id)));

create policy "Employees clock in for themselves" on public.employee_time_entries as permissive for insert to authenticated with check (((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = employee_time_entries.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))) AND ((branch_id IS NULL) OR ((EXISTS ( SELECT 1
   FROM organization_branches b
  WHERE ((b.id = employee_time_entries.branch_id) AND (b.organization_id = employee_time_entries.organization_id) AND b.is_active))) AND (private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = employee_time_entries.organization_id) AND (bm.branch_id = employee_time_entries.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND ((COALESCE(bm.department, 'general'::text) = 'general'::text) OR (bm.department = employee_time_entries.department) OR ((bm.department = 'towing'::text) AND (employee_time_entries.department = 'tow'::text)) OR ((bm.department = 'transportation'::text) AND (employee_time_entries.department = 'transport'::text)))))))))));

create policy "Employees and admins view time audit" on public.employee_time_entry_audit as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM employee_time_entries e
  WHERE ((e.id = employee_time_entry_audit.time_entry_id) AND (e.organization_id = employee_time_entry_audit.organization_id) AND ((e.user_id = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(e.organization_id))))));

create policy "Branch scope delete" on public.financial_transactions as restrictive for delete to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = financial_transactions.organization_id) AND (bm.branch_id = financial_transactions.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope insert" on public.financial_transactions as restrictive for insert to authenticated with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = financial_transactions.organization_id) AND (bm.branch_id = financial_transactions.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope select" on public.financial_transactions as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = financial_transactions.organization_id) AND (bm.branch_id = financial_transactions.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))) OR (NOT (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = financial_transactions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))));

create policy "Branch scope update" on public.financial_transactions as restrictive for update to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = financial_transactions.organization_id) AND (bm.branch_id = financial_transactions.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = financial_transactions.organization_id) AND (bm.branch_id = financial_transactions.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Owners and admins can create organization financial transaction" on public.financial_transactions as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = financial_transactions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy "Owners and admins can view organization financial transactions" on public.financial_transactions as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = financial_transactions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "Owners and admins can void organization financial transactions" on public.financial_transactions as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = financial_transactions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = financial_transactions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "Workspace admins manage follow-up schedules" on public.follow_up_schedules as permissive for all to authenticated using (private.is_org_admin(organization_id)) with check (private.is_org_admin(organization_id));

create policy "Workspace members can view follow-up schedules" on public.follow_up_schedules as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = follow_up_schedules.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Network providers are visible to members or verified listings" on public.network_provider_profiles as permissive for select to authenticated using (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = network_provider_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))) OR ((is_listed = true) AND (verification_status = 'verified'::text))));

create policy "Organization owners and admins register network providers" on public.network_provider_profiles as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (verification_status = 'pending'::text) AND (is_listed = false) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = network_provider_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy "Organization owners and admins update their network provider pr" on public.network_provider_profiles as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = network_provider_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = network_provider_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "Admins create branch assignments" on public.organization_branch_memberships as permissive for insert to authenticated with check ((private.is_org_admin(organization_id) AND ((assigned_by IS NULL) OR (assigned_by = ( SELECT auth.uid() AS uid)))));

create policy "Admins delete branch assignments" on public.organization_branch_memberships as permissive for delete to authenticated using (private.is_org_admin(organization_id));

create policy "Admins update branch assignments" on public.organization_branch_memberships as permissive for update to authenticated using (private.is_org_admin(organization_id)) with check ((private.is_org_admin(organization_id) AND ((assigned_by IS NULL) OR (assigned_by = ( SELECT auth.uid() AS uid)))));

create policy "Members view own branch assignments" on public.organization_branch_memberships as permissive for select to authenticated using (((user_id = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(organization_id)));

create policy "Workspace admins create organization branches" on public.organization_branches as permissive for insert to authenticated with check ((private.is_org_admin(organization_id) AND ((created_by IS NULL) OR (created_by = ( SELECT auth.uid() AS uid)))));

create policy "Workspace admins update organization branches" on public.organization_branches as permissive for update to authenticated using (private.is_org_admin(organization_id)) with check ((private.is_org_admin(organization_id) AND ((created_by IS NULL) OR (created_by = ( SELECT auth.uid() AS uid)))));

create policy "Workspace members view organization branches" on public.organization_branches as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organization_branches.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Workspace owners delete organization branches" on public.organization_branches as permissive for delete to authenticated using (private.is_org_owner(organization_id));

create policy "Org admins view employee invites" on public.organization_employee_invites as permissive for select to authenticated using (private.is_org_admin(organization_id));

create policy "Org admins update team roles" on public.organization_memberships as permissive for update to authenticated using ((private.is_org_admin(organization_id) AND (role <> 'owner'::text))) with check ((private.is_org_admin(organization_id) AND (role <> 'owner'::text) AND ((role <> 'admin'::text) OR private.is_org_owner(organization_id))));

create policy "Org admins view organization team" on public.organization_memberships as permissive for select to authenticated using (private.is_org_admin(organization_id));

create policy "Org owners remove team members" on public.organization_memberships as permissive for delete to authenticated using ((private.is_org_owner(organization_id) AND (user_id <> ( SELECT auth.uid() AS uid)) AND (role <> 'owner'::text)));

create policy "organization creator can add themselves as owner" on public.organization_memberships as permissive for insert to authenticated with check (((user_id = ( SELECT auth.uid() AS uid)) AND (role = 'owner'::text) AND private.is_org_creator_for_membership(organization_id)));

create policy "users can view their own memberships" on public.organization_memberships as permissive for select to authenticated using ((user_id = ( SELECT auth.uid() AS uid)));

create policy "Members view organization plan subscriptions" on public.organization_plan_subscriptions as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organization_plan_subscriptions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Platform admins manage plan subscriptions" on public.organization_plan_subscriptions as permissive for all to authenticated using (private.is_platform_admin()) with check (private.is_platform_admin());

create policy "Members view own subscription requests" on public.organization_subscription_requests as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organization_subscription_requests.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Owners and admins create subscription requests" on public.organization_subscription_requests as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organization_subscription_requests.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy "Platform admins manage subscription requests" on public.organization_subscription_requests as permissive for all to authenticated using (private.is_platform_admin()) with check (private.is_platform_admin());

create policy "Platform admins manage module subscriptions" on public.organization_subscriptions as permissive for all to authenticated using (private.is_platform_admin()) with check (private.is_platform_admin());

create policy "organization members view subscriptions" on public.organization_subscriptions as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organization_subscriptions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "organization owners manage subscriptions" on public.organization_subscriptions as permissive for all to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organization_subscriptions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organization_subscriptions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "authenticated users can create organizations for themselves" on public.organizations as permissive for insert to authenticated with check ((created_by = ( SELECT auth.uid() AS uid)));

create policy "organization members can view their organizations" on public.organizations as permissive for select to authenticated using (((created_by = ( SELECT auth.uid() AS uid)) OR (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organizations.id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "organization owners can update their organizations" on public.organizations as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organizations.id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organizations.id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "Parts department branch scope" on public.parts_inventory as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = parts_inventory.organization_id) AND (bm.branch_id = parts_inventory.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'parts'::text])))))));

create policy parts_inventory_owner_admin_insert on public.parts_inventory as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = parts_inventory.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy parts_inventory_owner_admin_select on public.parts_inventory as permissive for select to authenticated using (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = parts_inventory.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))) OR ((branch_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = parts_inventory.organization_id) AND (bm.branch_id = parts_inventory.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'parts'::text]))))))));

create policy parts_inventory_owner_admin_update on public.parts_inventory as permissive for update to authenticated using (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = parts_inventory.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))) OR ((branch_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = parts_inventory.organization_id) AND (bm.branch_id = parts_inventory.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (bm.department = 'parts'::text))))))) with check (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = parts_inventory.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))) OR ((branch_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = parts_inventory.organization_id) AND (bm.branch_id = parts_inventory.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (bm.department = 'parts'::text)))))));

create policy parts_inventory_movements_owner_admin_insert on public.parts_inventory_movements as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = parts_inventory_movements.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))) OR (EXISTS ( SELECT 1
   FROM (organization_branch_memberships bm
     JOIN parts_inventory i ON (((i.id = parts_inventory_movements.inventory_item_id) AND (i.organization_id = parts_inventory_movements.organization_id))))
  WHERE ((bm.organization_id = parts_inventory_movements.organization_id) AND (bm.branch_id = i.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (bm.department = 'parts'::text)))))));

create policy parts_inventory_movements_owner_admin_select on public.parts_inventory_movements as permissive for select to authenticated using (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = parts_inventory_movements.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))) OR (EXISTS ( SELECT 1
   FROM (organization_branch_memberships bm
     JOIN parts_inventory i ON (((i.id = parts_inventory_movements.inventory_item_id) AND (i.organization_id = parts_inventory_movements.organization_id))))
  WHERE ((bm.organization_id = parts_inventory_movements.organization_id) AND (bm.branch_id = i.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (bm.department = 'parts'::text))))));

create policy "Platform admins view own admin profile" on public.platform_admins as permissive for select to authenticated using ((user_id = ( SELECT auth.uid() AS uid)));

create policy purchase_order_lines_owner_admin_insert on public.purchase_order_lines as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_order_lines.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy purchase_order_lines_owner_admin_select on public.purchase_order_lines as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_order_lines.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy purchase_order_lines_owner_admin_update on public.purchase_order_lines as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_order_lines.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_order_lines.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy purchase_orders_owner_admin_insert on public.purchase_orders as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy purchase_orders_owner_admin_select on public.purchase_orders as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy purchase_orders_owner_admin_update on public.purchase_orders as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "Branch scope delete" on public.rental_contracts as restrictive for delete to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope insert" on public.rental_contracts as restrictive for insert to authenticated with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope select" on public.rental_contracts as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))) OR (NOT (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = rental_contracts.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))));

create policy "Branch scope update" on public.rental_contracts as restrictive for update to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Rental department scope insert" on public.rental_contracts as restrictive for insert to authenticated with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'rental'::text])))))));

create policy "Rental department scope select" on public.rental_contracts as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'rental'::text])))))));

create policy "Rental department scope update" on public.rental_contracts as restrictive for update to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'rental'::text]))))))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'rental'::text])))))));

create policy "fleet roles can create rental contracts" on public.rental_contracts as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = rental_contracts.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'fleet'::text])))))));

create policy "fleet roles can update rental contracts" on public.rental_contracts as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = rental_contracts.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'fleet'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = rental_contracts.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'fleet'::text]))))));

create policy "fleet roles can view rental contracts" on public.rental_contracts as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = rental_contracts.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'fleet'::text]))))));

create policy module_entitlement_gate_rental_contracts on public.rental_contracts as restrictive for all to authenticated using (private.has_org_module_access(organization_id, ARRAY['rental_fleet'::text, 'loaner_management'::text])) with check (private.has_org_module_access(organization_id, ARRAY['rental_fleet'::text, 'loaner_management'::text]));

create policy "owners and admins can delete rental contracts" on public.rental_contracts as permissive for delete to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = rental_contracts.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy rental_contracts_portal_self_select on public.rental_contracts as permissive for select to authenticated using (((customer_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = rental_contracts.organization_id) AND (a.customer_id = rental_contracts.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active)))));

create policy "body shop roles can create estimates" on public.repair_estimates as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text])))))));

create policy "body shop roles can update estimates" on public.repair_estimates as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text]))))));

create policy "members can view estimates" on public.repair_estimates as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy module_entitlement_gate_repair_estimates on public.repair_estimates as restrictive for all to authenticated using (private.has_org_module_access(organization_id, ARRAY['service_management'::text, 'mechanical_suite'::text, 'collision_suite'::text])) with check (private.has_org_module_access(organization_id, ARRAY['service_management'::text, 'mechanical_suite'::text, 'collision_suite'::text]));

create policy repair_estimates_portal_self_select on public.repair_estimates as permissive for select to authenticated using (((customer_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = repair_estimates.organization_id) AND (a.customer_id = repair_estimates.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active)))));

create policy "Branch scope delete" on public.repair_orders as restrictive for delete to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope insert" on public.repair_orders as restrictive for insert to authenticated with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope select" on public.repair_orders as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))) OR (NOT (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))));

create policy "Branch scope update" on public.repair_orders as restrictive for update to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Repair department scope insert" on public.repair_orders as restrictive for insert to authenticated with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'service'::text, 'collision'::text])))))));

create policy "Repair department scope select" on public.repair_orders as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'service'::text, 'collision'::text, 'parts'::text])))))));

create policy "Repair department scope update" on public.repair_orders as restrictive for update to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'service'::text, 'collision'::text]))))))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'service'::text, 'collision'::text])))))));

create policy "body shop roles can create repair orders" on public.repair_orders as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text])))))));

create policy "body shop roles can update repair orders" on public.repair_orders as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text]))))));

create policy "members can view repair orders" on public.repair_orders as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy module_entitlement_gate_repair_orders on public.repair_orders as restrictive for all to authenticated using (private.has_org_module_access(organization_id, ARRAY['service_management'::text, 'mechanical_suite'::text])) with check (private.has_org_module_access(organization_id, ARRAY['service_management'::text, 'mechanical_suite'::text]));

create policy repair_orders_portal_self_select on public.repair_orders as permissive for select to authenticated using (((customer_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = repair_orders.organization_id) AND (a.customer_id = repair_orders.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active)))));

create policy "Platform admins manage catalog" on public.subscription_catalog as permissive for all to authenticated using (private.is_platform_admin()) with check (private.is_platform_admin());

create policy "subscription catalog visible to authenticated" on public.subscription_catalog as permissive for select to authenticated using (true);

create policy "Authenticated users can view active subscription plans" on public.subscription_plans as permissive for select to authenticated using ((is_active = true));

create policy "Platform admins manage plans" on public.subscription_plans as permissive for all to authenticated using (private.is_platform_admin()) with check (private.is_platform_admin());

create policy "members can manage own tow company profile" on public.tow_company_profiles as permissive for all to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_company_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_company_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "members can view tow company profiles" on public.tow_company_profiles as permissive for select to authenticated using (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_company_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))) OR ((is_network_listed = true) AND (verification_status = 'verified'::text))));

create policy module_entitlement_gate_tow_company_profiles on public.tow_company_profiles as restrictive for all to authenticated using (private.has_org_module_access(organization_id, ARRAY['tow_center'::text, 'tow_network'::text])) with check (private.has_org_module_access(organization_id, ARRAY['tow_center'::text]));

create policy "members can manage own tow drivers" on public.tow_drivers as permissive for all to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_drivers.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_drivers.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy module_entitlement_gate_tow_drivers on public.tow_drivers as restrictive for all to authenticated using (private.has_org_module_access(organization_id, ARRAY['tow_center'::text])) with check (private.has_org_module_access(organization_id, ARRAY['tow_center'::text]));

create policy "Branch scope delete" on public.tow_jobs as restrictive for delete to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = tow_jobs.organization_id) AND (bm.branch_id = tow_jobs.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope insert" on public.tow_jobs as restrictive for insert to authenticated with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = tow_jobs.organization_id) AND (bm.branch_id = tow_jobs.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope select" on public.tow_jobs as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = tow_jobs.organization_id) AND (bm.branch_id = tow_jobs.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))) OR (NOT (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_jobs.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))));

create policy "Branch scope update" on public.tow_jobs as restrictive for update to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = tow_jobs.organization_id) AND (bm.branch_id = tow_jobs.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = tow_jobs.organization_id) AND (bm.branch_id = tow_jobs.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Tow department scope" on public.tow_jobs as restrictive for all to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = tow_jobs.organization_id) AND (bm.branch_id = tow_jobs.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'towing'::text, 'transportation'::text]))))))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = tow_jobs.organization_id) AND (bm.branch_id = tow_jobs.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'towing'::text, 'transportation'::text])))))));

create policy "members can manage own tow jobs" on public.tow_jobs as permissive for all to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_jobs.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_jobs.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy module_entitlement_gate_tow_jobs on public.tow_jobs as restrictive for all to authenticated using (private.has_org_module_access(organization_id, ARRAY['tow_center'::text])) with check (private.has_org_module_access(organization_id, ARRAY['tow_center'::text]));

create policy "members can manage own tow trucks" on public.tow_trucks as permissive for all to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_trucks.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_trucks.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy module_entitlement_gate_tow_trucks on public.tow_trucks as restrictive for all to authenticated using (private.has_org_module_access(organization_id, ARRAY['tow_center'::text])) with check (private.has_org_module_access(organization_id, ARRAY['tow_center'::text]));

create policy "Users mark their own workspace notifications read" on public.user_notifications as permissive for update to authenticated using (((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = user_notifications.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))) with check (((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = user_notifications.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Users view their own workspace notifications" on public.user_notifications as permissive for select to authenticated using (((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = user_notifications.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Organization members view vehicle appraisals" on public.vehicle_appraisals as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_appraisals.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Owners and admins create vehicle appraisals" on public.vehicle_appraisals as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_appraisals.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy "Organization members view vehicle deal records" on public.vehicle_deal_records as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_deal_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Owners and admins create vehicle deal records" on public.vehicle_deal_records as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (updated_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_deal_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy "Owners and admins update vehicle deal records" on public.vehicle_deal_records as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_deal_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check (((updated_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_deal_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy "Organization members add inspection photos" on public.vehicle_inspection_photos as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM (organization_memberships m
     JOIN vehicle_inspections i ON ((i.organization_id = m.organization_id)))
  WHERE ((m.organization_id = vehicle_inspection_photos.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (i.id = vehicle_inspection_photos.inspection_id) AND (i.vehicle_id = vehicle_inspection_photos.vehicle_id) AND (i.status = 'draft'::text))))));

create policy "Organization members view inspection photos" on public.vehicle_inspection_photos as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_inspection_photos.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Organization members create vehicle inspections" on public.vehicle_inspections as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_inspections.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Organization members update vehicle inspections" on public.vehicle_inspections as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_inspections.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_inspections.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Organization members view vehicle inspections" on public.vehicle_inspections as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_inspections.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Organization members add vehicle lifecycle events" on public.vehicle_lifecycle_events as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_lifecycle_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Organization members view vehicle lifecycle" on public.vehicle_lifecycle_events as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_lifecycle_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Owners and admins delete vehicle lifecycle events" on public.vehicle_lifecycle_events as permissive for delete to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_lifecycle_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "owners and admins can delete maintenance" on public.vehicle_maintenance as permissive for delete to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_maintenance.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "vehicle service roles can create maintenance" on public.vehicle_maintenance as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_maintenance.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'fleet'::text, 'body_shop'::text, 'technician'::text])))))));

create policy "vehicle service roles can update maintenance" on public.vehicle_maintenance as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_maintenance.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'fleet'::text, 'body_shop'::text, 'technician'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_maintenance.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'fleet'::text, 'body_shop'::text, 'technician'::text]))))));

create policy "vehicle service roles can view maintenance" on public.vehicle_maintenance as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_maintenance.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Authorized vehicle staff add ownership events" on public.vehicle_ownership_events as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_ownership_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text])))))));

create policy "Authorized vehicle staff update ownership events" on public.vehicle_ownership_events as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_ownership_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_ownership_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text]))))));

create policy "Organization members view vehicle ownership history" on public.vehicle_ownership_events as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_ownership_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Owners and admins delete ownership events" on public.vehicle_ownership_events as permissive for delete to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_ownership_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "Authorized vehicle staff add recall records" on public.vehicle_recall_records as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_recall_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text])))))));

create policy "Authorized vehicle staff update recall records" on public.vehicle_recall_records as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_recall_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_recall_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text]))))));

create policy "Organization members view vehicle recalls" on public.vehicle_recall_records as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_recall_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Owners and admins delete recall records" on public.vehicle_recall_records as permissive for delete to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_recall_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "Owners and admins delete vehicle report imports" on public.vehicle_reports as permissive for delete to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_reports.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "Owners and admins update vehicle report imports" on public.vehicle_reports as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_reports.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_reports.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text]))))));

create policy "members can request vehicle reports" on public.vehicle_reports as permissive for insert to authenticated with check (((requested_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_reports.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "members can view vehicle reports" on public.vehicle_reports as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_reports.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Authorized vehicle staff add reminders" on public.vehicle_service_reminders as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_service_reminders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text])))))));

create policy "Authorized vehicle staff update reminders" on public.vehicle_service_reminders as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_service_reminders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_service_reminders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text]))))));

create policy "Organization members view vehicle reminders" on public.vehicle_service_reminders as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_service_reminders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Owners and admins delete reminders" on public.vehicle_service_reminders as permissive for delete to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_service_reminders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "Branch scope delete" on public.vehicles as restrictive for delete to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = vehicles.organization_id) AND (bm.branch_id = vehicles.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope insert" on public.vehicles as restrictive for insert to authenticated with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = vehicles.organization_id) AND (bm.branch_id = vehicles.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope select" on public.vehicles as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = vehicles.organization_id) AND (bm.branch_id = vehicles.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))) OR (NOT (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))));

create policy "Branch scope update" on public.vehicles as restrictive for update to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = vehicles.organization_id) AND (bm.branch_id = vehicles.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = vehicles.organization_id) AND (bm.branch_id = vehicles.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "authorized organization roles can add vehicles" on public.vehicles as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text])))))));

create policy "authorized organization roles can delete vehicles" on public.vehicles as permissive for delete to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "authorized organization roles can update vehicles" on public.vehicles as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text]))))));

create policy "members can view organization vehicles" on public.vehicles as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy vehicles_portal_self_select on public.vehicles as permissive for select to authenticated using (((customer_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = vehicles.organization_id) AND (a.customer_id = vehicles.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active)))));


-- ===== SOURCE: docs/schema-baseline/11_grants.sql =====
-- Production grants restoration script generated from read-only catalogs.
-- This first removes broad Supabase default grants on the current application objects,
-- then reapplies the precise table, column, and routine grants recorded in production.
-- Run only on the approved staging project after all objects exist.

-- Clear Supabase default ACLs on existing app objects before restoring the exact reference grants.
revoke all privileges on all tables in schema public from public, anon, authenticated, service_role;
revoke all privileges on all functions in schema public from public, anon, authenticated, service_role;
revoke all privileges on all functions in schema private from public, anon, authenticated, service_role;

do $$
declare r record;
begin
  for r in select table_schema,table_name,column_name
    from information_schema.columns where table_schema='public'
  loop
    execute format('revoke all privileges (%I) on table %I.%I from public, anon, authenticated, service_role',
      r.column_name,r.table_schema,r.table_name);
  end loop;
end $$;

-- Table/view grants
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.activity_events to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.activity_events to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.activity_events to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.activity_events to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ai_action_approvals to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ai_action_approvals to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ai_action_approvals to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ai_action_approvals to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ai_agent_profiles to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ai_agent_profiles to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ai_agent_profiles to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ai_agent_profiles to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ai_conversations to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ai_conversations to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ai_conversations to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ai_conversations to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ai_messages to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ai_messages to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ai_messages to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ai_messages to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ai_usage_events to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ai_usage_events to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ai_usage_events to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ai_usage_events to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_adjustments to anon;
grant INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_adjustments to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_adjustments to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_adjustments to service_role;
grant INSERT, SELECT, UPDATE on table public.ar_ap_documents to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_documents to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_documents to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_payment_links to anon;
grant INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_payment_links to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_payment_links to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_payment_links to service_role;
grant INSERT, SELECT on table public.ar_ap_payments to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_payments to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_payments to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_recurring_bills to anon;
grant INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_recurring_bills to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_recurring_bills to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_recurring_bills to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_reminder_events to anon;
grant INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_reminder_events to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_reminder_events to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_reminder_events to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_vendor_approvals to anon;
grant INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_vendor_approvals to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_vendor_approvals to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.ar_ap_vendor_approvals to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.billing_customer_profiles to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.billing_customer_profiles to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.billing_customer_profiles to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.billing_customer_profiles to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.billing_payment_records to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.billing_payment_records to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.billing_payment_records to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.billing_payment_records to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.billing_webhook_events to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.billing_webhook_events to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.billing_webhook_events to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.billing_webhook_events to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.business_tasks to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.business_tasks to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.business_tasks to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.business_tasks to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.collision_estimates to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.collision_estimates to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.collision_estimates to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.collision_estimates to service_role;
grant INSERT, SELECT, UPDATE on table public.customer_portal_access to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customer_portal_access to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customer_portal_access to service_role;
grant INSERT, SELECT, UPDATE on table public.customer_portal_actions to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customer_portal_actions to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customer_portal_actions to service_role;
grant SELECT on table public.customer_portal_estimates to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customer_portal_estimates to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customer_portal_estimates to service_role;
grant SELECT on table public.customer_portal_invoices to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customer_portal_invoices to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customer_portal_invoices to service_role;
grant SELECT on table public.customer_portal_payment_links to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customer_portal_payment_links to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customer_portal_payment_links to service_role;
grant SELECT on table public.customer_portal_payments to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customer_portal_payments to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customer_portal_payments to service_role;
grant SELECT on table public.customer_portal_profile to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customer_portal_profile to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customer_portal_profile to service_role;
grant SELECT on table public.customer_portal_rentals to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customer_portal_rentals to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customer_portal_rentals to service_role;
grant SELECT on table public.customer_portal_repairs to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customer_portal_repairs to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customer_portal_repairs to service_role;
grant SELECT on table public.customer_portal_requests to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customer_portal_requests to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customer_portal_requests to service_role;
grant SELECT on table public.customer_portal_vehicles to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customer_portal_vehicles to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customer_portal_vehicles to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customers to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customers to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customers to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.customers to service_role;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.employee_time_breaks to anon;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.employee_time_breaks to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.employee_time_breaks to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.employee_time_breaks to service_role;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.employee_time_entries to anon;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.employee_time_entries to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.employee_time_entries to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.employee_time_entries to service_role;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.employee_time_entry_audit to anon;
grant REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.employee_time_entry_audit to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.employee_time_entry_audit to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.employee_time_entry_audit to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.financial_transactions to anon;
grant INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.financial_transactions to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.financial_transactions to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.financial_transactions to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.follow_up_schedules to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.follow_up_schedules to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.follow_up_schedules to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.follow_up_schedules to service_role;
grant SELECT on table public.network_provider_profiles to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.network_provider_profiles to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.network_provider_profiles to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_branch_memberships to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_branch_memberships to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_branch_memberships to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_branch_memberships to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_branches to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_branches to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_branches to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_branches to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_employee_invites to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_employee_invites to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_employee_invites to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_memberships to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_memberships to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_memberships to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_memberships to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_plan_subscriptions to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_plan_subscriptions to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_plan_subscriptions to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_subscription_requests to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_subscription_requests to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_subscription_requests to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_subscriptions to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_subscriptions to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organization_subscriptions to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organizations to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organizations to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organizations to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.organizations to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.parts_inventory to anon;
grant INSERT, REFERENCES, TRIGGER, TRUNCATE on table public.parts_inventory to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.parts_inventory to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.parts_inventory to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.parts_inventory_movements to anon;
grant INSERT, REFERENCES, TRIGGER, TRUNCATE on table public.parts_inventory_movements to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.parts_inventory_movements to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.parts_inventory_movements to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.platform_admins to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.platform_admins to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.platform_admins to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.platform_admins to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.purchase_order_lines to anon;
grant INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.purchase_order_lines to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.purchase_order_lines to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.purchase_order_lines to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.purchase_orders to anon;
grant INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.purchase_orders to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.purchase_orders to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.purchase_orders to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.rental_contracts to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.rental_contracts to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.rental_contracts to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.rental_contracts to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.repair_estimates to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.repair_estimates to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.repair_estimates to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.repair_estimates to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.repair_orders to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.repair_orders to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.repair_orders to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.repair_orders to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.subscription_catalog to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.subscription_catalog to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.subscription_catalog to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.subscription_plans to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.subscription_plans to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.subscription_plans to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.tow_company_profiles to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.tow_company_profiles to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.tow_company_profiles to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.tow_company_profiles to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.tow_drivers to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.tow_drivers to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.tow_drivers to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.tow_drivers to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.tow_jobs to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.tow_jobs to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.tow_jobs to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.tow_jobs to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.tow_trucks to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.tow_trucks to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.tow_trucks to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.tow_trucks to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.user_notifications to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.user_notifications to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.user_notifications to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.user_notifications to service_role;
grant INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.vehicle_appraisals to anon;
grant INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.vehicle_appraisals to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_appraisals to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_appraisals to service_role;
grant INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.vehicle_deal_records to anon;
grant INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.vehicle_deal_records to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_deal_records to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_deal_records to service_role;
grant INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.vehicle_inspection_photos to anon;
grant INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.vehicle_inspection_photos to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_inspection_photos to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_inspection_photos to service_role;
grant INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_inspections to anon;
grant INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.vehicle_inspections to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_inspections to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_inspections to service_role;
grant DELETE, INSERT, SELECT on table public.vehicle_lifecycle_events to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_lifecycle_events to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_lifecycle_events to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_maintenance to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_maintenance to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_maintenance to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_maintenance to service_role;
grant DELETE, INSERT, SELECT on table public.vehicle_ownership_events to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_ownership_events to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_ownership_events to service_role;
grant DELETE, INSERT, SELECT on table public.vehicle_recall_records to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_recall_records to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_recall_records to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_reports to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE on table public.vehicle_reports to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_reports to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_reports to service_role;
grant DELETE, INSERT, SELECT on table public.vehicle_service_reminders to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_service_reminders to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicle_service_reminders to service_role;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicles to anon;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicles to authenticated;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicles to postgres with grant option;
grant DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE on table public.vehicles to service_role;

-- Column-level grants
grant INSERT (actor_user_id, created_at, customer_id, details, entity_id, entity_type, event_type, id, organization_id, source_module, summary, vehicle_id) on table public.activity_events to anon;
grant REFERENCES (actor_user_id, created_at, customer_id, details, entity_id, entity_type, event_type, id, organization_id, source_module, summary, vehicle_id) on table public.activity_events to anon;
grant SELECT (actor_user_id, created_at, customer_id, details, entity_id, entity_type, event_type, id, organization_id, source_module, summary, vehicle_id) on table public.activity_events to anon;
grant UPDATE (actor_user_id, created_at, customer_id, details, entity_id, entity_type, event_type, id, organization_id, source_module, summary, vehicle_id) on table public.activity_events to anon;
grant INSERT (actor_user_id, created_at, customer_id, details, entity_id, entity_type, event_type, id, organization_id, source_module, summary, vehicle_id) on table public.activity_events to authenticated;
grant REFERENCES (actor_user_id, created_at, customer_id, details, entity_id, entity_type, event_type, id, organization_id, source_module, summary, vehicle_id) on table public.activity_events to authenticated;
grant SELECT (actor_user_id, created_at, customer_id, details, entity_id, entity_type, event_type, id, organization_id, source_module, summary, vehicle_id) on table public.activity_events to authenticated;
grant UPDATE (actor_user_id, created_at, customer_id, details, entity_id, entity_type, event_type, id, organization_id, source_module, summary, vehicle_id) on table public.activity_events to authenticated;
grant INSERT (actor_user_id, created_at, customer_id, details, entity_id, entity_type, event_type, id, organization_id, source_module, summary, vehicle_id) on table public.activity_events to postgres with grant option;
grant REFERENCES (actor_user_id, created_at, customer_id, details, entity_id, entity_type, event_type, id, organization_id, source_module, summary, vehicle_id) on table public.activity_events to postgres with grant option;
grant SELECT (actor_user_id, created_at, customer_id, details, entity_id, entity_type, event_type, id, organization_id, source_module, summary, vehicle_id) on table public.activity_events to postgres with grant option;
grant UPDATE (actor_user_id, created_at, customer_id, details, entity_id, entity_type, event_type, id, organization_id, source_module, summary, vehicle_id) on table public.activity_events to postgres with grant option;
grant INSERT (actor_user_id, created_at, customer_id, details, entity_id, entity_type, event_type, id, organization_id, source_module, summary, vehicle_id) on table public.activity_events to service_role;
grant REFERENCES (actor_user_id, created_at, customer_id, details, entity_id, entity_type, event_type, id, organization_id, source_module, summary, vehicle_id) on table public.activity_events to service_role;
grant SELECT (actor_user_id, created_at, customer_id, details, entity_id, entity_type, event_type, id, organization_id, source_module, summary, vehicle_id) on table public.activity_events to service_role;
grant UPDATE (actor_user_id, created_at, customer_id, details, entity_id, entity_type, event_type, id, organization_id, source_module, summary, vehicle_id) on table public.activity_events to service_role;
grant INSERT (action_payload, action_type, conversation_id, created_at, executed_at, execution_result, expires_at, id, organization_id, requested_by, reviewed_at, reviewed_by, status) on table public.ai_action_approvals to anon;
grant REFERENCES (action_payload, action_type, conversation_id, created_at, executed_at, execution_result, expires_at, id, organization_id, requested_by, reviewed_at, reviewed_by, status) on table public.ai_action_approvals to anon;
grant SELECT (action_payload, action_type, conversation_id, created_at, executed_at, execution_result, expires_at, id, organization_id, requested_by, reviewed_at, reviewed_by, status) on table public.ai_action_approvals to anon;
grant UPDATE (action_payload, action_type, conversation_id, created_at, executed_at, execution_result, expires_at, id, organization_id, requested_by, reviewed_at, reviewed_by, status) on table public.ai_action_approvals to anon;
grant INSERT (action_payload, action_type, conversation_id, created_at, executed_at, execution_result, expires_at, id, organization_id, requested_by, reviewed_at, reviewed_by, status) on table public.ai_action_approvals to authenticated;
grant REFERENCES (action_payload, action_type, conversation_id, created_at, executed_at, execution_result, expires_at, id, organization_id, requested_by, reviewed_at, reviewed_by, status) on table public.ai_action_approvals to authenticated;
grant SELECT (action_payload, action_type, conversation_id, created_at, executed_at, execution_result, expires_at, id, organization_id, requested_by, reviewed_at, reviewed_by, status) on table public.ai_action_approvals to authenticated;
grant UPDATE (action_payload, action_type, conversation_id, created_at, executed_at, execution_result, expires_at, id, organization_id, requested_by, reviewed_at, reviewed_by, status) on table public.ai_action_approvals to authenticated;
grant INSERT (action_payload, action_type, conversation_id, created_at, executed_at, execution_result, expires_at, id, organization_id, requested_by, reviewed_at, reviewed_by, status) on table public.ai_action_approvals to postgres with grant option;
grant REFERENCES (action_payload, action_type, conversation_id, created_at, executed_at, execution_result, expires_at, id, organization_id, requested_by, reviewed_at, reviewed_by, status) on table public.ai_action_approvals to postgres with grant option;
grant SELECT (action_payload, action_type, conversation_id, created_at, executed_at, execution_result, expires_at, id, organization_id, requested_by, reviewed_at, reviewed_by, status) on table public.ai_action_approvals to postgres with grant option;
grant UPDATE (action_payload, action_type, conversation_id, created_at, executed_at, execution_result, expires_at, id, organization_id, requested_by, reviewed_at, reviewed_by, status) on table public.ai_action_approvals to postgres with grant option;
grant INSERT (action_payload, action_type, conversation_id, created_at, executed_at, execution_result, expires_at, id, organization_id, requested_by, reviewed_at, reviewed_by, status) on table public.ai_action_approvals to service_role;
grant REFERENCES (action_payload, action_type, conversation_id, created_at, executed_at, execution_result, expires_at, id, organization_id, requested_by, reviewed_at, reviewed_by, status) on table public.ai_action_approvals to service_role;
grant SELECT (action_payload, action_type, conversation_id, created_at, executed_at, execution_result, expires_at, id, organization_id, requested_by, reviewed_at, reviewed_by, status) on table public.ai_action_approvals to service_role;
grant UPDATE (action_payload, action_type, conversation_id, created_at, executed_at, execution_result, expires_at, id, organization_id, requested_by, reviewed_at, reviewed_by, status) on table public.ai_action_approvals to service_role;
grant INSERT (agent_name, allowed_actions, allowed_modules, business_hours, business_name, created_at, created_by, enabled, enabled_channels, greeting, handoff_phone, id, organization_id, require_approval_for, supported_languages, system_instructions, updated_at, voice_style) on table public.ai_agent_profiles to anon;
grant REFERENCES (agent_name, allowed_actions, allowed_modules, business_hours, business_name, created_at, created_by, enabled, enabled_channels, greeting, handoff_phone, id, organization_id, require_approval_for, supported_languages, system_instructions, updated_at, voice_style) on table public.ai_agent_profiles to anon;
grant SELECT (agent_name, allowed_actions, allowed_modules, business_hours, business_name, created_at, created_by, enabled, enabled_channels, greeting, handoff_phone, id, organization_id, require_approval_for, supported_languages, system_instructions, updated_at, voice_style) on table public.ai_agent_profiles to anon;
grant UPDATE (agent_name, allowed_actions, allowed_modules, business_hours, business_name, created_at, created_by, enabled, enabled_channels, greeting, handoff_phone, id, organization_id, require_approval_for, supported_languages, system_instructions, updated_at, voice_style) on table public.ai_agent_profiles to anon;
grant INSERT (agent_name, allowed_actions, allowed_modules, business_hours, business_name, created_at, created_by, enabled, enabled_channels, greeting, handoff_phone, id, organization_id, require_approval_for, supported_languages, system_instructions, updated_at, voice_style) on table public.ai_agent_profiles to authenticated;
grant REFERENCES (agent_name, allowed_actions, allowed_modules, business_hours, business_name, created_at, created_by, enabled, enabled_channels, greeting, handoff_phone, id, organization_id, require_approval_for, supported_languages, system_instructions, updated_at, voice_style) on table public.ai_agent_profiles to authenticated;
grant SELECT (agent_name, allowed_actions, allowed_modules, business_hours, business_name, created_at, created_by, enabled, enabled_channels, greeting, handoff_phone, id, organization_id, require_approval_for, supported_languages, system_instructions, updated_at, voice_style) on table public.ai_agent_profiles to authenticated;
grant UPDATE (agent_name, allowed_actions, allowed_modules, business_hours, business_name, created_at, created_by, enabled, enabled_channels, greeting, handoff_phone, id, organization_id, require_approval_for, supported_languages, system_instructions, updated_at, voice_style) on table public.ai_agent_profiles to authenticated;
grant INSERT (agent_name, allowed_actions, allowed_modules, business_hours, business_name, created_at, created_by, enabled, enabled_channels, greeting, handoff_phone, id, organization_id, require_approval_for, supported_languages, system_instructions, updated_at, voice_style) on table public.ai_agent_profiles to postgres with grant option;
grant REFERENCES (agent_name, allowed_actions, allowed_modules, business_hours, business_name, created_at, created_by, enabled, enabled_channels, greeting, handoff_phone, id, organization_id, require_approval_for, supported_languages, system_instructions, updated_at, voice_style) on table public.ai_agent_profiles to postgres with grant option;
grant SELECT (agent_name, allowed_actions, allowed_modules, business_hours, business_name, created_at, created_by, enabled, enabled_channels, greeting, handoff_phone, id, organization_id, require_approval_for, supported_languages, system_instructions, updated_at, voice_style) on table public.ai_agent_profiles to postgres with grant option;
grant UPDATE (agent_name, allowed_actions, allowed_modules, business_hours, business_name, created_at, created_by, enabled, enabled_channels, greeting, handoff_phone, id, organization_id, require_approval_for, supported_languages, system_instructions, updated_at, voice_style) on table public.ai_agent_profiles to postgres with grant option;
grant INSERT (agent_name, allowed_actions, allowed_modules, business_hours, business_name, created_at, created_by, enabled, enabled_channels, greeting, handoff_phone, id, organization_id, require_approval_for, supported_languages, system_instructions, updated_at, voice_style) on table public.ai_agent_profiles to service_role;
grant REFERENCES (agent_name, allowed_actions, allowed_modules, business_hours, business_name, created_at, created_by, enabled, enabled_channels, greeting, handoff_phone, id, organization_id, require_approval_for, supported_languages, system_instructions, updated_at, voice_style) on table public.ai_agent_profiles to service_role;
grant SELECT (agent_name, allowed_actions, allowed_modules, business_hours, business_name, created_at, created_by, enabled, enabled_channels, greeting, handoff_phone, id, organization_id, require_approval_for, supported_languages, system_instructions, updated_at, voice_style) on table public.ai_agent_profiles to service_role;
grant UPDATE (agent_name, allowed_actions, allowed_modules, business_hours, business_name, created_at, created_by, enabled, enabled_channels, greeting, handoff_phone, id, organization_id, require_approval_for, supported_languages, system_instructions, updated_at, voice_style) on table public.ai_agent_profiles to service_role;
grant INSERT (agent_type, assigned_to, channel, created_at, created_by, customer_id, direction, ended_at, external_reference, id, metadata, organization_id, started_at, status, subject) on table public.ai_conversations to anon;
grant REFERENCES (agent_type, assigned_to, channel, created_at, created_by, customer_id, direction, ended_at, external_reference, id, metadata, organization_id, started_at, status, subject) on table public.ai_conversations to anon;
grant SELECT (agent_type, assigned_to, channel, created_at, created_by, customer_id, direction, ended_at, external_reference, id, metadata, organization_id, started_at, status, subject) on table public.ai_conversations to anon;
grant UPDATE (agent_type, assigned_to, channel, created_at, created_by, customer_id, direction, ended_at, external_reference, id, metadata, organization_id, started_at, status, subject) on table public.ai_conversations to anon;
grant INSERT (agent_type, assigned_to, channel, created_at, created_by, customer_id, direction, ended_at, external_reference, id, metadata, organization_id, started_at, status, subject) on table public.ai_conversations to authenticated;
grant REFERENCES (agent_type, assigned_to, channel, created_at, created_by, customer_id, direction, ended_at, external_reference, id, metadata, organization_id, started_at, status, subject) on table public.ai_conversations to authenticated;
grant SELECT (agent_type, assigned_to, channel, created_at, created_by, customer_id, direction, ended_at, external_reference, id, metadata, organization_id, started_at, status, subject) on table public.ai_conversations to authenticated;
grant UPDATE (agent_type, assigned_to, channel, created_at, created_by, customer_id, direction, ended_at, external_reference, id, metadata, organization_id, started_at, status, subject) on table public.ai_conversations to authenticated;
grant INSERT (agent_type, assigned_to, channel, created_at, created_by, customer_id, direction, ended_at, external_reference, id, metadata, organization_id, started_at, status, subject) on table public.ai_conversations to postgres with grant option;
grant REFERENCES (agent_type, assigned_to, channel, created_at, created_by, customer_id, direction, ended_at, external_reference, id, metadata, organization_id, started_at, status, subject) on table public.ai_conversations to postgres with grant option;
grant SELECT (agent_type, assigned_to, channel, created_at, created_by, customer_id, direction, ended_at, external_reference, id, metadata, organization_id, started_at, status, subject) on table public.ai_conversations to postgres with grant option;
grant UPDATE (agent_type, assigned_to, channel, created_at, created_by, customer_id, direction, ended_at, external_reference, id, metadata, organization_id, started_at, status, subject) on table public.ai_conversations to postgres with grant option;
grant INSERT (agent_type, assigned_to, channel, created_at, created_by, customer_id, direction, ended_at, external_reference, id, metadata, organization_id, started_at, status, subject) on table public.ai_conversations to service_role;
grant REFERENCES (agent_type, assigned_to, channel, created_at, created_by, customer_id, direction, ended_at, external_reference, id, metadata, organization_id, started_at, status, subject) on table public.ai_conversations to service_role;
grant SELECT (agent_type, assigned_to, channel, created_at, created_by, customer_id, direction, ended_at, external_reference, id, metadata, organization_id, started_at, status, subject) on table public.ai_conversations to service_role;
grant UPDATE (agent_type, assigned_to, channel, created_at, created_by, customer_id, direction, ended_at, external_reference, id, metadata, organization_id, started_at, status, subject) on table public.ai_conversations to service_role;
grant INSERT (content, conversation_id, created_at, id, organization_id, parts, provider_message_id, role, usage) on table public.ai_messages to anon;
grant REFERENCES (content, conversation_id, created_at, id, organization_id, parts, provider_message_id, role, usage) on table public.ai_messages to anon;
grant SELECT (content, conversation_id, created_at, id, organization_id, parts, provider_message_id, role, usage) on table public.ai_messages to anon;
grant UPDATE (content, conversation_id, created_at, id, organization_id, parts, provider_message_id, role, usage) on table public.ai_messages to anon;
grant INSERT (content, conversation_id, created_at, id, organization_id, parts, provider_message_id, role, usage) on table public.ai_messages to authenticated;
grant REFERENCES (content, conversation_id, created_at, id, organization_id, parts, provider_message_id, role, usage) on table public.ai_messages to authenticated;
grant SELECT (content, conversation_id, created_at, id, organization_id, parts, provider_message_id, role, usage) on table public.ai_messages to authenticated;
grant UPDATE (content, conversation_id, created_at, id, organization_id, parts, provider_message_id, role, usage) on table public.ai_messages to authenticated;
grant INSERT (content, conversation_id, created_at, id, organization_id, parts, provider_message_id, role, usage) on table public.ai_messages to postgres with grant option;
grant REFERENCES (content, conversation_id, created_at, id, organization_id, parts, provider_message_id, role, usage) on table public.ai_messages to postgres with grant option;
grant SELECT (content, conversation_id, created_at, id, organization_id, parts, provider_message_id, role, usage) on table public.ai_messages to postgres with grant option;
grant UPDATE (content, conversation_id, created_at, id, organization_id, parts, provider_message_id, role, usage) on table public.ai_messages to postgres with grant option;
grant INSERT (content, conversation_id, created_at, id, organization_id, parts, provider_message_id, role, usage) on table public.ai_messages to service_role;
grant REFERENCES (content, conversation_id, created_at, id, organization_id, parts, provider_message_id, role, usage) on table public.ai_messages to service_role;
grant SELECT (content, conversation_id, created_at, id, organization_id, parts, provider_message_id, role, usage) on table public.ai_messages to service_role;
grant UPDATE (content, conversation_id, created_at, id, organization_id, parts, provider_message_id, role, usage) on table public.ai_messages to service_role;
grant INSERT (conversation_id, created_at, id, input_tokens, model, organization_id, output_tokens, provider, request_status, total_tokens, user_id) on table public.ai_usage_events to anon;
grant REFERENCES (conversation_id, created_at, id, input_tokens, model, organization_id, output_tokens, provider, request_status, total_tokens, user_id) on table public.ai_usage_events to anon;
grant SELECT (conversation_id, created_at, id, input_tokens, model, organization_id, output_tokens, provider, request_status, total_tokens, user_id) on table public.ai_usage_events to anon;
grant UPDATE (conversation_id, created_at, id, input_tokens, model, organization_id, output_tokens, provider, request_status, total_tokens, user_id) on table public.ai_usage_events to anon;
grant INSERT (conversation_id, created_at, id, input_tokens, model, organization_id, output_tokens, provider, request_status, total_tokens, user_id) on table public.ai_usage_events to authenticated;
grant REFERENCES (conversation_id, created_at, id, input_tokens, model, organization_id, output_tokens, provider, request_status, total_tokens, user_id) on table public.ai_usage_events to authenticated;
grant SELECT (conversation_id, created_at, id, input_tokens, model, organization_id, output_tokens, provider, request_status, total_tokens, user_id) on table public.ai_usage_events to authenticated;
grant UPDATE (conversation_id, created_at, id, input_tokens, model, organization_id, output_tokens, provider, request_status, total_tokens, user_id) on table public.ai_usage_events to authenticated;
grant INSERT (conversation_id, created_at, id, input_tokens, model, organization_id, output_tokens, provider, request_status, total_tokens, user_id) on table public.ai_usage_events to postgres with grant option;
grant REFERENCES (conversation_id, created_at, id, input_tokens, model, organization_id, output_tokens, provider, request_status, total_tokens, user_id) on table public.ai_usage_events to postgres with grant option;
grant SELECT (conversation_id, created_at, id, input_tokens, model, organization_id, output_tokens, provider, request_status, total_tokens, user_id) on table public.ai_usage_events to postgres with grant option;
grant UPDATE (conversation_id, created_at, id, input_tokens, model, organization_id, output_tokens, provider, request_status, total_tokens, user_id) on table public.ai_usage_events to postgres with grant option;
grant INSERT (conversation_id, created_at, id, input_tokens, model, organization_id, output_tokens, provider, request_status, total_tokens, user_id) on table public.ai_usage_events to service_role;
grant REFERENCES (conversation_id, created_at, id, input_tokens, model, organization_id, output_tokens, provider, request_status, total_tokens, user_id) on table public.ai_usage_events to service_role;
grant SELECT (conversation_id, created_at, id, input_tokens, model, organization_id, output_tokens, provider, request_status, total_tokens, user_id) on table public.ai_usage_events to service_role;
grant UPDATE (conversation_id, created_at, id, input_tokens, model, organization_id, output_tokens, provider, request_status, total_tokens, user_id) on table public.ai_usage_events to service_role;
grant INSERT (adjustment_type, amount, approved_at, approved_by, created_at, created_by, document_id, id, organization_id, payment_id, reason, reference_number, status) on table public.ar_ap_adjustments to anon;
grant REFERENCES (adjustment_type, amount, approved_at, approved_by, created_at, created_by, document_id, id, organization_id, payment_id, reason, reference_number, status) on table public.ar_ap_adjustments to anon;
grant SELECT (adjustment_type, amount, approved_at, approved_by, created_at, created_by, document_id, id, organization_id, payment_id, reason, reference_number, status) on table public.ar_ap_adjustments to anon;
grant UPDATE (adjustment_type, amount, approved_at, approved_by, created_at, created_by, document_id, id, organization_id, payment_id, reason, reference_number, status) on table public.ar_ap_adjustments to anon;
grant INSERT (adjustment_type, amount, approved_at, approved_by, created_at, created_by, document_id, id, organization_id, payment_id, reason, reference_number, status) on table public.ar_ap_adjustments to authenticated;
grant REFERENCES (adjustment_type, amount, approved_at, approved_by, created_at, created_by, document_id, id, organization_id, payment_id, reason, reference_number, status) on table public.ar_ap_adjustments to authenticated;
grant SELECT (adjustment_type, amount, approved_at, approved_by, created_at, created_by, document_id, id, organization_id, payment_id, reason, reference_number, status) on table public.ar_ap_adjustments to authenticated;
grant UPDATE (adjustment_type, amount, approved_at, approved_by, created_at, created_by, document_id, id, organization_id, payment_id, reason, reference_number, status) on table public.ar_ap_adjustments to authenticated;
grant INSERT (adjustment_type, amount, approved_at, approved_by, created_at, created_by, document_id, id, organization_id, payment_id, reason, reference_number, status) on table public.ar_ap_adjustments to postgres with grant option;
grant REFERENCES (adjustment_type, amount, approved_at, approved_by, created_at, created_by, document_id, id, organization_id, payment_id, reason, reference_number, status) on table public.ar_ap_adjustments to postgres with grant option;
grant SELECT (adjustment_type, amount, approved_at, approved_by, created_at, created_by, document_id, id, organization_id, payment_id, reason, reference_number, status) on table public.ar_ap_adjustments to postgres with grant option;
grant UPDATE (adjustment_type, amount, approved_at, approved_by, created_at, created_by, document_id, id, organization_id, payment_id, reason, reference_number, status) on table public.ar_ap_adjustments to postgres with grant option;
grant INSERT (adjustment_type, amount, approved_at, approved_by, created_at, created_by, document_id, id, organization_id, payment_id, reason, reference_number, status) on table public.ar_ap_adjustments to service_role;
grant REFERENCES (adjustment_type, amount, approved_at, approved_by, created_at, created_by, document_id, id, organization_id, payment_id, reason, reference_number, status) on table public.ar_ap_adjustments to service_role;
grant SELECT (adjustment_type, amount, approved_at, approved_by, created_at, created_by, document_id, id, organization_id, payment_id, reason, reference_number, status) on table public.ar_ap_adjustments to service_role;
grant UPDATE (adjustment_type, amount, approved_at, approved_by, created_at, created_by, document_id, id, organization_id, payment_id, reason, reference_number, status) on table public.ar_ap_adjustments to service_role;
grant INSERT (branch_id, created_at, created_by, customer_id, department, description, direction, document_number, document_status, due_date, id, issue_date, notes, organization_id, party_name, reference_number, rental_contract_id, repair_order_id, subtotal, tax_amount, total_amount, tow_job_id, updated_at, vehicle_id) on table public.ar_ap_documents to authenticated;
grant SELECT (branch_id, created_at, created_by, customer_id, department, description, direction, document_number, document_status, due_date, id, issue_date, notes, organization_id, party_name, reference_number, rental_contract_id, repair_order_id, subtotal, tax_amount, total_amount, tow_job_id, updated_at, vehicle_id) on table public.ar_ap_documents to authenticated;
grant UPDATE (branch_id, created_at, created_by, customer_id, department, description, direction, document_number, document_status, due_date, id, issue_date, notes, organization_id, party_name, reference_number, rental_contract_id, repair_order_id, subtotal, tax_amount, total_amount, tow_job_id, updated_at, vehicle_id) on table public.ar_ap_documents to authenticated;
grant INSERT (branch_id, created_at, created_by, customer_id, department, description, direction, document_number, document_status, due_date, id, issue_date, notes, organization_id, party_name, reference_number, rental_contract_id, repair_order_id, subtotal, tax_amount, total_amount, tow_job_id, updated_at, vehicle_id) on table public.ar_ap_documents to postgres with grant option;
grant REFERENCES (branch_id, created_at, created_by, customer_id, department, description, direction, document_number, document_status, due_date, id, issue_date, notes, organization_id, party_name, reference_number, rental_contract_id, repair_order_id, subtotal, tax_amount, total_amount, tow_job_id, updated_at, vehicle_id) on table public.ar_ap_documents to postgres with grant option;
grant SELECT (branch_id, created_at, created_by, customer_id, department, description, direction, document_number, document_status, due_date, id, issue_date, notes, organization_id, party_name, reference_number, rental_contract_id, repair_order_id, subtotal, tax_amount, total_amount, tow_job_id, updated_at, vehicle_id) on table public.ar_ap_documents to postgres with grant option;
grant UPDATE (branch_id, created_at, created_by, customer_id, department, description, direction, document_number, document_status, due_date, id, issue_date, notes, organization_id, party_name, reference_number, rental_contract_id, repair_order_id, subtotal, tax_amount, total_amount, tow_job_id, updated_at, vehicle_id) on table public.ar_ap_documents to postgres with grant option;
grant INSERT (branch_id, created_at, created_by, customer_id, department, description, direction, document_number, document_status, due_date, id, issue_date, notes, organization_id, party_name, reference_number, rental_contract_id, repair_order_id, subtotal, tax_amount, total_amount, tow_job_id, updated_at, vehicle_id) on table public.ar_ap_documents to service_role;
grant REFERENCES (branch_id, created_at, created_by, customer_id, department, description, direction, document_number, document_status, due_date, id, issue_date, notes, organization_id, party_name, reference_number, rental_contract_id, repair_order_id, subtotal, tax_amount, total_amount, tow_job_id, updated_at, vehicle_id) on table public.ar_ap_documents to service_role;
grant SELECT (branch_id, created_at, created_by, customer_id, department, description, direction, document_number, document_status, due_date, id, issue_date, notes, organization_id, party_name, reference_number, rental_contract_id, repair_order_id, subtotal, tax_amount, total_amount, tow_job_id, updated_at, vehicle_id) on table public.ar_ap_documents to service_role;
grant UPDATE (branch_id, created_at, created_by, customer_id, department, description, direction, document_number, document_status, due_date, id, issue_date, notes, organization_id, party_name, reference_number, rental_contract_id, repair_order_id, subtotal, tax_amount, total_amount, tow_job_id, updated_at, vehicle_id) on table public.ar_ap_documents to service_role;
grant INSERT (amount, checkout_url, created_at, created_by, currency, document_id, expires_at, id, organization_id, provider, provider_reference, status) on table public.ar_ap_payment_links to anon;
grant REFERENCES (amount, checkout_url, created_at, created_by, currency, document_id, expires_at, id, organization_id, provider, provider_reference, status) on table public.ar_ap_payment_links to anon;
grant SELECT (amount, checkout_url, created_at, created_by, currency, document_id, expires_at, id, organization_id, provider, provider_reference, status) on table public.ar_ap_payment_links to anon;
grant UPDATE (amount, checkout_url, created_at, created_by, currency, document_id, expires_at, id, organization_id, provider, provider_reference, status) on table public.ar_ap_payment_links to anon;
grant INSERT (amount, checkout_url, created_at, created_by, currency, document_id, expires_at, id, organization_id, provider, provider_reference, status) on table public.ar_ap_payment_links to authenticated;
grant REFERENCES (amount, checkout_url, created_at, created_by, currency, document_id, expires_at, id, organization_id, provider, provider_reference, status) on table public.ar_ap_payment_links to authenticated;
grant SELECT (amount, checkout_url, created_at, created_by, currency, document_id, expires_at, id, organization_id, provider, provider_reference, status) on table public.ar_ap_payment_links to authenticated;
grant UPDATE (amount, checkout_url, created_at, created_by, currency, document_id, expires_at, id, organization_id, provider, provider_reference, status) on table public.ar_ap_payment_links to authenticated;
grant INSERT (amount, checkout_url, created_at, created_by, currency, document_id, expires_at, id, organization_id, provider, provider_reference, status) on table public.ar_ap_payment_links to postgres with grant option;
grant REFERENCES (amount, checkout_url, created_at, created_by, currency, document_id, expires_at, id, organization_id, provider, provider_reference, status) on table public.ar_ap_payment_links to postgres with grant option;
grant SELECT (amount, checkout_url, created_at, created_by, currency, document_id, expires_at, id, organization_id, provider, provider_reference, status) on table public.ar_ap_payment_links to postgres with grant option;
grant UPDATE (amount, checkout_url, created_at, created_by, currency, document_id, expires_at, id, organization_id, provider, provider_reference, status) on table public.ar_ap_payment_links to postgres with grant option;
grant INSERT (amount, checkout_url, created_at, created_by, currency, document_id, expires_at, id, organization_id, provider, provider_reference, status) on table public.ar_ap_payment_links to service_role;
grant REFERENCES (amount, checkout_url, created_at, created_by, currency, document_id, expires_at, id, organization_id, provider, provider_reference, status) on table public.ar_ap_payment_links to service_role;
grant SELECT (amount, checkout_url, created_at, created_by, currency, document_id, expires_at, id, organization_id, provider, provider_reference, status) on table public.ar_ap_payment_links to service_role;
grant UPDATE (amount, checkout_url, created_at, created_by, currency, document_id, expires_at, id, organization_id, provider, provider_reference, status) on table public.ar_ap_payment_links to service_role;
grant INSERT (amount, created_at, created_by, document_id, id, notes, organization_id, payment_date, payment_method, reference_number) on table public.ar_ap_payments to authenticated;
grant SELECT (amount, created_at, created_by, document_id, id, notes, organization_id, payment_date, payment_method, reference_number) on table public.ar_ap_payments to authenticated;
grant INSERT (amount, created_at, created_by, document_id, id, notes, organization_id, payment_date, payment_method, reference_number) on table public.ar_ap_payments to postgres with grant option;
grant REFERENCES (amount, created_at, created_by, document_id, id, notes, organization_id, payment_date, payment_method, reference_number) on table public.ar_ap_payments to postgres with grant option;
grant SELECT (amount, created_at, created_by, document_id, id, notes, organization_id, payment_date, payment_method, reference_number) on table public.ar_ap_payments to postgres with grant option;
grant UPDATE (amount, created_at, created_by, document_id, id, notes, organization_id, payment_date, payment_method, reference_number) on table public.ar_ap_payments to postgres with grant option;
grant INSERT (amount, created_at, created_by, document_id, id, notes, organization_id, payment_date, payment_method, reference_number) on table public.ar_ap_payments to service_role;
grant REFERENCES (amount, created_at, created_by, document_id, id, notes, organization_id, payment_date, payment_method, reference_number) on table public.ar_ap_payments to service_role;
grant SELECT (amount, created_at, created_by, document_id, id, notes, organization_id, payment_date, payment_method, reference_number) on table public.ar_ap_payments to service_role;
grant UPDATE (amount, created_at, created_by, document_id, id, notes, organization_id, payment_date, payment_method, reference_number) on table public.ar_ap_payments to service_role;
grant INSERT (branch_id, created_at, created_by, department, description, id, "interval", is_active, last_generated_at, next_issue_date, notes, organization_id, payment_terms_days, reference_number, subtotal, tax_amount, updated_at, vendor_name) on table public.ar_ap_recurring_bills to anon;
grant REFERENCES (branch_id, created_at, created_by, department, description, id, "interval", is_active, last_generated_at, next_issue_date, notes, organization_id, payment_terms_days, reference_number, subtotal, tax_amount, updated_at, vendor_name) on table public.ar_ap_recurring_bills to anon;
grant SELECT (branch_id, created_at, created_by, department, description, id, "interval", is_active, last_generated_at, next_issue_date, notes, organization_id, payment_terms_days, reference_number, subtotal, tax_amount, updated_at, vendor_name) on table public.ar_ap_recurring_bills to anon;
grant UPDATE (branch_id, created_at, created_by, department, description, id, "interval", is_active, last_generated_at, next_issue_date, notes, organization_id, payment_terms_days, reference_number, subtotal, tax_amount, updated_at, vendor_name) on table public.ar_ap_recurring_bills to anon;
grant INSERT (branch_id, created_at, created_by, department, description, id, "interval", is_active, last_generated_at, next_issue_date, notes, organization_id, payment_terms_days, reference_number, subtotal, tax_amount, updated_at, vendor_name) on table public.ar_ap_recurring_bills to authenticated;
grant REFERENCES (branch_id, created_at, created_by, department, description, id, "interval", is_active, last_generated_at, next_issue_date, notes, organization_id, payment_terms_days, reference_number, subtotal, tax_amount, updated_at, vendor_name) on table public.ar_ap_recurring_bills to authenticated;
grant SELECT (branch_id, created_at, created_by, department, description, id, "interval", is_active, last_generated_at, next_issue_date, notes, organization_id, payment_terms_days, reference_number, subtotal, tax_amount, updated_at, vendor_name) on table public.ar_ap_recurring_bills to authenticated;
grant UPDATE (branch_id, created_at, created_by, department, description, id, "interval", is_active, last_generated_at, next_issue_date, notes, organization_id, payment_terms_days, reference_number, subtotal, tax_amount, updated_at, vendor_name) on table public.ar_ap_recurring_bills to authenticated;
grant INSERT (branch_id, created_at, created_by, department, description, id, "interval", is_active, last_generated_at, next_issue_date, notes, organization_id, payment_terms_days, reference_number, subtotal, tax_amount, updated_at, vendor_name) on table public.ar_ap_recurring_bills to postgres with grant option;
grant REFERENCES (branch_id, created_at, created_by, department, description, id, "interval", is_active, last_generated_at, next_issue_date, notes, organization_id, payment_terms_days, reference_number, subtotal, tax_amount, updated_at, vendor_name) on table public.ar_ap_recurring_bills to postgres with grant option;
grant SELECT (branch_id, created_at, created_by, department, description, id, "interval", is_active, last_generated_at, next_issue_date, notes, organization_id, payment_terms_days, reference_number, subtotal, tax_amount, updated_at, vendor_name) on table public.ar_ap_recurring_bills to postgres with grant option;
grant UPDATE (branch_id, created_at, created_by, department, description, id, "interval", is_active, last_generated_at, next_issue_date, notes, organization_id, payment_terms_days, reference_number, subtotal, tax_amount, updated_at, vendor_name) on table public.ar_ap_recurring_bills to postgres with grant option;
grant INSERT (branch_id, created_at, created_by, department, description, id, "interval", is_active, last_generated_at, next_issue_date, notes, organization_id, payment_terms_days, reference_number, subtotal, tax_amount, updated_at, vendor_name) on table public.ar_ap_recurring_bills to service_role;
grant REFERENCES (branch_id, created_at, created_by, department, description, id, "interval", is_active, last_generated_at, next_issue_date, notes, organization_id, payment_terms_days, reference_number, subtotal, tax_amount, updated_at, vendor_name) on table public.ar_ap_recurring_bills to service_role;
grant SELECT (branch_id, created_at, created_by, department, description, id, "interval", is_active, last_generated_at, next_issue_date, notes, organization_id, payment_terms_days, reference_number, subtotal, tax_amount, updated_at, vendor_name) on table public.ar_ap_recurring_bills to service_role;
grant UPDATE (branch_id, created_at, created_by, department, description, id, "interval", is_active, last_generated_at, next_issue_date, notes, organization_id, payment_terms_days, reference_number, subtotal, tax_amount, updated_at, vendor_name) on table public.ar_ap_recurring_bills to service_role;
grant INSERT (channel, created_at, created_by, document_id, error_message, id, message_preview, organization_id, provider_reference, recipient, reminder_stage, scheduled_for, sent_at, status) on table public.ar_ap_reminder_events to anon;
grant REFERENCES (channel, created_at, created_by, document_id, error_message, id, message_preview, organization_id, provider_reference, recipient, reminder_stage, scheduled_for, sent_at, status) on table public.ar_ap_reminder_events to anon;
grant SELECT (channel, created_at, created_by, document_id, error_message, id, message_preview, organization_id, provider_reference, recipient, reminder_stage, scheduled_for, sent_at, status) on table public.ar_ap_reminder_events to anon;
grant UPDATE (channel, created_at, created_by, document_id, error_message, id, message_preview, organization_id, provider_reference, recipient, reminder_stage, scheduled_for, sent_at, status) on table public.ar_ap_reminder_events to anon;
grant INSERT (channel, created_at, created_by, document_id, error_message, id, message_preview, organization_id, provider_reference, recipient, reminder_stage, scheduled_for, sent_at, status) on table public.ar_ap_reminder_events to authenticated;
grant REFERENCES (channel, created_at, created_by, document_id, error_message, id, message_preview, organization_id, provider_reference, recipient, reminder_stage, scheduled_for, sent_at, status) on table public.ar_ap_reminder_events to authenticated;
grant SELECT (channel, created_at, created_by, document_id, error_message, id, message_preview, organization_id, provider_reference, recipient, reminder_stage, scheduled_for, sent_at, status) on table public.ar_ap_reminder_events to authenticated;
grant UPDATE (channel, created_at, created_by, document_id, error_message, id, message_preview, organization_id, provider_reference, recipient, reminder_stage, scheduled_for, sent_at, status) on table public.ar_ap_reminder_events to authenticated;
grant INSERT (channel, created_at, created_by, document_id, error_message, id, message_preview, organization_id, provider_reference, recipient, reminder_stage, scheduled_for, sent_at, status) on table public.ar_ap_reminder_events to postgres with grant option;
grant REFERENCES (channel, created_at, created_by, document_id, error_message, id, message_preview, organization_id, provider_reference, recipient, reminder_stage, scheduled_for, sent_at, status) on table public.ar_ap_reminder_events to postgres with grant option;
grant SELECT (channel, created_at, created_by, document_id, error_message, id, message_preview, organization_id, provider_reference, recipient, reminder_stage, scheduled_for, sent_at, status) on table public.ar_ap_reminder_events to postgres with grant option;
grant UPDATE (channel, created_at, created_by, document_id, error_message, id, message_preview, organization_id, provider_reference, recipient, reminder_stage, scheduled_for, sent_at, status) on table public.ar_ap_reminder_events to postgres with grant option;
grant INSERT (channel, created_at, created_by, document_id, error_message, id, message_preview, organization_id, provider_reference, recipient, reminder_stage, scheduled_for, sent_at, status) on table public.ar_ap_reminder_events to service_role;
grant REFERENCES (channel, created_at, created_by, document_id, error_message, id, message_preview, organization_id, provider_reference, recipient, reminder_stage, scheduled_for, sent_at, status) on table public.ar_ap_reminder_events to service_role;
grant SELECT (channel, created_at, created_by, document_id, error_message, id, message_preview, organization_id, provider_reference, recipient, reminder_stage, scheduled_for, sent_at, status) on table public.ar_ap_reminder_events to service_role;
grant UPDATE (channel, created_at, created_by, document_id, error_message, id, message_preview, organization_id, provider_reference, recipient, reminder_stage, scheduled_for, sent_at, status) on table public.ar_ap_reminder_events to service_role;
grant INSERT (approval_notes, approved_at, approved_by, created_by, document_id, id, organization_id, rejection_reason, requested_at, requested_by, status) on table public.ar_ap_vendor_approvals to anon;
grant REFERENCES (approval_notes, approved_at, approved_by, created_by, document_id, id, organization_id, rejection_reason, requested_at, requested_by, status) on table public.ar_ap_vendor_approvals to anon;
grant SELECT (approval_notes, approved_at, approved_by, created_by, document_id, id, organization_id, rejection_reason, requested_at, requested_by, status) on table public.ar_ap_vendor_approvals to anon;
grant UPDATE (approval_notes, approved_at, approved_by, created_by, document_id, id, organization_id, rejection_reason, requested_at, requested_by, status) on table public.ar_ap_vendor_approvals to anon;
grant INSERT (approval_notes, approved_at, approved_by, created_by, document_id, id, organization_id, rejection_reason, requested_at, requested_by, status) on table public.ar_ap_vendor_approvals to authenticated;
grant REFERENCES (approval_notes, approved_at, approved_by, created_by, document_id, id, organization_id, rejection_reason, requested_at, requested_by, status) on table public.ar_ap_vendor_approvals to authenticated;
grant SELECT (approval_notes, approved_at, approved_by, created_by, document_id, id, organization_id, rejection_reason, requested_at, requested_by, status) on table public.ar_ap_vendor_approvals to authenticated;
grant UPDATE (approval_notes, approved_at, approved_by, created_by, document_id, id, organization_id, rejection_reason, requested_at, requested_by, status) on table public.ar_ap_vendor_approvals to authenticated;
grant INSERT (approval_notes, approved_at, approved_by, created_by, document_id, id, organization_id, rejection_reason, requested_at, requested_by, status) on table public.ar_ap_vendor_approvals to postgres with grant option;
grant REFERENCES (approval_notes, approved_at, approved_by, created_by, document_id, id, organization_id, rejection_reason, requested_at, requested_by, status) on table public.ar_ap_vendor_approvals to postgres with grant option;
grant SELECT (approval_notes, approved_at, approved_by, created_by, document_id, id, organization_id, rejection_reason, requested_at, requested_by, status) on table public.ar_ap_vendor_approvals to postgres with grant option;
grant UPDATE (approval_notes, approved_at, approved_by, created_by, document_id, id, organization_id, rejection_reason, requested_at, requested_by, status) on table public.ar_ap_vendor_approvals to postgres with grant option;
grant INSERT (approval_notes, approved_at, approved_by, created_by, document_id, id, organization_id, rejection_reason, requested_at, requested_by, status) on table public.ar_ap_vendor_approvals to service_role;
grant REFERENCES (approval_notes, approved_at, approved_by, created_by, document_id, id, organization_id, rejection_reason, requested_at, requested_by, status) on table public.ar_ap_vendor_approvals to service_role;
grant SELECT (approval_notes, approved_at, approved_by, created_by, document_id, id, organization_id, rejection_reason, requested_at, requested_by, status) on table public.ar_ap_vendor_approvals to service_role;
grant UPDATE (approval_notes, approved_at, approved_by, created_by, document_id, id, organization_id, rejection_reason, requested_at, requested_by, status) on table public.ar_ap_vendor_approvals to service_role;
grant INSERT (billing_email, created_at, id, organization_id, stripe_customer_id, updated_at) on table public.billing_customer_profiles to anon;
grant REFERENCES (billing_email, created_at, id, organization_id, stripe_customer_id, updated_at) on table public.billing_customer_profiles to anon;
grant SELECT (billing_email, created_at, id, organization_id, stripe_customer_id, updated_at) on table public.billing_customer_profiles to anon;
grant UPDATE (billing_email, created_at, id, organization_id, stripe_customer_id, updated_at) on table public.billing_customer_profiles to anon;
grant INSERT (billing_email, created_at, id, organization_id, stripe_customer_id, updated_at) on table public.billing_customer_profiles to authenticated;
grant REFERENCES (billing_email, created_at, id, organization_id, stripe_customer_id, updated_at) on table public.billing_customer_profiles to authenticated;
grant SELECT (billing_email, created_at, id, organization_id, stripe_customer_id, updated_at) on table public.billing_customer_profiles to authenticated;
grant UPDATE (billing_email, created_at, id, organization_id, stripe_customer_id, updated_at) on table public.billing_customer_profiles to authenticated;
grant INSERT (billing_email, created_at, id, organization_id, stripe_customer_id, updated_at) on table public.billing_customer_profiles to postgres with grant option;
grant REFERENCES (billing_email, created_at, id, organization_id, stripe_customer_id, updated_at) on table public.billing_customer_profiles to postgres with grant option;
grant SELECT (billing_email, created_at, id, organization_id, stripe_customer_id, updated_at) on table public.billing_customer_profiles to postgres with grant option;
grant UPDATE (billing_email, created_at, id, organization_id, stripe_customer_id, updated_at) on table public.billing_customer_profiles to postgres with grant option;
grant INSERT (billing_email, created_at, id, organization_id, stripe_customer_id, updated_at) on table public.billing_customer_profiles to service_role;
grant REFERENCES (billing_email, created_at, id, organization_id, stripe_customer_id, updated_at) on table public.billing_customer_profiles to service_role;
grant SELECT (billing_email, created_at, id, organization_id, stripe_customer_id, updated_at) on table public.billing_customer_profiles to service_role;
grant UPDATE (billing_email, created_at, id, organization_id, stripe_customer_id, updated_at) on table public.billing_customer_profiles to service_role;
grant INSERT (amount_paid_cents, created_at, currency, description, id, organization_id, paid_at, payment_status, stripe_checkout_session_id, stripe_customer_id, stripe_invoice_id, stripe_payment_intent_id) on table public.billing_payment_records to anon;
grant REFERENCES (amount_paid_cents, created_at, currency, description, id, organization_id, paid_at, payment_status, stripe_checkout_session_id, stripe_customer_id, stripe_invoice_id, stripe_payment_intent_id) on table public.billing_payment_records to anon;
grant SELECT (amount_paid_cents, created_at, currency, description, id, organization_id, paid_at, payment_status, stripe_checkout_session_id, stripe_customer_id, stripe_invoice_id, stripe_payment_intent_id) on table public.billing_payment_records to anon;
grant UPDATE (amount_paid_cents, created_at, currency, description, id, organization_id, paid_at, payment_status, stripe_checkout_session_id, stripe_customer_id, stripe_invoice_id, stripe_payment_intent_id) on table public.billing_payment_records to anon;
grant INSERT (amount_paid_cents, created_at, currency, description, id, organization_id, paid_at, payment_status, stripe_checkout_session_id, stripe_customer_id, stripe_invoice_id, stripe_payment_intent_id) on table public.billing_payment_records to authenticated;
grant REFERENCES (amount_paid_cents, created_at, currency, description, id, organization_id, paid_at, payment_status, stripe_checkout_session_id, stripe_customer_id, stripe_invoice_id, stripe_payment_intent_id) on table public.billing_payment_records to authenticated;
grant SELECT (amount_paid_cents, created_at, currency, description, id, organization_id, paid_at, payment_status, stripe_checkout_session_id, stripe_customer_id, stripe_invoice_id, stripe_payment_intent_id) on table public.billing_payment_records to authenticated;
grant UPDATE (amount_paid_cents, created_at, currency, description, id, organization_id, paid_at, payment_status, stripe_checkout_session_id, stripe_customer_id, stripe_invoice_id, stripe_payment_intent_id) on table public.billing_payment_records to authenticated;
grant INSERT (amount_paid_cents, created_at, currency, description, id, organization_id, paid_at, payment_status, stripe_checkout_session_id, stripe_customer_id, stripe_invoice_id, stripe_payment_intent_id) on table public.billing_payment_records to postgres with grant option;
grant REFERENCES (amount_paid_cents, created_at, currency, description, id, organization_id, paid_at, payment_status, stripe_checkout_session_id, stripe_customer_id, stripe_invoice_id, stripe_payment_intent_id) on table public.billing_payment_records to postgres with grant option;
grant SELECT (amount_paid_cents, created_at, currency, description, id, organization_id, paid_at, payment_status, stripe_checkout_session_id, stripe_customer_id, stripe_invoice_id, stripe_payment_intent_id) on table public.billing_payment_records to postgres with grant option;
grant UPDATE (amount_paid_cents, created_at, currency, description, id, organization_id, paid_at, payment_status, stripe_checkout_session_id, stripe_customer_id, stripe_invoice_id, stripe_payment_intent_id) on table public.billing_payment_records to postgres with grant option;
grant INSERT (amount_paid_cents, created_at, currency, description, id, organization_id, paid_at, payment_status, stripe_checkout_session_id, stripe_customer_id, stripe_invoice_id, stripe_payment_intent_id) on table public.billing_payment_records to service_role;
grant REFERENCES (amount_paid_cents, created_at, currency, description, id, organization_id, paid_at, payment_status, stripe_checkout_session_id, stripe_customer_id, stripe_invoice_id, stripe_payment_intent_id) on table public.billing_payment_records to service_role;
grant SELECT (amount_paid_cents, created_at, currency, description, id, organization_id, paid_at, payment_status, stripe_checkout_session_id, stripe_customer_id, stripe_invoice_id, stripe_payment_intent_id) on table public.billing_payment_records to service_role;
grant UPDATE (amount_paid_cents, created_at, currency, description, id, organization_id, paid_at, payment_status, stripe_checkout_session_id, stripe_customer_id, stripe_invoice_id, stripe_payment_intent_id) on table public.billing_payment_records to service_role;
grant INSERT (created_at, error_message, event_type, id, processed_at, processing_status, stripe_event_id) on table public.billing_webhook_events to anon;
grant REFERENCES (created_at, error_message, event_type, id, processed_at, processing_status, stripe_event_id) on table public.billing_webhook_events to anon;
grant SELECT (created_at, error_message, event_type, id, processed_at, processing_status, stripe_event_id) on table public.billing_webhook_events to anon;
grant UPDATE (created_at, error_message, event_type, id, processed_at, processing_status, stripe_event_id) on table public.billing_webhook_events to anon;
grant INSERT (created_at, error_message, event_type, id, processed_at, processing_status, stripe_event_id) on table public.billing_webhook_events to authenticated;
grant REFERENCES (created_at, error_message, event_type, id, processed_at, processing_status, stripe_event_id) on table public.billing_webhook_events to authenticated;
grant SELECT (created_at, error_message, event_type, id, processed_at, processing_status, stripe_event_id) on table public.billing_webhook_events to authenticated;
grant UPDATE (created_at, error_message, event_type, id, processed_at, processing_status, stripe_event_id) on table public.billing_webhook_events to authenticated;
grant INSERT (created_at, error_message, event_type, id, processed_at, processing_status, stripe_event_id) on table public.billing_webhook_events to postgres with grant option;
grant REFERENCES (created_at, error_message, event_type, id, processed_at, processing_status, stripe_event_id) on table public.billing_webhook_events to postgres with grant option;
grant SELECT (created_at, error_message, event_type, id, processed_at, processing_status, stripe_event_id) on table public.billing_webhook_events to postgres with grant option;
grant UPDATE (created_at, error_message, event_type, id, processed_at, processing_status, stripe_event_id) on table public.billing_webhook_events to postgres with grant option;
grant INSERT (created_at, error_message, event_type, id, processed_at, processing_status, stripe_event_id) on table public.billing_webhook_events to service_role;
grant REFERENCES (created_at, error_message, event_type, id, processed_at, processing_status, stripe_event_id) on table public.billing_webhook_events to service_role;
grant SELECT (created_at, error_message, event_type, id, processed_at, processing_status, stripe_event_id) on table public.billing_webhook_events to service_role;
grant UPDATE (created_at, error_message, event_type, id, processed_at, processing_status, stripe_event_id) on table public.billing_webhook_events to service_role;
grant INSERT (assigned_to, branch_id, completed_at, created_at, created_by, department, description, due_at, id, organization_id, priority, related_customer_id, related_vehicle_id, source, status, title, updated_at) on table public.business_tasks to anon;
grant REFERENCES (assigned_to, branch_id, completed_at, created_at, created_by, department, description, due_at, id, organization_id, priority, related_customer_id, related_vehicle_id, source, status, title, updated_at) on table public.business_tasks to anon;
grant SELECT (assigned_to, branch_id, completed_at, created_at, created_by, department, description, due_at, id, organization_id, priority, related_customer_id, related_vehicle_id, source, status, title, updated_at) on table public.business_tasks to anon;
grant UPDATE (assigned_to, branch_id, completed_at, created_at, created_by, department, description, due_at, id, organization_id, priority, related_customer_id, related_vehicle_id, source, status, title, updated_at) on table public.business_tasks to anon;
grant INSERT (assigned_to, branch_id, completed_at, created_at, created_by, department, description, due_at, id, organization_id, priority, related_customer_id, related_vehicle_id, source, status, title, updated_at) on table public.business_tasks to authenticated;
grant REFERENCES (assigned_to, branch_id, completed_at, created_at, created_by, department, description, due_at, id, organization_id, priority, related_customer_id, related_vehicle_id, source, status, title, updated_at) on table public.business_tasks to authenticated;
grant SELECT (assigned_to, branch_id, completed_at, created_at, created_by, department, description, due_at, id, organization_id, priority, related_customer_id, related_vehicle_id, source, status, title, updated_at) on table public.business_tasks to authenticated;
grant UPDATE (assigned_to, branch_id, completed_at, created_at, created_by, department, description, due_at, id, organization_id, priority, related_customer_id, related_vehicle_id, source, status, title, updated_at) on table public.business_tasks to authenticated;
grant INSERT (assigned_to, branch_id, completed_at, created_at, created_by, department, description, due_at, id, organization_id, priority, related_customer_id, related_vehicle_id, source, status, title, updated_at) on table public.business_tasks to postgres with grant option;
grant REFERENCES (assigned_to, branch_id, completed_at, created_at, created_by, department, description, due_at, id, organization_id, priority, related_customer_id, related_vehicle_id, source, status, title, updated_at) on table public.business_tasks to postgres with grant option;
grant SELECT (assigned_to, branch_id, completed_at, created_at, created_by, department, description, due_at, id, organization_id, priority, related_customer_id, related_vehicle_id, source, status, title, updated_at) on table public.business_tasks to postgres with grant option;
grant UPDATE (assigned_to, branch_id, completed_at, created_at, created_by, department, description, due_at, id, organization_id, priority, related_customer_id, related_vehicle_id, source, status, title, updated_at) on table public.business_tasks to postgres with grant option;
grant INSERT (assigned_to, branch_id, completed_at, created_at, created_by, department, description, due_at, id, organization_id, priority, related_customer_id, related_vehicle_id, source, status, title, updated_at) on table public.business_tasks to service_role;
grant REFERENCES (assigned_to, branch_id, completed_at, created_at, created_by, department, description, due_at, id, organization_id, priority, related_customer_id, related_vehicle_id, source, status, title, updated_at) on table public.business_tasks to service_role;
grant SELECT (assigned_to, branch_id, completed_at, created_at, created_by, department, description, due_at, id, organization_id, priority, related_customer_id, related_vehicle_id, source, status, title, updated_at) on table public.business_tasks to service_role;
grant UPDATE (assigned_to, branch_id, completed_at, created_at, created_by, department, description, due_at, id, organization_id, priority, related_customer_id, related_vehicle_id, source, status, title, updated_at) on table public.business_tasks to service_role;
grant INSERT (body_labor_rate, claim_number, created_at, created_by, customer_id, customer_name, customer_phone, estimate_number, estimate_type, grand_total, id, insurer_name, labor_hours, labor_total, line_items, materials_total, mechanical_labor_rate, mileage, notes, organization_id, other_charges, paint_labor_rate, parent_estimate_id, parts_total, status, tax_total, updated_at, vehicle_id, vehicle_make, vehicle_model, vehicle_trim, vehicle_year, version_number, vin) on table public.collision_estimates to anon;
grant REFERENCES (body_labor_rate, claim_number, created_at, created_by, customer_id, customer_name, customer_phone, estimate_number, estimate_type, grand_total, id, insurer_name, labor_hours, labor_total, line_items, materials_total, mechanical_labor_rate, mileage, notes, organization_id, other_charges, paint_labor_rate, parent_estimate_id, parts_total, status, tax_total, updated_at, vehicle_id, vehicle_make, vehicle_model, vehicle_trim, vehicle_year, version_number, vin) on table public.collision_estimates to anon;
grant SELECT (body_labor_rate, claim_number, created_at, created_by, customer_id, customer_name, customer_phone, estimate_number, estimate_type, grand_total, id, insurer_name, labor_hours, labor_total, line_items, materials_total, mechanical_labor_rate, mileage, notes, organization_id, other_charges, paint_labor_rate, parent_estimate_id, parts_total, status, tax_total, updated_at, vehicle_id, vehicle_make, vehicle_model, vehicle_trim, vehicle_year, version_number, vin) on table public.collision_estimates to anon;
grant UPDATE (body_labor_rate, claim_number, created_at, created_by, customer_id, customer_name, customer_phone, estimate_number, estimate_type, grand_total, id, insurer_name, labor_hours, labor_total, line_items, materials_total, mechanical_labor_rate, mileage, notes, organization_id, other_charges, paint_labor_rate, parent_estimate_id, parts_total, status, tax_total, updated_at, vehicle_id, vehicle_make, vehicle_model, vehicle_trim, vehicle_year, version_number, vin) on table public.collision_estimates to anon;
grant INSERT (body_labor_rate, claim_number, created_at, created_by, customer_id, customer_name, customer_phone, estimate_number, estimate_type, grand_total, id, insurer_name, labor_hours, labor_total, line_items, materials_total, mechanical_labor_rate, mileage, notes, organization_id, other_charges, paint_labor_rate, parent_estimate_id, parts_total, status, tax_total, updated_at, vehicle_id, vehicle_make, vehicle_model, vehicle_trim, vehicle_year, version_number, vin) on table public.collision_estimates to authenticated;
grant REFERENCES (body_labor_rate, claim_number, created_at, created_by, customer_id, customer_name, customer_phone, estimate_number, estimate_type, grand_total, id, insurer_name, labor_hours, labor_total, line_items, materials_total, mechanical_labor_rate, mileage, notes, organization_id, other_charges, paint_labor_rate, parent_estimate_id, parts_total, status, tax_total, updated_at, vehicle_id, vehicle_make, vehicle_model, vehicle_trim, vehicle_year, version_number, vin) on table public.collision_estimates to authenticated;
grant SELECT (body_labor_rate, claim_number, created_at, created_by, customer_id, customer_name, customer_phone, estimate_number, estimate_type, grand_total, id, insurer_name, labor_hours, labor_total, line_items, materials_total, mechanical_labor_rate, mileage, notes, organization_id, other_charges, paint_labor_rate, parent_estimate_id, parts_total, status, tax_total, updated_at, vehicle_id, vehicle_make, vehicle_model, vehicle_trim, vehicle_year, version_number, vin) on table public.collision_estimates to authenticated;
grant UPDATE (body_labor_rate, claim_number, created_at, created_by, customer_id, customer_name, customer_phone, estimate_number, estimate_type, grand_total, id, insurer_name, labor_hours, labor_total, line_items, materials_total, mechanical_labor_rate, mileage, notes, organization_id, other_charges, paint_labor_rate, parent_estimate_id, parts_total, status, tax_total, updated_at, vehicle_id, vehicle_make, vehicle_model, vehicle_trim, vehicle_year, version_number, vin) on table public.collision_estimates to authenticated;
grant INSERT (body_labor_rate, claim_number, created_at, created_by, customer_id, customer_name, customer_phone, estimate_number, estimate_type, grand_total, id, insurer_name, labor_hours, labor_total, line_items, materials_total, mechanical_labor_rate, mileage, notes, organization_id, other_charges, paint_labor_rate, parent_estimate_id, parts_total, status, tax_total, updated_at, vehicle_id, vehicle_make, vehicle_model, vehicle_trim, vehicle_year, version_number, vin) on table public.collision_estimates to postgres with grant option;
grant REFERENCES (body_labor_rate, claim_number, created_at, created_by, customer_id, customer_name, customer_phone, estimate_number, estimate_type, grand_total, id, insurer_name, labor_hours, labor_total, line_items, materials_total, mechanical_labor_rate, mileage, notes, organization_id, other_charges, paint_labor_rate, parent_estimate_id, parts_total, status, tax_total, updated_at, vehicle_id, vehicle_make, vehicle_model, vehicle_trim, vehicle_year, version_number, vin) on table public.collision_estimates to postgres with grant option;
grant SELECT (body_labor_rate, claim_number, created_at, created_by, customer_id, customer_name, customer_phone, estimate_number, estimate_type, grand_total, id, insurer_name, labor_hours, labor_total, line_items, materials_total, mechanical_labor_rate, mileage, notes, organization_id, other_charges, paint_labor_rate, parent_estimate_id, parts_total, status, tax_total, updated_at, vehicle_id, vehicle_make, vehicle_model, vehicle_trim, vehicle_year, version_number, vin) on table public.collision_estimates to postgres with grant option;
grant UPDATE (body_labor_rate, claim_number, created_at, created_by, customer_id, customer_name, customer_phone, estimate_number, estimate_type, grand_total, id, insurer_name, labor_hours, labor_total, line_items, materials_total, mechanical_labor_rate, mileage, notes, organization_id, other_charges, paint_labor_rate, parent_estimate_id, parts_total, status, tax_total, updated_at, vehicle_id, vehicle_make, vehicle_model, vehicle_trim, vehicle_year, version_number, vin) on table public.collision_estimates to postgres with grant option;
grant INSERT (body_labor_rate, claim_number, created_at, created_by, customer_id, customer_name, customer_phone, estimate_number, estimate_type, grand_total, id, insurer_name, labor_hours, labor_total, line_items, materials_total, mechanical_labor_rate, mileage, notes, organization_id, other_charges, paint_labor_rate, parent_estimate_id, parts_total, status, tax_total, updated_at, vehicle_id, vehicle_make, vehicle_model, vehicle_trim, vehicle_year, version_number, vin) on table public.collision_estimates to service_role;
grant REFERENCES (body_labor_rate, claim_number, created_at, created_by, customer_id, customer_name, customer_phone, estimate_number, estimate_type, grand_total, id, insurer_name, labor_hours, labor_total, line_items, materials_total, mechanical_labor_rate, mileage, notes, organization_id, other_charges, paint_labor_rate, parent_estimate_id, parts_total, status, tax_total, updated_at, vehicle_id, vehicle_make, vehicle_model, vehicle_trim, vehicle_year, version_number, vin) on table public.collision_estimates to service_role;
grant SELECT (body_labor_rate, claim_number, created_at, created_by, customer_id, customer_name, customer_phone, estimate_number, estimate_type, grand_total, id, insurer_name, labor_hours, labor_total, line_items, materials_total, mechanical_labor_rate, mileage, notes, organization_id, other_charges, paint_labor_rate, parent_estimate_id, parts_total, status, tax_total, updated_at, vehicle_id, vehicle_make, vehicle_model, vehicle_trim, vehicle_year, version_number, vin) on table public.collision_estimates to service_role;
grant UPDATE (body_labor_rate, claim_number, created_at, created_by, customer_id, customer_name, customer_phone, estimate_number, estimate_type, grand_total, id, insurer_name, labor_hours, labor_total, line_items, materials_total, mechanical_labor_rate, mileage, notes, organization_id, other_charges, paint_labor_rate, parent_estimate_id, parts_total, status, tax_total, updated_at, vehicle_id, vehicle_make, vehicle_model, vehicle_trim, vehicle_year, version_number, vin) on table public.collision_estimates to service_role;
grant INSERT (created_at, customer_id, granted_at, granted_by, id, is_active, organization_id, user_id) on table public.customer_portal_access to authenticated;
grant SELECT (created_at, customer_id, granted_at, granted_by, id, is_active, organization_id, user_id) on table public.customer_portal_access to authenticated;
grant UPDATE (created_at, customer_id, granted_at, granted_by, id, is_active, organization_id, user_id) on table public.customer_portal_access to authenticated;
grant INSERT (created_at, customer_id, granted_at, granted_by, id, is_active, organization_id, user_id) on table public.customer_portal_access to postgres with grant option;
grant REFERENCES (created_at, customer_id, granted_at, granted_by, id, is_active, organization_id, user_id) on table public.customer_portal_access to postgres with grant option;
grant SELECT (created_at, customer_id, granted_at, granted_by, id, is_active, organization_id, user_id) on table public.customer_portal_access to postgres with grant option;
grant UPDATE (created_at, customer_id, granted_at, granted_by, id, is_active, organization_id, user_id) on table public.customer_portal_access to postgres with grant option;
grant INSERT (created_at, customer_id, granted_at, granted_by, id, is_active, organization_id, user_id) on table public.customer_portal_access to service_role;
grant REFERENCES (created_at, customer_id, granted_at, granted_by, id, is_active, organization_id, user_id) on table public.customer_portal_access to service_role;
grant SELECT (created_at, customer_id, granted_at, granted_by, id, is_active, organization_id, user_id) on table public.customer_portal_access to service_role;
grant UPDATE (created_at, customer_id, granted_at, granted_by, id, is_active, organization_id, user_id) on table public.customer_portal_access to service_role;
grant INSERT (action_type, business_response, created_at, created_by, customer_id, estimate_id, id, message, organization_id, preferred_at, responded_at, responded_by, status, updated_at, vehicle_id) on table public.customer_portal_actions to authenticated;
grant SELECT (action_type, business_response, created_at, created_by, customer_id, estimate_id, id, message, organization_id, preferred_at, responded_at, responded_by, status, updated_at, vehicle_id) on table public.customer_portal_actions to authenticated;
grant UPDATE (action_type, business_response, created_at, created_by, customer_id, estimate_id, id, message, organization_id, preferred_at, responded_at, responded_by, status, updated_at, vehicle_id) on table public.customer_portal_actions to authenticated;
grant INSERT (action_type, business_response, created_at, created_by, customer_id, estimate_id, id, message, organization_id, preferred_at, responded_at, responded_by, status, updated_at, vehicle_id) on table public.customer_portal_actions to postgres with grant option;
grant REFERENCES (action_type, business_response, created_at, created_by, customer_id, estimate_id, id, message, organization_id, preferred_at, responded_at, responded_by, status, updated_at, vehicle_id) on table public.customer_portal_actions to postgres with grant option;
grant SELECT (action_type, business_response, created_at, created_by, customer_id, estimate_id, id, message, organization_id, preferred_at, responded_at, responded_by, status, updated_at, vehicle_id) on table public.customer_portal_actions to postgres with grant option;
grant UPDATE (action_type, business_response, created_at, created_by, customer_id, estimate_id, id, message, organization_id, preferred_at, responded_at, responded_by, status, updated_at, vehicle_id) on table public.customer_portal_actions to postgres with grant option;
grant INSERT (action_type, business_response, created_at, created_by, customer_id, estimate_id, id, message, organization_id, preferred_at, responded_at, responded_by, status, updated_at, vehicle_id) on table public.customer_portal_actions to service_role;
grant REFERENCES (action_type, business_response, created_at, created_by, customer_id, estimate_id, id, message, organization_id, preferred_at, responded_at, responded_by, status, updated_at, vehicle_id) on table public.customer_portal_actions to service_role;
grant SELECT (action_type, business_response, created_at, created_by, customer_id, estimate_id, id, message, organization_id, preferred_at, responded_at, responded_by, status, updated_at, vehicle_id) on table public.customer_portal_actions to service_role;
grant UPDATE (action_type, business_response, created_at, created_by, customer_id, estimate_id, id, message, organization_id, preferred_at, responded_at, responded_by, status, updated_at, vehicle_id) on table public.customer_portal_actions to service_role;
grant SELECT (created_at, customer_id, estimate_number, grand_total, id, labor_total, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, vehicle_id) on table public.customer_portal_estimates to authenticated;
grant INSERT (created_at, customer_id, estimate_number, grand_total, id, labor_total, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, vehicle_id) on table public.customer_portal_estimates to postgres with grant option;
grant REFERENCES (created_at, customer_id, estimate_number, grand_total, id, labor_total, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, vehicle_id) on table public.customer_portal_estimates to postgres with grant option;
grant SELECT (created_at, customer_id, estimate_number, grand_total, id, labor_total, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, vehicle_id) on table public.customer_portal_estimates to postgres with grant option;
grant UPDATE (created_at, customer_id, estimate_number, grand_total, id, labor_total, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, vehicle_id) on table public.customer_portal_estimates to postgres with grant option;
grant INSERT (created_at, customer_id, estimate_number, grand_total, id, labor_total, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, vehicle_id) on table public.customer_portal_estimates to service_role;
grant REFERENCES (created_at, customer_id, estimate_number, grand_total, id, labor_total, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, vehicle_id) on table public.customer_portal_estimates to service_role;
grant SELECT (created_at, customer_id, estimate_number, grand_total, id, labor_total, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, vehicle_id) on table public.customer_portal_estimates to service_role;
grant UPDATE (created_at, customer_id, estimate_number, grand_total, id, labor_total, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, vehicle_id) on table public.customer_portal_estimates to service_role;
grant SELECT (customer_id, description, document_number, document_status, due_date, id, issue_date, organization_id, rental_contract_id, repair_order_id, total_amount, vehicle_id) on table public.customer_portal_invoices to authenticated;
grant INSERT (customer_id, description, document_number, document_status, due_date, id, issue_date, organization_id, rental_contract_id, repair_order_id, total_amount, vehicle_id) on table public.customer_portal_invoices to postgres with grant option;
grant REFERENCES (customer_id, description, document_number, document_status, due_date, id, issue_date, organization_id, rental_contract_id, repair_order_id, total_amount, vehicle_id) on table public.customer_portal_invoices to postgres with grant option;
grant SELECT (customer_id, description, document_number, document_status, due_date, id, issue_date, organization_id, rental_contract_id, repair_order_id, total_amount, vehicle_id) on table public.customer_portal_invoices to postgres with grant option;
grant UPDATE (customer_id, description, document_number, document_status, due_date, id, issue_date, organization_id, rental_contract_id, repair_order_id, total_amount, vehicle_id) on table public.customer_portal_invoices to postgres with grant option;
grant INSERT (customer_id, description, document_number, document_status, due_date, id, issue_date, organization_id, rental_contract_id, repair_order_id, total_amount, vehicle_id) on table public.customer_portal_invoices to service_role;
grant REFERENCES (customer_id, description, document_number, document_status, due_date, id, issue_date, organization_id, rental_contract_id, repair_order_id, total_amount, vehicle_id) on table public.customer_portal_invoices to service_role;
grant SELECT (customer_id, description, document_number, document_status, due_date, id, issue_date, organization_id, rental_contract_id, repair_order_id, total_amount, vehicle_id) on table public.customer_portal_invoices to service_role;
grant UPDATE (customer_id, description, document_number, document_status, due_date, id, issue_date, organization_id, rental_contract_id, repair_order_id, total_amount, vehicle_id) on table public.customer_portal_invoices to service_role;
grant SELECT (amount, checkout_url, currency, document_id, expires_at, id, organization_id, status) on table public.customer_portal_payment_links to authenticated;
grant INSERT (amount, checkout_url, currency, document_id, expires_at, id, organization_id, status) on table public.customer_portal_payment_links to postgres with grant option;
grant REFERENCES (amount, checkout_url, currency, document_id, expires_at, id, organization_id, status) on table public.customer_portal_payment_links to postgres with grant option;
grant SELECT (amount, checkout_url, currency, document_id, expires_at, id, organization_id, status) on table public.customer_portal_payment_links to postgres with grant option;
grant UPDATE (amount, checkout_url, currency, document_id, expires_at, id, organization_id, status) on table public.customer_portal_payment_links to postgres with grant option;
grant INSERT (amount, checkout_url, currency, document_id, expires_at, id, organization_id, status) on table public.customer_portal_payment_links to service_role;
grant REFERENCES (amount, checkout_url, currency, document_id, expires_at, id, organization_id, status) on table public.customer_portal_payment_links to service_role;
grant SELECT (amount, checkout_url, currency, document_id, expires_at, id, organization_id, status) on table public.customer_portal_payment_links to service_role;
grant UPDATE (amount, checkout_url, currency, document_id, expires_at, id, organization_id, status) on table public.customer_portal_payment_links to service_role;
grant SELECT (amount, document_id, id, organization_id, payment_date, payment_method, reference_number) on table public.customer_portal_payments to authenticated;
grant INSERT (amount, document_id, id, organization_id, payment_date, payment_method, reference_number) on table public.customer_portal_payments to postgres with grant option;
grant REFERENCES (amount, document_id, id, organization_id, payment_date, payment_method, reference_number) on table public.customer_portal_payments to postgres with grant option;
grant SELECT (amount, document_id, id, organization_id, payment_date, payment_method, reference_number) on table public.customer_portal_payments to postgres with grant option;
grant UPDATE (amount, document_id, id, organization_id, payment_date, payment_method, reference_number) on table public.customer_portal_payments to postgres with grant option;
grant INSERT (amount, document_id, id, organization_id, payment_date, payment_method, reference_number) on table public.customer_portal_payments to service_role;
grant REFERENCES (amount, document_id, id, organization_id, payment_date, payment_method, reference_number) on table public.customer_portal_payments to service_role;
grant SELECT (amount, document_id, id, organization_id, payment_date, payment_method, reference_number) on table public.customer_portal_payments to service_role;
grant UPDATE (amount, document_id, id, organization_id, payment_date, payment_method, reference_number) on table public.customer_portal_payments to service_role;
grant SELECT (customer_id, display_name, email, organization_id, phone) on table public.customer_portal_profile to authenticated;
grant INSERT (customer_id, display_name, email, organization_id, phone) on table public.customer_portal_profile to postgres with grant option;
grant REFERENCES (customer_id, display_name, email, organization_id, phone) on table public.customer_portal_profile to postgres with grant option;
grant SELECT (customer_id, display_name, email, organization_id, phone) on table public.customer_portal_profile to postgres with grant option;
grant UPDATE (customer_id, display_name, email, organization_id, phone) on table public.customer_portal_profile to postgres with grant option;
grant INSERT (customer_id, display_name, email, organization_id, phone) on table public.customer_portal_profile to service_role;
grant REFERENCES (customer_id, display_name, email, organization_id, phone) on table public.customer_portal_profile to service_role;
grant SELECT (customer_id, display_name, email, organization_id, phone) on table public.customer_portal_profile to service_role;
grant UPDATE (customer_id, display_name, email, organization_id, phone) on table public.customer_portal_profile to service_role;
grant SELECT (customer_id, daily_rate, deposit_amount, due_at, id, organization_id, returned_at, start_at, status, total_amount, vehicle_id) on table public.customer_portal_rentals to authenticated;
grant INSERT (customer_id, daily_rate, deposit_amount, due_at, id, organization_id, returned_at, start_at, status, total_amount, vehicle_id) on table public.customer_portal_rentals to postgres with grant option;
grant REFERENCES (customer_id, daily_rate, deposit_amount, due_at, id, organization_id, returned_at, start_at, status, total_amount, vehicle_id) on table public.customer_portal_rentals to postgres with grant option;
grant SELECT (customer_id, daily_rate, deposit_amount, due_at, id, organization_id, returned_at, start_at, status, total_amount, vehicle_id) on table public.customer_portal_rentals to postgres with grant option;
grant UPDATE (customer_id, daily_rate, deposit_amount, due_at, id, organization_id, returned_at, start_at, status, total_amount, vehicle_id) on table public.customer_portal_rentals to postgres with grant option;
grant INSERT (customer_id, daily_rate, deposit_amount, due_at, id, organization_id, returned_at, start_at, status, total_amount, vehicle_id) on table public.customer_portal_rentals to service_role;
grant REFERENCES (customer_id, daily_rate, deposit_amount, due_at, id, organization_id, returned_at, start_at, status, total_amount, vehicle_id) on table public.customer_portal_rentals to service_role;
grant SELECT (customer_id, daily_rate, deposit_amount, due_at, id, organization_id, returned_at, start_at, status, total_amount, vehicle_id) on table public.customer_portal_rentals to service_role;
grant UPDATE (customer_id, daily_rate, deposit_amount, due_at, id, organization_id, returned_at, start_at, status, total_amount, vehicle_id) on table public.customer_portal_rentals to service_role;
grant SELECT (completed_at, customer_id, id, opened_at, organization_id, repair_order_number, status, vehicle_id) on table public.customer_portal_repairs to authenticated;
grant INSERT (completed_at, customer_id, id, opened_at, organization_id, repair_order_number, status, vehicle_id) on table public.customer_portal_repairs to postgres with grant option;
grant REFERENCES (completed_at, customer_id, id, opened_at, organization_id, repair_order_number, status, vehicle_id) on table public.customer_portal_repairs to postgres with grant option;
grant SELECT (completed_at, customer_id, id, opened_at, organization_id, repair_order_number, status, vehicle_id) on table public.customer_portal_repairs to postgres with grant option;
grant UPDATE (completed_at, customer_id, id, opened_at, organization_id, repair_order_number, status, vehicle_id) on table public.customer_portal_repairs to postgres with grant option;
grant INSERT (completed_at, customer_id, id, opened_at, organization_id, repair_order_number, status, vehicle_id) on table public.customer_portal_repairs to service_role;
grant REFERENCES (completed_at, customer_id, id, opened_at, organization_id, repair_order_number, status, vehicle_id) on table public.customer_portal_repairs to service_role;
grant SELECT (completed_at, customer_id, id, opened_at, organization_id, repair_order_number, status, vehicle_id) on table public.customer_portal_repairs to service_role;
grant UPDATE (completed_at, customer_id, id, opened_at, organization_id, repair_order_number, status, vehicle_id) on table public.customer_portal_repairs to service_role;
grant SELECT (action_type, business_response, created_at, customer_id, estimate_id, id, message, organization_id, preferred_at, status, vehicle_id) on table public.customer_portal_requests to authenticated;
grant INSERT (action_type, business_response, created_at, customer_id, estimate_id, id, message, organization_id, preferred_at, status, vehicle_id) on table public.customer_portal_requests to postgres with grant option;
grant REFERENCES (action_type, business_response, created_at, customer_id, estimate_id, id, message, organization_id, preferred_at, status, vehicle_id) on table public.customer_portal_requests to postgres with grant option;
grant SELECT (action_type, business_response, created_at, customer_id, estimate_id, id, message, organization_id, preferred_at, status, vehicle_id) on table public.customer_portal_requests to postgres with grant option;
grant UPDATE (action_type, business_response, created_at, customer_id, estimate_id, id, message, organization_id, preferred_at, status, vehicle_id) on table public.customer_portal_requests to postgres with grant option;
grant INSERT (action_type, business_response, created_at, customer_id, estimate_id, id, message, organization_id, preferred_at, status, vehicle_id) on table public.customer_portal_requests to service_role;
grant REFERENCES (action_type, business_response, created_at, customer_id, estimate_id, id, message, organization_id, preferred_at, status, vehicle_id) on table public.customer_portal_requests to service_role;
grant SELECT (action_type, business_response, created_at, customer_id, estimate_id, id, message, organization_id, preferred_at, status, vehicle_id) on table public.customer_portal_requests to service_role;
grant UPDATE (action_type, business_response, created_at, customer_id, estimate_id, id, message, organization_id, preferred_at, status, vehicle_id) on table public.customer_portal_requests to service_role;
grant SELECT (customer_id, id, make, mileage, model, organization_id, status, vin, year) on table public.customer_portal_vehicles to authenticated;
grant INSERT (customer_id, id, make, mileage, model, organization_id, status, vin, year) on table public.customer_portal_vehicles to postgres with grant option;
grant REFERENCES (customer_id, id, make, mileage, model, organization_id, status, vin, year) on table public.customer_portal_vehicles to postgres with grant option;
grant SELECT (customer_id, id, make, mileage, model, organization_id, status, vin, year) on table public.customer_portal_vehicles to postgres with grant option;
grant UPDATE (customer_id, id, make, mileage, model, organization_id, status, vin, year) on table public.customer_portal_vehicles to postgres with grant option;
grant INSERT (customer_id, id, make, mileage, model, organization_id, status, vin, year) on table public.customer_portal_vehicles to service_role;
grant REFERENCES (customer_id, id, make, mileage, model, organization_id, status, vin, year) on table public.customer_portal_vehicles to service_role;
grant SELECT (customer_id, id, make, mileage, model, organization_id, status, vin, year) on table public.customer_portal_vehicles to service_role;
grant UPDATE (customer_id, id, make, mileage, model, organization_id, status, vin, year) on table public.customer_portal_vehicles to service_role;
grant INSERT (alternate_phone, city, company_name, created_at, created_by, customer_type, display_name, email, first_name, id, last_name, notes, organization_id, phone, postal_code, preferred_contact_method, state, status, street_address, updated_at) on table public.customers to anon;
grant REFERENCES (alternate_phone, city, company_name, created_at, created_by, customer_type, display_name, email, first_name, id, last_name, notes, organization_id, phone, postal_code, preferred_contact_method, state, status, street_address, updated_at) on table public.customers to anon;
grant SELECT (alternate_phone, city, company_name, created_at, created_by, customer_type, display_name, email, first_name, id, last_name, notes, organization_id, phone, postal_code, preferred_contact_method, state, status, street_address, updated_at) on table public.customers to anon;
grant UPDATE (alternate_phone, city, company_name, created_at, created_by, customer_type, display_name, email, first_name, id, last_name, notes, organization_id, phone, postal_code, preferred_contact_method, state, status, street_address, updated_at) on table public.customers to anon;
grant INSERT (alternate_phone, city, company_name, created_at, created_by, customer_type, display_name, email, first_name, id, last_name, notes, organization_id, phone, postal_code, preferred_contact_method, state, status, street_address, updated_at) on table public.customers to authenticated;
grant REFERENCES (alternate_phone, city, company_name, created_at, created_by, customer_type, display_name, email, first_name, id, last_name, notes, organization_id, phone, postal_code, preferred_contact_method, state, status, street_address, updated_at) on table public.customers to authenticated;
grant SELECT (alternate_phone, city, company_name, created_at, created_by, customer_type, display_name, email, first_name, id, last_name, notes, organization_id, phone, postal_code, preferred_contact_method, state, status, street_address, updated_at) on table public.customers to authenticated;
grant UPDATE (alternate_phone, city, company_name, created_at, created_by, customer_type, display_name, email, first_name, id, last_name, notes, organization_id, phone, postal_code, preferred_contact_method, state, status, street_address, updated_at) on table public.customers to authenticated;
grant INSERT (alternate_phone, city, company_name, created_at, created_by, customer_type, display_name, email, first_name, id, last_name, notes, organization_id, phone, postal_code, preferred_contact_method, state, status, street_address, updated_at) on table public.customers to postgres with grant option;
grant REFERENCES (alternate_phone, city, company_name, created_at, created_by, customer_type, display_name, email, first_name, id, last_name, notes, organization_id, phone, postal_code, preferred_contact_method, state, status, street_address, updated_at) on table public.customers to postgres with grant option;
grant SELECT (alternate_phone, city, company_name, created_at, created_by, customer_type, display_name, email, first_name, id, last_name, notes, organization_id, phone, postal_code, preferred_contact_method, state, status, street_address, updated_at) on table public.customers to postgres with grant option;
grant UPDATE (alternate_phone, city, company_name, created_at, created_by, customer_type, display_name, email, first_name, id, last_name, notes, organization_id, phone, postal_code, preferred_contact_method, state, status, street_address, updated_at) on table public.customers to postgres with grant option;
grant INSERT (alternate_phone, city, company_name, created_at, created_by, customer_type, display_name, email, first_name, id, last_name, notes, organization_id, phone, postal_code, preferred_contact_method, state, status, street_address, updated_at) on table public.customers to service_role;
grant REFERENCES (alternate_phone, city, company_name, created_at, created_by, customer_type, display_name, email, first_name, id, last_name, notes, organization_id, phone, postal_code, preferred_contact_method, state, status, street_address, updated_at) on table public.customers to service_role;
grant SELECT (alternate_phone, city, company_name, created_at, created_by, customer_type, display_name, email, first_name, id, last_name, notes, organization_id, phone, postal_code, preferred_contact_method, state, status, street_address, updated_at) on table public.customers to service_role;
grant UPDATE (alternate_phone, city, company_name, created_at, created_by, customer_type, display_name, email, first_name, id, last_name, notes, organization_id, phone, postal_code, preferred_contact_method, state, status, street_address, updated_at) on table public.customers to service_role;
grant REFERENCES (break_type, created_at, ended_at, id, organization_id, started_at, time_entry_id) on table public.employee_time_breaks to anon;
grant SELECT (break_type, created_at, ended_at, id, organization_id, started_at, time_entry_id) on table public.employee_time_breaks to anon;
grant INSERT (break_type, organization_id, time_entry_id) on table public.employee_time_breaks to authenticated;
grant REFERENCES (break_type, created_at, ended_at, id, organization_id, started_at, time_entry_id) on table public.employee_time_breaks to authenticated;
grant SELECT (break_type, created_at, ended_at, id, organization_id, started_at, time_entry_id) on table public.employee_time_breaks to authenticated;
grant UPDATE (ended_at) on table public.employee_time_breaks to authenticated;
grant INSERT (break_type, created_at, ended_at, id, organization_id, started_at, time_entry_id) on table public.employee_time_breaks to postgres with grant option;
grant REFERENCES (break_type, created_at, ended_at, id, organization_id, started_at, time_entry_id) on table public.employee_time_breaks to postgres with grant option;
grant SELECT (break_type, created_at, ended_at, id, organization_id, started_at, time_entry_id) on table public.employee_time_breaks to postgres with grant option;
grant UPDATE (break_type, created_at, ended_at, id, organization_id, started_at, time_entry_id) on table public.employee_time_breaks to postgres with grant option;
grant INSERT (break_type, created_at, ended_at, id, organization_id, started_at, time_entry_id) on table public.employee_time_breaks to service_role;
grant REFERENCES (break_type, created_at, ended_at, id, organization_id, started_at, time_entry_id) on table public.employee_time_breaks to service_role;
grant SELECT (break_type, created_at, ended_at, id, organization_id, started_at, time_entry_id) on table public.employee_time_breaks to service_role;
grant UPDATE (break_type, created_at, ended_at, id, organization_id, started_at, time_entry_id) on table public.employee_time_breaks to service_role;
grant REFERENCES (branch_id, clocked_in_at, clocked_out_at, created_at, department, id, organization_id, updated_at, user_id) on table public.employee_time_entries to anon;
grant SELECT (branch_id, clocked_in_at, clocked_out_at, created_at, department, id, organization_id, updated_at, user_id) on table public.employee_time_entries to anon;
grant INSERT (branch_id, department, organization_id, user_id) on table public.employee_time_entries to authenticated;
grant REFERENCES (branch_id, clocked_in_at, clocked_out_at, created_at, department, id, organization_id, updated_at, user_id) on table public.employee_time_entries to authenticated;
grant SELECT (branch_id, clocked_in_at, clocked_out_at, created_at, department, id, organization_id, updated_at, user_id) on table public.employee_time_entries to authenticated;
grant UPDATE (clocked_in_at, clocked_out_at) on table public.employee_time_entries to authenticated;
grant INSERT (branch_id, clocked_in_at, clocked_out_at, created_at, department, id, organization_id, updated_at, user_id) on table public.employee_time_entries to postgres with grant option;
grant REFERENCES (branch_id, clocked_in_at, clocked_out_at, created_at, department, id, organization_id, updated_at, user_id) on table public.employee_time_entries to postgres with grant option;
grant SELECT (branch_id, clocked_in_at, clocked_out_at, created_at, department, id, organization_id, updated_at, user_id) on table public.employee_time_entries to postgres with grant option;
grant UPDATE (branch_id, clocked_in_at, clocked_out_at, created_at, department, id, organization_id, updated_at, user_id) on table public.employee_time_entries to postgres with grant option;
grant INSERT (branch_id, clocked_in_at, clocked_out_at, created_at, department, id, organization_id, updated_at, user_id) on table public.employee_time_entries to service_role;
grant REFERENCES (branch_id, clocked_in_at, clocked_out_at, created_at, department, id, organization_id, updated_at, user_id) on table public.employee_time_entries to service_role;
grant SELECT (branch_id, clocked_in_at, clocked_out_at, created_at, department, id, organization_id, updated_at, user_id) on table public.employee_time_entries to service_role;
grant UPDATE (branch_id, clocked_in_at, clocked_out_at, created_at, department, id, organization_id, updated_at, user_id) on table public.employee_time_entries to service_role;
grant REFERENCES (action, actor_user_id, after_data, before_data, created_at, id, organization_id, reason, time_entry_id) on table public.employee_time_entry_audit to anon;
grant SELECT (action, actor_user_id, after_data, before_data, created_at, id, organization_id, reason, time_entry_id) on table public.employee_time_entry_audit to anon;
grant REFERENCES (action, actor_user_id, after_data, before_data, created_at, id, organization_id, reason, time_entry_id) on table public.employee_time_entry_audit to authenticated;
grant SELECT (action, actor_user_id, after_data, before_data, created_at, id, organization_id, reason, time_entry_id) on table public.employee_time_entry_audit to authenticated;
grant INSERT (action, actor_user_id, after_data, before_data, created_at, id, organization_id, reason, time_entry_id) on table public.employee_time_entry_audit to postgres with grant option;
grant REFERENCES (action, actor_user_id, after_data, before_data, created_at, id, organization_id, reason, time_entry_id) on table public.employee_time_entry_audit to postgres with grant option;
grant SELECT (action, actor_user_id, after_data, before_data, created_at, id, organization_id, reason, time_entry_id) on table public.employee_time_entry_audit to postgres with grant option;
grant UPDATE (action, actor_user_id, after_data, before_data, created_at, id, organization_id, reason, time_entry_id) on table public.employee_time_entry_audit to postgres with grant option;
grant INSERT (action, actor_user_id, after_data, before_data, created_at, id, organization_id, reason, time_entry_id) on table public.employee_time_entry_audit to service_role;
grant REFERENCES (action, actor_user_id, after_data, before_data, created_at, id, organization_id, reason, time_entry_id) on table public.employee_time_entry_audit to service_role;
grant SELECT (action, actor_user_id, after_data, before_data, created_at, id, organization_id, reason, time_entry_id) on table public.employee_time_entry_audit to service_role;
grant UPDATE (action, actor_user_id, after_data, before_data, created_at, id, organization_id, reason, time_entry_id) on table public.employee_time_entry_audit to service_role;
grant INSERT (amount, branch_id, category, counterparty, created_at, created_by, currency, department, description, direction, id, notes, organization_id, payment_method, reference_number, rental_contract_id, repair_order_id, status, tow_job_id, transaction_date, updated_at, vehicle_id) on table public.financial_transactions to anon;
grant REFERENCES (amount, branch_id, category, counterparty, created_at, created_by, currency, department, description, direction, id, notes, organization_id, payment_method, reference_number, rental_contract_id, repair_order_id, status, tow_job_id, transaction_date, updated_at, vehicle_id) on table public.financial_transactions to anon;
grant SELECT (amount, branch_id, category, counterparty, created_at, created_by, currency, department, description, direction, id, notes, organization_id, payment_method, reference_number, rental_contract_id, repair_order_id, status, tow_job_id, transaction_date, updated_at, vehicle_id) on table public.financial_transactions to anon;
grant UPDATE (amount, branch_id, category, counterparty, created_at, created_by, currency, department, description, direction, id, notes, organization_id, payment_method, reference_number, rental_contract_id, repair_order_id, status, tow_job_id, transaction_date, updated_at, vehicle_id) on table public.financial_transactions to anon;
grant INSERT (amount, branch_id, category, counterparty, created_at, created_by, currency, department, description, direction, id, notes, organization_id, payment_method, reference_number, rental_contract_id, repair_order_id, status, tow_job_id, transaction_date, updated_at, vehicle_id) on table public.financial_transactions to authenticated;
grant REFERENCES (amount, branch_id, category, counterparty, created_at, created_by, currency, department, description, direction, id, notes, organization_id, payment_method, reference_number, rental_contract_id, repair_order_id, status, tow_job_id, transaction_date, updated_at, vehicle_id) on table public.financial_transactions to authenticated;
grant SELECT (amount, branch_id, category, counterparty, created_at, created_by, currency, department, description, direction, id, notes, organization_id, payment_method, reference_number, rental_contract_id, repair_order_id, status, tow_job_id, transaction_date, updated_at, vehicle_id) on table public.financial_transactions to authenticated;
grant UPDATE (amount, branch_id, category, counterparty, created_at, created_by, currency, department, description, direction, id, notes, organization_id, payment_method, reference_number, rental_contract_id, repair_order_id, status, tow_job_id, transaction_date, updated_at, vehicle_id) on table public.financial_transactions to authenticated;
grant INSERT (amount, branch_id, category, counterparty, created_at, created_by, currency, department, description, direction, id, notes, organization_id, payment_method, reference_number, rental_contract_id, repair_order_id, status, tow_job_id, transaction_date, updated_at, vehicle_id) on table public.financial_transactions to postgres with grant option;
grant REFERENCES (amount, branch_id, category, counterparty, created_at, created_by, currency, department, description, direction, id, notes, organization_id, payment_method, reference_number, rental_contract_id, repair_order_id, status, tow_job_id, transaction_date, updated_at, vehicle_id) on table public.financial_transactions to postgres with grant option;
grant SELECT (amount, branch_id, category, counterparty, created_at, created_by, currency, department, description, direction, id, notes, organization_id, payment_method, reference_number, rental_contract_id, repair_order_id, status, tow_job_id, transaction_date, updated_at, vehicle_id) on table public.financial_transactions to postgres with grant option;
grant UPDATE (amount, branch_id, category, counterparty, created_at, created_by, currency, department, description, direction, id, notes, organization_id, payment_method, reference_number, rental_contract_id, repair_order_id, status, tow_job_id, transaction_date, updated_at, vehicle_id) on table public.financial_transactions to postgres with grant option;
grant INSERT (amount, branch_id, category, counterparty, created_at, created_by, currency, department, description, direction, id, notes, organization_id, payment_method, reference_number, rental_contract_id, repair_order_id, status, tow_job_id, transaction_date, updated_at, vehicle_id) on table public.financial_transactions to service_role;
grant REFERENCES (amount, branch_id, category, counterparty, created_at, created_by, currency, department, description, direction, id, notes, organization_id, payment_method, reference_number, rental_contract_id, repair_order_id, status, tow_job_id, transaction_date, updated_at, vehicle_id) on table public.financial_transactions to service_role;
grant SELECT (amount, branch_id, category, counterparty, created_at, created_by, currency, department, description, direction, id, notes, organization_id, payment_method, reference_number, rental_contract_id, repair_order_id, status, tow_job_id, transaction_date, updated_at, vehicle_id) on table public.financial_transactions to service_role;
grant UPDATE (amount, branch_id, category, counterparty, created_at, created_by, currency, department, description, direction, id, notes, organization_id, payment_method, reference_number, rental_contract_id, repair_order_id, status, tow_job_id, transaction_date, updated_at, vehicle_id) on table public.financial_transactions to service_role;
grant INSERT (assigned_to, created_at, created_by, department, description, frequency, id, is_active, last_generated_at, next_run_at, organization_id, priority, title, updated_at) on table public.follow_up_schedules to anon;
grant REFERENCES (assigned_to, created_at, created_by, department, description, frequency, id, is_active, last_generated_at, next_run_at, organization_id, priority, title, updated_at) on table public.follow_up_schedules to anon;
grant SELECT (assigned_to, created_at, created_by, department, description, frequency, id, is_active, last_generated_at, next_run_at, organization_id, priority, title, updated_at) on table public.follow_up_schedules to anon;
grant UPDATE (assigned_to, created_at, created_by, department, description, frequency, id, is_active, last_generated_at, next_run_at, organization_id, priority, title, updated_at) on table public.follow_up_schedules to anon;
grant INSERT (assigned_to, created_at, created_by, department, description, frequency, id, is_active, last_generated_at, next_run_at, organization_id, priority, title, updated_at) on table public.follow_up_schedules to authenticated;
grant REFERENCES (assigned_to, created_at, created_by, department, description, frequency, id, is_active, last_generated_at, next_run_at, organization_id, priority, title, updated_at) on table public.follow_up_schedules to authenticated;
grant SELECT (assigned_to, created_at, created_by, department, description, frequency, id, is_active, last_generated_at, next_run_at, organization_id, priority, title, updated_at) on table public.follow_up_schedules to authenticated;
grant UPDATE (assigned_to, created_at, created_by, department, description, frequency, id, is_active, last_generated_at, next_run_at, organization_id, priority, title, updated_at) on table public.follow_up_schedules to authenticated;
grant INSERT (assigned_to, created_at, created_by, department, description, frequency, id, is_active, last_generated_at, next_run_at, organization_id, priority, title, updated_at) on table public.follow_up_schedules to postgres with grant option;
grant REFERENCES (assigned_to, created_at, created_by, department, description, frequency, id, is_active, last_generated_at, next_run_at, organization_id, priority, title, updated_at) on table public.follow_up_schedules to postgres with grant option;
grant SELECT (assigned_to, created_at, created_by, department, description, frequency, id, is_active, last_generated_at, next_run_at, organization_id, priority, title, updated_at) on table public.follow_up_schedules to postgres with grant option;
grant UPDATE (assigned_to, created_at, created_by, department, description, frequency, id, is_active, last_generated_at, next_run_at, organization_id, priority, title, updated_at) on table public.follow_up_schedules to postgres with grant option;
grant INSERT (assigned_to, created_at, created_by, department, description, frequency, id, is_active, last_generated_at, next_run_at, organization_id, priority, title, updated_at) on table public.follow_up_schedules to service_role;
grant REFERENCES (assigned_to, created_at, created_by, department, description, frequency, id, is_active, last_generated_at, next_run_at, organization_id, priority, title, updated_at) on table public.follow_up_schedules to service_role;
grant SELECT (assigned_to, created_at, created_by, department, description, frequency, id, is_active, last_generated_at, next_run_at, organization_id, priority, title, updated_at) on table public.follow_up_schedules to service_role;
grant UPDATE (assigned_to, created_at, created_by, department, description, frequency, id, is_active, last_generated_at, next_run_at, organization_id, priority, title, updated_at) on table public.follow_up_schedules to service_role;
grant INSERT (accepts_referrals, categories, city, company_name, contact_email, contact_phone, created_by, description, organization_id, postal_code, service_radius_miles, state, street_address, website_url) on table public.network_provider_profiles to authenticated;
grant SELECT (accepts_referrals, categories, city, company_name, contact_email, contact_phone, created_at, created_by, description, is_listed, organization_id, postal_code, service_radius_miles, state, street_address, updated_at, verification_status, verified_at, verified_by, website_url) on table public.network_provider_profiles to authenticated;
grant UPDATE (accepts_referrals, categories, city, company_name, contact_email, contact_phone, description, postal_code, service_radius_miles, state, street_address, updated_at, website_url) on table public.network_provider_profiles to authenticated;
grant INSERT (accepts_referrals, categories, city, company_name, contact_email, contact_phone, created_at, created_by, description, is_listed, organization_id, postal_code, service_radius_miles, state, street_address, updated_at, verification_status, verified_at, verified_by, website_url) on table public.network_provider_profiles to postgres with grant option;
grant REFERENCES (accepts_referrals, categories, city, company_name, contact_email, contact_phone, created_at, created_by, description, is_listed, organization_id, postal_code, service_radius_miles, state, street_address, updated_at, verification_status, verified_at, verified_by, website_url) on table public.network_provider_profiles to postgres with grant option;
grant SELECT (accepts_referrals, categories, city, company_name, contact_email, contact_phone, created_at, created_by, description, is_listed, organization_id, postal_code, service_radius_miles, state, street_address, updated_at, verification_status, verified_at, verified_by, website_url) on table public.network_provider_profiles to postgres with grant option;
grant UPDATE (accepts_referrals, categories, city, company_name, contact_email, contact_phone, created_at, created_by, description, is_listed, organization_id, postal_code, service_radius_miles, state, street_address, updated_at, verification_status, verified_at, verified_by, website_url) on table public.network_provider_profiles to postgres with grant option;
grant INSERT (accepts_referrals, categories, city, company_name, contact_email, contact_phone, created_at, created_by, description, is_listed, organization_id, postal_code, service_radius_miles, state, street_address, updated_at, verification_status, verified_at, verified_by, website_url) on table public.network_provider_profiles to service_role;
grant REFERENCES (accepts_referrals, categories, city, company_name, contact_email, contact_phone, created_at, created_by, description, is_listed, organization_id, postal_code, service_radius_miles, state, street_address, updated_at, verification_status, verified_at, verified_by, website_url) on table public.network_provider_profiles to service_role;
grant SELECT (accepts_referrals, categories, city, company_name, contact_email, contact_phone, created_at, created_by, description, is_listed, organization_id, postal_code, service_radius_miles, state, street_address, updated_at, verification_status, verified_at, verified_by, website_url) on table public.network_provider_profiles to service_role;
grant UPDATE (accepts_referrals, categories, city, company_name, contact_email, contact_phone, created_at, created_by, description, is_listed, organization_id, postal_code, service_radius_miles, state, street_address, updated_at, verification_status, verified_at, verified_by, website_url) on table public.network_provider_profiles to service_role;
grant INSERT (assigned_by, branch_id, created_at, department, id, organization_id, user_id) on table public.organization_branch_memberships to anon;
grant REFERENCES (assigned_by, branch_id, created_at, department, id, organization_id, user_id) on table public.organization_branch_memberships to anon;
grant SELECT (assigned_by, branch_id, created_at, department, id, organization_id, user_id) on table public.organization_branch_memberships to anon;
grant UPDATE (assigned_by, branch_id, created_at, department, id, organization_id, user_id) on table public.organization_branch_memberships to anon;
grant INSERT (assigned_by, branch_id, created_at, department, id, organization_id, user_id) on table public.organization_branch_memberships to authenticated;
grant REFERENCES (assigned_by, branch_id, created_at, department, id, organization_id, user_id) on table public.organization_branch_memberships to authenticated;
grant SELECT (assigned_by, branch_id, created_at, department, id, organization_id, user_id) on table public.organization_branch_memberships to authenticated;
grant UPDATE (assigned_by, branch_id, created_at, department, id, organization_id, user_id) on table public.organization_branch_memberships to authenticated;
grant INSERT (assigned_by, branch_id, created_at, department, id, organization_id, user_id) on table public.organization_branch_memberships to postgres with grant option;
grant REFERENCES (assigned_by, branch_id, created_at, department, id, organization_id, user_id) on table public.organization_branch_memberships to postgres with grant option;
grant SELECT (assigned_by, branch_id, created_at, department, id, organization_id, user_id) on table public.organization_branch_memberships to postgres with grant option;
grant UPDATE (assigned_by, branch_id, created_at, department, id, organization_id, user_id) on table public.organization_branch_memberships to postgres with grant option;
grant INSERT (assigned_by, branch_id, created_at, department, id, organization_id, user_id) on table public.organization_branch_memberships to service_role;
grant REFERENCES (assigned_by, branch_id, created_at, department, id, organization_id, user_id) on table public.organization_branch_memberships to service_role;
grant SELECT (assigned_by, branch_id, created_at, department, id, organization_id, user_id) on table public.organization_branch_memberships to service_role;
grant UPDATE (assigned_by, branch_id, created_at, department, id, organization_id, user_id) on table public.organization_branch_memberships to service_role;
grant INSERT (address_line_1, address_line_2, branch_code, city, country_code, created_at, created_by, email, id, is_active, is_primary, name, notes, organization_id, phone, postal_code, region, timezone, updated_at) on table public.organization_branches to anon;
grant REFERENCES (address_line_1, address_line_2, branch_code, city, country_code, created_at, created_by, email, id, is_active, is_primary, name, notes, organization_id, phone, postal_code, region, timezone, updated_at) on table public.organization_branches to anon;
grant SELECT (address_line_1, address_line_2, branch_code, city, country_code, created_at, created_by, email, id, is_active, is_primary, name, notes, organization_id, phone, postal_code, region, timezone, updated_at) on table public.organization_branches to anon;
grant UPDATE (address_line_1, address_line_2, branch_code, city, country_code, created_at, created_by, email, id, is_active, is_primary, name, notes, organization_id, phone, postal_code, region, timezone, updated_at) on table public.organization_branches to anon;
grant INSERT (address_line_1, address_line_2, branch_code, city, country_code, created_at, created_by, email, id, is_active, is_primary, name, notes, organization_id, phone, postal_code, region, timezone, updated_at) on table public.organization_branches to authenticated;
grant REFERENCES (address_line_1, address_line_2, branch_code, city, country_code, created_at, created_by, email, id, is_active, is_primary, name, notes, organization_id, phone, postal_code, region, timezone, updated_at) on table public.organization_branches to authenticated;
grant SELECT (address_line_1, address_line_2, branch_code, city, country_code, created_at, created_by, email, id, is_active, is_primary, name, notes, organization_id, phone, postal_code, region, timezone, updated_at) on table public.organization_branches to authenticated;
grant UPDATE (address_line_1, address_line_2, branch_code, city, country_code, created_at, created_by, email, id, is_active, is_primary, name, notes, organization_id, phone, postal_code, region, timezone, updated_at) on table public.organization_branches to authenticated;
grant INSERT (address_line_1, address_line_2, branch_code, city, country_code, created_at, created_by, email, id, is_active, is_primary, name, notes, organization_id, phone, postal_code, region, timezone, updated_at) on table public.organization_branches to postgres with grant option;
grant REFERENCES (address_line_1, address_line_2, branch_code, city, country_code, created_at, created_by, email, id, is_active, is_primary, name, notes, organization_id, phone, postal_code, region, timezone, updated_at) on table public.organization_branches to postgres with grant option;
grant SELECT (address_line_1, address_line_2, branch_code, city, country_code, created_at, created_by, email, id, is_active, is_primary, name, notes, organization_id, phone, postal_code, region, timezone, updated_at) on table public.organization_branches to postgres with grant option;
grant UPDATE (address_line_1, address_line_2, branch_code, city, country_code, created_at, created_by, email, id, is_active, is_primary, name, notes, organization_id, phone, postal_code, region, timezone, updated_at) on table public.organization_branches to postgres with grant option;
grant INSERT (address_line_1, address_line_2, branch_code, city, country_code, created_at, created_by, email, id, is_active, is_primary, name, notes, organization_id, phone, postal_code, region, timezone, updated_at) on table public.organization_branches to service_role;
grant REFERENCES (address_line_1, address_line_2, branch_code, city, country_code, created_at, created_by, email, id, is_active, is_primary, name, notes, organization_id, phone, postal_code, region, timezone, updated_at) on table public.organization_branches to service_role;
grant SELECT (address_line_1, address_line_2, branch_code, city, country_code, created_at, created_by, email, id, is_active, is_primary, name, notes, organization_id, phone, postal_code, region, timezone, updated_at) on table public.organization_branches to service_role;
grant UPDATE (address_line_1, address_line_2, branch_code, city, country_code, created_at, created_by, email, id, is_active, is_primary, name, notes, organization_id, phone, postal_code, region, timezone, updated_at) on table public.organization_branches to service_role;
grant INSERT (accepted_at, auth_invite_id, created_at, email, expires_at, id, invited_by, organization_id, role, status) on table public.organization_employee_invites to authenticated;
grant REFERENCES (accepted_at, auth_invite_id, created_at, email, expires_at, id, invited_by, organization_id, role, status) on table public.organization_employee_invites to authenticated;
grant SELECT (accepted_at, auth_invite_id, created_at, email, expires_at, id, invited_by, organization_id, role, status) on table public.organization_employee_invites to authenticated;
grant UPDATE (accepted_at, auth_invite_id, created_at, email, expires_at, id, invited_by, organization_id, role, status) on table public.organization_employee_invites to authenticated;
grant INSERT (accepted_at, auth_invite_id, created_at, email, expires_at, id, invited_by, organization_id, role, status) on table public.organization_employee_invites to postgres with grant option;
grant REFERENCES (accepted_at, auth_invite_id, created_at, email, expires_at, id, invited_by, organization_id, role, status) on table public.organization_employee_invites to postgres with grant option;
grant SELECT (accepted_at, auth_invite_id, created_at, email, expires_at, id, invited_by, organization_id, role, status) on table public.organization_employee_invites to postgres with grant option;
grant UPDATE (accepted_at, auth_invite_id, created_at, email, expires_at, id, invited_by, organization_id, role, status) on table public.organization_employee_invites to postgres with grant option;
grant INSERT (accepted_at, auth_invite_id, created_at, email, expires_at, id, invited_by, organization_id, role, status) on table public.organization_employee_invites to service_role;
grant REFERENCES (accepted_at, auth_invite_id, created_at, email, expires_at, id, invited_by, organization_id, role, status) on table public.organization_employee_invites to service_role;
grant SELECT (accepted_at, auth_invite_id, created_at, email, expires_at, id, invited_by, organization_id, role, status) on table public.organization_employee_invites to service_role;
grant UPDATE (accepted_at, auth_invite_id, created_at, email, expires_at, id, invited_by, organization_id, role, status) on table public.organization_employee_invites to service_role;
grant INSERT (created_at, id, organization_id, role, user_id) on table public.organization_memberships to anon;
grant REFERENCES (created_at, id, organization_id, role, user_id) on table public.organization_memberships to anon;
grant SELECT (created_at, id, organization_id, role, user_id) on table public.organization_memberships to anon;
grant UPDATE (created_at, id, organization_id, role, user_id) on table public.organization_memberships to anon;
grant INSERT (created_at, id, organization_id, role, user_id) on table public.organization_memberships to authenticated;
grant REFERENCES (created_at, id, organization_id, role, user_id) on table public.organization_memberships to authenticated;
grant SELECT (created_at, id, organization_id, role, user_id) on table public.organization_memberships to authenticated;
grant UPDATE (created_at, id, organization_id, role, user_id) on table public.organization_memberships to authenticated;
grant INSERT (created_at, id, organization_id, role, user_id) on table public.organization_memberships to postgres with grant option;
grant REFERENCES (created_at, id, organization_id, role, user_id) on table public.organization_memberships to postgres with grant option;
grant SELECT (created_at, id, organization_id, role, user_id) on table public.organization_memberships to postgres with grant option;
grant UPDATE (created_at, id, organization_id, role, user_id) on table public.organization_memberships to postgres with grant option;
grant INSERT (created_at, id, organization_id, role, user_id) on table public.organization_memberships to service_role;
grant REFERENCES (created_at, id, organization_id, role, user_id) on table public.organization_memberships to service_role;
grant SELECT (created_at, id, organization_id, role, user_id) on table public.organization_memberships to service_role;
grant UPDATE (created_at, id, organization_id, role, user_id) on table public.organization_memberships to service_role;
grant INSERT (agreed_price_cents, billing_interval, created_at, currency, ends_at, external_subscription_id, id, organization_id, plan_id, renews_at, starts_at, status, updated_at) on table public.organization_plan_subscriptions to authenticated;
grant REFERENCES (agreed_price_cents, billing_interval, created_at, currency, ends_at, external_subscription_id, id, organization_id, plan_id, renews_at, starts_at, status, updated_at) on table public.organization_plan_subscriptions to authenticated;
grant SELECT (agreed_price_cents, billing_interval, created_at, currency, ends_at, external_subscription_id, id, organization_id, plan_id, renews_at, starts_at, status, updated_at) on table public.organization_plan_subscriptions to authenticated;
grant UPDATE (agreed_price_cents, billing_interval, created_at, currency, ends_at, external_subscription_id, id, organization_id, plan_id, renews_at, starts_at, status, updated_at) on table public.organization_plan_subscriptions to authenticated;
grant INSERT (agreed_price_cents, billing_interval, created_at, currency, ends_at, external_subscription_id, id, organization_id, plan_id, renews_at, starts_at, status, updated_at) on table public.organization_plan_subscriptions to postgres with grant option;
grant REFERENCES (agreed_price_cents, billing_interval, created_at, currency, ends_at, external_subscription_id, id, organization_id, plan_id, renews_at, starts_at, status, updated_at) on table public.organization_plan_subscriptions to postgres with grant option;
grant SELECT (agreed_price_cents, billing_interval, created_at, currency, ends_at, external_subscription_id, id, organization_id, plan_id, renews_at, starts_at, status, updated_at) on table public.organization_plan_subscriptions to postgres with grant option;
grant UPDATE (agreed_price_cents, billing_interval, created_at, currency, ends_at, external_subscription_id, id, organization_id, plan_id, renews_at, starts_at, status, updated_at) on table public.organization_plan_subscriptions to postgres with grant option;
grant INSERT (agreed_price_cents, billing_interval, created_at, currency, ends_at, external_subscription_id, id, organization_id, plan_id, renews_at, starts_at, status, updated_at) on table public.organization_plan_subscriptions to service_role;
grant REFERENCES (agreed_price_cents, billing_interval, created_at, currency, ends_at, external_subscription_id, id, organization_id, plan_id, renews_at, starts_at, status, updated_at) on table public.organization_plan_subscriptions to service_role;
grant SELECT (agreed_price_cents, billing_interval, created_at, currency, ends_at, external_subscription_id, id, organization_id, plan_id, renews_at, starts_at, status, updated_at) on table public.organization_plan_subscriptions to service_role;
grant UPDATE (agreed_price_cents, billing_interval, created_at, currency, ends_at, external_subscription_id, id, organization_id, plan_id, renews_at, starts_at, status, updated_at) on table public.organization_plan_subscriptions to service_role;
grant INSERT (billing_interval, catalog_product_id, created_at, created_by, id, notes, organization_id, plan_id, request_type, requested_price_cents, status, updated_at) on table public.organization_subscription_requests to authenticated;
grant REFERENCES (billing_interval, catalog_product_id, created_at, created_by, id, notes, organization_id, plan_id, request_type, requested_price_cents, status, updated_at) on table public.organization_subscription_requests to authenticated;
grant SELECT (billing_interval, catalog_product_id, created_at, created_by, id, notes, organization_id, plan_id, request_type, requested_price_cents, status, updated_at) on table public.organization_subscription_requests to authenticated;
grant UPDATE (billing_interval, catalog_product_id, created_at, created_by, id, notes, organization_id, plan_id, request_type, requested_price_cents, status, updated_at) on table public.organization_subscription_requests to authenticated;
grant INSERT (billing_interval, catalog_product_id, created_at, created_by, id, notes, organization_id, plan_id, request_type, requested_price_cents, status, updated_at) on table public.organization_subscription_requests to postgres with grant option;
grant REFERENCES (billing_interval, catalog_product_id, created_at, created_by, id, notes, organization_id, plan_id, request_type, requested_price_cents, status, updated_at) on table public.organization_subscription_requests to postgres with grant option;
grant SELECT (billing_interval, catalog_product_id, created_at, created_by, id, notes, organization_id, plan_id, request_type, requested_price_cents, status, updated_at) on table public.organization_subscription_requests to postgres with grant option;
grant UPDATE (billing_interval, catalog_product_id, created_at, created_by, id, notes, organization_id, plan_id, request_type, requested_price_cents, status, updated_at) on table public.organization_subscription_requests to postgres with grant option;
grant INSERT (billing_interval, catalog_product_id, created_at, created_by, id, notes, organization_id, plan_id, request_type, requested_price_cents, status, updated_at) on table public.organization_subscription_requests to service_role;
grant REFERENCES (billing_interval, catalog_product_id, created_at, created_by, id, notes, organization_id, plan_id, request_type, requested_price_cents, status, updated_at) on table public.organization_subscription_requests to service_role;
grant SELECT (billing_interval, catalog_product_id, created_at, created_by, id, notes, organization_id, plan_id, request_type, requested_price_cents, status, updated_at) on table public.organization_subscription_requests to service_role;
grant UPDATE (billing_interval, catalog_product_id, created_at, created_by, id, notes, organization_id, plan_id, request_type, requested_price_cents, status, updated_at) on table public.organization_subscription_requests to service_role;
grant INSERT (agreed_price_cents, billing_interval, catalog_product_id, created_at, currency, ends_at, external_subscription_id, id, organization_id, renews_at, starts_at, status, updated_at) on table public.organization_subscriptions to authenticated;
grant REFERENCES (agreed_price_cents, billing_interval, catalog_product_id, created_at, currency, ends_at, external_subscription_id, id, organization_id, renews_at, starts_at, status, updated_at) on table public.organization_subscriptions to authenticated;
grant SELECT (agreed_price_cents, billing_interval, catalog_product_id, created_at, currency, ends_at, external_subscription_id, id, organization_id, renews_at, starts_at, status, updated_at) on table public.organization_subscriptions to authenticated;
grant UPDATE (agreed_price_cents, billing_interval, catalog_product_id, created_at, currency, ends_at, external_subscription_id, id, organization_id, renews_at, starts_at, status, updated_at) on table public.organization_subscriptions to authenticated;
grant INSERT (agreed_price_cents, billing_interval, catalog_product_id, created_at, currency, ends_at, external_subscription_id, id, organization_id, renews_at, starts_at, status, updated_at) on table public.organization_subscriptions to postgres with grant option;
grant REFERENCES (agreed_price_cents, billing_interval, catalog_product_id, created_at, currency, ends_at, external_subscription_id, id, organization_id, renews_at, starts_at, status, updated_at) on table public.organization_subscriptions to postgres with grant option;
grant SELECT (agreed_price_cents, billing_interval, catalog_product_id, created_at, currency, ends_at, external_subscription_id, id, organization_id, renews_at, starts_at, status, updated_at) on table public.organization_subscriptions to postgres with grant option;
grant UPDATE (agreed_price_cents, billing_interval, catalog_product_id, created_at, currency, ends_at, external_subscription_id, id, organization_id, renews_at, starts_at, status, updated_at) on table public.organization_subscriptions to postgres with grant option;
grant INSERT (agreed_price_cents, billing_interval, catalog_product_id, created_at, currency, ends_at, external_subscription_id, id, organization_id, renews_at, starts_at, status, updated_at) on table public.organization_subscriptions to service_role;
grant REFERENCES (agreed_price_cents, billing_interval, catalog_product_id, created_at, currency, ends_at, external_subscription_id, id, organization_id, renews_at, starts_at, status, updated_at) on table public.organization_subscriptions to service_role;
grant SELECT (agreed_price_cents, billing_interval, catalog_product_id, created_at, currency, ends_at, external_subscription_id, id, organization_id, renews_at, starts_at, status, updated_at) on table public.organization_subscriptions to service_role;
grant UPDATE (agreed_price_cents, billing_interval, catalog_product_id, created_at, currency, ends_at, external_subscription_id, id, organization_id, renews_at, starts_at, status, updated_at) on table public.organization_subscriptions to service_role;
grant INSERT (created_at, created_by, id, name, organization_type, subscription_enforcement_enabled, updated_at) on table public.organizations to anon;
grant REFERENCES (created_at, created_by, id, name, organization_type, subscription_enforcement_enabled, updated_at) on table public.organizations to anon;
grant SELECT (created_at, created_by, id, name, organization_type, subscription_enforcement_enabled, updated_at) on table public.organizations to anon;
grant UPDATE (created_at, created_by, id, name, organization_type, subscription_enforcement_enabled, updated_at) on table public.organizations to anon;
grant INSERT (created_at, created_by, id, name, organization_type, subscription_enforcement_enabled, updated_at) on table public.organizations to authenticated;
grant REFERENCES (created_at, created_by, id, name, organization_type, subscription_enforcement_enabled, updated_at) on table public.organizations to authenticated;
grant SELECT (created_at, created_by, id, name, organization_type, subscription_enforcement_enabled, updated_at) on table public.organizations to authenticated;
grant UPDATE (created_at, created_by, id, name, organization_type, subscription_enforcement_enabled, updated_at) on table public.organizations to authenticated;
grant INSERT (created_at, created_by, id, name, organization_type, subscription_enforcement_enabled, updated_at) on table public.organizations to postgres with grant option;
grant REFERENCES (created_at, created_by, id, name, organization_type, subscription_enforcement_enabled, updated_at) on table public.organizations to postgres with grant option;
grant SELECT (created_at, created_by, id, name, organization_type, subscription_enforcement_enabled, updated_at) on table public.organizations to postgres with grant option;
grant UPDATE (created_at, created_by, id, name, organization_type, subscription_enforcement_enabled, updated_at) on table public.organizations to postgres with grant option;
grant INSERT (created_at, created_by, id, name, organization_type, subscription_enforcement_enabled, updated_at) on table public.organizations to service_role;
grant REFERENCES (created_at, created_by, id, name, organization_type, subscription_enforcement_enabled, updated_at) on table public.organizations to service_role;
grant SELECT (created_at, created_by, id, name, organization_type, subscription_enforcement_enabled, updated_at) on table public.organizations to service_role;
grant UPDATE (created_at, created_by, id, name, organization_type, subscription_enforcement_enabled, updated_at) on table public.organizations to service_role;
grant INSERT (branch_id, category, created_at, created_by, description, id, is_active, location, on_hand, organization_id, part_number, reorder_point, sku, unit_cost, updated_at) on table public.parts_inventory to anon;
grant REFERENCES (branch_id, category, created_at, created_by, description, id, is_active, location, on_hand, organization_id, part_number, reorder_point, sku, unit_cost, updated_at) on table public.parts_inventory to anon;
grant SELECT (branch_id, category, created_at, created_by, description, id, is_active, location, on_hand, organization_id, part_number, reorder_point, sku, unit_cost, updated_at) on table public.parts_inventory to anon;
grant UPDATE (branch_id, category, created_at, created_by, description, id, is_active, location, on_hand, organization_id, part_number, reorder_point, sku, unit_cost, updated_at) on table public.parts_inventory to anon;
grant INSERT (branch_id, category, created_at, created_by, description, id, is_active, location, on_hand, organization_id, part_number, reorder_point, sku, unit_cost, updated_at) on table public.parts_inventory to authenticated;
grant REFERENCES (branch_id, category, created_at, created_by, description, id, is_active, location, on_hand, organization_id, part_number, reorder_point, sku, unit_cost, updated_at) on table public.parts_inventory to authenticated;
grant SELECT (branch_id, category, created_at, created_by, description, id, is_active, location, on_hand, organization_id, part_number, reorder_point, sku, updated_at) on table public.parts_inventory to authenticated;
grant UPDATE (on_hand, updated_at) on table public.parts_inventory to authenticated;
grant INSERT (branch_id, category, created_at, created_by, description, id, is_active, location, on_hand, organization_id, part_number, reorder_point, sku, unit_cost, updated_at) on table public.parts_inventory to postgres with grant option;
grant REFERENCES (branch_id, category, created_at, created_by, description, id, is_active, location, on_hand, organization_id, part_number, reorder_point, sku, unit_cost, updated_at) on table public.parts_inventory to postgres with grant option;
grant SELECT (branch_id, category, created_at, created_by, description, id, is_active, location, on_hand, organization_id, part_number, reorder_point, sku, unit_cost, updated_at) on table public.parts_inventory to postgres with grant option;
grant UPDATE (branch_id, category, created_at, created_by, description, id, is_active, location, on_hand, organization_id, part_number, reorder_point, sku, unit_cost, updated_at) on table public.parts_inventory to postgres with grant option;
grant INSERT (branch_id, category, created_at, created_by, description, id, is_active, location, on_hand, organization_id, part_number, reorder_point, sku, unit_cost, updated_at) on table public.parts_inventory to service_role;
grant REFERENCES (branch_id, category, created_at, created_by, description, id, is_active, location, on_hand, organization_id, part_number, reorder_point, sku, unit_cost, updated_at) on table public.parts_inventory to service_role;
grant SELECT (branch_id, category, created_at, created_by, description, id, is_active, location, on_hand, organization_id, part_number, reorder_point, sku, unit_cost, updated_at) on table public.parts_inventory to service_role;
grant UPDATE (branch_id, category, created_at, created_by, description, id, is_active, location, on_hand, organization_id, part_number, reorder_point, sku, unit_cost, updated_at) on table public.parts_inventory to service_role;
grant INSERT (created_at, created_by, id, inventory_item_id, movement_type, notes, organization_id, purchase_order_line_id, quantity_delta, unit_cost) on table public.parts_inventory_movements to anon;
grant REFERENCES (created_at, created_by, id, inventory_item_id, movement_type, notes, organization_id, purchase_order_line_id, quantity_delta, unit_cost) on table public.parts_inventory_movements to anon;
grant SELECT (created_at, created_by, id, inventory_item_id, movement_type, notes, organization_id, purchase_order_line_id, quantity_delta, unit_cost) on table public.parts_inventory_movements to anon;
grant UPDATE (created_at, created_by, id, inventory_item_id, movement_type, notes, organization_id, purchase_order_line_id, quantity_delta, unit_cost) on table public.parts_inventory_movements to anon;
grant INSERT (created_at, created_by, id, inventory_item_id, movement_type, notes, organization_id, purchase_order_line_id, quantity_delta, unit_cost) on table public.parts_inventory_movements to authenticated;
grant REFERENCES (created_at, created_by, id, inventory_item_id, movement_type, notes, organization_id, purchase_order_line_id, quantity_delta, unit_cost) on table public.parts_inventory_movements to authenticated;
grant SELECT (created_at, created_by, id, inventory_item_id, movement_type, notes, organization_id, purchase_order_line_id, quantity_delta) on table public.parts_inventory_movements to authenticated;
grant INSERT (created_at, created_by, id, inventory_item_id, movement_type, notes, organization_id, purchase_order_line_id, quantity_delta, unit_cost) on table public.parts_inventory_movements to postgres with grant option;
grant REFERENCES (created_at, created_by, id, inventory_item_id, movement_type, notes, organization_id, purchase_order_line_id, quantity_delta, unit_cost) on table public.parts_inventory_movements to postgres with grant option;
grant SELECT (created_at, created_by, id, inventory_item_id, movement_type, notes, organization_id, purchase_order_line_id, quantity_delta, unit_cost) on table public.parts_inventory_movements to postgres with grant option;
grant UPDATE (created_at, created_by, id, inventory_item_id, movement_type, notes, organization_id, purchase_order_line_id, quantity_delta, unit_cost) on table public.parts_inventory_movements to postgres with grant option;
grant INSERT (created_at, created_by, id, inventory_item_id, movement_type, notes, organization_id, purchase_order_line_id, quantity_delta, unit_cost) on table public.parts_inventory_movements to service_role;
grant REFERENCES (created_at, created_by, id, inventory_item_id, movement_type, notes, organization_id, purchase_order_line_id, quantity_delta, unit_cost) on table public.parts_inventory_movements to service_role;
grant SELECT (created_at, created_by, id, inventory_item_id, movement_type, notes, organization_id, purchase_order_line_id, quantity_delta, unit_cost) on table public.parts_inventory_movements to service_role;
grant UPDATE (created_at, created_by, id, inventory_item_id, movement_type, notes, organization_id, purchase_order_line_id, quantity_delta, unit_cost) on table public.parts_inventory_movements to service_role;
grant INSERT (admin_role, created_at, user_id) on table public.platform_admins to anon;
grant REFERENCES (admin_role, created_at, user_id) on table public.platform_admins to anon;
grant SELECT (admin_role, created_at, user_id) on table public.platform_admins to anon;
grant UPDATE (admin_role, created_at, user_id) on table public.platform_admins to anon;
grant INSERT (admin_role, created_at, user_id) on table public.platform_admins to authenticated;
grant REFERENCES (admin_role, created_at, user_id) on table public.platform_admins to authenticated;
grant SELECT (admin_role, created_at, user_id) on table public.platform_admins to authenticated;
grant UPDATE (admin_role, created_at, user_id) on table public.platform_admins to authenticated;
grant INSERT (admin_role, created_at, user_id) on table public.platform_admins to postgres with grant option;
grant REFERENCES (admin_role, created_at, user_id) on table public.platform_admins to postgres with grant option;
grant SELECT (admin_role, created_at, user_id) on table public.platform_admins to postgres with grant option;
grant UPDATE (admin_role, created_at, user_id) on table public.platform_admins to postgres with grant option;
grant INSERT (admin_role, created_at, user_id) on table public.platform_admins to service_role;
grant REFERENCES (admin_role, created_at, user_id) on table public.platform_admins to service_role;
grant SELECT (admin_role, created_at, user_id) on table public.platform_admins to service_role;
grant UPDATE (admin_role, created_at, user_id) on table public.platform_admins to service_role;
grant INSERT (created_at, created_by, description, id, inventory_item_id, organization_id, part_number, purchase_order_id, quantity, received_quantity, unit_cost) on table public.purchase_order_lines to anon;
grant REFERENCES (created_at, created_by, description, id, inventory_item_id, organization_id, part_number, purchase_order_id, quantity, received_quantity, unit_cost) on table public.purchase_order_lines to anon;
grant SELECT (created_at, created_by, description, id, inventory_item_id, organization_id, part_number, purchase_order_id, quantity, received_quantity, unit_cost) on table public.purchase_order_lines to anon;
grant UPDATE (created_at, created_by, description, id, inventory_item_id, organization_id, part_number, purchase_order_id, quantity, received_quantity, unit_cost) on table public.purchase_order_lines to anon;
grant INSERT (created_at, created_by, description, id, inventory_item_id, organization_id, part_number, purchase_order_id, quantity, received_quantity, unit_cost) on table public.purchase_order_lines to authenticated;
grant REFERENCES (created_at, created_by, description, id, inventory_item_id, organization_id, part_number, purchase_order_id, quantity, received_quantity, unit_cost) on table public.purchase_order_lines to authenticated;
grant SELECT (created_at, created_by, description, id, inventory_item_id, organization_id, part_number, purchase_order_id, quantity, received_quantity, unit_cost) on table public.purchase_order_lines to authenticated;
grant UPDATE (created_at, created_by, description, id, inventory_item_id, organization_id, part_number, purchase_order_id, quantity, received_quantity, unit_cost) on table public.purchase_order_lines to authenticated;
grant INSERT (created_at, created_by, description, id, inventory_item_id, organization_id, part_number, purchase_order_id, quantity, received_quantity, unit_cost) on table public.purchase_order_lines to postgres with grant option;
grant REFERENCES (created_at, created_by, description, id, inventory_item_id, organization_id, part_number, purchase_order_id, quantity, received_quantity, unit_cost) on table public.purchase_order_lines to postgres with grant option;
grant SELECT (created_at, created_by, description, id, inventory_item_id, organization_id, part_number, purchase_order_id, quantity, received_quantity, unit_cost) on table public.purchase_order_lines to postgres with grant option;
grant UPDATE (created_at, created_by, description, id, inventory_item_id, organization_id, part_number, purchase_order_id, quantity, received_quantity, unit_cost) on table public.purchase_order_lines to postgres with grant option;
grant INSERT (created_at, created_by, description, id, inventory_item_id, organization_id, part_number, purchase_order_id, quantity, received_quantity, unit_cost) on table public.purchase_order_lines to service_role;
grant REFERENCES (created_at, created_by, description, id, inventory_item_id, organization_id, part_number, purchase_order_id, quantity, received_quantity, unit_cost) on table public.purchase_order_lines to service_role;
grant SELECT (created_at, created_by, description, id, inventory_item_id, organization_id, part_number, purchase_order_id, quantity, received_quantity, unit_cost) on table public.purchase_order_lines to service_role;
grant UPDATE (created_at, created_by, description, id, inventory_item_id, organization_id, part_number, purchase_order_id, quantity, received_quantity, unit_cost) on table public.purchase_order_lines to service_role;
grant INSERT (approved_at, approved_by, branch_id, created_at, created_by, expected_date, id, notes, order_date, organization_id, po_number, requested_by, status, subtotal, tax_amount, updated_at, vendor_name) on table public.purchase_orders to anon;
grant REFERENCES (approved_at, approved_by, branch_id, created_at, created_by, expected_date, id, notes, order_date, organization_id, po_number, requested_by, status, subtotal, tax_amount, updated_at, vendor_name) on table public.purchase_orders to anon;
grant SELECT (approved_at, approved_by, branch_id, created_at, created_by, expected_date, id, notes, order_date, organization_id, po_number, requested_by, status, subtotal, tax_amount, updated_at, vendor_name) on table public.purchase_orders to anon;
grant UPDATE (approved_at, approved_by, branch_id, created_at, created_by, expected_date, id, notes, order_date, organization_id, po_number, requested_by, status, subtotal, tax_amount, updated_at, vendor_name) on table public.purchase_orders to anon;
grant INSERT (approved_at, approved_by, branch_id, created_at, created_by, expected_date, id, notes, order_date, organization_id, po_number, requested_by, status, subtotal, tax_amount, updated_at, vendor_name) on table public.purchase_orders to authenticated;
grant REFERENCES (approved_at, approved_by, branch_id, created_at, created_by, expected_date, id, notes, order_date, organization_id, po_number, requested_by, status, subtotal, tax_amount, updated_at, vendor_name) on table public.purchase_orders to authenticated;
grant SELECT (approved_at, approved_by, branch_id, created_at, created_by, expected_date, id, notes, order_date, organization_id, po_number, requested_by, status, subtotal, tax_amount, updated_at, vendor_name) on table public.purchase_orders to authenticated;
grant UPDATE (approved_at, approved_by, branch_id, created_at, created_by, expected_date, id, notes, order_date, organization_id, po_number, requested_by, status, subtotal, tax_amount, updated_at, vendor_name) on table public.purchase_orders to authenticated;
grant INSERT (approved_at, approved_by, branch_id, created_at, created_by, expected_date, id, notes, order_date, organization_id, po_number, requested_by, status, subtotal, tax_amount, updated_at, vendor_name) on table public.purchase_orders to postgres with grant option;
grant REFERENCES (approved_at, approved_by, branch_id, created_at, created_by, expected_date, id, notes, order_date, organization_id, po_number, requested_by, status, subtotal, tax_amount, updated_at, vendor_name) on table public.purchase_orders to postgres with grant option;
grant SELECT (approved_at, approved_by, branch_id, created_at, created_by, expected_date, id, notes, order_date, organization_id, po_number, requested_by, status, subtotal, tax_amount, updated_at, vendor_name) on table public.purchase_orders to postgres with grant option;
grant UPDATE (approved_at, approved_by, branch_id, created_at, created_by, expected_date, id, notes, order_date, organization_id, po_number, requested_by, status, subtotal, tax_amount, updated_at, vendor_name) on table public.purchase_orders to postgres with grant option;
grant INSERT (approved_at, approved_by, branch_id, created_at, created_by, expected_date, id, notes, order_date, organization_id, po_number, requested_by, status, subtotal, tax_amount, updated_at, vendor_name) on table public.purchase_orders to service_role;
grant REFERENCES (approved_at, approved_by, branch_id, created_at, created_by, expected_date, id, notes, order_date, organization_id, po_number, requested_by, status, subtotal, tax_amount, updated_at, vendor_name) on table public.purchase_orders to service_role;
grant SELECT (approved_at, approved_by, branch_id, created_at, created_by, expected_date, id, notes, order_date, organization_id, po_number, requested_by, status, subtotal, tax_amount, updated_at, vendor_name) on table public.purchase_orders to service_role;
grant UPDATE (approved_at, approved_by, branch_id, created_at, created_by, expected_date, id, notes, order_date, organization_id, po_number, requested_by, status, subtotal, tax_amount, updated_at, vendor_name) on table public.purchase_orders to service_role;
grant INSERT (branch_id, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, daily_rate, deposit_amount, due_at, id, notes, odometer_in, odometer_out, organization_id, returned_at, start_at, status, total_amount, updated_at, vehicle_id) on table public.rental_contracts to anon;
grant REFERENCES (branch_id, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, daily_rate, deposit_amount, due_at, id, notes, odometer_in, odometer_out, organization_id, returned_at, start_at, status, total_amount, updated_at, vehicle_id) on table public.rental_contracts to anon;
grant SELECT (branch_id, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, daily_rate, deposit_amount, due_at, id, notes, odometer_in, odometer_out, organization_id, returned_at, start_at, status, total_amount, updated_at, vehicle_id) on table public.rental_contracts to anon;
grant UPDATE (branch_id, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, daily_rate, deposit_amount, due_at, id, notes, odometer_in, odometer_out, organization_id, returned_at, start_at, status, total_amount, updated_at, vehicle_id) on table public.rental_contracts to anon;
grant INSERT (branch_id, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, daily_rate, deposit_amount, due_at, id, notes, odometer_in, odometer_out, organization_id, returned_at, start_at, status, total_amount, updated_at, vehicle_id) on table public.rental_contracts to authenticated;
grant REFERENCES (branch_id, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, daily_rate, deposit_amount, due_at, id, notes, odometer_in, odometer_out, organization_id, returned_at, start_at, status, total_amount, updated_at, vehicle_id) on table public.rental_contracts to authenticated;
grant SELECT (branch_id, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, daily_rate, deposit_amount, due_at, id, notes, odometer_in, odometer_out, organization_id, returned_at, start_at, status, total_amount, updated_at, vehicle_id) on table public.rental_contracts to authenticated;
grant UPDATE (branch_id, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, daily_rate, deposit_amount, due_at, id, notes, odometer_in, odometer_out, organization_id, returned_at, start_at, status, total_amount, updated_at, vehicle_id) on table public.rental_contracts to authenticated;
grant INSERT (branch_id, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, daily_rate, deposit_amount, due_at, id, notes, odometer_in, odometer_out, organization_id, returned_at, start_at, status, total_amount, updated_at, vehicle_id) on table public.rental_contracts to postgres with grant option;
grant REFERENCES (branch_id, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, daily_rate, deposit_amount, due_at, id, notes, odometer_in, odometer_out, organization_id, returned_at, start_at, status, total_amount, updated_at, vehicle_id) on table public.rental_contracts to postgres with grant option;
grant SELECT (branch_id, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, daily_rate, deposit_amount, due_at, id, notes, odometer_in, odometer_out, organization_id, returned_at, start_at, status, total_amount, updated_at, vehicle_id) on table public.rental_contracts to postgres with grant option;
grant UPDATE (branch_id, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, daily_rate, deposit_amount, due_at, id, notes, odometer_in, odometer_out, organization_id, returned_at, start_at, status, total_amount, updated_at, vehicle_id) on table public.rental_contracts to postgres with grant option;
grant INSERT (branch_id, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, daily_rate, deposit_amount, due_at, id, notes, odometer_in, odometer_out, organization_id, returned_at, start_at, status, total_amount, updated_at, vehicle_id) on table public.rental_contracts to service_role;
grant REFERENCES (branch_id, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, daily_rate, deposit_amount, due_at, id, notes, odometer_in, odometer_out, organization_id, returned_at, start_at, status, total_amount, updated_at, vehicle_id) on table public.rental_contracts to service_role;
grant SELECT (branch_id, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, daily_rate, deposit_amount, due_at, id, notes, odometer_in, odometer_out, organization_id, returned_at, start_at, status, total_amount, updated_at, vehicle_id) on table public.rental_contracts to service_role;
grant UPDATE (branch_id, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, daily_rate, deposit_amount, due_at, id, notes, odometer_in, odometer_out, organization_id, returned_at, start_at, status, total_amount, updated_at, vehicle_id) on table public.rental_contracts to service_role;
grant INSERT (created_at, created_by, customer_id, estimate_number, grand_total, id, labor_total, line_items, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, updated_at, vehicle_id) on table public.repair_estimates to anon;
grant REFERENCES (created_at, created_by, customer_id, estimate_number, grand_total, id, labor_total, line_items, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, updated_at, vehicle_id) on table public.repair_estimates to anon;
grant SELECT (created_at, created_by, customer_id, estimate_number, grand_total, id, labor_total, line_items, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, updated_at, vehicle_id) on table public.repair_estimates to anon;
grant UPDATE (created_at, created_by, customer_id, estimate_number, grand_total, id, labor_total, line_items, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, updated_at, vehicle_id) on table public.repair_estimates to anon;
grant INSERT (created_at, created_by, customer_id, estimate_number, grand_total, id, labor_total, line_items, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, updated_at, vehicle_id) on table public.repair_estimates to authenticated;
grant REFERENCES (created_at, created_by, customer_id, estimate_number, grand_total, id, labor_total, line_items, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, updated_at, vehicle_id) on table public.repair_estimates to authenticated;
grant SELECT (created_at, created_by, customer_id, estimate_number, grand_total, id, labor_total, line_items, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, updated_at, vehicle_id) on table public.repair_estimates to authenticated;
grant UPDATE (created_at, created_by, customer_id, estimate_number, grand_total, id, labor_total, line_items, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, updated_at, vehicle_id) on table public.repair_estimates to authenticated;
grant INSERT (created_at, created_by, customer_id, estimate_number, grand_total, id, labor_total, line_items, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, updated_at, vehicle_id) on table public.repair_estimates to postgres with grant option;
grant REFERENCES (created_at, created_by, customer_id, estimate_number, grand_total, id, labor_total, line_items, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, updated_at, vehicle_id) on table public.repair_estimates to postgres with grant option;
grant SELECT (created_at, created_by, customer_id, estimate_number, grand_total, id, labor_total, line_items, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, updated_at, vehicle_id) on table public.repair_estimates to postgres with grant option;
grant UPDATE (created_at, created_by, customer_id, estimate_number, grand_total, id, labor_total, line_items, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, updated_at, vehicle_id) on table public.repair_estimates to postgres with grant option;
grant INSERT (created_at, created_by, customer_id, estimate_number, grand_total, id, labor_total, line_items, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, updated_at, vehicle_id) on table public.repair_estimates to service_role;
grant REFERENCES (created_at, created_by, customer_id, estimate_number, grand_total, id, labor_total, line_items, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, updated_at, vehicle_id) on table public.repair_estimates to service_role;
grant SELECT (created_at, created_by, customer_id, estimate_number, grand_total, id, labor_total, line_items, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, updated_at, vehicle_id) on table public.repair_estimates to service_role;
grant UPDATE (created_at, created_by, customer_id, estimate_number, grand_total, id, labor_total, line_items, materials_total, organization_id, parts_total, repair_order_id, status, tax_total, updated_at, vehicle_id) on table public.repair_estimates to service_role;
grant INSERT (branch_id, complaint, completed_at, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, diagnosis, id, opened_at, organization_id, repair_order_number, status, updated_at, vehicle_id) on table public.repair_orders to anon;
grant REFERENCES (branch_id, complaint, completed_at, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, diagnosis, id, opened_at, organization_id, repair_order_number, status, updated_at, vehicle_id) on table public.repair_orders to anon;
grant SELECT (branch_id, complaint, completed_at, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, diagnosis, id, opened_at, organization_id, repair_order_number, status, updated_at, vehicle_id) on table public.repair_orders to anon;
grant UPDATE (branch_id, complaint, completed_at, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, diagnosis, id, opened_at, organization_id, repair_order_number, status, updated_at, vehicle_id) on table public.repair_orders to anon;
grant INSERT (branch_id, complaint, completed_at, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, diagnosis, id, opened_at, organization_id, repair_order_number, status, updated_at, vehicle_id) on table public.repair_orders to authenticated;
grant REFERENCES (branch_id, complaint, completed_at, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, diagnosis, id, opened_at, organization_id, repair_order_number, status, updated_at, vehicle_id) on table public.repair_orders to authenticated;
grant SELECT (branch_id, complaint, completed_at, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, diagnosis, id, opened_at, organization_id, repair_order_number, status, updated_at, vehicle_id) on table public.repair_orders to authenticated;
grant UPDATE (branch_id, complaint, completed_at, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, diagnosis, id, opened_at, organization_id, repair_order_number, status, updated_at, vehicle_id) on table public.repair_orders to authenticated;
grant INSERT (branch_id, complaint, completed_at, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, diagnosis, id, opened_at, organization_id, repair_order_number, status, updated_at, vehicle_id) on table public.repair_orders to postgres with grant option;
grant REFERENCES (branch_id, complaint, completed_at, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, diagnosis, id, opened_at, organization_id, repair_order_number, status, updated_at, vehicle_id) on table public.repair_orders to postgres with grant option;
grant SELECT (branch_id, complaint, completed_at, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, diagnosis, id, opened_at, organization_id, repair_order_number, status, updated_at, vehicle_id) on table public.repair_orders to postgres with grant option;
grant UPDATE (branch_id, complaint, completed_at, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, diagnosis, id, opened_at, organization_id, repair_order_number, status, updated_at, vehicle_id) on table public.repair_orders to postgres with grant option;
grant INSERT (branch_id, complaint, completed_at, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, diagnosis, id, opened_at, organization_id, repair_order_number, status, updated_at, vehicle_id) on table public.repair_orders to service_role;
grant REFERENCES (branch_id, complaint, completed_at, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, diagnosis, id, opened_at, organization_id, repair_order_number, status, updated_at, vehicle_id) on table public.repair_orders to service_role;
grant SELECT (branch_id, complaint, completed_at, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, diagnosis, id, opened_at, organization_id, repair_order_number, status, updated_at, vehicle_id) on table public.repair_orders to service_role;
grant UPDATE (branch_id, complaint, completed_at, created_at, created_by, customer_email, customer_id, customer_name, customer_phone, diagnosis, id, opened_at, organization_id, repair_order_number, status, updated_at, vehicle_id) on table public.repair_orders to service_role;
grant INSERT (annual_price_cents, created_at, description, id, is_active, monthly_price_cents, pricing_status, product_code, product_name, product_type, requires_vendor_account, stripe_annual_price_id, stripe_monthly_price_id, updated_at, vendor_name) on table public.subscription_catalog to authenticated;
grant REFERENCES (annual_price_cents, created_at, description, id, is_active, monthly_price_cents, pricing_status, product_code, product_name, product_type, requires_vendor_account, stripe_annual_price_id, stripe_monthly_price_id, updated_at, vendor_name) on table public.subscription_catalog to authenticated;
grant SELECT (annual_price_cents, created_at, description, id, is_active, monthly_price_cents, pricing_status, product_code, product_name, product_type, requires_vendor_account, stripe_annual_price_id, stripe_monthly_price_id, updated_at, vendor_name) on table public.subscription_catalog to authenticated;
grant UPDATE (annual_price_cents, created_at, description, id, is_active, monthly_price_cents, pricing_status, product_code, product_name, product_type, requires_vendor_account, stripe_annual_price_id, stripe_monthly_price_id, updated_at, vendor_name) on table public.subscription_catalog to authenticated;
grant INSERT (annual_price_cents, created_at, description, id, is_active, monthly_price_cents, pricing_status, product_code, product_name, product_type, requires_vendor_account, stripe_annual_price_id, stripe_monthly_price_id, updated_at, vendor_name) on table public.subscription_catalog to postgres with grant option;
grant REFERENCES (annual_price_cents, created_at, description, id, is_active, monthly_price_cents, pricing_status, product_code, product_name, product_type, requires_vendor_account, stripe_annual_price_id, stripe_monthly_price_id, updated_at, vendor_name) on table public.subscription_catalog to postgres with grant option;
grant SELECT (annual_price_cents, created_at, description, id, is_active, monthly_price_cents, pricing_status, product_code, product_name, product_type, requires_vendor_account, stripe_annual_price_id, stripe_monthly_price_id, updated_at, vendor_name) on table public.subscription_catalog to postgres with grant option;
grant UPDATE (annual_price_cents, created_at, description, id, is_active, monthly_price_cents, pricing_status, product_code, product_name, product_type, requires_vendor_account, stripe_annual_price_id, stripe_monthly_price_id, updated_at, vendor_name) on table public.subscription_catalog to postgres with grant option;
grant INSERT (annual_price_cents, created_at, description, id, is_active, monthly_price_cents, pricing_status, product_code, product_name, product_type, requires_vendor_account, stripe_annual_price_id, stripe_monthly_price_id, updated_at, vendor_name) on table public.subscription_catalog to service_role;
grant REFERENCES (annual_price_cents, created_at, description, id, is_active, monthly_price_cents, pricing_status, product_code, product_name, product_type, requires_vendor_account, stripe_annual_price_id, stripe_monthly_price_id, updated_at, vendor_name) on table public.subscription_catalog to service_role;
grant SELECT (annual_price_cents, created_at, description, id, is_active, monthly_price_cents, pricing_status, product_code, product_name, product_type, requires_vendor_account, stripe_annual_price_id, stripe_monthly_price_id, updated_at, vendor_name) on table public.subscription_catalog to service_role;
grant UPDATE (annual_price_cents, created_at, description, id, is_active, monthly_price_cents, pricing_status, product_code, product_name, product_type, requires_vendor_account, stripe_annual_price_id, stripe_monthly_price_id, updated_at, vendor_name) on table public.subscription_catalog to service_role;
grant INSERT (annual_price_cents, created_at, description, id, included_locations, included_modules, included_users, is_active, monthly_price_cents, plan_code, plan_name, pricing_status, trial_days, updated_at) on table public.subscription_plans to authenticated;
grant REFERENCES (annual_price_cents, created_at, description, id, included_locations, included_modules, included_users, is_active, monthly_price_cents, plan_code, plan_name, pricing_status, trial_days, updated_at) on table public.subscription_plans to authenticated;
grant SELECT (annual_price_cents, created_at, description, id, included_locations, included_modules, included_users, is_active, monthly_price_cents, plan_code, plan_name, pricing_status, trial_days, updated_at) on table public.subscription_plans to authenticated;
grant UPDATE (annual_price_cents, created_at, description, id, included_locations, included_modules, included_users, is_active, monthly_price_cents, plan_code, plan_name, pricing_status, trial_days, updated_at) on table public.subscription_plans to authenticated;
grant INSERT (annual_price_cents, created_at, description, id, included_locations, included_modules, included_users, is_active, monthly_price_cents, plan_code, plan_name, pricing_status, trial_days, updated_at) on table public.subscription_plans to postgres with grant option;
grant REFERENCES (annual_price_cents, created_at, description, id, included_locations, included_modules, included_users, is_active, monthly_price_cents, plan_code, plan_name, pricing_status, trial_days, updated_at) on table public.subscription_plans to postgres with grant option;
grant SELECT (annual_price_cents, created_at, description, id, included_locations, included_modules, included_users, is_active, monthly_price_cents, plan_code, plan_name, pricing_status, trial_days, updated_at) on table public.subscription_plans to postgres with grant option;
grant UPDATE (annual_price_cents, created_at, description, id, included_locations, included_modules, included_users, is_active, monthly_price_cents, plan_code, plan_name, pricing_status, trial_days, updated_at) on table public.subscription_plans to postgres with grant option;
grant INSERT (annual_price_cents, created_at, description, id, included_locations, included_modules, included_users, is_active, monthly_price_cents, plan_code, plan_name, pricing_status, trial_days, updated_at) on table public.subscription_plans to service_role;
grant REFERENCES (annual_price_cents, created_at, description, id, included_locations, included_modules, included_users, is_active, monthly_price_cents, plan_code, plan_name, pricing_status, trial_days, updated_at) on table public.subscription_plans to service_role;
grant SELECT (annual_price_cents, created_at, description, id, included_locations, included_modules, included_users, is_active, monthly_price_cents, plan_code, plan_name, pricing_status, trial_days, updated_at) on table public.subscription_plans to service_role;
grant UPDATE (annual_price_cents, created_at, description, id, included_locations, included_modules, included_users, is_active, monthly_price_cents, plan_code, plan_name, pricing_status, trial_days, updated_at) on table public.subscription_plans to service_role;
grant INSERT (city, company_name, created_at, email, is_network_listed, latitude, longitude, organization_id, phone, postal_code, service_radius_miles, service_types, state, street_address, updated_at, verification_status) on table public.tow_company_profiles to anon;
grant REFERENCES (city, company_name, created_at, email, is_network_listed, latitude, longitude, organization_id, phone, postal_code, service_radius_miles, service_types, state, street_address, updated_at, verification_status) on table public.tow_company_profiles to anon;
grant SELECT (city, company_name, created_at, email, is_network_listed, latitude, longitude, organization_id, phone, postal_code, service_radius_miles, service_types, state, street_address, updated_at, verification_status) on table public.tow_company_profiles to anon;
grant UPDATE (city, company_name, created_at, email, is_network_listed, latitude, longitude, organization_id, phone, postal_code, service_radius_miles, service_types, state, street_address, updated_at, verification_status) on table public.tow_company_profiles to anon;
grant INSERT (city, company_name, created_at, email, is_network_listed, latitude, longitude, organization_id, phone, postal_code, service_radius_miles, service_types, state, street_address, updated_at, verification_status) on table public.tow_company_profiles to authenticated;
grant REFERENCES (city, company_name, created_at, email, is_network_listed, latitude, longitude, organization_id, phone, postal_code, service_radius_miles, service_types, state, street_address, updated_at, verification_status) on table public.tow_company_profiles to authenticated;
grant SELECT (city, company_name, created_at, email, is_network_listed, latitude, longitude, organization_id, phone, postal_code, service_radius_miles, service_types, state, street_address, updated_at, verification_status) on table public.tow_company_profiles to authenticated;
grant UPDATE (city, company_name, created_at, email, is_network_listed, latitude, longitude, organization_id, phone, postal_code, service_radius_miles, service_types, state, street_address, updated_at, verification_status) on table public.tow_company_profiles to authenticated;
grant INSERT (city, company_name, created_at, email, is_network_listed, latitude, longitude, organization_id, phone, postal_code, service_radius_miles, service_types, state, street_address, updated_at, verification_status) on table public.tow_company_profiles to postgres with grant option;
grant REFERENCES (city, company_name, created_at, email, is_network_listed, latitude, longitude, organization_id, phone, postal_code, service_radius_miles, service_types, state, street_address, updated_at, verification_status) on table public.tow_company_profiles to postgres with grant option;
grant SELECT (city, company_name, created_at, email, is_network_listed, latitude, longitude, organization_id, phone, postal_code, service_radius_miles, service_types, state, street_address, updated_at, verification_status) on table public.tow_company_profiles to postgres with grant option;
grant UPDATE (city, company_name, created_at, email, is_network_listed, latitude, longitude, organization_id, phone, postal_code, service_radius_miles, service_types, state, street_address, updated_at, verification_status) on table public.tow_company_profiles to postgres with grant option;
grant INSERT (city, company_name, created_at, email, is_network_listed, latitude, longitude, organization_id, phone, postal_code, service_radius_miles, service_types, state, street_address, updated_at, verification_status) on table public.tow_company_profiles to service_role;
grant REFERENCES (city, company_name, created_at, email, is_network_listed, latitude, longitude, organization_id, phone, postal_code, service_radius_miles, service_types, state, street_address, updated_at, verification_status) on table public.tow_company_profiles to service_role;
grant SELECT (city, company_name, created_at, email, is_network_listed, latitude, longitude, organization_id, phone, postal_code, service_radius_miles, service_types, state, street_address, updated_at, verification_status) on table public.tow_company_profiles to service_role;
grant UPDATE (city, company_name, created_at, email, is_network_listed, latitude, longitude, organization_id, phone, postal_code, service_radius_miles, service_types, state, street_address, updated_at, verification_status) on table public.tow_company_profiles to service_role;
grant INSERT (created_at, created_by, driver_status, email, full_name, id, notes, organization_id, phone) on table public.tow_drivers to anon;
grant REFERENCES (created_at, created_by, driver_status, email, full_name, id, notes, organization_id, phone) on table public.tow_drivers to anon;
grant SELECT (created_at, created_by, driver_status, email, full_name, id, notes, organization_id, phone) on table public.tow_drivers to anon;
grant UPDATE (created_at, created_by, driver_status, email, full_name, id, notes, organization_id, phone) on table public.tow_drivers to anon;
grant INSERT (created_at, created_by, driver_status, email, full_name, id, notes, organization_id, phone) on table public.tow_drivers to authenticated;
grant REFERENCES (created_at, created_by, driver_status, email, full_name, id, notes, organization_id, phone) on table public.tow_drivers to authenticated;
grant SELECT (created_at, created_by, driver_status, email, full_name, id, notes, organization_id, phone) on table public.tow_drivers to authenticated;
grant UPDATE (created_at, created_by, driver_status, email, full_name, id, notes, organization_id, phone) on table public.tow_drivers to authenticated;
grant INSERT (created_at, created_by, driver_status, email, full_name, id, notes, organization_id, phone) on table public.tow_drivers to postgres with grant option;
grant REFERENCES (created_at, created_by, driver_status, email, full_name, id, notes, organization_id, phone) on table public.tow_drivers to postgres with grant option;
grant SELECT (created_at, created_by, driver_status, email, full_name, id, notes, organization_id, phone) on table public.tow_drivers to postgres with grant option;
grant UPDATE (created_at, created_by, driver_status, email, full_name, id, notes, organization_id, phone) on table public.tow_drivers to postgres with grant option;
grant INSERT (created_at, created_by, driver_status, email, full_name, id, notes, organization_id, phone) on table public.tow_drivers to service_role;
grant REFERENCES (created_at, created_by, driver_status, email, full_name, id, notes, organization_id, phone) on table public.tow_drivers to service_role;
grant SELECT (created_at, created_by, driver_status, email, full_name, id, notes, organization_id, phone) on table public.tow_drivers to service_role;
grant UPDATE (created_at, created_by, driver_status, email, full_name, id, notes, organization_id, phone) on table public.tow_drivers to service_role;
grant INSERT (assigned_driver_id, assigned_truck_id, branch_id, created_at, created_by, customer_id, customer_name, customer_phone, delivery_address, id, job_number, job_status, notes, organization_id, pickup_address, quoted_price, scheduled_at, tow_type, updated_at, vehicle_make, vehicle_model, vehicle_vin, vehicle_year) on table public.tow_jobs to anon;
grant REFERENCES (assigned_driver_id, assigned_truck_id, branch_id, created_at, created_by, customer_id, customer_name, customer_phone, delivery_address, id, job_number, job_status, notes, organization_id, pickup_address, quoted_price, scheduled_at, tow_type, updated_at, vehicle_make, vehicle_model, vehicle_vin, vehicle_year) on table public.tow_jobs to anon;
grant SELECT (assigned_driver_id, assigned_truck_id, branch_id, created_at, created_by, customer_id, customer_name, customer_phone, delivery_address, id, job_number, job_status, notes, organization_id, pickup_address, quoted_price, scheduled_at, tow_type, updated_at, vehicle_make, vehicle_model, vehicle_vin, vehicle_year) on table public.tow_jobs to anon;
grant UPDATE (assigned_driver_id, assigned_truck_id, branch_id, created_at, created_by, customer_id, customer_name, customer_phone, delivery_address, id, job_number, job_status, notes, organization_id, pickup_address, quoted_price, scheduled_at, tow_type, updated_at, vehicle_make, vehicle_model, vehicle_vin, vehicle_year) on table public.tow_jobs to anon;
grant INSERT (assigned_driver_id, assigned_truck_id, branch_id, created_at, created_by, customer_id, customer_name, customer_phone, delivery_address, id, job_number, job_status, notes, organization_id, pickup_address, quoted_price, scheduled_at, tow_type, updated_at, vehicle_make, vehicle_model, vehicle_vin, vehicle_year) on table public.tow_jobs to authenticated;
grant REFERENCES (assigned_driver_id, assigned_truck_id, branch_id, created_at, created_by, customer_id, customer_name, customer_phone, delivery_address, id, job_number, job_status, notes, organization_id, pickup_address, quoted_price, scheduled_at, tow_type, updated_at, vehicle_make, vehicle_model, vehicle_vin, vehicle_year) on table public.tow_jobs to authenticated;
grant SELECT (assigned_driver_id, assigned_truck_id, branch_id, created_at, created_by, customer_id, customer_name, customer_phone, delivery_address, id, job_number, job_status, notes, organization_id, pickup_address, quoted_price, scheduled_at, tow_type, updated_at, vehicle_make, vehicle_model, vehicle_vin, vehicle_year) on table public.tow_jobs to authenticated;
grant UPDATE (assigned_driver_id, assigned_truck_id, branch_id, created_at, created_by, customer_id, customer_name, customer_phone, delivery_address, id, job_number, job_status, notes, organization_id, pickup_address, quoted_price, scheduled_at, tow_type, updated_at, vehicle_make, vehicle_model, vehicle_vin, vehicle_year) on table public.tow_jobs to authenticated;
grant INSERT (assigned_driver_id, assigned_truck_id, branch_id, created_at, created_by, customer_id, customer_name, customer_phone, delivery_address, id, job_number, job_status, notes, organization_id, pickup_address, quoted_price, scheduled_at, tow_type, updated_at, vehicle_make, vehicle_model, vehicle_vin, vehicle_year) on table public.tow_jobs to postgres with grant option;
grant REFERENCES (assigned_driver_id, assigned_truck_id, branch_id, created_at, created_by, customer_id, customer_name, customer_phone, delivery_address, id, job_number, job_status, notes, organization_id, pickup_address, quoted_price, scheduled_at, tow_type, updated_at, vehicle_make, vehicle_model, vehicle_vin, vehicle_year) on table public.tow_jobs to postgres with grant option;
grant SELECT (assigned_driver_id, assigned_truck_id, branch_id, created_at, created_by, customer_id, customer_name, customer_phone, delivery_address, id, job_number, job_status, notes, organization_id, pickup_address, quoted_price, scheduled_at, tow_type, updated_at, vehicle_make, vehicle_model, vehicle_vin, vehicle_year) on table public.tow_jobs to postgres with grant option;
grant UPDATE (assigned_driver_id, assigned_truck_id, branch_id, created_at, created_by, customer_id, customer_name, customer_phone, delivery_address, id, job_number, job_status, notes, organization_id, pickup_address, quoted_price, scheduled_at, tow_type, updated_at, vehicle_make, vehicle_model, vehicle_vin, vehicle_year) on table public.tow_jobs to postgres with grant option;
grant INSERT (assigned_driver_id, assigned_truck_id, branch_id, created_at, created_by, customer_id, customer_name, customer_phone, delivery_address, id, job_number, job_status, notes, organization_id, pickup_address, quoted_price, scheduled_at, tow_type, updated_at, vehicle_make, vehicle_model, vehicle_vin, vehicle_year) on table public.tow_jobs to service_role;
grant REFERENCES (assigned_driver_id, assigned_truck_id, branch_id, created_at, created_by, customer_id, customer_name, customer_phone, delivery_address, id, job_number, job_status, notes, organization_id, pickup_address, quoted_price, scheduled_at, tow_type, updated_at, vehicle_make, vehicle_model, vehicle_vin, vehicle_year) on table public.tow_jobs to service_role;
grant SELECT (assigned_driver_id, assigned_truck_id, branch_id, created_at, created_by, customer_id, customer_name, customer_phone, delivery_address, id, job_number, job_status, notes, organization_id, pickup_address, quoted_price, scheduled_at, tow_type, updated_at, vehicle_make, vehicle_model, vehicle_vin, vehicle_year) on table public.tow_jobs to service_role;
grant UPDATE (assigned_driver_id, assigned_truck_id, branch_id, created_at, created_by, customer_id, customer_name, customer_phone, delivery_address, id, job_number, job_status, notes, organization_id, pickup_address, quoted_price, scheduled_at, tow_type, updated_at, vehicle_make, vehicle_model, vehicle_vin, vehicle_year) on table public.tow_jobs to service_role;
grant INSERT (capacity_notes, created_at, created_by, id, license_plate, organization_id, truck_status, truck_type, unit_number, vin) on table public.tow_trucks to anon;
grant REFERENCES (capacity_notes, created_at, created_by, id, license_plate, organization_id, truck_status, truck_type, unit_number, vin) on table public.tow_trucks to anon;
grant SELECT (capacity_notes, created_at, created_by, id, license_plate, organization_id, truck_status, truck_type, unit_number, vin) on table public.tow_trucks to anon;
grant UPDATE (capacity_notes, created_at, created_by, id, license_plate, organization_id, truck_status, truck_type, unit_number, vin) on table public.tow_trucks to anon;
grant INSERT (capacity_notes, created_at, created_by, id, license_plate, organization_id, truck_status, truck_type, unit_number, vin) on table public.tow_trucks to authenticated;
grant REFERENCES (capacity_notes, created_at, created_by, id, license_plate, organization_id, truck_status, truck_type, unit_number, vin) on table public.tow_trucks to authenticated;
grant SELECT (capacity_notes, created_at, created_by, id, license_plate, organization_id, truck_status, truck_type, unit_number, vin) on table public.tow_trucks to authenticated;
grant UPDATE (capacity_notes, created_at, created_by, id, license_plate, organization_id, truck_status, truck_type, unit_number, vin) on table public.tow_trucks to authenticated;
grant INSERT (capacity_notes, created_at, created_by, id, license_plate, organization_id, truck_status, truck_type, unit_number, vin) on table public.tow_trucks to postgres with grant option;
grant REFERENCES (capacity_notes, created_at, created_by, id, license_plate, organization_id, truck_status, truck_type, unit_number, vin) on table public.tow_trucks to postgres with grant option;
grant SELECT (capacity_notes, created_at, created_by, id, license_plate, organization_id, truck_status, truck_type, unit_number, vin) on table public.tow_trucks to postgres with grant option;
grant UPDATE (capacity_notes, created_at, created_by, id, license_plate, organization_id, truck_status, truck_type, unit_number, vin) on table public.tow_trucks to postgres with grant option;
grant INSERT (capacity_notes, created_at, created_by, id, license_plate, organization_id, truck_status, truck_type, unit_number, vin) on table public.tow_trucks to service_role;
grant REFERENCES (capacity_notes, created_at, created_by, id, license_plate, organization_id, truck_status, truck_type, unit_number, vin) on table public.tow_trucks to service_role;
grant SELECT (capacity_notes, created_at, created_by, id, license_plate, organization_id, truck_status, truck_type, unit_number, vin) on table public.tow_trucks to service_role;
grant UPDATE (capacity_notes, created_at, created_by, id, license_plate, organization_id, truck_status, truck_type, unit_number, vin) on table public.tow_trucks to service_role;
grant INSERT (created_at, dedupe_key, entity_id, entity_type, id, message, notification_type, organization_id, read_at, title, user_id) on table public.user_notifications to anon;
grant REFERENCES (created_at, dedupe_key, entity_id, entity_type, id, message, notification_type, organization_id, read_at, title, user_id) on table public.user_notifications to anon;
grant SELECT (created_at, dedupe_key, entity_id, entity_type, id, message, notification_type, organization_id, read_at, title, user_id) on table public.user_notifications to anon;
grant UPDATE (created_at, dedupe_key, entity_id, entity_type, id, message, notification_type, organization_id, read_at, title, user_id) on table public.user_notifications to anon;
grant INSERT (created_at, dedupe_key, entity_id, entity_type, id, message, notification_type, organization_id, read_at, title, user_id) on table public.user_notifications to authenticated;
grant REFERENCES (created_at, dedupe_key, entity_id, entity_type, id, message, notification_type, organization_id, read_at, title, user_id) on table public.user_notifications to authenticated;
grant SELECT (created_at, dedupe_key, entity_id, entity_type, id, message, notification_type, organization_id, read_at, title, user_id) on table public.user_notifications to authenticated;
grant UPDATE (created_at, dedupe_key, entity_id, entity_type, id, message, notification_type, organization_id, read_at, title, user_id) on table public.user_notifications to authenticated;
grant INSERT (created_at, dedupe_key, entity_id, entity_type, id, message, notification_type, organization_id, read_at, title, user_id) on table public.user_notifications to postgres with grant option;
grant REFERENCES (created_at, dedupe_key, entity_id, entity_type, id, message, notification_type, organization_id, read_at, title, user_id) on table public.user_notifications to postgres with grant option;
grant SELECT (created_at, dedupe_key, entity_id, entity_type, id, message, notification_type, organization_id, read_at, title, user_id) on table public.user_notifications to postgres with grant option;
grant UPDATE (created_at, dedupe_key, entity_id, entity_type, id, message, notification_type, organization_id, read_at, title, user_id) on table public.user_notifications to postgres with grant option;
grant INSERT (created_at, dedupe_key, entity_id, entity_type, id, message, notification_type, organization_id, read_at, title, user_id) on table public.user_notifications to service_role;
grant REFERENCES (created_at, dedupe_key, entity_id, entity_type, id, message, notification_type, organization_id, read_at, title, user_id) on table public.user_notifications to service_role;
grant SELECT (created_at, dedupe_key, entity_id, entity_type, id, message, notification_type, organization_id, read_at, title, user_id) on table public.user_notifications to service_role;
grant UPDATE (created_at, dedupe_key, entity_id, entity_type, id, message, notification_type, organization_id, read_at, title, user_id) on table public.user_notifications to service_role;
grant INSERT (appraisal_date, buyer_fee_fixed, buyer_fee_percent, comparables, condition_grade, contingency_reserve, created_at, created_by, estimated_max_bid, exit_channel, id, odometer, organization_id, other_costs, reconditioning_cost, retail_market_value, source_notes, target_gross_profit, title_registration_cost, trade_in_value, transportation_cost, valuation_source, vehicle_id, wholesale_market_value) on table public.vehicle_appraisals to anon;
grant REFERENCES (appraisal_date, buyer_fee_fixed, buyer_fee_percent, comparables, condition_grade, contingency_reserve, created_at, created_by, estimated_max_bid, exit_channel, id, odometer, organization_id, other_costs, reconditioning_cost, retail_market_value, source_notes, target_gross_profit, title_registration_cost, trade_in_value, transportation_cost, valuation_source, vehicle_id, wholesale_market_value) on table public.vehicle_appraisals to anon;
grant SELECT (appraisal_date, buyer_fee_fixed, buyer_fee_percent, comparables, condition_grade, contingency_reserve, created_at, created_by, estimated_max_bid, exit_channel, id, odometer, organization_id, other_costs, reconditioning_cost, retail_market_value, source_notes, target_gross_profit, title_registration_cost, trade_in_value, transportation_cost, valuation_source, vehicle_id, wholesale_market_value) on table public.vehicle_appraisals to anon;
grant INSERT (appraisal_date, buyer_fee_fixed, buyer_fee_percent, comparables, condition_grade, contingency_reserve, created_at, created_by, estimated_max_bid, exit_channel, id, odometer, organization_id, other_costs, reconditioning_cost, retail_market_value, source_notes, target_gross_profit, title_registration_cost, trade_in_value, transportation_cost, valuation_source, vehicle_id, wholesale_market_value) on table public.vehicle_appraisals to authenticated;
grant REFERENCES (appraisal_date, buyer_fee_fixed, buyer_fee_percent, comparables, condition_grade, contingency_reserve, created_at, created_by, estimated_max_bid, exit_channel, id, odometer, organization_id, other_costs, reconditioning_cost, retail_market_value, source_notes, target_gross_profit, title_registration_cost, trade_in_value, transportation_cost, valuation_source, vehicle_id, wholesale_market_value) on table public.vehicle_appraisals to authenticated;
grant SELECT (appraisal_date, buyer_fee_fixed, buyer_fee_percent, comparables, condition_grade, contingency_reserve, created_at, created_by, estimated_max_bid, exit_channel, id, odometer, organization_id, other_costs, reconditioning_cost, retail_market_value, source_notes, target_gross_profit, title_registration_cost, trade_in_value, transportation_cost, valuation_source, vehicle_id, wholesale_market_value) on table public.vehicle_appraisals to authenticated;
grant INSERT (appraisal_date, buyer_fee_fixed, buyer_fee_percent, comparables, condition_grade, contingency_reserve, created_at, created_by, estimated_max_bid, exit_channel, id, odometer, organization_id, other_costs, reconditioning_cost, retail_market_value, source_notes, target_gross_profit, title_registration_cost, trade_in_value, transportation_cost, valuation_source, vehicle_id, wholesale_market_value) on table public.vehicle_appraisals to postgres with grant option;
grant REFERENCES (appraisal_date, buyer_fee_fixed, buyer_fee_percent, comparables, condition_grade, contingency_reserve, created_at, created_by, estimated_max_bid, exit_channel, id, odometer, organization_id, other_costs, reconditioning_cost, retail_market_value, source_notes, target_gross_profit, title_registration_cost, trade_in_value, transportation_cost, valuation_source, vehicle_id, wholesale_market_value) on table public.vehicle_appraisals to postgres with grant option;
grant SELECT (appraisal_date, buyer_fee_fixed, buyer_fee_percent, comparables, condition_grade, contingency_reserve, created_at, created_by, estimated_max_bid, exit_channel, id, odometer, organization_id, other_costs, reconditioning_cost, retail_market_value, source_notes, target_gross_profit, title_registration_cost, trade_in_value, transportation_cost, valuation_source, vehicle_id, wholesale_market_value) on table public.vehicle_appraisals to postgres with grant option;
grant UPDATE (appraisal_date, buyer_fee_fixed, buyer_fee_percent, comparables, condition_grade, contingency_reserve, created_at, created_by, estimated_max_bid, exit_channel, id, odometer, organization_id, other_costs, reconditioning_cost, retail_market_value, source_notes, target_gross_profit, title_registration_cost, trade_in_value, transportation_cost, valuation_source, vehicle_id, wholesale_market_value) on table public.vehicle_appraisals to postgres with grant option;
grant INSERT (appraisal_date, buyer_fee_fixed, buyer_fee_percent, comparables, condition_grade, contingency_reserve, created_at, created_by, estimated_max_bid, exit_channel, id, odometer, organization_id, other_costs, reconditioning_cost, retail_market_value, source_notes, target_gross_profit, title_registration_cost, trade_in_value, transportation_cost, valuation_source, vehicle_id, wholesale_market_value) on table public.vehicle_appraisals to service_role;
grant REFERENCES (appraisal_date, buyer_fee_fixed, buyer_fee_percent, comparables, condition_grade, contingency_reserve, created_at, created_by, estimated_max_bid, exit_channel, id, odometer, organization_id, other_costs, reconditioning_cost, retail_market_value, source_notes, target_gross_profit, title_registration_cost, trade_in_value, transportation_cost, valuation_source, vehicle_id, wholesale_market_value) on table public.vehicle_appraisals to service_role;
grant SELECT (appraisal_date, buyer_fee_fixed, buyer_fee_percent, comparables, condition_grade, contingency_reserve, created_at, created_by, estimated_max_bid, exit_channel, id, odometer, organization_id, other_costs, reconditioning_cost, retail_market_value, source_notes, target_gross_profit, title_registration_cost, trade_in_value, transportation_cost, valuation_source, vehicle_id, wholesale_market_value) on table public.vehicle_appraisals to service_role;
grant UPDATE (appraisal_date, buyer_fee_fixed, buyer_fee_percent, comparables, condition_grade, contingency_reserve, created_at, created_by, estimated_max_bid, exit_channel, id, odometer, organization_id, other_costs, reconditioning_cost, retail_market_value, source_notes, target_gross_profit, title_registration_cost, trade_in_value, transportation_cost, valuation_source, vehicle_id, wholesale_market_value) on table public.vehicle_appraisals to service_role;
grant INSERT (acquisition_method, auction_lot_number, auction_name, buyer_name, created_at, created_by, id, notes, organization_id, purchase_odometer, purchased_at, sale_channel, sale_odometer, seller_name, sold_at, updated_at, updated_by, vehicle_id) on table public.vehicle_deal_records to anon;
grant REFERENCES (acquisition_method, auction_lot_number, auction_name, buyer_name, created_at, created_by, id, notes, organization_id, purchase_odometer, purchased_at, sale_channel, sale_odometer, seller_name, sold_at, updated_at, updated_by, vehicle_id) on table public.vehicle_deal_records to anon;
grant SELECT (acquisition_method, auction_lot_number, auction_name, buyer_name, created_at, created_by, id, notes, organization_id, purchase_odometer, purchased_at, sale_channel, sale_odometer, seller_name, sold_at, updated_at, updated_by, vehicle_id) on table public.vehicle_deal_records to anon;
grant INSERT (acquisition_method, auction_lot_number, auction_name, buyer_name, created_at, created_by, id, notes, organization_id, purchase_odometer, purchased_at, sale_channel, sale_odometer, seller_name, sold_at, updated_at, updated_by, vehicle_id) on table public.vehicle_deal_records to authenticated;
grant REFERENCES (acquisition_method, auction_lot_number, auction_name, buyer_name, created_at, created_by, id, notes, organization_id, purchase_odometer, purchased_at, sale_channel, sale_odometer, seller_name, sold_at, updated_at, updated_by, vehicle_id) on table public.vehicle_deal_records to authenticated;
grant SELECT (acquisition_method, auction_lot_number, auction_name, buyer_name, created_at, created_by, id, notes, organization_id, purchase_odometer, purchased_at, sale_channel, sale_odometer, seller_name, sold_at, updated_at, updated_by, vehicle_id) on table public.vehicle_deal_records to authenticated;
grant UPDATE (acquisition_method, auction_lot_number, auction_name, buyer_name, notes, purchase_odometer, purchased_at, sale_channel, sale_odometer, seller_name, sold_at, updated_at, updated_by) on table public.vehicle_deal_records to authenticated;
grant INSERT (acquisition_method, auction_lot_number, auction_name, buyer_name, created_at, created_by, id, notes, organization_id, purchase_odometer, purchased_at, sale_channel, sale_odometer, seller_name, sold_at, updated_at, updated_by, vehicle_id) on table public.vehicle_deal_records to postgres with grant option;
grant REFERENCES (acquisition_method, auction_lot_number, auction_name, buyer_name, created_at, created_by, id, notes, organization_id, purchase_odometer, purchased_at, sale_channel, sale_odometer, seller_name, sold_at, updated_at, updated_by, vehicle_id) on table public.vehicle_deal_records to postgres with grant option;
grant SELECT (acquisition_method, auction_lot_number, auction_name, buyer_name, created_at, created_by, id, notes, organization_id, purchase_odometer, purchased_at, sale_channel, sale_odometer, seller_name, sold_at, updated_at, updated_by, vehicle_id) on table public.vehicle_deal_records to postgres with grant option;
grant UPDATE (acquisition_method, auction_lot_number, auction_name, buyer_name, created_at, created_by, id, notes, organization_id, purchase_odometer, purchased_at, sale_channel, sale_odometer, seller_name, sold_at, updated_at, updated_by, vehicle_id) on table public.vehicle_deal_records to postgres with grant option;
grant INSERT (acquisition_method, auction_lot_number, auction_name, buyer_name, created_at, created_by, id, notes, organization_id, purchase_odometer, purchased_at, sale_channel, sale_odometer, seller_name, sold_at, updated_at, updated_by, vehicle_id) on table public.vehicle_deal_records to service_role;
grant REFERENCES (acquisition_method, auction_lot_number, auction_name, buyer_name, created_at, created_by, id, notes, organization_id, purchase_odometer, purchased_at, sale_channel, sale_odometer, seller_name, sold_at, updated_at, updated_by, vehicle_id) on table public.vehicle_deal_records to service_role;
grant SELECT (acquisition_method, auction_lot_number, auction_name, buyer_name, created_at, created_by, id, notes, organization_id, purchase_odometer, purchased_at, sale_channel, sale_odometer, seller_name, sold_at, updated_at, updated_by, vehicle_id) on table public.vehicle_deal_records to service_role;
grant UPDATE (acquisition_method, auction_lot_number, auction_name, buyer_name, created_at, created_by, id, notes, organization_id, purchase_odometer, purchased_at, sale_channel, sale_odometer, seller_name, sold_at, updated_at, updated_by, vehicle_id) on table public.vehicle_deal_records to service_role;
grant INSERT (caption, captured_at, created_at, created_by, id, inspection_id, organization_id, photo_category, storage_path, vehicle_id) on table public.vehicle_inspection_photos to anon;
grant REFERENCES (caption, captured_at, created_at, created_by, id, inspection_id, organization_id, photo_category, storage_path, vehicle_id) on table public.vehicle_inspection_photos to anon;
grant SELECT (caption, captured_at, created_at, created_by, id, inspection_id, organization_id, photo_category, storage_path, vehicle_id) on table public.vehicle_inspection_photos to anon;
grant INSERT (caption, captured_at, created_at, created_by, id, inspection_id, organization_id, photo_category, storage_path, vehicle_id) on table public.vehicle_inspection_photos to authenticated;
grant REFERENCES (caption, captured_at, created_at, created_by, id, inspection_id, organization_id, photo_category, storage_path, vehicle_id) on table public.vehicle_inspection_photos to authenticated;
grant SELECT (caption, captured_at, created_at, created_by, id, inspection_id, organization_id, photo_category, storage_path, vehicle_id) on table public.vehicle_inspection_photos to authenticated;
grant INSERT (caption, captured_at, created_at, created_by, id, inspection_id, organization_id, photo_category, storage_path, vehicle_id) on table public.vehicle_inspection_photos to postgres with grant option;
grant REFERENCES (caption, captured_at, created_at, created_by, id, inspection_id, organization_id, photo_category, storage_path, vehicle_id) on table public.vehicle_inspection_photos to postgres with grant option;
grant SELECT (caption, captured_at, created_at, created_by, id, inspection_id, organization_id, photo_category, storage_path, vehicle_id) on table public.vehicle_inspection_photos to postgres with grant option;
grant UPDATE (caption, captured_at, created_at, created_by, id, inspection_id, organization_id, photo_category, storage_path, vehicle_id) on table public.vehicle_inspection_photos to postgres with grant option;
grant INSERT (caption, captured_at, created_at, created_by, id, inspection_id, organization_id, photo_category, storage_path, vehicle_id) on table public.vehicle_inspection_photos to service_role;
grant REFERENCES (caption, captured_at, created_at, created_by, id, inspection_id, organization_id, photo_category, storage_path, vehicle_id) on table public.vehicle_inspection_photos to service_role;
grant SELECT (caption, captured_at, created_at, created_by, id, inspection_id, organization_id, photo_category, storage_path, vehicle_id) on table public.vehicle_inspection_photos to service_role;
grant UPDATE (caption, captured_at, created_at, created_by, id, inspection_id, organization_id, photo_category, storage_path, vehicle_id) on table public.vehicle_inspection_photos to service_role;
grant INSERT (checklist, completed_at, completed_by, created_at, created_by, damage_summary, id, inspection_date, inspection_type, notes, odometer, organization_id, overall_condition, status, updated_at, vehicle_id) on table public.vehicle_inspections to anon;
grant REFERENCES (checklist, completed_at, completed_by, created_at, created_by, damage_summary, id, inspection_date, inspection_type, notes, odometer, organization_id, overall_condition, status, updated_at, vehicle_id) on table public.vehicle_inspections to anon;
grant SELECT (checklist, completed_at, completed_by, created_at, created_by, damage_summary, id, inspection_date, inspection_type, notes, odometer, organization_id, overall_condition, status, updated_at, vehicle_id) on table public.vehicle_inspections to anon;
grant UPDATE (checklist, completed_at, completed_by, created_at, created_by, damage_summary, id, inspection_date, inspection_type, notes, odometer, organization_id, overall_condition, status, updated_at, vehicle_id) on table public.vehicle_inspections to anon;
grant INSERT (checklist, completed_at, completed_by, created_at, created_by, damage_summary, id, inspection_date, inspection_type, notes, odometer, organization_id, overall_condition, status, updated_at, vehicle_id) on table public.vehicle_inspections to authenticated;
grant REFERENCES (checklist, completed_at, completed_by, created_at, created_by, damage_summary, id, inspection_date, inspection_type, notes, odometer, organization_id, overall_condition, status, updated_at, vehicle_id) on table public.vehicle_inspections to authenticated;
grant SELECT (checklist, completed_at, completed_by, created_at, created_by, damage_summary, id, inspection_date, inspection_type, notes, odometer, organization_id, overall_condition, status, updated_at, vehicle_id) on table public.vehicle_inspections to authenticated;
grant UPDATE (checklist, completed_at, completed_by, damage_summary, inspection_date, inspection_type, notes, odometer, overall_condition, status, updated_at) on table public.vehicle_inspections to authenticated;
grant INSERT (checklist, completed_at, completed_by, created_at, created_by, damage_summary, id, inspection_date, inspection_type, notes, odometer, organization_id, overall_condition, status, updated_at, vehicle_id) on table public.vehicle_inspections to postgres with grant option;
grant REFERENCES (checklist, completed_at, completed_by, created_at, created_by, damage_summary, id, inspection_date, inspection_type, notes, odometer, organization_id, overall_condition, status, updated_at, vehicle_id) on table public.vehicle_inspections to postgres with grant option;
grant SELECT (checklist, completed_at, completed_by, created_at, created_by, damage_summary, id, inspection_date, inspection_type, notes, odometer, organization_id, overall_condition, status, updated_at, vehicle_id) on table public.vehicle_inspections to postgres with grant option;
grant UPDATE (checklist, completed_at, completed_by, created_at, created_by, damage_summary, id, inspection_date, inspection_type, notes, odometer, organization_id, overall_condition, status, updated_at, vehicle_id) on table public.vehicle_inspections to postgres with grant option;
grant INSERT (checklist, completed_at, completed_by, created_at, created_by, damage_summary, id, inspection_date, inspection_type, notes, odometer, organization_id, overall_condition, status, updated_at, vehicle_id) on table public.vehicle_inspections to service_role;
grant REFERENCES (checklist, completed_at, completed_by, created_at, created_by, damage_summary, id, inspection_date, inspection_type, notes, odometer, organization_id, overall_condition, status, updated_at, vehicle_id) on table public.vehicle_inspections to service_role;
grant SELECT (checklist, completed_at, completed_by, created_at, created_by, damage_summary, id, inspection_date, inspection_type, notes, odometer, organization_id, overall_condition, status, updated_at, vehicle_id) on table public.vehicle_inspections to service_role;
grant UPDATE (checklist, completed_at, completed_by, created_at, created_by, damage_summary, id, inspection_date, inspection_type, notes, odometer, organization_id, overall_condition, status, updated_at, vehicle_id) on table public.vehicle_inspections to service_role;
grant INSERT (amount, amount_kind, counterparty, created_at, created_by, currency, event_date, event_type, id, lifecycle_stage, linked_entity_id, linked_entity_type, notes, odometer, organization_id, source, vehicle_id) on table public.vehicle_lifecycle_events to authenticated;
grant SELECT (amount, amount_kind, counterparty, created_at, created_by, currency, event_date, event_type, id, lifecycle_stage, linked_entity_id, linked_entity_type, notes, odometer, organization_id, source, vehicle_id) on table public.vehicle_lifecycle_events to authenticated;
grant INSERT (amount, amount_kind, counterparty, created_at, created_by, currency, event_date, event_type, id, lifecycle_stage, linked_entity_id, linked_entity_type, notes, odometer, organization_id, source, vehicle_id) on table public.vehicle_lifecycle_events to postgres with grant option;
grant REFERENCES (amount, amount_kind, counterparty, created_at, created_by, currency, event_date, event_type, id, lifecycle_stage, linked_entity_id, linked_entity_type, notes, odometer, organization_id, source, vehicle_id) on table public.vehicle_lifecycle_events to postgres with grant option;
grant SELECT (amount, amount_kind, counterparty, created_at, created_by, currency, event_date, event_type, id, lifecycle_stage, linked_entity_id, linked_entity_type, notes, odometer, organization_id, source, vehicle_id) on table public.vehicle_lifecycle_events to postgres with grant option;
grant UPDATE (amount, amount_kind, counterparty, created_at, created_by, currency, event_date, event_type, id, lifecycle_stage, linked_entity_id, linked_entity_type, notes, odometer, organization_id, source, vehicle_id) on table public.vehicle_lifecycle_events to postgres with grant option;
grant INSERT (amount, amount_kind, counterparty, created_at, created_by, currency, event_date, event_type, id, lifecycle_stage, linked_entity_id, linked_entity_type, notes, odometer, organization_id, source, vehicle_id) on table public.vehicle_lifecycle_events to service_role;
grant REFERENCES (amount, amount_kind, counterparty, created_at, created_by, currency, event_date, event_type, id, lifecycle_stage, linked_entity_id, linked_entity_type, notes, odometer, organization_id, source, vehicle_id) on table public.vehicle_lifecycle_events to service_role;
grant SELECT (amount, amount_kind, counterparty, created_at, created_by, currency, event_date, event_type, id, lifecycle_stage, linked_entity_id, linked_entity_type, notes, odometer, organization_id, source, vehicle_id) on table public.vehicle_lifecycle_events to service_role;
grant UPDATE (amount, amount_kind, counterparty, created_at, created_by, currency, event_date, event_type, id, lifecycle_stage, linked_entity_id, linked_entity_type, notes, odometer, organization_id, source, vehicle_id) on table public.vehicle_lifecycle_events to service_role;
grant INSERT (category, cost, created_at, created_by, description, id, mileage, next_service_date, notes, organization_id, service_date, status, updated_at, vehicle_id, vendor) on table public.vehicle_maintenance to anon;
grant REFERENCES (category, cost, created_at, created_by, description, id, mileage, next_service_date, notes, organization_id, service_date, status, updated_at, vehicle_id, vendor) on table public.vehicle_maintenance to anon;
grant SELECT (category, cost, created_at, created_by, description, id, mileage, next_service_date, notes, organization_id, service_date, status, updated_at, vehicle_id, vendor) on table public.vehicle_maintenance to anon;
grant UPDATE (category, cost, created_at, created_by, description, id, mileage, next_service_date, notes, organization_id, service_date, status, updated_at, vehicle_id, vendor) on table public.vehicle_maintenance to anon;
grant INSERT (category, cost, created_at, created_by, description, id, mileage, next_service_date, notes, organization_id, service_date, status, updated_at, vehicle_id, vendor) on table public.vehicle_maintenance to authenticated;
grant REFERENCES (category, cost, created_at, created_by, description, id, mileage, next_service_date, notes, organization_id, service_date, status, updated_at, vehicle_id, vendor) on table public.vehicle_maintenance to authenticated;
grant SELECT (category, cost, created_at, created_by, description, id, mileage, next_service_date, notes, organization_id, service_date, status, updated_at, vehicle_id, vendor) on table public.vehicle_maintenance to authenticated;
grant UPDATE (category, cost, created_at, created_by, description, id, mileage, next_service_date, notes, organization_id, service_date, status, updated_at, vehicle_id, vendor) on table public.vehicle_maintenance to authenticated;
grant INSERT (category, cost, created_at, created_by, description, id, mileage, next_service_date, notes, organization_id, service_date, status, updated_at, vehicle_id, vendor) on table public.vehicle_maintenance to postgres with grant option;
grant REFERENCES (category, cost, created_at, created_by, description, id, mileage, next_service_date, notes, organization_id, service_date, status, updated_at, vehicle_id, vendor) on table public.vehicle_maintenance to postgres with grant option;
grant SELECT (category, cost, created_at, created_by, description, id, mileage, next_service_date, notes, organization_id, service_date, status, updated_at, vehicle_id, vendor) on table public.vehicle_maintenance to postgres with grant option;
grant UPDATE (category, cost, created_at, created_by, description, id, mileage, next_service_date, notes, organization_id, service_date, status, updated_at, vehicle_id, vendor) on table public.vehicle_maintenance to postgres with grant option;
grant INSERT (category, cost, created_at, created_by, description, id, mileage, next_service_date, notes, organization_id, service_date, status, updated_at, vehicle_id, vendor) on table public.vehicle_maintenance to service_role;
grant REFERENCES (category, cost, created_at, created_by, description, id, mileage, next_service_date, notes, organization_id, service_date, status, updated_at, vehicle_id, vendor) on table public.vehicle_maintenance to service_role;
grant SELECT (category, cost, created_at, created_by, description, id, mileage, next_service_date, notes, organization_id, service_date, status, updated_at, vehicle_id, vendor) on table public.vehicle_maintenance to service_role;
grant UPDATE (category, cost, created_at, created_by, description, id, mileage, next_service_date, notes, organization_id, service_date, status, updated_at, vehicle_id, vendor) on table public.vehicle_maintenance to service_role;
grant INSERT (counterparty, created_at, created_by, event_date, event_type, id, notes, odometer, organization_id, owner_name, source, title_state, title_status, vehicle_id) on table public.vehicle_ownership_events to authenticated;
grant SELECT (counterparty, created_at, created_by, event_date, event_type, id, notes, odometer, organization_id, owner_name, source, title_state, title_status, vehicle_id) on table public.vehicle_ownership_events to authenticated;
grant INSERT (counterparty, created_at, created_by, event_date, event_type, id, notes, odometer, organization_id, owner_name, source, title_state, title_status, vehicle_id) on table public.vehicle_ownership_events to postgres with grant option;
grant REFERENCES (counterparty, created_at, created_by, event_date, event_type, id, notes, odometer, organization_id, owner_name, source, title_state, title_status, vehicle_id) on table public.vehicle_ownership_events to postgres with grant option;
grant SELECT (counterparty, created_at, created_by, event_date, event_type, id, notes, odometer, organization_id, owner_name, source, title_state, title_status, vehicle_id) on table public.vehicle_ownership_events to postgres with grant option;
grant UPDATE (counterparty, created_at, created_by, event_date, event_type, id, notes, odometer, organization_id, owner_name, source, title_state, title_status, vehicle_id) on table public.vehicle_ownership_events to postgres with grant option;
grant INSERT (counterparty, created_at, created_by, event_date, event_type, id, notes, odometer, organization_id, owner_name, source, title_state, title_status, vehicle_id) on table public.vehicle_ownership_events to service_role;
grant REFERENCES (counterparty, created_at, created_by, event_date, event_type, id, notes, odometer, organization_id, owner_name, source, title_state, title_status, vehicle_id) on table public.vehicle_ownership_events to service_role;
grant SELECT (counterparty, created_at, created_by, event_date, event_type, id, notes, odometer, organization_id, owner_name, source, title_state, title_status, vehicle_id) on table public.vehicle_ownership_events to service_role;
grant UPDATE (counterparty, created_at, created_by, event_date, event_type, id, notes, odometer, organization_id, owner_name, source, title_state, title_status, vehicle_id) on table public.vehicle_ownership_events to service_role;
grant INSERT (campaign_number, component, consequence, created_at, created_by, id, last_checked_at, notes, organization_id, remedy, report_date, source, source_url, status, summary, updated_at, vehicle_id, verified_at) on table public.vehicle_recall_records to authenticated;
grant SELECT (campaign_number, component, consequence, created_at, created_by, id, last_checked_at, notes, organization_id, remedy, report_date, source, source_url, status, summary, updated_at, vehicle_id, verified_at) on table public.vehicle_recall_records to authenticated;
grant UPDATE (last_checked_at, notes, status, updated_at, verified_at) on table public.vehicle_recall_records to authenticated;
grant INSERT (campaign_number, component, consequence, created_at, created_by, id, last_checked_at, notes, organization_id, remedy, report_date, source, source_url, status, summary, updated_at, vehicle_id, verified_at) on table public.vehicle_recall_records to postgres with grant option;
grant REFERENCES (campaign_number, component, consequence, created_at, created_by, id, last_checked_at, notes, organization_id, remedy, report_date, source, source_url, status, summary, updated_at, vehicle_id, verified_at) on table public.vehicle_recall_records to postgres with grant option;
grant SELECT (campaign_number, component, consequence, created_at, created_by, id, last_checked_at, notes, organization_id, remedy, report_date, source, source_url, status, summary, updated_at, vehicle_id, verified_at) on table public.vehicle_recall_records to postgres with grant option;
grant UPDATE (campaign_number, component, consequence, created_at, created_by, id, last_checked_at, notes, organization_id, remedy, report_date, source, source_url, status, summary, updated_at, vehicle_id, verified_at) on table public.vehicle_recall_records to postgres with grant option;
grant INSERT (campaign_number, component, consequence, created_at, created_by, id, last_checked_at, notes, organization_id, remedy, report_date, source, source_url, status, summary, updated_at, vehicle_id, verified_at) on table public.vehicle_recall_records to service_role;
grant REFERENCES (campaign_number, component, consequence, created_at, created_by, id, last_checked_at, notes, organization_id, remedy, report_date, source, source_url, status, summary, updated_at, vehicle_id, verified_at) on table public.vehicle_recall_records to service_role;
grant SELECT (campaign_number, component, consequence, created_at, created_by, id, last_checked_at, notes, organization_id, remedy, report_date, source, source_url, status, summary, updated_at, vehicle_id, verified_at) on table public.vehicle_recall_records to service_role;
grant UPDATE (campaign_number, component, consequence, created_at, created_by, id, last_checked_at, notes, organization_id, remedy, report_date, source, source_url, status, summary, updated_at, vehicle_id, verified_at) on table public.vehicle_recall_records to service_role;
grant INSERT (created_at, id, imported_at, organization_id, provider, provider_order_id, provider_reference, report_data, report_notes, report_status, report_type, requested_by, source_url, vehicle_id, vin) on table public.vehicle_reports to anon;
grant REFERENCES (created_at, id, imported_at, organization_id, provider, provider_order_id, provider_reference, report_data, report_notes, report_status, report_type, requested_by, source_url, vehicle_id, vin) on table public.vehicle_reports to anon;
grant SELECT (created_at, id, imported_at, organization_id, provider, provider_order_id, provider_reference, report_data, report_notes, report_status, report_type, requested_by, source_url, vehicle_id, vin) on table public.vehicle_reports to anon;
grant UPDATE (created_at, id, imported_at, organization_id, provider, provider_order_id, provider_reference, report_data, report_notes, report_status, report_type, requested_by, source_url, vehicle_id, vin) on table public.vehicle_reports to anon;
grant INSERT (created_at, id, imported_at, organization_id, provider, provider_order_id, provider_reference, report_data, report_notes, report_status, report_type, requested_by, source_url, vehicle_id, vin) on table public.vehicle_reports to authenticated;
grant REFERENCES (created_at, id, imported_at, organization_id, provider, provider_order_id, provider_reference, report_data, report_notes, report_status, report_type, requested_by, source_url, vehicle_id, vin) on table public.vehicle_reports to authenticated;
grant SELECT (created_at, id, imported_at, organization_id, provider, provider_order_id, provider_reference, report_data, report_notes, report_status, report_type, requested_by, source_url, vehicle_id, vin) on table public.vehicle_reports to authenticated;
grant UPDATE (imported_at, provider_order_id, provider_reference, report_data, report_notes, report_status, report_type, source_url) on table public.vehicle_reports to authenticated;
grant INSERT (created_at, id, imported_at, organization_id, provider, provider_order_id, provider_reference, report_data, report_notes, report_status, report_type, requested_by, source_url, vehicle_id, vin) on table public.vehicle_reports to postgres with grant option;
grant REFERENCES (created_at, id, imported_at, organization_id, provider, provider_order_id, provider_reference, report_data, report_notes, report_status, report_type, requested_by, source_url, vehicle_id, vin) on table public.vehicle_reports to postgres with grant option;
grant SELECT (created_at, id, imported_at, organization_id, provider, provider_order_id, provider_reference, report_data, report_notes, report_status, report_type, requested_by, source_url, vehicle_id, vin) on table public.vehicle_reports to postgres with grant option;
grant UPDATE (created_at, id, imported_at, organization_id, provider, provider_order_id, provider_reference, report_data, report_notes, report_status, report_type, requested_by, source_url, vehicle_id, vin) on table public.vehicle_reports to postgres with grant option;
grant INSERT (created_at, id, imported_at, organization_id, provider, provider_order_id, provider_reference, report_data, report_notes, report_status, report_type, requested_by, source_url, vehicle_id, vin) on table public.vehicle_reports to service_role;
grant REFERENCES (created_at, id, imported_at, organization_id, provider, provider_order_id, provider_reference, report_data, report_notes, report_status, report_type, requested_by, source_url, vehicle_id, vin) on table public.vehicle_reports to service_role;
grant SELECT (created_at, id, imported_at, organization_id, provider, provider_order_id, provider_reference, report_data, report_notes, report_status, report_type, requested_by, source_url, vehicle_id, vin) on table public.vehicle_reports to service_role;
grant UPDATE (created_at, id, imported_at, organization_id, provider, provider_order_id, provider_reference, report_data, report_notes, report_status, report_type, requested_by, source_url, vehicle_id, vin) on table public.vehicle_reports to service_role;
grant INSERT (completed_at, completed_by, created_at, created_by, description, due_date, due_mileage, id, organization_id, reminder_type, status, updated_at, vehicle_id) on table public.vehicle_service_reminders to authenticated;
grant SELECT (completed_at, completed_by, created_at, created_by, description, due_date, due_mileage, id, organization_id, reminder_type, status, updated_at, vehicle_id) on table public.vehicle_service_reminders to authenticated;
grant UPDATE (completed_at, completed_by, description, due_date, due_mileage, reminder_type, status, updated_at) on table public.vehicle_service_reminders to authenticated;
grant INSERT (completed_at, completed_by, created_at, created_by, description, due_date, due_mileage, id, organization_id, reminder_type, status, updated_at, vehicle_id) on table public.vehicle_service_reminders to postgres with grant option;
grant REFERENCES (completed_at, completed_by, created_at, created_by, description, due_date, due_mileage, id, organization_id, reminder_type, status, updated_at, vehicle_id) on table public.vehicle_service_reminders to postgres with grant option;
grant SELECT (completed_at, completed_by, created_at, created_by, description, due_date, due_mileage, id, organization_id, reminder_type, status, updated_at, vehicle_id) on table public.vehicle_service_reminders to postgres with grant option;
grant UPDATE (completed_at, completed_by, created_at, created_by, description, due_date, due_mileage, id, organization_id, reminder_type, status, updated_at, vehicle_id) on table public.vehicle_service_reminders to postgres with grant option;
grant INSERT (completed_at, completed_by, created_at, created_by, description, due_date, due_mileage, id, organization_id, reminder_type, status, updated_at, vehicle_id) on table public.vehicle_service_reminders to service_role;
grant REFERENCES (completed_at, completed_by, created_at, created_by, description, due_date, due_mileage, id, organization_id, reminder_type, status, updated_at, vehicle_id) on table public.vehicle_service_reminders to service_role;
grant SELECT (completed_at, completed_by, created_at, created_by, description, due_date, due_mileage, id, organization_id, reminder_type, status, updated_at, vehicle_id) on table public.vehicle_service_reminders to service_role;
grant UPDATE (completed_at, completed_by, created_at, created_by, description, due_date, due_mileage, id, organization_id, reminder_type, status, updated_at, vehicle_id) on table public.vehicle_service_reminders to service_role;
grant INSERT (body_style, branch_id, created_at, created_by, customer_id, drivetrain, engine, exterior_color, id, interior_color, make, mileage, model, notes, organization_id, status, stock_number, transmission, "trim", updated_at, vin, year) on table public.vehicles to anon;
grant REFERENCES (body_style, branch_id, created_at, created_by, customer_id, drivetrain, engine, exterior_color, id, interior_color, make, mileage, model, notes, organization_id, status, stock_number, transmission, "trim", updated_at, vin, year) on table public.vehicles to anon;
grant SELECT (body_style, branch_id, created_at, created_by, customer_id, drivetrain, engine, exterior_color, id, interior_color, make, mileage, model, notes, organization_id, status, stock_number, transmission, "trim", updated_at, vin, year) on table public.vehicles to anon;
grant UPDATE (body_style, branch_id, created_at, created_by, customer_id, drivetrain, engine, exterior_color, id, interior_color, make, mileage, model, notes, organization_id, status, stock_number, transmission, "trim", updated_at, vin, year) on table public.vehicles to anon;
grant INSERT (body_style, branch_id, created_at, created_by, customer_id, drivetrain, engine, exterior_color, id, interior_color, make, mileage, model, notes, organization_id, status, stock_number, transmission, "trim", updated_at, vin, year) on table public.vehicles to authenticated;
grant REFERENCES (body_style, branch_id, created_at, created_by, customer_id, drivetrain, engine, exterior_color, id, interior_color, make, mileage, model, notes, organization_id, status, stock_number, transmission, "trim", updated_at, vin, year) on table public.vehicles to authenticated;
grant SELECT (body_style, branch_id, created_at, created_by, customer_id, drivetrain, engine, exterior_color, id, interior_color, make, mileage, model, notes, organization_id, status, stock_number, transmission, "trim", updated_at, vin, year) on table public.vehicles to authenticated;
grant UPDATE (body_style, branch_id, created_at, created_by, customer_id, drivetrain, engine, exterior_color, id, interior_color, make, mileage, model, notes, organization_id, status, stock_number, transmission, "trim", updated_at, vin, year) on table public.vehicles to authenticated;
grant INSERT (body_style, branch_id, created_at, created_by, customer_id, drivetrain, engine, exterior_color, id, interior_color, make, mileage, model, notes, organization_id, status, stock_number, transmission, "trim", updated_at, vin, year) on table public.vehicles to postgres with grant option;
grant REFERENCES (body_style, branch_id, created_at, created_by, customer_id, drivetrain, engine, exterior_color, id, interior_color, make, mileage, model, notes, organization_id, status, stock_number, transmission, "trim", updated_at, vin, year) on table public.vehicles to postgres with grant option;
grant SELECT (body_style, branch_id, created_at, created_by, customer_id, drivetrain, engine, exterior_color, id, interior_color, make, mileage, model, notes, organization_id, status, stock_number, transmission, "trim", updated_at, vin, year) on table public.vehicles to postgres with grant option;
grant UPDATE (body_style, branch_id, created_at, created_by, customer_id, drivetrain, engine, exterior_color, id, interior_color, make, mileage, model, notes, organization_id, status, stock_number, transmission, "trim", updated_at, vin, year) on table public.vehicles to postgres with grant option;
grant INSERT (body_style, branch_id, created_at, created_by, customer_id, drivetrain, engine, exterior_color, id, interior_color, make, mileage, model, notes, organization_id, status, stock_number, transmission, "trim", updated_at, vin, year) on table public.vehicles to service_role;
grant REFERENCES (body_style, branch_id, created_at, created_by, customer_id, drivetrain, engine, exterior_color, id, interior_color, make, mileage, model, notes, organization_id, status, stock_number, transmission, "trim", updated_at, vin, year) on table public.vehicles to service_role;
grant SELECT (body_style, branch_id, created_at, created_by, customer_id, drivetrain, engine, exterior_color, id, interior_color, make, mileage, model, notes, organization_id, status, stock_number, transmission, "trim", updated_at, vin, year) on table public.vehicles to service_role;
grant UPDATE (body_style, branch_id, created_at, created_by, customer_id, drivetrain, engine, exterior_color, id, interior_color, make, mileage, model, notes, organization_id, status, stock_number, transmission, "trim", updated_at, vin, year) on table public.vehicles to service_role;

-- Function execute grants
grant execute on function private.has_org_module_access(p_organization_id uuid, p_product_codes text[]) to authenticated;
grant execute on function private.is_org_admin(p_organization_id uuid) to authenticated;
grant execute on function private.is_org_creator_for_membership(p_organization_id uuid) to authenticated;
grant execute on function private.is_org_owner(p_organization_id uuid) to authenticated;
grant execute on function private.is_platform_admin() to authenticated;
grant execute on function private.record_activity_event() to public;
grant execute on function public.apply_po_receipt_to_inventory() to anon;
grant execute on function public.apply_po_receipt_to_inventory() to authenticated;
grant execute on function public.apply_po_receipt_to_inventory() to service_role;
grant execute on function public.apply_po_receipt_to_inventory() to public;
grant execute on function public.create_parts_purchase_order(p_organization_id uuid, p_po_number text, p_vendor_name text, p_expected_date date, p_branch_id uuid, p_tax_amount numeric, p_notes text, p_lines jsonb) to authenticated;
grant execute on function public.create_parts_purchase_order(p_organization_id uuid, p_po_number text, p_vendor_name text, p_expected_date date, p_branch_id uuid, p_tax_amount numeric, p_notes text, p_lines jsonb) to service_role;
grant execute on function public.employee_clock_in(p_organization_id uuid, p_branch_id uuid, p_department text) to authenticated;
grant execute on function public.employee_clock_in(p_organization_id uuid, p_branch_id uuid, p_department text) to service_role;
grant execute on function public.employee_clock_out(p_time_entry_id uuid) to authenticated;
grant execute on function public.employee_clock_out(p_time_entry_id uuid) to service_role;
grant execute on function public.employee_end_break(p_time_entry_id uuid) to authenticated;
grant execute on function public.employee_end_break(p_time_entry_id uuid) to service_role;
grant execute on function public.employee_manager_correct_time(p_time_entry_id uuid, p_clocked_in_at timestamp with time zone, p_clocked_out_at timestamp with time zone, p_reason text) to authenticated;
grant execute on function public.employee_manager_correct_time(p_time_entry_id uuid, p_clocked_in_at timestamp with time zone, p_clocked_out_at timestamp with time zone, p_reason text) to service_role;
grant execute on function public.employee_start_break(p_time_entry_id uuid, p_break_type text) to authenticated;
grant execute on function public.employee_start_break(p_time_entry_id uuid, p_break_type text) to service_role;
grant execute on function public.generate_due_follow_up_task(p_schedule_id uuid) to authenticated;
grant execute on function public.generate_due_follow_up_task(p_schedule_id uuid) to service_role;
grant execute on function public.guard_collections_client_transitions() to anon;
grant execute on function public.guard_collections_client_transitions() to authenticated;
grant execute on function public.guard_collections_client_transitions() to service_role;
grant execute on function public.guard_collections_client_transitions() to public;
grant execute on function public.guard_financial_transaction_update() to authenticated;
grant execute on function public.guard_financial_transaction_update() to service_role;
grant execute on function public.post_ar_ap_payment_to_ledger() to service_role;
grant execute on function public.prevent_ar_ap_payment_mutation() to service_role;
grant execute on function public.receive_purchase_order_line(p_purchase_order_line_id uuid, p_quantity_received numeric, p_notes text) to authenticated;
grant execute on function public.receive_purchase_order_line(p_purchase_order_line_id uuid, p_quantity_received numeric, p_notes text) to service_role;
grant execute on function public.receive_purchase_order_stock(p_line_id uuid, p_quantity numeric) to authenticated;
grant execute on function public.receive_purchase_order_stock(p_line_id uuid, p_quantity numeric) to service_role;
grant execute on function public.record_parts_inventory_movement(p_inventory_item_id uuid, p_quantity_delta numeric, p_movement_type text, p_unit_cost numeric, p_notes text) to authenticated;
grant execute on function public.record_parts_inventory_movement(p_inventory_item_id uuid, p_quantity_delta numeric, p_movement_type text, p_unit_cost numeric, p_notes text) to service_role;
grant execute on function public.run_autointel_daily_workflows() to service_role;
grant execute on function public.set_updated_at() to anon;
grant execute on function public.set_updated_at() to authenticated;
grant execute on function public.set_updated_at() to service_role;
grant execute on function public.set_updated_at() to public;
grant execute on function public.validate_ar_ap_document() to service_role;
grant execute on function public.validate_financial_transaction_links() to authenticated;
grant execute on function public.validate_financial_transaction_links() to service_role;

