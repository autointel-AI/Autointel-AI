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
