BEGIN;
CREATE SCHEMA IF NOT EXISTS private;
SET LOCAL check_function_bodies = off;
CREATE TABLE public."activity_events" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "customer_id" uuid,
  "vehicle_id" uuid,
  "event_type" text NOT NULL,
  "source_module" text NOT NULL,
  "entity_type" text NOT NULL,
  "entity_id" uuid,
  "summary" text NOT NULL,
  "details" jsonb DEFAULT '{}'::jsonb NOT NULL,
  "actor_user_id" uuid,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."activity_events" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."activity_events" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."ai_action_approvals" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "conversation_id" uuid,
  "requested_by" uuid NOT NULL,
  "action_type" text NOT NULL,
  "action_payload" jsonb DEFAULT '{}'::jsonb NOT NULL,
  "status" text DEFAULT 'pending'::text NOT NULL,
  "reviewed_by" uuid,
  "reviewed_at" timestamp with time zone,
  "executed_at" timestamp with time zone,
  "execution_result" jsonb DEFAULT '{}'::jsonb NOT NULL,
  "expires_at" timestamp with time zone,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."ai_action_approvals" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."ai_action_approvals" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."ai_agent_profiles" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "agent_name" text DEFAULT 'AutoIntel AI Assistant'::text NOT NULL,
  "business_name" text,
  "greeting" text,
  "enabled" boolean DEFAULT true NOT NULL,
  "enabled_channels" text[] DEFAULT ARRAY['web'::text] NOT NULL,
  "supported_languages" text[] DEFAULT ARRAY['en'::text] NOT NULL,
  "voice_style" text DEFAULT 'professional_friendly'::text NOT NULL,
  "business_hours" jsonb DEFAULT '{}'::jsonb NOT NULL,
  "allowed_modules" text[] DEFAULT ARRAY['dealer_management'::text, 'service_management'::text, 'collision_suite'::text, 'rental_fleet'::text, 'tow_center'::text] NOT NULL,
  "allowed_actions" text[] DEFAULT ARRAY['read_records'::text, 'summarize'::text, 'draft_message'::text, 'create_followup_task'::text] NOT NULL,
  "require_approval_for" text[] DEFAULT ARRAY['send_external_message'::text, 'change_price'::text, 'issue_refund'::text, 'approve_financing'::text, 'submit_insurance_claim'::text, 'dispatch_tow'::text, 'book_paid_service'::text] NOT NULL,
  "handoff_phone" text,
  "system_instructions" text,
  "created_by" uuid,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."ai_agent_profiles" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."ai_agent_profiles" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."ai_conversations" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "customer_id" uuid,
  "channel" text DEFAULT 'web'::text NOT NULL,
  "direction" text DEFAULT 'internal'::text NOT NULL,
  "agent_type" text DEFAULT 'executive_assistant'::text NOT NULL,
  "status" text DEFAULT 'open'::text NOT NULL,
  "subject" text,
  "external_reference" text,
  "assigned_to" uuid,
  "started_at" timestamp with time zone DEFAULT now() NOT NULL,
  "ended_at" timestamp with time zone,
  "metadata" jsonb DEFAULT '{}'::jsonb NOT NULL,
  "created_by" uuid,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."ai_conversations" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."ai_conversations" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."ai_messages" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "conversation_id" uuid NOT NULL,
  "role" text NOT NULL,
  "content" text DEFAULT ''::text NOT NULL,
  "parts" jsonb DEFAULT '[]'::jsonb NOT NULL,
  "provider_message_id" text,
  "usage" jsonb DEFAULT '{}'::jsonb NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."ai_messages" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."ai_messages" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."ai_usage_events" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "user_id" uuid NOT NULL,
  "conversation_id" uuid,
  "provider" text DEFAULT 'vercel_ai_gateway'::text NOT NULL,
  "model" text NOT NULL,
  "input_tokens" integer DEFAULT 0 NOT NULL,
  "output_tokens" integer DEFAULT 0 NOT NULL,
  "total_tokens" integer DEFAULT 0 NOT NULL,
  "request_status" text DEFAULT 'success'::text NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."ai_usage_events" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."ai_usage_events" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."ar_ap_adjustments" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "document_id" uuid NOT NULL,
  "payment_id" uuid,
  "adjustment_type" text NOT NULL,
  "amount" numeric(12,2) NOT NULL,
  "reason" text NOT NULL,
  "reference_number" text,
  "status" text DEFAULT 'pending'::text NOT NULL,
  "approved_by" uuid,
  "approved_at" timestamp with time zone,
  "created_by" uuid DEFAULT auth.uid() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."ar_ap_adjustments" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."ar_ap_adjustments" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."ar_ap_documents" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "direction" text NOT NULL,
  "document_number" text,
  "party_name" text NOT NULL,
  "customer_id" uuid,
  "issue_date" date DEFAULT CURRENT_DATE NOT NULL,
  "due_date" date NOT NULL,
  "department" text DEFAULT 'general'::text NOT NULL,
  "description" text NOT NULL,
  "subtotal" numeric(12,2) NOT NULL,
  "tax_amount" numeric(12,2) DEFAULT 0 NOT NULL,
  "total_amount" numeric(12,2) NOT NULL,
  "document_status" text DEFAULT 'open'::text NOT NULL,
  "vehicle_id" uuid,
  "repair_order_id" uuid,
  "rental_contract_id" uuid,
  "tow_job_id" uuid,
  "reference_number" text,
  "notes" text,
  "created_by" uuid DEFAULT auth.uid() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
  "branch_id" uuid
);
ALTER TABLE public."ar_ap_documents" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."ar_ap_documents" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."ar_ap_payment_links" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "document_id" uuid NOT NULL,
  "provider" text DEFAULT 'unconfigured'::text NOT NULL,
  "provider_reference" text,
  "checkout_url" text,
  "status" text DEFAULT 'draft'::text NOT NULL,
  "amount" numeric(12,2) NOT NULL,
  "currency" text DEFAULT 'USD'::text NOT NULL,
  "expires_at" timestamp with time zone,
  "created_by" uuid DEFAULT auth.uid() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."ar_ap_payment_links" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."ar_ap_payment_links" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."ar_ap_payments" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "document_id" uuid NOT NULL,
  "payment_date" date DEFAULT CURRENT_DATE NOT NULL,
  "amount" numeric(12,2) NOT NULL,
  "payment_method" text,
  "reference_number" text,
  "notes" text,
  "created_by" uuid DEFAULT auth.uid() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."ar_ap_payments" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."ar_ap_payments" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."ar_ap_recurring_bills" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "vendor_name" text NOT NULL,
  "description" text NOT NULL,
  "department" text DEFAULT 'general'::text NOT NULL,
  "subtotal" numeric(12,2) NOT NULL,
  "tax_amount" numeric(12,2) DEFAULT 0 NOT NULL,
  "interval" text NOT NULL,
  "next_issue_date" date NOT NULL,
  "payment_terms_days" integer DEFAULT 30 NOT NULL,
  "reference_number" text,
  "notes" text,
  "is_active" boolean DEFAULT true NOT NULL,
  "last_generated_at" timestamp with time zone,
  "created_by" uuid DEFAULT auth.uid() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
  "branch_id" uuid
);
ALTER TABLE public."ar_ap_recurring_bills" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."ar_ap_recurring_bills" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."ar_ap_reminder_events" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "document_id" uuid NOT NULL,
  "channel" text NOT NULL,
  "reminder_stage" text NOT NULL,
  "scheduled_for" timestamp with time zone DEFAULT now() NOT NULL,
  "status" text DEFAULT 'queued'::text NOT NULL,
  "recipient" text,
  "message_preview" text,
  "provider_reference" text,
  "sent_at" timestamp with time zone,
  "error_message" text,
  "created_by" uuid DEFAULT auth.uid() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."ar_ap_reminder_events" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."ar_ap_reminder_events" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."ar_ap_vendor_approvals" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "document_id" uuid NOT NULL,
  "requested_by" uuid DEFAULT auth.uid() NOT NULL,
  "requested_at" timestamp with time zone DEFAULT now() NOT NULL,
  "status" text DEFAULT 'pending'::text NOT NULL,
  "approved_by" uuid,
  "approved_at" timestamp with time zone,
  "rejection_reason" text,
  "approval_notes" text,
  "created_by" uuid DEFAULT auth.uid() NOT NULL
);
ALTER TABLE public."ar_ap_vendor_approvals" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."ar_ap_vendor_approvals" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."billing_customer_profiles" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "stripe_customer_id" text,
  "billing_email" text,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."billing_customer_profiles" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."billing_customer_profiles" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."billing_payment_records" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "stripe_customer_id" text,
  "stripe_checkout_session_id" text,
  "stripe_invoice_id" text,
  "stripe_payment_intent_id" text,
  "amount_paid_cents" integer DEFAULT 0 NOT NULL,
  "currency" text DEFAULT 'usd'::text NOT NULL,
  "payment_status" text DEFAULT 'pending'::text NOT NULL,
  "description" text,
  "paid_at" timestamp with time zone,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."billing_payment_records" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."billing_payment_records" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."billing_webhook_events" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "stripe_event_id" text NOT NULL,
  "event_type" text NOT NULL,
  "processed_at" timestamp with time zone,
  "processing_status" text DEFAULT 'received'::text NOT NULL,
  "error_message" text,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."billing_webhook_events" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."billing_webhook_events" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."business_tasks" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "title" text NOT NULL,
  "description" text,
  "department" text DEFAULT 'general'::text NOT NULL,
  "priority" text DEFAULT 'normal'::text NOT NULL,
  "status" text DEFAULT 'open'::text NOT NULL,
  "due_at" timestamp with time zone,
  "assigned_to" uuid,
  "related_customer_id" uuid,
  "related_vehicle_id" uuid,
  "source" text DEFAULT 'manual'::text NOT NULL,
  "created_by" uuid,
  "completed_at" timestamp with time zone,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
  "branch_id" uuid
);
ALTER TABLE public."business_tasks" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."business_tasks" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."collision_estimates" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "created_by" uuid NOT NULL,
  "vehicle_id" uuid,
  "parent_estimate_id" uuid,
  "estimate_number" text,
  "estimate_type" text DEFAULT 'initial'::text NOT NULL,
  "version_number" integer DEFAULT 1 NOT NULL,
  "customer_name" text NOT NULL,
  "customer_phone" text,
  "insurer_name" text,
  "claim_number" text,
  "vin" text,
  "vehicle_year" integer,
  "vehicle_make" text,
  "vehicle_model" text,
  "vehicle_trim" text,
  "mileage" integer,
  "labor_hours" numeric(10,2) DEFAULT 0 NOT NULL,
  "body_labor_rate" numeric(10,2) DEFAULT 0 NOT NULL,
  "paint_labor_rate" numeric(10,2) DEFAULT 0 NOT NULL,
  "mechanical_labor_rate" numeric(10,2) DEFAULT 0 NOT NULL,
  "labor_total" numeric(12,2) DEFAULT 0 NOT NULL,
  "parts_total" numeric(12,2) DEFAULT 0 NOT NULL,
  "materials_total" numeric(12,2) DEFAULT 0 NOT NULL,
  "other_charges" numeric(12,2) DEFAULT 0 NOT NULL,
  "tax_total" numeric(12,2) DEFAULT 0 NOT NULL,
  "grand_total" numeric(12,2) DEFAULT 0 NOT NULL,
  "line_items" jsonb DEFAULT '[]'::jsonb NOT NULL,
  "notes" text,
  "status" text DEFAULT 'draft'::text NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
  "customer_id" uuid
);
ALTER TABLE public."collision_estimates" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."collision_estimates" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."customer_email_consent_events" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "customer_id" uuid NOT NULL,
  "changed_by" uuid,
  "enabled" boolean NOT NULL,
  "source" text NOT NULL,
  "notes" text,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."customer_email_consent_events" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."customer_email_consent_events" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."customer_portal_access" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "customer_id" uuid NOT NULL,
  "user_id" uuid NOT NULL,
  "is_active" boolean DEFAULT true NOT NULL,
  "granted_by" uuid DEFAULT auth.uid() NOT NULL,
  "granted_at" timestamp with time zone DEFAULT now() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."customer_portal_access" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."customer_portal_access" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."customer_portal_actions" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "customer_id" uuid NOT NULL,
  "estimate_id" uuid,
  "vehicle_id" uuid,
  "action_type" text NOT NULL,
  "message" text,
  "preferred_at" timestamp with time zone,
  "status" text DEFAULT 'submitted'::text NOT NULL,
  "business_response" text,
  "responded_by" uuid,
  "responded_at" timestamp with time zone,
  "created_by" uuid DEFAULT auth.uid() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."customer_portal_actions" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."customer_portal_actions" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."customer_progress_link_events" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "link_id" uuid NOT NULL,
  "event_type" text NOT NULL,
  "actor_user_id" uuid,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."customer_progress_link_events" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."customer_progress_link_events" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON public."customer_progress_link_events" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."customer_progress_links" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "customer_id" uuid NOT NULL,
  "repair_order_id" uuid NOT NULL,
  "branch_id" uuid,
  "token_hash" text NOT NULL,
  "expires_at" timestamp with time zone NOT NULL,
  "revoked_at" timestamp with time zone,
  "created_by" uuid NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "last_accessed_at" timestamp with time zone
);
ALTER TABLE public."customer_progress_links" ENABLE ROW LEVEL SECURITY;
ALTER TABLE public."customer_progress_links" FORCE ROW LEVEL SECURITY;
REVOKE ALL ON public."customer_progress_links" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."customer_repair_updates" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "customer_id" uuid NOT NULL,
  "repair_order_id" uuid NOT NULL,
  "stage" text NOT NULL,
  "message" text NOT NULL,
  "created_by" uuid NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."customer_repair_updates" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."customer_repair_updates" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."customers" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "customer_type" text DEFAULT 'individual'::text NOT NULL,
  "first_name" text,
  "last_name" text,
  "display_name" text NOT NULL,
  "company_name" text,
  "email" text,
  "phone" text,
  "alternate_phone" text,
  "street_address" text,
  "city" text,
  "state" text,
  "postal_code" text,
  "preferred_contact_method" text DEFAULT 'phone'::text NOT NULL,
  "status" text DEFAULT 'active'::text NOT NULL,
  "notes" text,
  "created_by" uuid,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
  "email_notifications_enabled" boolean DEFAULT false NOT NULL,
  "email_consent_at" timestamp with time zone,
  "email_consent_source" text
);
ALTER TABLE public."customers" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."customers" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."dealer_auction_connections" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "auction_key" text NOT NULL,
  "auction_name" text NOT NULL,
  "status" text DEFAULT 'requested'::text NOT NULL,
  "connection_method" text DEFAULT 'provider_api'::text NOT NULL,
  "requested_by" uuid,
  "account_label" text,
  "enabled_for_search" boolean DEFAULT true NOT NULL,
  "last_sync_at" timestamp with time zone,
  "last_sync_status" text,
  "last_sync_message" text,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."dealer_auction_connections" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."dealer_auction_connections" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."dealer_auction_inventory" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "auction_key" text NOT NULL,
  "external_listing_id" text NOT NULL,
  "auction_location" text,
  "sale_type" text,
  "vin" text,
  "year" integer,
  "make" text,
  "model" text,
  "trim" text,
  "mileage" integer,
  "announced_condition" text,
  "current_bid" numeric(12,2),
  "buy_now_price" numeric(12,2),
  "sale_end_at" timestamp with time zone,
  "listing_url" text,
  "photo_urls" text[] DEFAULT '{}'::text[] NOT NULL,
  "last_seen_at" timestamp with time zone DEFAULT now() NOT NULL,
  "purchase_status" text DEFAULT 'listing'::text NOT NULL,
  "purchase_price" numeric(12,2),
  "auction_fees" numeric(12,2),
  "transport_cost" numeric(12,2),
  "purchased_at" timestamp with time zone,
  "title_status" text,
  "purchase_reference" text,
  "imported_vehicle_id" uuid,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."dealer_auction_inventory" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."dealer_auction_inventory" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."dealer_provider_connections" (
  "organization_id" uuid NOT NULL,
  "provider_key" text NOT NULL,
  "status" text DEFAULT 'requested'::text NOT NULL,
  "connection_mode" text DEFAULT 'partner_api'::text NOT NULL,
  "created_by" uuid,
  "updated_by" uuid,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."dealer_provider_connections" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."dealer_provider_connections" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."employee_time_breaks" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "time_entry_id" uuid NOT NULL,
  "break_type" text DEFAULT 'unpaid'::text NOT NULL,
  "started_at" timestamp with time zone DEFAULT now() NOT NULL,
  "ended_at" timestamp with time zone,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."employee_time_breaks" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."employee_time_breaks" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."employee_time_entries" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "user_id" uuid NOT NULL,
  "branch_id" uuid,
  "department" text,
  "clocked_in_at" timestamp with time zone DEFAULT now() NOT NULL,
  "clocked_out_at" timestamp with time zone,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."employee_time_entries" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."employee_time_entries" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."employee_time_entry_audit" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "time_entry_id" uuid NOT NULL,
  "actor_user_id" uuid,
  "action" text NOT NULL,
  "before_data" jsonb,
  "after_data" jsonb,
  "reason" text,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."employee_time_entry_audit" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."employee_time_entry_audit" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."financial_transactions" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "transaction_date" date DEFAULT CURRENT_DATE NOT NULL,
  "direction" text NOT NULL,
  "department" text NOT NULL,
  "category" text NOT NULL,
  "amount" numeric(14,2) NOT NULL,
  "currency" text DEFAULT 'USD'::text NOT NULL,
  "description" text NOT NULL,
  "reference_number" text,
  "counterparty" text,
  "payment_method" text,
  "vehicle_id" uuid,
  "repair_order_id" uuid,
  "rental_contract_id" uuid,
  "tow_job_id" uuid,
  "status" text DEFAULT 'posted'::text NOT NULL,
  "notes" text,
  "created_by" uuid DEFAULT auth.uid() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
  "branch_id" uuid
);
ALTER TABLE public."financial_transactions" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."financial_transactions" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."follow_up_schedules" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "title" text NOT NULL,
  "description" text,
  "department" text DEFAULT 'general'::text NOT NULL,
  "priority" text DEFAULT 'normal'::text NOT NULL,
  "assigned_to" uuid,
  "frequency" text NOT NULL,
  "next_run_at" timestamp with time zone NOT NULL,
  "is_active" boolean DEFAULT true NOT NULL,
  "last_generated_at" timestamp with time zone,
  "created_by" uuid NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."follow_up_schedules" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."follow_up_schedules" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."network_provider_profiles" (
  "organization_id" uuid NOT NULL,
  "company_name" text NOT NULL,
  "categories" text[] DEFAULT '{}'::text[] NOT NULL,
  "description" text,
  "contact_phone" text,
  "contact_email" text,
  "website_url" text,
  "street_address" text,
  "city" text,
  "state" text,
  "postal_code" text,
  "service_radius_miles" integer DEFAULT 25 NOT NULL,
  "accepts_referrals" boolean DEFAULT false NOT NULL,
  "verification_status" text DEFAULT 'pending'::text NOT NULL,
  "is_listed" boolean DEFAULT false NOT NULL,
  "verified_at" timestamp with time zone,
  "verified_by" uuid,
  "created_by" uuid,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."network_provider_profiles" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."network_provider_profiles" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."organization_branch_memberships" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "branch_id" uuid NOT NULL,
  "user_id" uuid NOT NULL,
  "department" text,
  "assigned_by" uuid,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "is_branch_manager" boolean DEFAULT false NOT NULL
);
ALTER TABLE public."organization_branch_memberships" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."organization_branch_memberships" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."organization_branches" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "name" text NOT NULL,
  "branch_code" text,
  "phone" text,
  "email" text,
  "address_line_1" text,
  "address_line_2" text,
  "city" text,
  "region" text,
  "postal_code" text,
  "country_code" text DEFAULT 'US'::text NOT NULL,
  "timezone" text,
  "is_primary" boolean DEFAULT false NOT NULL,
  "is_active" boolean DEFAULT true NOT NULL,
  "notes" text,
  "created_by" uuid,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."organization_branches" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."organization_branches" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."organization_employee_invites" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "email" text NOT NULL,
  "role" text NOT NULL,
  "status" text DEFAULT 'pending'::text NOT NULL,
  "invited_by" uuid,
  "auth_invite_id" uuid,
  "expires_at" timestamp with time zone DEFAULT (now() + '7 days'::interval) NOT NULL,
  "accepted_at" timestamp with time zone,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "job_title" text DEFAULT 'Employee'::text NOT NULL
);
ALTER TABLE public."organization_employee_invites" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."organization_employee_invites" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."organization_member_permissions" (
  "organization_id" uuid NOT NULL,
  "user_id" uuid NOT NULL,
  "permissions" jsonb DEFAULT '{}'::jsonb NOT NULL,
  "updated_by" uuid,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."organization_member_permissions" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."organization_member_permissions" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."organization_memberships" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "user_id" uuid NOT NULL,
  "role" text NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "job_title" text DEFAULT 'Employee'::text NOT NULL
);
ALTER TABLE public."organization_memberships" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."organization_memberships" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."organization_plan_subscriptions" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "plan_id" uuid NOT NULL,
  "status" text DEFAULT 'pending'::text NOT NULL,
  "billing_interval" text DEFAULT 'monthly'::text NOT NULL,
  "agreed_price_cents" integer,
  "currency" text DEFAULT 'USD'::text NOT NULL,
  "external_subscription_id" text,
  "starts_at" timestamp with time zone,
  "renews_at" timestamp with time zone,
  "ends_at" timestamp with time zone,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."organization_plan_subscriptions" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."organization_plan_subscriptions" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."organization_subscription_requests" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "request_type" text NOT NULL,
  "plan_id" uuid,
  "catalog_product_id" uuid,
  "billing_interval" text DEFAULT 'monthly'::text NOT NULL,
  "requested_price_cents" integer,
  "status" text DEFAULT 'pending'::text NOT NULL,
  "notes" text,
  "created_by" uuid,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."organization_subscription_requests" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."organization_subscription_requests" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."organization_subscriptions" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "catalog_product_id" uuid NOT NULL,
  "status" text DEFAULT 'pending'::text NOT NULL,
  "billing_interval" text DEFAULT 'monthly'::text NOT NULL,
  "agreed_price_cents" integer,
  "currency" text DEFAULT 'USD'::text NOT NULL,
  "external_subscription_id" text,
  "starts_at" timestamp with time zone,
  "renews_at" timestamp with time zone,
  "ends_at" timestamp with time zone,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."organization_subscriptions" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."organization_subscriptions" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."organization_trial_claims" (
  "user_id" uuid NOT NULL,
  "organization_id" uuid,
  "started_at" timestamp with time zone NOT NULL,
  "ends_at" timestamp with time zone NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."organization_trial_claims" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."organization_trial_claims" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."organizations" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "name" text NOT NULL,
  "organization_type" text NOT NULL,
  "created_by" uuid NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
  "subscription_enforcement_enabled" boolean DEFAULT false NOT NULL,
  "is_founding_owner" boolean DEFAULT false NOT NULL
);
ALTER TABLE public."organizations" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."organizations" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."parts_inventory" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "sku" text NOT NULL,
  "part_number" text,
  "description" text NOT NULL,
  "category" text,
  "unit_cost" numeric(12,2) DEFAULT 0 NOT NULL,
  "on_hand" numeric(12,2) DEFAULT 0 NOT NULL,
  "reorder_point" numeric(12,2) DEFAULT 0 NOT NULL,
  "location" text,
  "is_active" boolean DEFAULT true NOT NULL,
  "created_by" uuid DEFAULT auth.uid() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
  "branch_id" uuid
);
ALTER TABLE public."parts_inventory" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."parts_inventory" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."parts_inventory_movements" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "inventory_item_id" uuid NOT NULL,
  "purchase_order_line_id" uuid,
  "movement_type" text NOT NULL,
  "quantity_delta" numeric(12,2) NOT NULL,
  "unit_cost" numeric(12,2) DEFAULT 0 NOT NULL,
  "notes" text,
  "created_by" uuid DEFAULT auth.uid() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."parts_inventory_movements" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."parts_inventory_movements" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."payment_provider_accounts" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "provider" text DEFAULT 'stripe'::text NOT NULL,
  "stripe_account_id" text,
  "charges_enabled" boolean DEFAULT false NOT NULL,
  "payouts_enabled" boolean DEFAULT false NOT NULL,
  "details_submitted" boolean DEFAULT false NOT NULL,
  "onboarding_completed_at" timestamp with time zone,
  "requirements_due" jsonb DEFAULT '[]'::jsonb NOT NULL,
  "last_synced_at" timestamp with time zone,
  "created_by" uuid,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
  "provider_account_id" text
);
ALTER TABLE public."payment_provider_accounts" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."payment_provider_accounts" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."payment_receipt_deliveries" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "payment_id" uuid NOT NULL,
  "recipient_email" text NOT NULL,
  "status" text DEFAULT 'queued'::text NOT NULL,
  "provider_message_id" text,
  "error_message" text,
  "sent_at" timestamp with time zone,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."payment_receipt_deliveries" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."payment_receipt_deliveries" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."platform_admins" (
  "user_id" uuid NOT NULL,
  "admin_role" text DEFAULT 'super_admin'::text NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."platform_admins" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."platform_admins" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."purchase_order_lines" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "purchase_order_id" uuid NOT NULL,
  "inventory_item_id" uuid,
  "part_number" text,
  "description" text NOT NULL,
  "quantity" numeric(12,2) NOT NULL,
  "received_quantity" numeric(12,2) DEFAULT 0 NOT NULL,
  "unit_cost" numeric(12,2) NOT NULL,
  "created_by" uuid DEFAULT auth.uid() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."purchase_order_lines" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."purchase_order_lines" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."purchase_orders" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "po_number" text NOT NULL,
  "vendor_name" text NOT NULL,
  "order_date" date DEFAULT CURRENT_DATE NOT NULL,
  "expected_date" date,
  "status" text DEFAULT 'draft'::text NOT NULL,
  "subtotal" numeric(12,2) DEFAULT 0 NOT NULL,
  "tax_amount" numeric(12,2) DEFAULT 0 NOT NULL,
  "notes" text,
  "requested_by" uuid DEFAULT auth.uid() NOT NULL,
  "approved_by" uuid,
  "approved_at" timestamp with time zone,
  "created_by" uuid DEFAULT auth.uid() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
  "branch_id" uuid
);
ALTER TABLE public."purchase_orders" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."purchase_orders" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."rental_contracts" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "vehicle_id" uuid NOT NULL,
  "customer_name" text NOT NULL,
  "customer_email" text,
  "customer_phone" text,
  "start_at" timestamp with time zone NOT NULL,
  "due_at" timestamp with time zone NOT NULL,
  "returned_at" timestamp with time zone,
  "daily_rate" numeric(12,2) DEFAULT 0 NOT NULL,
  "deposit_amount" numeric(12,2) DEFAULT 0 NOT NULL,
  "total_amount" numeric(12,2),
  "odometer_out" integer,
  "odometer_in" integer,
  "status" text DEFAULT 'active'::text NOT NULL,
  "notes" text,
  "created_by" uuid NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
  "customer_id" uuid,
  "branch_id" uuid
);
ALTER TABLE public."rental_contracts" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."rental_contracts" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."repair_estimates" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "repair_order_id" uuid,
  "vehicle_id" uuid,
  "estimate_number" text,
  "labor_total" numeric(12,2) DEFAULT 0 NOT NULL,
  "parts_total" numeric(12,2) DEFAULT 0 NOT NULL,
  "materials_total" numeric(12,2) DEFAULT 0 NOT NULL,
  "tax_total" numeric(12,2) DEFAULT 0 NOT NULL,
  "grand_total" numeric(12,2) DEFAULT 0 NOT NULL,
  "status" text DEFAULT 'draft'::text NOT NULL,
  "line_items" jsonb DEFAULT '[]'::jsonb NOT NULL,
  "created_by" uuid NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
  "customer_id" uuid
);
ALTER TABLE public."repair_estimates" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."repair_estimates" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."repair_orders" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "vehicle_id" uuid,
  "repair_order_number" text,
  "customer_name" text,
  "customer_email" text,
  "customer_phone" text,
  "complaint" text,
  "diagnosis" text,
  "status" text DEFAULT 'open'::text NOT NULL,
  "opened_at" timestamp with time zone DEFAULT now() NOT NULL,
  "completed_at" timestamp with time zone,
  "created_by" uuid NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
  "customer_id" uuid,
  "branch_id" uuid
);
ALTER TABLE public."repair_orders" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."repair_orders" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."subscription_catalog" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "product_code" text NOT NULL,
  "product_name" text NOT NULL,
  "product_type" text NOT NULL,
  "description" text,
  "monthly_price_cents" integer,
  "annual_price_cents" integer,
  "vendor_name" text,
  "requires_vendor_account" boolean DEFAULT false NOT NULL,
  "pricing_status" text DEFAULT 'needs_configuration'::text NOT NULL,
  "is_active" boolean DEFAULT true NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
  "stripe_monthly_price_id" text,
  "stripe_annual_price_id" text
);
ALTER TABLE public."subscription_catalog" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."subscription_catalog" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."subscription_plans" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "plan_code" text NOT NULL,
  "plan_name" text NOT NULL,
  "description" text,
  "monthly_price_cents" integer,
  "annual_price_cents" integer,
  "trial_days" integer DEFAULT 14 NOT NULL,
  "included_modules" jsonb DEFAULT '[]'::jsonb NOT NULL,
  "included_locations" integer,
  "included_users" integer,
  "pricing_status" text DEFAULT 'configured'::text NOT NULL,
  "is_active" boolean DEFAULT true NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."subscription_plans" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."subscription_plans" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."tow_company_profiles" (
  "organization_id" uuid NOT NULL,
  "company_name" text NOT NULL,
  "phone" text,
  "email" text,
  "street_address" text,
  "city" text,
  "state" text,
  "postal_code" text,
  "latitude" double precision,
  "longitude" double precision,
  "service_radius_miles" integer DEFAULT 25 NOT NULL,
  "service_types" text[] DEFAULT ARRAY['flatbed'::text, 'wheel_lift'::text, 'roadside'::text] NOT NULL,
  "is_network_listed" boolean DEFAULT false NOT NULL,
  "verification_status" text DEFAULT 'pending'::text NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."tow_company_profiles" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."tow_company_profiles" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."tow_drivers" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "full_name" text NOT NULL,
  "phone" text,
  "email" text,
  "driver_status" text DEFAULT 'available'::text NOT NULL,
  "notes" text,
  "created_by" uuid,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."tow_drivers" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."tow_drivers" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."tow_jobs" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "job_number" text,
  "customer_name" text NOT NULL,
  "customer_phone" text,
  "pickup_address" text NOT NULL,
  "delivery_address" text,
  "vehicle_year" integer,
  "vehicle_make" text,
  "vehicle_model" text,
  "vehicle_vin" text,
  "tow_type" text DEFAULT 'flatbed'::text NOT NULL,
  "job_status" text DEFAULT 'requested'::text NOT NULL,
  "quoted_price" numeric(12,2) DEFAULT 0 NOT NULL,
  "assigned_driver_id" uuid,
  "assigned_truck_id" uuid,
  "scheduled_at" timestamp with time zone,
  "notes" text,
  "created_by" uuid,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
  "customer_id" uuid,
  "branch_id" uuid
);
ALTER TABLE public."tow_jobs" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."tow_jobs" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."tow_trucks" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "unit_number" text NOT NULL,
  "truck_type" text NOT NULL,
  "license_plate" text,
  "vin" text,
  "truck_status" text DEFAULT 'available'::text NOT NULL,
  "capacity_notes" text,
  "created_by" uuid,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."tow_trucks" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."tow_trucks" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."user_notifications" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "user_id" uuid NOT NULL,
  "notification_type" text NOT NULL,
  "title" text NOT NULL,
  "message" text NOT NULL,
  "entity_type" text DEFAULT 'business_task'::text NOT NULL,
  "entity_id" uuid,
  "dedupe_key" text NOT NULL,
  "read_at" timestamp with time zone,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."user_notifications" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."user_notifications" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."user_preferences" (
  "user_id" uuid NOT NULL,
  "preferred_locale" text DEFAULT 'en'::text NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."user_preferences" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."user_preferences" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."vehicle_appraisals" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "vehicle_id" uuid NOT NULL,
  "appraisal_date" date DEFAULT CURRENT_DATE NOT NULL,
  "valuation_source" text DEFAULT 'manual'::text NOT NULL,
  "condition_grade" text DEFAULT 'unknown'::text NOT NULL,
  "odometer" integer,
  "retail_market_value" numeric(12,2),
  "wholesale_market_value" numeric(12,2),
  "trade_in_value" numeric(12,2),
  "exit_channel" text DEFAULT 'retail'::text NOT NULL,
  "buyer_fee_percent" numeric(6,3) DEFAULT 0 NOT NULL,
  "buyer_fee_fixed" numeric(12,2) DEFAULT 0 NOT NULL,
  "transportation_cost" numeric(12,2) DEFAULT 0 NOT NULL,
  "reconditioning_cost" numeric(12,2) DEFAULT 0 NOT NULL,
  "title_registration_cost" numeric(12,2) DEFAULT 0 NOT NULL,
  "other_costs" numeric(12,2) DEFAULT 0 NOT NULL,
  "contingency_reserve" numeric(12,2) DEFAULT 0 NOT NULL,
  "target_gross_profit" numeric(12,2) DEFAULT 0 NOT NULL,
  "estimated_max_bid" numeric(12,2),
  "source_notes" text,
  "comparables" jsonb DEFAULT '[]'::jsonb NOT NULL,
  "created_by" uuid DEFAULT auth.uid() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."vehicle_appraisals" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."vehicle_appraisals" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."vehicle_deal_records" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "vehicle_id" uuid NOT NULL,
  "acquisition_method" text DEFAULT 'auction'::text NOT NULL,
  "auction_name" text,
  "auction_lot_number" text,
  "seller_name" text,
  "purchased_at" date,
  "purchase_odometer" integer,
  "sale_channel" text,
  "buyer_name" text,
  "sold_at" date,
  "sale_odometer" integer,
  "notes" text,
  "created_by" uuid DEFAULT auth.uid() NOT NULL,
  "updated_by" uuid DEFAULT auth.uid() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."vehicle_deal_records" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."vehicle_deal_records" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."vehicle_inspection_photos" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "vehicle_id" uuid NOT NULL,
  "inspection_id" uuid NOT NULL,
  "storage_path" text NOT NULL,
  "photo_category" text DEFAULT 'other'::text NOT NULL,
  "caption" text,
  "captured_at" timestamp with time zone DEFAULT now() NOT NULL,
  "created_by" uuid DEFAULT auth.uid() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."vehicle_inspection_photos" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."vehicle_inspection_photos" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."vehicle_inspections" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "vehicle_id" uuid NOT NULL,
  "inspection_type" text DEFAULT 'intake'::text NOT NULL,
  "inspection_date" date DEFAULT CURRENT_DATE NOT NULL,
  "odometer" integer,
  "overall_condition" text DEFAULT 'unknown'::text NOT NULL,
  "status" text DEFAULT 'draft'::text NOT NULL,
  "checklist" jsonb DEFAULT '{}'::jsonb NOT NULL,
  "damage_summary" text,
  "notes" text,
  "completed_at" timestamp with time zone,
  "completed_by" uuid,
  "created_by" uuid DEFAULT auth.uid() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."vehicle_inspections" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."vehicle_inspections" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."vehicle_lifecycle_events" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "vehicle_id" uuid NOT NULL,
  "event_type" text NOT NULL,
  "lifecycle_stage" text NOT NULL,
  "event_date" date DEFAULT CURRENT_DATE NOT NULL,
  "odometer" integer,
  "counterparty" text,
  "amount" numeric(12,2),
  "amount_kind" text,
  "currency" text DEFAULT 'USD'::text NOT NULL,
  "linked_entity_type" text,
  "linked_entity_id" uuid,
  "source" text DEFAULT 'manual'::text NOT NULL,
  "notes" text,
  "created_by" uuid DEFAULT auth.uid() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."vehicle_lifecycle_events" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."vehicle_lifecycle_events" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."vehicle_maintenance" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "vehicle_id" uuid NOT NULL,
  "service_date" date DEFAULT CURRENT_DATE NOT NULL,
  "mileage" integer,
  "category" text DEFAULT 'general'::text NOT NULL,
  "description" text NOT NULL,
  "vendor" text,
  "cost" numeric(12,2) DEFAULT 0 NOT NULL,
  "status" text DEFAULT 'completed'::text NOT NULL,
  "next_service_date" date,
  "notes" text,
  "created_by" uuid NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."vehicle_maintenance" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."vehicle_maintenance" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."vehicle_ownership_events" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "vehicle_id" uuid NOT NULL,
  "event_type" text NOT NULL,
  "event_date" date DEFAULT CURRENT_DATE NOT NULL,
  "owner_name" text,
  "counterparty" text,
  "odometer" integer,
  "title_state" text,
  "title_status" text,
  "source" text DEFAULT 'manual'::text NOT NULL,
  "notes" text,
  "created_by" uuid DEFAULT auth.uid() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."vehicle_ownership_events" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."vehicle_ownership_events" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."vehicle_recall_records" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "vehicle_id" uuid NOT NULL,
  "campaign_number" text NOT NULL,
  "component" text,
  "summary" text,
  "consequence" text,
  "remedy" text,
  "report_date" date,
  "status" text DEFAULT 'open'::text NOT NULL,
  "source" text DEFAULT 'NHTSA'::text NOT NULL,
  "source_url" text,
  "last_checked_at" timestamp with time zone,
  "verified_at" timestamp with time zone,
  "notes" text,
  "created_by" uuid DEFAULT auth.uid() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."vehicle_recall_records" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."vehicle_recall_records" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."vehicle_reports" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "vehicle_id" uuid,
  "vin" text NOT NULL,
  "provider" text NOT NULL,
  "report_status" text DEFAULT 'pending'::text NOT NULL,
  "provider_reference" text,
  "report_data" jsonb,
  "requested_by" uuid NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "report_type" text DEFAULT 'history'::text NOT NULL,
  "provider_order_id" text,
  "imported_at" timestamp with time zone,
  "source_url" text,
  "report_notes" text
);
ALTER TABLE public."vehicle_reports" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."vehicle_reports" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."vehicle_service_reminders" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "vehicle_id" uuid NOT NULL,
  "reminder_type" text DEFAULT 'maintenance'::text NOT NULL,
  "description" text NOT NULL,
  "due_date" date,
  "due_mileage" integer,
  "status" text DEFAULT 'pending'::text NOT NULL,
  "completed_at" timestamp with time zone,
  "completed_by" uuid,
  "created_by" uuid DEFAULT auth.uid() NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public."vehicle_service_reminders" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."vehicle_service_reminders" FROM PUBLIC, anon, authenticated, service_role;
CREATE TABLE public."vehicles" (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "organization_id" uuid NOT NULL,
  "vin" text NOT NULL,
  "year" integer,
  "make" text,
  "model" text,
  "trim" text,
  "mileage" integer,
  "stock_number" text,
  "status" text DEFAULT 'in_stock'::text NOT NULL,
  "notes" text,
  "created_by" uuid NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
  "exterior_color" text,
  "interior_color" text,
  "body_style" text,
  "drivetrain" text,
  "engine" text,
  "transmission" text,
  "customer_id" uuid,
  "branch_id" uuid
);
ALTER TABLE public."vehicles" ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public."vehicles" FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "private"."apply_customer_estimate_approval"() FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "private"."audit_employee_time_change"() FROM PUBLIC, anon, authenticated, service_role;
CREATE OR REPLACE FUNCTION private.employee_manager_correct_time(p_time_entry_id uuid, p_clocked_in_at timestamp with time zone, p_clocked_out_at timestamp with time zone, p_reason text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_user uuid := auth.uid();
  v_org uuid;
  v_branch uuid;
  v_employee uuid;
  v_before jsonb;
  v_is_admin boolean;
BEGIN
  IF v_user IS NULL OR length(btrim(coalesce(p_reason, ''))) < 8 THEN
    RAISE EXCEPTION 'Authentication and a correction reason of at least 8 characters are required';
  END IF;

  SELECT organization_id, branch_id, user_id,
         jsonb_build_object('clocked_in_at', clocked_in_at, 'clocked_out_at', clocked_out_at)
    INTO v_org, v_branch, v_employee, v_before
  FROM public.employee_time_entries
  WHERE id = p_time_entry_id
  FOR UPDATE;

  IF v_org IS NULL THEN
    RAISE EXCEPTION 'Time entry not found';
  END IF;

  SELECT private.is_org_admin(v_org) INTO v_is_admin;

  IF NOT coalesce(v_is_admin, false) THEN
    IF v_branch IS NULL
       OR v_employee = v_user
       OR NOT private.is_branch_manager(v_org, v_branch) THEN
      RAISE EXCEPTION 'Only an organization owner/admin or the assigned branch manager can correct this time entry';
    END IF;
  END IF;

  IF p_clocked_in_at IS NULL
     OR (p_clocked_out_at IS NOT NULL AND p_clocked_out_at <= p_clocked_in_at) THEN
    RAISE EXCEPTION 'Invalid corrected time range';
  END IF;

  UPDATE public.employee_time_entries
  SET clocked_in_at = p_clocked_in_at,
      clocked_out_at = p_clocked_out_at,
      updated_at = now()
  WHERE id = p_time_entry_id;

  INSERT INTO public.employee_time_entry_audit(
    organization_id, time_entry_id, actor_user_id, action,
    before_data, after_data, reason
  )
  VALUES (
    v_org, p_time_entry_id, v_user, 'manager_correction',
    v_before,
    jsonb_build_object('clocked_in_at', p_clocked_in_at, 'clocked_out_at', p_clocked_out_at),
    btrim(p_reason)
  );
END;
$function$;
REVOKE ALL ON FUNCTION "private"."employee_manager_correct_time"(p_time_entry_id uuid, p_clocked_in_at timestamp with time zone, p_clocked_out_at timestamp with time zone, p_reason text) FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "private"."enforce_employee_time_changes"() FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "private"."enforce_parts_inventory_on_hand_change"() FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "private"."fill_parts_inventory_movement_cost"() FROM PUBLIC, anon, authenticated, service_role;
CREATE OR REPLACE FUNCTION private.guard_applied_reversal_total()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
declare original numeric; reversed numeric;
begin
 if new.status <> 'applied' or new.adjustment_type <> 'payment_reversal' then return new; end if;
 select amount into original from public.ar_ap_payments where id=new.payment_id and document_id=new.document_id and organization_id=new.organization_id for update;
 if not found then raise exception 'Original payment not found'; end if;
 select coalesce(sum(amount),0) into reversed from public.ar_ap_adjustments where payment_id=new.payment_id and status='applied' and adjustment_type='payment_reversal' and id<>new.id;
 if reversed+new.amount>original then raise exception 'Reversal exceeds original payment'; end if;
 return new;
end; $function$;
REVOKE ALL ON FUNCTION "private"."guard_applied_reversal_total"() FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "private"."guard_customer_portal_action_insert"() FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "private"."guard_vehicle_inspection_update"() FROM PUBLIC, anon, authenticated, service_role;
CREATE OR REPLACE FUNCTION private.has_org_branch_access(p_organization_id uuid, p_branch_id uuid, p_department text DEFAULT NULL::text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select case
    when not exists (
      select 1 from public.organization_memberships m
      where m.organization_id=p_organization_id and m.user_id=(select auth.uid())
    ) then true
    when private.is_org_owner(p_organization_id) or private.is_org_admin(p_organization_id) then true
    when p_branch_id is null then not exists (
      select 1 from public.organization_branches b where b.organization_id=p_organization_id
    )
    else exists (
      select 1 from public.organization_branch_memberships bm
      where bm.organization_id=p_organization_id
        and bm.branch_id=p_branch_id
        and bm.user_id=(select auth.uid())
        and (
          coalesce(bm.is_branch_manager,false)
          or coalesce(bm.department,'general')='general'
          or p_department is null
          or bm.department=p_department
        )
    )
  end;
$function$;
REVOKE ALL ON FUNCTION "private"."has_org_branch_access"(p_organization_id uuid, p_branch_id uuid, p_department text) FROM PUBLIC, anon, authenticated, service_role;
CREATE OR REPLACE FUNCTION private.has_org_module_access(p_organization_id uuid, p_product_codes text[])
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  enforcement_enabled boolean;
  founding_owner boolean;
begin
  select o.subscription_enforcement_enabled, o.is_founding_owner
    into enforcement_enabled, founding_owner
  from public.organizations o
  where o.id = p_organization_id;

  if not found then
    return false;
  end if;

  if coalesce(founding_owner, false) then
    return true;
  end if;

  if not enforcement_enabled then
    return true;
  end if;

  if not exists (
    select 1
    from public.organization_plan_subscriptions ps
    where ps.organization_id = p_organization_id
      and ps.status in ('active', 'trialing')
      and (ps.starts_at is null or ps.starts_at <= now())
      and (ps.ends_at is null or ps.ends_at > now())
  ) then
    return false;
  end if;

  return exists (
    select 1
    from public.organization_subscriptions os
    join public.subscription_catalog sc on sc.id = os.catalog_product_id
    where os.organization_id = p_organization_id
      and os.status in ('active', 'trialing')
      and sc.product_code = any(p_product_codes)
      and (os.starts_at is null or os.starts_at <= now())
      and (os.ends_at is null or os.ends_at > now())
  );
end;
$function$;
REVOKE ALL ON FUNCTION "private"."has_org_module_access"(p_organization_id uuid, p_product_codes text[]) FROM PUBLIC, anon, authenticated, service_role;
CREATE OR REPLACE FUNCTION private.has_org_permission(p_organization_id uuid, p_permission text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select case
    when p_permission is null or p_permission = '' then false
    when private.is_org_owner(p_organization_id) then true
    when private.is_org_admin(p_organization_id)
      then p_permission not in ('financials','subscriptions','manage_roles','delete_records')
    else coalesce((
      select (p.permissions ->> p_permission)::boolean
      from public.organization_member_permissions p
      where p.organization_id = p_organization_id
        and p.user_id = (select auth.uid())
    ), false)
  end;
$function$;
REVOKE ALL ON FUNCTION "private"."has_org_permission"(p_organization_id uuid, p_permission text) FROM PUBLIC, anon, authenticated, service_role;
CREATE OR REPLACE FUNCTION private.is_branch_manager(p_organization_id uuid, p_branch_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.organization_branch_memberships bm
    WHERE bm.organization_id = p_organization_id
      AND bm.branch_id = p_branch_id
      AND bm.user_id = (SELECT auth.uid())
      AND bm.is_branch_manager = true
  );
$function$;
REVOKE ALL ON FUNCTION "private"."is_branch_manager"(p_organization_id uuid, p_branch_id uuid) FROM PUBLIC, anon, authenticated, service_role;
CREATE OR REPLACE FUNCTION private.is_customer_portal_customer(p_organization_id uuid, p_customer_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select p_customer_id is not null and exists (
    select 1
    from public.customer_portal_access a
    where a.organization_id = p_organization_id
      and a.customer_id = p_customer_id
      and a.user_id = (select auth.uid())
      and a.is_active
  );
$function$;
REVOKE ALL ON FUNCTION "private"."is_customer_portal_customer"(p_organization_id uuid, p_customer_id uuid) FROM PUBLIC, anon, authenticated, service_role;
CREATE OR REPLACE FUNCTION private.is_customer_portal_document(p_organization_id uuid, p_document_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select p_document_id is not null and exists (
    select 1
    from public.ar_ap_documents d
    join public.customer_portal_access a
      on a.organization_id = d.organization_id
     and a.customer_id = d.customer_id
    where d.id = p_document_id
      and d.organization_id = p_organization_id
      and d.direction = 'receivable'
      and a.user_id = (select auth.uid())
      and a.is_active
  );
$function$;
REVOKE ALL ON FUNCTION "private"."is_customer_portal_document"(p_organization_id uuid, p_document_id uuid) FROM PUBLIC, anon, authenticated, service_role;
CREATE OR REPLACE FUNCTION private.is_org_admin(p_organization_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$ select exists(select 1 from public.organization_memberships m where m.organization_id=p_organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')); $function$;
REVOKE ALL ON FUNCTION "private"."is_org_admin"(p_organization_id uuid) FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "private"."is_org_creator_for_membership"(p_organization_id uuid) FROM PUBLIC, anon, authenticated, service_role;
CREATE OR REPLACE FUNCTION private.is_org_owner(p_organization_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$ select exists(select 1 from public.organization_memberships m where m.organization_id=p_organization_id and m.user_id=(select auth.uid()) and m.role='owner'); $function$;
REVOKE ALL ON FUNCTION "private"."is_org_owner"(p_organization_id uuid) FROM PUBLIC, anon, authenticated, service_role;
CREATE OR REPLACE FUNCTION private.is_platform_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$ select exists(select 1 from public.platform_admins p where p.user_id=(select auth.uid())); $function$;
REVOKE ALL ON FUNCTION "private"."is_platform_admin"() FROM PUBLIC, anon, authenticated, service_role;
CREATE OR REPLACE FUNCTION private.prevent_applied_adjustment_mutation()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'public'
AS $function$
begin
 if old.status='applied' then raise exception 'Applied adjustments are immutable'; end if;
 if tg_op='DELETE' then return old; end if;
 return new;
end; $function$;
REVOKE ALL ON FUNCTION "private"."prevent_applied_adjustment_mutation"() FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "private"."record_activity_event"() FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "private"."sync_vehicle_appraisal_lifecycle_event"() FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "private"."sync_vehicle_deal_record_lifecycle_event"() FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "private"."sync_vehicle_estimate_lifecycle_event"() FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "private"."sync_vehicle_financial_transaction_lifecycle_event"() FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "private"."sync_vehicle_inspection_lifecycle_event"() FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "private"."sync_vehicle_lifecycle_event"() FROM PUBLIC, anon, authenticated, service_role;
CREATE OR REPLACE FUNCTION private.validate_adjusted_payment_balance()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
declare total numeric; paid numeric; adjusted numeric;
begin
 select total_amount into total from public.ar_ap_documents where id=new.document_id and organization_id=new.organization_id for update;
 if not found then raise exception 'Document not found in this organization'; end if;
 select coalesce(sum(amount),0) into paid from public.ar_ap_payments where document_id=new.document_id and organization_id=new.organization_id;
 select coalesce(sum(case when adjustment_type='credit_note' then -amount when adjustment_type='payment_reversal' then amount else 0 end),0) into adjusted from public.ar_ap_adjustments where document_id=new.document_id and organization_id=new.organization_id and status='applied';
 if paid > total+adjusted then raise exception 'Payment exceeds adjusted document balance'; end if;
 return new;
end; $function$;
REVOKE ALL ON FUNCTION "private"."validate_adjusted_payment_balance"() FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "public"."apply_po_receipt_to_inventory"() FROM PUBLIC, anon, authenticated, service_role;
CREATE OR REPLACE FUNCTION public.consume_customer_progress_view(p_link_id uuid, p_organization_id uuid, p_max_per_minute integer DEFAULT 30)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  v_link public.customer_progress_links%rowtype;
  v_count integer;
begin
  select * into v_link
  from public.customer_progress_links
  where id = p_link_id
    and organization_id = p_organization_id
  for update;

  if not found or v_link.revoked_at is not null or v_link.expires_at <= pg_catalog.now() then
    return false;
  end if;

  select pg_catalog.count(*) into v_count
  from public.customer_progress_link_events
  where link_id = p_link_id
    and organization_id = p_organization_id
    and event_type = 'viewed'
    and created_at >= pg_catalog.now() - interval '1 minute';

  if v_count >= greatest(1, least(coalesce(p_max_per_minute, 30), 120)) then
    insert into public.customer_progress_link_events (organization_id, link_id, event_type)
    values (p_organization_id, p_link_id, 'rate_limited');
    return false;
  end if;

  insert into public.customer_progress_link_events (organization_id, link_id, event_type)
  values (p_organization_id, p_link_id, 'viewed');

  update public.customer_progress_links
  set last_accessed_at = pg_catalog.now()
  where id = p_link_id
    and organization_id = p_organization_id;

  return true;
end;
$function$;
REVOKE ALL ON FUNCTION "public"."consume_customer_progress_view"(p_link_id uuid, p_organization_id uuid, p_max_per_minute integer) FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "public"."create_parts_purchase_order"(p_organization_id uuid, p_po_number text, p_vendor_name text, p_expected_date date, p_branch_id uuid, p_tax_amount numeric, p_notes text, p_lines jsonb) FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "public"."employee_clock_in"(p_organization_id uuid, p_branch_id uuid, p_department text) FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "public"."employee_clock_out"(p_time_entry_id uuid) FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "public"."employee_end_break"(p_time_entry_id uuid) FROM PUBLIC, anon, authenticated, service_role;
CREATE OR REPLACE FUNCTION public.employee_manager_correct_time(p_time_entry_id uuid, p_clocked_in_at timestamp with time zone, p_clocked_out_at timestamp with time zone, p_reason text)
 RETURNS void
 LANGUAGE sql
 SET search_path TO ''
AS $function$
  SELECT private.employee_manager_correct_time(
    p_time_entry_id, p_clocked_in_at, p_clocked_out_at, p_reason
  );
$function$;
REVOKE ALL ON FUNCTION "public"."employee_manager_correct_time"(p_time_entry_id uuid, p_clocked_in_at timestamp with time zone, p_clocked_out_at timestamp with time zone, p_reason text) FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "public"."employee_start_break"(p_time_entry_id uuid, p_break_type text) FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "public"."generate_due_follow_up_task"(p_schedule_id uuid) FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "public"."guard_collections_client_transitions"() FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "public"."guard_financial_transaction_update"() FROM PUBLIC, anon, authenticated, service_role;
CREATE OR REPLACE FUNCTION public.guard_founding_owner_flag()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
begin
  if coalesce(auth.role(), '') in ('anon', 'authenticated') then
    if tg_op = 'INSERT' and new.is_founding_owner then
      raise exception using
        errcode = '42501',
        message = 'Founding-owner status is controlled by AutoIntel platform administrators.';
    end if;

    if tg_op = 'UPDATE' and new.is_founding_owner is distinct from old.is_founding_owner then
      raise exception using
        errcode = '42501',
        message = 'Founding-owner status is controlled by AutoIntel platform administrators.';
    end if;
  end if;

  return new;
end;
$function$;
REVOKE ALL ON FUNCTION "public"."guard_founding_owner_flag"() FROM PUBLIC, anon, authenticated, service_role;
CREATE OR REPLACE FUNCTION public.post_ar_ap_payment_to_ledger()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'public'
AS $function$
declare d public.ar_ap_documents%rowtype;
begin
 select * into d from public.ar_ap_documents where id=new.document_id and organization_id=new.organization_id for update;
 if not found then raise exception 'Document not found in this organization'; end if;
 if d.document_status <> 'open' then raise exception 'Only open documents can receive payments'; end if;
 insert into public.financial_transactions(organization_id,transaction_date,direction,department,category,amount,currency,description,reference_number,counterparty,payment_method,vehicle_id,repair_order_id,rental_contract_id,tow_job_id,notes,created_by,status)
 values(new.organization_id,new.payment_date,case when d.direction='receivable' then 'income' else 'expense' end,d.department,case when d.direction='receivable' then 'Customer invoice payment' else 'Vendor bill payment' end,new.amount,'USD',case when d.direction='receivable' then 'Payment received: ' else 'Vendor bill payment: ' end||coalesce(d.document_number,d.id::text)||' — '||d.description,coalesce(new.reference_number,'PAY-'||left(new.id::text,8)),d.party_name,new.payment_method,d.vehicle_id,d.repair_order_id,d.rental_contract_id,d.tow_job_id,new.notes,new.created_by,'posted');
 return new;
end;
$function$;
REVOKE ALL ON FUNCTION "public"."post_ar_ap_payment_to_ledger"() FROM PUBLIC, anon, authenticated, service_role;
CREATE OR REPLACE FUNCTION public.prevent_ar_ap_payment_mutation()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'public'
AS $function$
begin raise exception 'Recorded payments are immutable; payment reversal and correction tools are not available yet'; end;
$function$;
REVOKE ALL ON FUNCTION "public"."prevent_ar_ap_payment_mutation"() FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "public"."receive_purchase_order_line"(p_purchase_order_line_id uuid, p_quantity_received numeric, p_notes text) FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "public"."receive_purchase_order_stock"(p_line_id uuid, p_quantity numeric) FROM PUBLIC, anon, authenticated, service_role;
CREATE OR REPLACE FUNCTION public.record_customer_email_consent(p_organization_id uuid, p_customer_id uuid, p_enabled boolean, p_source text, p_notes text, p_actor_user_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if p_source not in ('customer_verbal_permission','customer_written_permission') then
    raise exception 'A valid customer permission source is required.';
  end if;
  if not exists (
    select 1 from public.organization_memberships m
    where m.organization_id = p_organization_id
      and m.user_id = p_actor_user_id
      and m.role in ('owner','admin')
  ) then
    raise exception 'Only a workspace owner or admin can change customer billing-email consent.';
  end if;
  if not exists (
    select 1 from public.customers c
    where c.id = p_customer_id
      and c.organization_id = p_organization_id
      and (not p_enabled or (c.status = 'active' and c.email is not null and length(trim(c.email)) > 0))
  ) then
    raise exception 'An active customer with an email address is required.';
  end if;
  update public.customers
  set email_notifications_enabled = p_enabled,
      email_consent_at = pg_catalog.now(),
      email_consent_source = p_source,
      updated_at = pg_catalog.now()
  where id = p_customer_id and organization_id = p_organization_id;
  insert into public.customer_email_consent_events(
    organization_id,customer_id,changed_by,enabled,source,notes
  ) values (
    p_organization_id,p_customer_id,p_actor_user_id,p_enabled,p_source,left(coalesce(p_notes,''),500)
  );
end;
$function$;
REVOKE ALL ON FUNCTION "public"."record_customer_email_consent"(p_organization_id uuid, p_customer_id uuid, p_enabled boolean, p_source text, p_notes text, p_actor_user_id uuid) FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "public"."record_parts_inventory_movement"(p_inventory_item_id uuid, p_quantity_delta numeric, p_movement_type text, p_unit_cost numeric, p_notes text) FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "public"."rls_auto_enable"() FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "public"."run_autointel_daily_workflows"() FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "public"."set_updated_at"() FROM PUBLIC, anon, authenticated, service_role;
CREATE OR REPLACE FUNCTION public.start_first_workspace_trial()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_created_by uuid;
  v_founding_owner boolean;
  v_plan_id uuid;
  v_trial_days integer;
  v_started_at timestamptz;
  v_ends_at timestamptz;
  v_subscription_status text;
BEGIN
  IF NEW.role <> 'owner' THEN
    RETURN NEW;
  END IF;

  SELECT o.created_by, o.is_founding_owner
    INTO v_created_by, v_founding_owner
  FROM public.organizations o
  WHERE o.id = NEW.organization_id;

  IF v_created_by IS DISTINCT FROM NEW.user_id THEN
    RETURN NEW;
  END IF;

  IF v_founding_owner IS TRUE THEN
    RETURN NEW;
  END IF;

  SELECT id, trial_days
    INTO v_plan_id, v_trial_days
  FROM public.subscription_plans
  WHERE plan_code = 'business'
    AND is_active = true
  ORDER BY created_at
  LIMIT 1;

  IF v_plan_id IS NULL THEN
    RAISE EXCEPTION 'AutoIntel Business trial plan is not configured';
  END IF;

  UPDATE public.organizations
  SET subscription_enforcement_enabled = true
  WHERE id = NEW.organization_id;

  -- The first company workspace establishes the one-time trial window for this owner.
  -- Later company workspaces reuse these exact timestamps; they never restart the clock.
  INSERT INTO public.organization_trial_claims
    (user_id, organization_id, started_at, ends_at)
  VALUES
    (NEW.user_id, NEW.organization_id, now(), now() + make_interval(days => v_trial_days))
  ON CONFLICT (user_id) DO NOTHING;

  SELECT started_at, ends_at
    INTO v_started_at, v_ends_at
  FROM public.organization_trial_claims
  WHERE user_id = NEW.user_id
  FOR UPDATE;

  IF v_started_at IS NULL OR v_ends_at IS NULL THEN
    RAISE EXCEPTION 'Shared workspace trial claim could not be verified';
  END IF;

  v_subscription_status := CASE
    WHEN v_ends_at > now() THEN 'trialing'
    ELSE 'suspended'
  END;

  INSERT INTO public.organization_plan_subscriptions
    (organization_id, plan_id, status, billing_interval, agreed_price_cents, starts_at, ends_at)
  VALUES
    (NEW.organization_id, v_plan_id, v_subscription_status, 'monthly', NULL, v_started_at, v_ends_at)
  ON CONFLICT (organization_id, plan_id) DO NOTHING;

  -- Each separate workspace gets its own module entitlements, but all expire with
  -- the owner's original shared trial. Third-party integrations remain excluded.
  INSERT INTO public.organization_subscriptions
    (organization_id, catalog_product_id, status, billing_interval, agreed_price_cents, starts_at, ends_at)
  SELECT
    NEW.organization_id, c.id, v_subscription_status, 'monthly', NULL, v_started_at, v_ends_at
  FROM public.subscription_catalog c
  WHERE c.is_active = true
    AND c.product_type IN ('platform_module', 'service_addon')
  ON CONFLICT (organization_id, catalog_product_id) DO NOTHING;

  RETURN NEW;
END;
$function$;
REVOKE ALL ON FUNCTION "public"."start_first_workspace_trial"() FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "public"."validate_ar_ap_document"() FROM PUBLIC, anon, authenticated, service_role;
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
REVOKE ALL ON FUNCTION "public"."validate_financial_transaction_links"() FROM PUBLIC, anon, authenticated, service_role;
ALTER TABLE public."activity_events" ADD CONSTRAINT "activity_events_pkey" PRIMARY KEY (id);
ALTER TABLE public."ai_action_approvals" ADD CONSTRAINT "ai_action_approvals_pkey" PRIMARY KEY (id);
ALTER TABLE public."ai_action_approvals" ADD CONSTRAINT "ai_action_approvals_status_check" CHECK (status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text, 'executed'::text, 'failed'::text, 'expired'::text]));
ALTER TABLE public."ai_agent_profiles" ADD CONSTRAINT "ai_agent_profiles_organization_id_key" UNIQUE (organization_id);
ALTER TABLE public."ai_agent_profiles" ADD CONSTRAINT "ai_agent_profiles_pkey" PRIMARY KEY (id);
ALTER TABLE public."ai_conversations" ADD CONSTRAINT "ai_conversations_channel_check" CHECK (channel = ANY (ARRAY['web'::text, 'voice'::text, 'sms'::text, 'email'::text, 'whatsapp'::text, 'internal'::text]));
ALTER TABLE public."ai_conversations" ADD CONSTRAINT "ai_conversations_direction_check" CHECK (direction = ANY (ARRAY['inbound'::text, 'outbound'::text, 'internal'::text]));
ALTER TABLE public."ai_conversations" ADD CONSTRAINT "ai_conversations_id_org_unique" UNIQUE (id, organization_id);
ALTER TABLE public."ai_conversations" ADD CONSTRAINT "ai_conversations_pkey" PRIMARY KEY (id);
ALTER TABLE public."ai_conversations" ADD CONSTRAINT "ai_conversations_status_check" CHECK (status = ANY (ARRAY['open'::text, 'waiting'::text, 'handed_off'::text, 'closed'::text, 'failed'::text]));
ALTER TABLE public."ai_messages" ADD CONSTRAINT "ai_messages_pkey" PRIMARY KEY (id);
ALTER TABLE public."ai_messages" ADD CONSTRAINT "ai_messages_role_check" CHECK (role = ANY (ARRAY['system'::text, 'user'::text, 'assistant'::text, 'tool'::text]));
ALTER TABLE public."ai_usage_events" ADD CONSTRAINT "ai_usage_events_pkey" PRIMARY KEY (id);
ALTER TABLE public."ai_usage_events" ADD CONSTRAINT "ai_usage_events_request_status_check" CHECK (request_status = ANY (ARRAY['success'::text, 'failed'::text, 'rate_limited'::text]));
ALTER TABLE public."ar_ap_adjustments" ADD CONSTRAINT "ar_ap_adjustment_payment_required" CHECK (adjustment_type = 'credit_note'::text AND payment_id IS NULL OR adjustment_type = 'payment_reversal'::text AND payment_id IS NOT NULL);
ALTER TABLE public."ar_ap_adjustments" ADD CONSTRAINT "ar_ap_adjustments_adjustment_type_check" CHECK (adjustment_type = ANY (ARRAY['credit_note'::text, 'payment_reversal'::text]));
ALTER TABLE public."ar_ap_adjustments" ADD CONSTRAINT "ar_ap_adjustments_amount_check" CHECK (amount > 0::numeric);
ALTER TABLE public."ar_ap_adjustments" ADD CONSTRAINT "ar_ap_adjustments_pkey" PRIMARY KEY (id);
ALTER TABLE public."ar_ap_adjustments" ADD CONSTRAINT "ar_ap_adjustments_status_check" CHECK (status = ANY (ARRAY['pending'::text, 'applied'::text, 'rejected'::text]));
ALTER TABLE public."ar_ap_documents" ADD CONSTRAINT "ar_ap_documents_check" CHECK (total_amount > 0::numeric AND total_amount = (subtotal + tax_amount));
ALTER TABLE public."ar_ap_documents" ADD CONSTRAINT "ar_ap_documents_department_check" CHECK (department = ANY (ARRAY['dealership'::text, 'service'::text, 'collision'::text, 'rental'::text, 'towing'::text, 'transport'::text, 'parts'::text, 'general'::text]));
ALTER TABLE public."ar_ap_documents" ADD CONSTRAINT "ar_ap_documents_description_check" CHECK (length(TRIM(BOTH FROM description)) > 0);
ALTER TABLE public."ar_ap_documents" ADD CONSTRAINT "ar_ap_documents_direction_check" CHECK (direction = ANY (ARRAY['receivable'::text, 'payable'::text]));
ALTER TABLE public."ar_ap_documents" ADD CONSTRAINT "ar_ap_documents_document_status_check" CHECK (document_status = ANY (ARRAY['open'::text, 'void'::text]));
ALTER TABLE public."ar_ap_documents" ADD CONSTRAINT "ar_ap_documents_id_org_unique" UNIQUE (id, organization_id);
ALTER TABLE public."ar_ap_documents" ADD CONSTRAINT "ar_ap_documents_party_name_check" CHECK (length(TRIM(BOTH FROM party_name)) >= 1 AND length(TRIM(BOTH FROM party_name)) <= 200);
ALTER TABLE public."ar_ap_documents" ADD CONSTRAINT "ar_ap_documents_pkey" PRIMARY KEY (id);
ALTER TABLE public."ar_ap_documents" ADD CONSTRAINT "ar_ap_documents_subtotal_check" CHECK (subtotal >= 0::numeric);
ALTER TABLE public."ar_ap_documents" ADD CONSTRAINT "ar_ap_documents_tax_amount_check" CHECK (tax_amount >= 0::numeric);
ALTER TABLE public."ar_ap_payment_links" ADD CONSTRAINT "ar_ap_payment_links_amount_check" CHECK (amount > 0::numeric);
ALTER TABLE public."ar_ap_payment_links" ADD CONSTRAINT "ar_ap_payment_links_currency_check" CHECK (currency = 'USD'::text);
ALTER TABLE public."ar_ap_payment_links" ADD CONSTRAINT "ar_ap_payment_links_pkey" PRIMARY KEY (id);
ALTER TABLE public."ar_ap_payment_links" ADD CONSTRAINT "ar_ap_payment_links_provider_check" CHECK (provider = ANY (ARRAY['unconfigured'::text, 'stripe'::text, 'square'::text, 'other'::text]));
ALTER TABLE public."ar_ap_payment_links" ADD CONSTRAINT "ar_ap_payment_links_status_check" CHECK (status = ANY (ARRAY['draft'::text, 'active'::text, 'paid'::text, 'expired'::text, 'cancelled'::text, 'failed'::text]));
ALTER TABLE public."ar_ap_payments" ADD CONSTRAINT "ar_ap_payments_amount_check" CHECK (amount > 0::numeric);
ALTER TABLE public."ar_ap_payments" ADD CONSTRAINT "ar_ap_payments_id_document_org_unique" UNIQUE (id, document_id, organization_id);
ALTER TABLE public."ar_ap_payments" ADD CONSTRAINT "ar_ap_payments_id_org_unique" UNIQUE (id, organization_id);
ALTER TABLE public."ar_ap_payments" ADD CONSTRAINT "ar_ap_payments_payment_method_check" CHECK (payment_method IS NULL OR (payment_method = ANY (ARRAY['cash'::text, 'card'::text, 'ach'::text, 'check'::text, 'wire'::text, 'other'::text])));
ALTER TABLE public."ar_ap_payments" ADD CONSTRAINT "ar_ap_payments_pkey" PRIMARY KEY (id);
ALTER TABLE public."ar_ap_recurring_bills" ADD CONSTRAINT "ar_ap_recurring_bills_interval_check" CHECK ("interval" = ANY (ARRAY['weekly'::text, 'monthly'::text, 'quarterly'::text, 'yearly'::text]));
ALTER TABLE public."ar_ap_recurring_bills" ADD CONSTRAINT "ar_ap_recurring_bills_payment_terms_days_check" CHECK (payment_terms_days >= 0 AND payment_terms_days <= 365);
ALTER TABLE public."ar_ap_recurring_bills" ADD CONSTRAINT "ar_ap_recurring_bills_pkey" PRIMARY KEY (id);
ALTER TABLE public."ar_ap_recurring_bills" ADD CONSTRAINT "ar_ap_recurring_bills_subtotal_check" CHECK (subtotal >= 0::numeric);
ALTER TABLE public."ar_ap_recurring_bills" ADD CONSTRAINT "ar_ap_recurring_bills_tax_amount_check" CHECK (tax_amount >= 0::numeric);
ALTER TABLE public."ar_ap_reminder_events" ADD CONSTRAINT "ar_ap_reminder_events_channel_check" CHECK (channel = ANY (ARRAY['email'::text, 'sms'::text, 'phone'::text, 'manual'::text]));
ALTER TABLE public."ar_ap_reminder_events" ADD CONSTRAINT "ar_ap_reminder_events_pkey" PRIMARY KEY (id);
ALTER TABLE public."ar_ap_reminder_events" ADD CONSTRAINT "ar_ap_reminder_events_reminder_stage_check" CHECK (reminder_stage = ANY (ARRAY['before_due'::text, 'due_today'::text, '1_30_days'::text, '31_60_days'::text, '61_90_days'::text, '90_plus'::text, 'custom'::text]));
ALTER TABLE public."ar_ap_reminder_events" ADD CONSTRAINT "ar_ap_reminder_events_status_check" CHECK (status = ANY (ARRAY['queued'::text, 'sent'::text, 'failed'::text, 'cancelled'::text]));
ALTER TABLE public."ar_ap_vendor_approvals" ADD CONSTRAINT "ar_ap_vendor_approval_one_per_document" UNIQUE (document_id);
ALTER TABLE public."ar_ap_vendor_approvals" ADD CONSTRAINT "ar_ap_vendor_approvals_pkey" PRIMARY KEY (id);
ALTER TABLE public."ar_ap_vendor_approvals" ADD CONSTRAINT "ar_ap_vendor_approvals_status_check" CHECK (status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text, 'paid'::text, 'cancelled'::text]));
ALTER TABLE public."billing_customer_profiles" ADD CONSTRAINT "billing_customer_profiles_organization_id_key" UNIQUE (organization_id);
ALTER TABLE public."billing_customer_profiles" ADD CONSTRAINT "billing_customer_profiles_pkey" PRIMARY KEY (id);
ALTER TABLE public."billing_customer_profiles" ADD CONSTRAINT "billing_customer_profiles_stripe_customer_id_key" UNIQUE (stripe_customer_id);
ALTER TABLE public."billing_payment_records" ADD CONSTRAINT "billing_payment_records_amount_paid_cents_check" CHECK (amount_paid_cents >= 0);
ALTER TABLE public."billing_payment_records" ADD CONSTRAINT "billing_payment_records_pkey" PRIMARY KEY (id);
ALTER TABLE public."billing_payment_records" ADD CONSTRAINT "billing_payment_records_stripe_checkout_session_id_key" UNIQUE (stripe_checkout_session_id);
ALTER TABLE public."billing_payment_records" ADD CONSTRAINT "billing_payment_records_stripe_invoice_id_key" UNIQUE (stripe_invoice_id);
ALTER TABLE public."billing_payment_records" ADD CONSTRAINT "billing_payment_records_stripe_payment_intent_id_key" UNIQUE (stripe_payment_intent_id);
ALTER TABLE public."billing_webhook_events" ADD CONSTRAINT "billing_webhook_events_pkey" PRIMARY KEY (id);
ALTER TABLE public."billing_webhook_events" ADD CONSTRAINT "billing_webhook_events_processing_status_check" CHECK (processing_status = ANY (ARRAY['received'::text, 'processed'::text, 'failed'::text]));
ALTER TABLE public."billing_webhook_events" ADD CONSTRAINT "billing_webhook_events_stripe_event_id_key" UNIQUE (stripe_event_id);
ALTER TABLE public."business_tasks" ADD CONSTRAINT "business_tasks_pkey" PRIMARY KEY (id);
ALTER TABLE public."business_tasks" ADD CONSTRAINT "business_tasks_priority_check" CHECK (priority = ANY (ARRAY['low'::text, 'normal'::text, 'high'::text, 'urgent'::text]));
ALTER TABLE public."business_tasks" ADD CONSTRAINT "business_tasks_source_check" CHECK (source = ANY (ARRAY['manual'::text, 'ai'::text, 'workflow'::text, 'integration'::text]));
ALTER TABLE public."business_tasks" ADD CONSTRAINT "business_tasks_status_check" CHECK (status = ANY (ARRAY['open'::text, 'in_progress'::text, 'blocked'::text, 'completed'::text, 'cancelled'::text]));
ALTER TABLE public."collision_estimates" ADD CONSTRAINT "collision_estimates_estimate_type_check" CHECK (estimate_type = ANY (ARRAY['initial'::text, 'supplement'::text, 'reinspection'::text]));
ALTER TABLE public."collision_estimates" ADD CONSTRAINT "collision_estimates_id_org_unique" UNIQUE (id, organization_id);
ALTER TABLE public."collision_estimates" ADD CONSTRAINT "collision_estimates_pkey" PRIMARY KEY (id);
ALTER TABLE public."collision_estimates" ADD CONSTRAINT "collision_estimates_status_check" CHECK (status = ANY (ARRAY['draft'::text, 'submitted'::text, 'approved'::text, 'supplement_requested'::text, 'completed'::text, 'cancelled'::text]));
ALTER TABLE public."customer_email_consent_events" ADD CONSTRAINT "customer_email_consent_events_pkey" PRIMARY KEY (id);
ALTER TABLE public."customer_email_consent_events" ADD CONSTRAINT "customer_email_consent_events_source_check" CHECK (source = ANY (ARRAY['customer_verbal_permission'::text, 'customer_written_permission'::text]));
ALTER TABLE public."customer_portal_access" ADD CONSTRAINT "customer_portal_access_one_user_per_customer" UNIQUE (organization_id, customer_id, user_id);
ALTER TABLE public."customer_portal_access" ADD CONSTRAINT "customer_portal_access_pkey" PRIMARY KEY (id);
ALTER TABLE public."customer_portal_actions" ADD CONSTRAINT "customer_portal_actions_action_type_check" CHECK (action_type = ANY (ARRAY['estimate_approval'::text, 'estimate_question'::text, 'appointment_request'::text, 'general_message'::text]));
ALTER TABLE public."customer_portal_actions" ADD CONSTRAINT "customer_portal_actions_estimate_type_check" CHECK ((action_type = ANY (ARRAY['estimate_approval'::text, 'estimate_question'::text])) AND estimate_id IS NOT NULL OR (action_type = ANY (ARRAY['appointment_request'::text, 'general_message'::text])));
ALTER TABLE public."customer_portal_actions" ADD CONSTRAINT "customer_portal_actions_pkey" PRIMARY KEY (id);
ALTER TABLE public."customer_portal_actions" ADD CONSTRAINT "customer_portal_actions_status_check" CHECK (status = ANY (ARRAY['submitted'::text, 'reviewing'::text, 'accepted'::text, 'declined'::text, 'completed'::text, 'cancelled'::text]));
ALTER TABLE public."customer_progress_link_events" ADD CONSTRAINT "customer_progress_link_events_event_type_check" CHECK (event_type = ANY (ARRAY['created'::text, 'viewed'::text, 'revoked'::text, 'expired'::text, 'rate_limited'::text]));
ALTER TABLE public."customer_progress_link_events" ADD CONSTRAINT "customer_progress_link_events_pkey" PRIMARY KEY (id);
ALTER TABLE public."customer_progress_links" ADD CONSTRAINT "customer_progress_links_expiry_check" CHECK (expires_at > created_at AND expires_at <= (created_at + '31 days'::interval));
ALTER TABLE public."customer_progress_links" ADD CONSTRAINT "customer_progress_links_pkey" PRIMARY KEY (id);
ALTER TABLE public."customer_progress_links" ADD CONSTRAINT "customer_progress_links_token_hash_check" CHECK (length(token_hash) = 64);
ALTER TABLE public."customer_progress_links" ADD CONSTRAINT "customer_progress_links_token_hash_key" UNIQUE (token_hash);
ALTER TABLE public."customer_repair_updates" ADD CONSTRAINT "customer_repair_updates_message_check" CHECK (length(TRIM(BOTH FROM message)) >= 1 AND length(TRIM(BOTH FROM message)) <= 2000);
ALTER TABLE public."customer_repair_updates" ADD CONSTRAINT "customer_repair_updates_pkey" PRIMARY KEY (id);
ALTER TABLE public."customer_repair_updates" ADD CONSTRAINT "customer_repair_updates_stage_check" CHECK (stage = ANY (ARRAY['checked_in'::text, 'diagnosis'::text, 'estimate_pending'::text, 'waiting_customer_approval'::text, 'waiting_insurance_approval'::text, 'waiting_for_parts'::text, 'repairs_in_progress'::text, 'quality_check'::text, 'ready_for_pickup'::text, 'completed'::text, 'on_hold'::text]));
ALTER TABLE public."customers" ADD CONSTRAINT "customers_customer_type_check" CHECK (customer_type = ANY (ARRAY['individual'::text, 'business'::text, 'fleet'::text, 'insurance'::text, 'other'::text]));
ALTER TABLE public."customers" ADD CONSTRAINT "customers_email_consent_source_check" CHECK (email_consent_source IS NULL OR (email_consent_source = ANY (ARRAY['customer_verbal_permission'::text, 'customer_written_permission'::text])));
ALTER TABLE public."customers" ADD CONSTRAINT "customers_id_organization_id_key" UNIQUE (id, organization_id);
ALTER TABLE public."customers" ADD CONSTRAINT "customers_pkey" PRIMARY KEY (id);
ALTER TABLE public."customers" ADD CONSTRAINT "customers_preferred_contact_method_check" CHECK (preferred_contact_method = ANY (ARRAY['phone'::text, 'sms'::text, 'email'::text, 'none'::text]));
ALTER TABLE public."customers" ADD CONSTRAINT "customers_status_check" CHECK (status = ANY (ARRAY['active'::text, 'inactive'::text, 'do_not_contact'::text]));
ALTER TABLE public."dealer_auction_connections" ADD CONSTRAINT "dealer_auction_connections_organization_id_auction_key_key" UNIQUE (organization_id, auction_key);
ALTER TABLE public."dealer_auction_connections" ADD CONSTRAINT "dealer_auction_connections_pkey" PRIMARY KEY (id);
ALTER TABLE public."dealer_auction_connections" ADD CONSTRAINT "dealer_auction_connections_status_check" CHECK (status = ANY (ARRAY['requested'::text, 'approval_pending'::text, 'sandbox_testing'::text, 'connected'::text, 'paused'::text, 'rejected'::text]));
ALTER TABLE public."dealer_auction_inventory" ADD CONSTRAINT "dealer_auction_inventory_organization_id_auction_key_extern_key" UNIQUE (organization_id, auction_key, external_listing_id);
ALTER TABLE public."dealer_auction_inventory" ADD CONSTRAINT "dealer_auction_inventory_pkey" PRIMARY KEY (id);
ALTER TABLE public."dealer_provider_connections" ADD CONSTRAINT "dealer_provider_connections_mode_check" CHECK (connection_mode = ANY (ARRAY['external_web'::text, 'partner_api'::text, 'oauth'::text]));
ALTER TABLE public."dealer_provider_connections" ADD CONSTRAINT "dealer_provider_connections_pkey" PRIMARY KEY (organization_id, provider_key);
ALTER TABLE public."dealer_provider_connections" ADD CONSTRAINT "dealer_provider_connections_provider_key_check" CHECK (provider_key = ANY (ARRAY['carfax'::text, 'autocheck'::text, 'nmvtis'::text, 'repairlink'::text]));
ALTER TABLE public."dealer_provider_connections" ADD CONSTRAINT "dealer_provider_connections_status_check" CHECK (status = ANY (ARRAY['not_connected'::text, 'requested'::text, 'approval_pending'::text, 'sandbox_testing'::text, 'connected'::text, 'paused'::text, 'rejected'::text]));
ALTER TABLE public."employee_time_breaks" ADD CONSTRAINT "employee_time_breaks_break_type_check" CHECK (break_type = ANY (ARRAY['paid'::text, 'unpaid'::text]));
ALTER TABLE public."employee_time_breaks" ADD CONSTRAINT "employee_time_breaks_pkey" PRIMARY KEY (id);
ALTER TABLE public."employee_time_breaks" ADD CONSTRAINT "employee_time_breaks_time_check" CHECK (ended_at IS NULL OR ended_at > started_at);
ALTER TABLE public."employee_time_entries" ADD CONSTRAINT "employee_time_entries_department_check" CHECK (department IS NULL OR (department = ANY (ARRAY['general'::text, 'sales'::text, 'service'::text, 'collision'::text, 'finance'::text, 'parts'::text, 'rental'::text, 'towing'::text, 'transportation'::text, 'management'::text, 'tow'::text, 'transport'::text])));
ALTER TABLE public."employee_time_entries" ADD CONSTRAINT "employee_time_entries_id_org_unique" UNIQUE (id, organization_id);
ALTER TABLE public."employee_time_entries" ADD CONSTRAINT "employee_time_entries_pkey" PRIMARY KEY (id);
ALTER TABLE public."employee_time_entries" ADD CONSTRAINT "employee_time_entries_time_check" CHECK (clocked_out_at IS NULL OR clocked_out_at > clocked_in_at);
ALTER TABLE public."employee_time_entry_audit" ADD CONSTRAINT "employee_time_entry_audit_action_check" CHECK (action = ANY (ARRAY['clock_in'::text, 'clock_out'::text, 'break_start'::text, 'break_end'::text, 'manager_correction'::text]));
ALTER TABLE public."employee_time_entry_audit" ADD CONSTRAINT "employee_time_entry_audit_pkey" PRIMARY KEY (id);
ALTER TABLE public."financial_transactions" ADD CONSTRAINT "financial_transaction_category_nonempty" CHECK (length(TRIM(BOTH FROM category)) > 0);
ALTER TABLE public."financial_transactions" ADD CONSTRAINT "financial_transaction_description_nonempty" CHECK (length(TRIM(BOTH FROM description)) > 0);
ALTER TABLE public."financial_transactions" ADD CONSTRAINT "financial_transactions_amount_check" CHECK (amount > 0::numeric);
ALTER TABLE public."financial_transactions" ADD CONSTRAINT "financial_transactions_currency_check" CHECK (currency = 'USD'::text);
ALTER TABLE public."financial_transactions" ADD CONSTRAINT "financial_transactions_department_check" CHECK (department = ANY (ARRAY['dealership'::text, 'service'::text, 'collision'::text, 'rental'::text, 'towing'::text, 'transport'::text, 'parts'::text, 'general'::text]));
ALTER TABLE public."financial_transactions" ADD CONSTRAINT "financial_transactions_direction_check" CHECK (direction = ANY (ARRAY['income'::text, 'expense'::text]));
ALTER TABLE public."financial_transactions" ADD CONSTRAINT "financial_transactions_pkey" PRIMARY KEY (id);
ALTER TABLE public."financial_transactions" ADD CONSTRAINT "financial_transactions_status_check" CHECK (status = ANY (ARRAY['posted'::text, 'void'::text]));
ALTER TABLE public."follow_up_schedules" ADD CONSTRAINT "follow_up_schedules_frequency_check" CHECK (frequency = ANY (ARRAY['weekly'::text, 'monthly'::text, 'quarterly'::text]));
ALTER TABLE public."follow_up_schedules" ADD CONSTRAINT "follow_up_schedules_pkey" PRIMARY KEY (id);
ALTER TABLE public."follow_up_schedules" ADD CONSTRAINT "follow_up_schedules_priority_check" CHECK (priority = ANY (ARRAY['low'::text, 'normal'::text, 'high'::text, 'urgent'::text]));
ALTER TABLE public."follow_up_schedules" ADD CONSTRAINT "follow_up_schedules_title_check" CHECK (length(btrim(title)) >= 1 AND length(btrim(title)) <= 180);
ALTER TABLE public."network_provider_profiles" ADD CONSTRAINT "network_provider_categories_valid" CHECK (cardinality(categories) > 0 AND categories <@ ARRAY['dealership'::text, 'body_shop'::text, 'mechanic'::text, 'parts_supplier'::text, 'towing'::text, 'rental'::text, 'transport'::text, 'insurance_support'::text, 'finance_provider'::text]);
ALTER TABLE public."network_provider_profiles" ADD CONSTRAINT "network_provider_profiles_company_name_check" CHECK (length(TRIM(BOTH FROM company_name)) >= 2 AND length(TRIM(BOTH FROM company_name)) <= 160);
ALTER TABLE public."network_provider_profiles" ADD CONSTRAINT "network_provider_profiles_pkey" PRIMARY KEY (organization_id);
ALTER TABLE public."network_provider_profiles" ADD CONSTRAINT "network_provider_profiles_service_radius_miles_check" CHECK (service_radius_miles >= 1 AND service_radius_miles <= 1000);
ALTER TABLE public."network_provider_profiles" ADD CONSTRAINT "network_provider_profiles_verification_status_check" CHECK (verification_status = ANY (ARRAY['pending'::text, 'verified'::text, 'rejected'::text, 'suspended'::text]));
ALTER TABLE public."organization_branch_memberships" ADD CONSTRAINT "organization_branch_memberships_department_check" CHECK (department IS NULL OR (department = ANY (ARRAY['general'::text, 'sales'::text, 'service'::text, 'collision'::text, 'finance'::text, 'parts'::text, 'rental'::text, 'towing'::text, 'transportation'::text, 'management'::text])));
ALTER TABLE public."organization_branch_memberships" ADD CONSTRAINT "organization_branch_memberships_pkey" PRIMARY KEY (id);
ALTER TABLE public."organization_branch_memberships" ADD CONSTRAINT "organization_branch_memberships_unique" UNIQUE (organization_id, branch_id, user_id);
ALTER TABLE public."organization_branches" ADD CONSTRAINT "organization_branches_branch_code_check" CHECK (branch_code IS NULL OR length(btrim(branch_code)) >= 1 AND length(btrim(branch_code)) <= 24);
ALTER TABLE public."organization_branches" ADD CONSTRAINT "organization_branches_country_code_check" CHECK (length(country_code) = 2);
ALTER TABLE public."organization_branches" ADD CONSTRAINT "organization_branches_id_org_unique" UNIQUE (id, organization_id);
ALTER TABLE public."organization_branches" ADD CONSTRAINT "organization_branches_name_check" CHECK (length(btrim(name)) >= 2 AND length(btrim(name)) <= 120);
ALTER TABLE public."organization_branches" ADD CONSTRAINT "organization_branches_pkey" PRIMARY KEY (id);
ALTER TABLE public."organization_employee_invites" ADD CONSTRAINT "organization_employee_invites_job_title_check" CHECK (job_title = ANY (ARRAY['General Manager'::text, 'Sales Manager'::text, 'Sales Representative'::text, 'Finance Manager'::text, 'Finance Specialist'::text, 'Service Manager'::text, 'Service Advisor'::text, 'Technician'::text, 'Parts Manager'::text, 'Parts Specialist'::text, 'Collision Manager'::text, 'Estimator'::text, 'Collision Technician'::text, 'Rental Manager'::text, 'Rental Agent'::text, 'Dispatcher'::text, 'Tow Operator'::text, 'Branch Manager'::text, 'Employee'::text]));
ALTER TABLE public."organization_employee_invites" ADD CONSTRAINT "organization_employee_invites_organization_id_email_key" UNIQUE (organization_id, email);
ALTER TABLE public."organization_employee_invites" ADD CONSTRAINT "organization_employee_invites_pkey" PRIMARY KEY (id);
ALTER TABLE public."organization_employee_invites" ADD CONSTRAINT "organization_employee_invites_role_check" CHECK (role = ANY (ARRAY['admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text, 'staff'::text, 'dispatcher'::text, 'driver'::text]));
ALTER TABLE public."organization_employee_invites" ADD CONSTRAINT "organization_employee_invites_status_check" CHECK (status = ANY (ARRAY['pending'::text, 'accepted'::text, 'revoked'::text, 'expired'::text]));
ALTER TABLE public."organization_member_permissions" ADD CONSTRAINT "organization_member_permissions_permissions_object" CHECK (jsonb_typeof(permissions) = 'object'::text);
ALTER TABLE public."organization_member_permissions" ADD CONSTRAINT "organization_member_permissions_pkey" PRIMARY KEY (organization_id, user_id);
ALTER TABLE public."organization_memberships" ADD CONSTRAINT "organization_memberships_job_title_check" CHECK (job_title = ANY (ARRAY['Owner'::text, 'General Manager'::text, 'Sales Manager'::text, 'Sales Representative'::text, 'Finance Manager'::text, 'Finance Specialist'::text, 'Service Manager'::text, 'Service Advisor'::text, 'Technician'::text, 'Parts Manager'::text, 'Parts Specialist'::text, 'Collision Manager'::text, 'Estimator'::text, 'Collision Technician'::text, 'Rental Manager'::text, 'Rental Agent'::text, 'Dispatcher'::text, 'Tow Operator'::text, 'Branch Manager'::text, 'Employee'::text]));
ALTER TABLE public."organization_memberships" ADD CONSTRAINT "organization_memberships_organization_id_user_id_key" UNIQUE (organization_id, user_id);
ALTER TABLE public."organization_memberships" ADD CONSTRAINT "organization_memberships_pkey" PRIMARY KEY (id);
ALTER TABLE public."organization_memberships" ADD CONSTRAINT "organization_memberships_role_check" CHECK (role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text, 'staff'::text, 'dispatcher'::text, 'driver'::text]));
ALTER TABLE public."organization_plan_subscriptions" ADD CONSTRAINT "organization_plan_subscriptions_billing_interval_check" CHECK (billing_interval = ANY (ARRAY['monthly'::text, 'annual'::text, 'custom'::text]));
ALTER TABLE public."organization_plan_subscriptions" ADD CONSTRAINT "organization_plan_subscriptions_org_plan_unique" UNIQUE (organization_id, plan_id);
ALTER TABLE public."organization_plan_subscriptions" ADD CONSTRAINT "organization_plan_subscriptions_pkey" PRIMARY KEY (id);
ALTER TABLE public."organization_plan_subscriptions" ADD CONSTRAINT "organization_plan_subscriptions_price_nonnegative" CHECK (agreed_price_cents IS NULL OR agreed_price_cents >= 0);
ALTER TABLE public."organization_plan_subscriptions" ADD CONSTRAINT "organization_plan_subscriptions_status_check" CHECK (status = ANY (ARRAY['pending'::text, 'trialing'::text, 'active'::text, 'past_due'::text, 'cancelled'::text, 'suspended'::text]));
ALTER TABLE public."organization_subscription_requests" ADD CONSTRAINT "organization_subscription_requests_billing_interval_check" CHECK (billing_interval = ANY (ARRAY['monthly'::text, 'annual'::text]));
ALTER TABLE public."organization_subscription_requests" ADD CONSTRAINT "organization_subscription_requests_pkey" PRIMARY KEY (id);
ALTER TABLE public."organization_subscription_requests" ADD CONSTRAINT "organization_subscription_requests_request_type_check" CHECK (request_type = ANY (ARRAY['plan'::text, 'module'::text, 'integration'::text]));
ALTER TABLE public."organization_subscription_requests" ADD CONSTRAINT "organization_subscription_requests_status_check" CHECK (status = ANY (ARRAY['pending'::text, 'approved'::text, 'declined'::text, 'cancelled'::text]));
ALTER TABLE public."organization_subscription_requests" ADD CONSTRAINT "subscription_request_price_nonnegative" CHECK (requested_price_cents IS NULL OR requested_price_cents >= 0);
ALTER TABLE public."organization_subscription_requests" ADD CONSTRAINT "subscription_request_target_check" CHECK (request_type = 'plan'::text AND plan_id IS NOT NULL AND catalog_product_id IS NULL OR (request_type = ANY (ARRAY['module'::text, 'integration'::text])) AND catalog_product_id IS NOT NULL AND plan_id IS NULL);
ALTER TABLE public."organization_subscriptions" ADD CONSTRAINT "organization_subscriptions_billing_interval_check" CHECK (billing_interval = ANY (ARRAY['monthly'::text, 'annual'::text, 'custom'::text]));
ALTER TABLE public."organization_subscriptions" ADD CONSTRAINT "organization_subscriptions_organization_id_catalog_product__key" UNIQUE (organization_id, catalog_product_id);
ALTER TABLE public."organization_subscriptions" ADD CONSTRAINT "organization_subscriptions_pkey" PRIMARY KEY (id);
ALTER TABLE public."organization_subscriptions" ADD CONSTRAINT "organization_subscriptions_status_check" CHECK (status = ANY (ARRAY['pending'::text, 'trialing'::text, 'active'::text, 'past_due'::text, 'cancelled'::text, 'suspended'::text]));
ALTER TABLE public."organization_trial_claims" ADD CONSTRAINT "organization_trial_claims_organization_id_key" UNIQUE (organization_id);
ALTER TABLE public."organization_trial_claims" ADD CONSTRAINT "organization_trial_claims_pkey" PRIMARY KEY (user_id);
ALTER TABLE public."organization_trial_claims" ADD CONSTRAINT "organization_trial_claims_valid_window" CHECK (ends_at > started_at);
ALTER TABLE public."organizations" ADD CONSTRAINT "organizations_name_check" CHECK (length(TRIM(BOTH FROM name)) >= 2 AND length(TRIM(BOTH FROM name)) <= 160);
ALTER TABLE public."organizations" ADD CONSTRAINT "organizations_organization_type_check" CHECK (organization_type = ANY (ARRAY['dealer'::text, 'body_shop'::text, 'mechanic_shop'::text, 'rental_company'::text, 'fleet'::text, 'platform'::text, 'towing_company'::text, 'finance_company'::text]));
ALTER TABLE public."organizations" ADD CONSTRAINT "organizations_pkey" PRIMARY KEY (id);
ALTER TABLE public."parts_inventory" ADD CONSTRAINT "parts_inventory_finite_values_check" CHECK ((unit_cost::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text])) AND (on_hand::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text])) AND (reorder_point::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text])));
ALTER TABLE public."parts_inventory" ADD CONSTRAINT "parts_inventory_id_org_unique" UNIQUE (id, organization_id);
ALTER TABLE public."parts_inventory" ADD CONSTRAINT "parts_inventory_on_hand_check" CHECK (on_hand >= 0::numeric);
ALTER TABLE public."parts_inventory" ADD CONSTRAINT "parts_inventory_org_sku_unique" UNIQUE (organization_id, sku);
ALTER TABLE public."parts_inventory" ADD CONSTRAINT "parts_inventory_pkey" PRIMARY KEY (id);
ALTER TABLE public."parts_inventory" ADD CONSTRAINT "parts_inventory_reorder_point_check" CHECK (reorder_point >= 0::numeric);
ALTER TABLE public."parts_inventory" ADD CONSTRAINT "parts_inventory_unit_cost_check" CHECK (unit_cost >= 0::numeric);
ALTER TABLE public."parts_inventory_movements" ADD CONSTRAINT "parts_inventory_movements_finite_values_check" CHECK ((quantity_delta::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text])) AND (unit_cost::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text])));
ALTER TABLE public."parts_inventory_movements" ADD CONSTRAINT "parts_inventory_movements_movement_type_check" CHECK (movement_type = ANY (ARRAY['purchase_receipt'::text, 'adjustment'::text, 'usage'::text, 'return'::text]));
ALTER TABLE public."parts_inventory_movements" ADD CONSTRAINT "parts_inventory_movements_pkey" PRIMARY KEY (id);
ALTER TABLE public."parts_inventory_movements" ADD CONSTRAINT "parts_inventory_movements_quantity_delta_check" CHECK (quantity_delta <> 0::numeric);
ALTER TABLE public."parts_inventory_movements" ADD CONSTRAINT "parts_inventory_movements_unit_cost_check" CHECK (unit_cost >= 0::numeric);
ALTER TABLE public."payment_provider_accounts" ADD CONSTRAINT "payment_provider_accounts_organization_id_key" UNIQUE (organization_id);
ALTER TABLE public."payment_provider_accounts" ADD CONSTRAINT "payment_provider_accounts_pkey" PRIMARY KEY (id);
ALTER TABLE public."payment_provider_accounts" ADD CONSTRAINT "payment_provider_accounts_provider_check" CHECK (provider = 'stripe'::text);
ALTER TABLE public."payment_provider_accounts" ADD CONSTRAINT "payment_provider_accounts_stripe_account_id_key" UNIQUE (stripe_account_id);
ALTER TABLE public."payment_receipt_deliveries" ADD CONSTRAINT "payment_receipt_deliveries_payment_id_recipient_email_key" UNIQUE (payment_id, recipient_email);
ALTER TABLE public."payment_receipt_deliveries" ADD CONSTRAINT "payment_receipt_deliveries_pkey" PRIMARY KEY (id);
ALTER TABLE public."payment_receipt_deliveries" ADD CONSTRAINT "payment_receipt_deliveries_status_check" CHECK (status = ANY (ARRAY['queued'::text, 'sent'::text, 'failed'::text, 'skipped'::text]));
ALTER TABLE public."platform_admins" ADD CONSTRAINT "platform_admins_admin_role_check" CHECK (admin_role = ANY (ARRAY['super_admin'::text, 'support'::text, 'billing'::text]));
ALTER TABLE public."platform_admins" ADD CONSTRAINT "platform_admins_pkey" PRIMARY KEY (user_id);
ALTER TABLE public."purchase_order_lines" ADD CONSTRAINT "po_line_id_org_unique" UNIQUE (id, organization_id);
ALTER TABLE public."purchase_order_lines" ADD CONSTRAINT "po_line_received_not_over_ordered" CHECK (received_quantity <= quantity);
ALTER TABLE public."purchase_order_lines" ADD CONSTRAINT "purchase_order_lines_finite_values_check" CHECK ((quantity::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text])) AND (received_quantity::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text])) AND (unit_cost::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text])));
ALTER TABLE public."purchase_order_lines" ADD CONSTRAINT "purchase_order_lines_pkey" PRIMARY KEY (id);
ALTER TABLE public."purchase_order_lines" ADD CONSTRAINT "purchase_order_lines_quantity_check" CHECK (quantity > 0::numeric);
ALTER TABLE public."purchase_order_lines" ADD CONSTRAINT "purchase_order_lines_received_quantity_check" CHECK (received_quantity >= 0::numeric);
ALTER TABLE public."purchase_order_lines" ADD CONSTRAINT "purchase_order_lines_unit_cost_check" CHECK (unit_cost >= 0::numeric);
ALTER TABLE public."purchase_orders" ADD CONSTRAINT "purchase_orders_finite_totals_check" CHECK ((subtotal::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text])) AND (tax_amount::text <> ALL (ARRAY['NaN'::text, 'Infinity'::text, '-Infinity'::text])));
ALTER TABLE public."purchase_orders" ADD CONSTRAINT "purchase_orders_id_org_unique" UNIQUE (id, organization_id);
ALTER TABLE public."purchase_orders" ADD CONSTRAINT "purchase_orders_org_number_unique" UNIQUE (organization_id, po_number);
ALTER TABLE public."purchase_orders" ADD CONSTRAINT "purchase_orders_pkey" PRIMARY KEY (id);
ALTER TABLE public."purchase_orders" ADD CONSTRAINT "purchase_orders_status_check" CHECK (status = ANY (ARRAY['draft'::text, 'pending_approval'::text, 'approved'::text, 'ordered'::text, 'partially_received'::text, 'received'::text, 'cancelled'::text]));
ALTER TABLE public."purchase_orders" ADD CONSTRAINT "purchase_orders_subtotal_check" CHECK (subtotal >= 0::numeric);
ALTER TABLE public."purchase_orders" ADD CONSTRAINT "purchase_orders_tax_amount_check" CHECK (tax_amount >= 0::numeric);
ALTER TABLE public."rental_contracts" ADD CONSTRAINT "rental_contracts_daily_rate_check" CHECK (daily_rate >= 0::numeric);
ALTER TABLE public."rental_contracts" ADD CONSTRAINT "rental_contracts_dates_check" CHECK (due_at > start_at);
ALTER TABLE public."rental_contracts" ADD CONSTRAINT "rental_contracts_deposit_amount_check" CHECK (deposit_amount >= 0::numeric);
ALTER TABLE public."rental_contracts" ADD CONSTRAINT "rental_contracts_id_org_unique" UNIQUE (id, organization_id);
ALTER TABLE public."rental_contracts" ADD CONSTRAINT "rental_contracts_odometer_in_check" CHECK (odometer_in IS NULL OR odometer_in >= 0);
ALTER TABLE public."rental_contracts" ADD CONSTRAINT "rental_contracts_odometer_out_check" CHECK (odometer_out IS NULL OR odometer_out >= 0);
ALTER TABLE public."rental_contracts" ADD CONSTRAINT "rental_contracts_pkey" PRIMARY KEY (id);
ALTER TABLE public."rental_contracts" ADD CONSTRAINT "rental_contracts_status_check" CHECK (status = ANY (ARRAY['reserved'::text, 'active'::text, 'completed'::text, 'cancelled'::text, 'overdue'::text]));
ALTER TABLE public."rental_contracts" ADD CONSTRAINT "rental_contracts_total_amount_check" CHECK (total_amount IS NULL OR total_amount >= 0::numeric);
ALTER TABLE public."repair_estimates" ADD CONSTRAINT "repair_estimates_grand_total_check" CHECK (grand_total >= 0::numeric);
ALTER TABLE public."repair_estimates" ADD CONSTRAINT "repair_estimates_id_org_unique" UNIQUE (id, organization_id);
ALTER TABLE public."repair_estimates" ADD CONSTRAINT "repair_estimates_labor_total_check" CHECK (labor_total >= 0::numeric);
ALTER TABLE public."repair_estimates" ADD CONSTRAINT "repair_estimates_materials_total_check" CHECK (materials_total >= 0::numeric);
ALTER TABLE public."repair_estimates" ADD CONSTRAINT "repair_estimates_parts_total_check" CHECK (parts_total >= 0::numeric);
ALTER TABLE public."repair_estimates" ADD CONSTRAINT "repair_estimates_pkey" PRIMARY KEY (id);
ALTER TABLE public."repair_estimates" ADD CONSTRAINT "repair_estimates_status_check" CHECK (status = ANY (ARRAY['draft'::text, 'submitted'::text, 'approved'::text, 'declined'::text, 'completed'::text]));
ALTER TABLE public."repair_estimates" ADD CONSTRAINT "repair_estimates_tax_total_check" CHECK (tax_total >= 0::numeric);
ALTER TABLE public."repair_orders" ADD CONSTRAINT "repair_orders_id_org_unique" UNIQUE (id, organization_id);
ALTER TABLE public."repair_orders" ADD CONSTRAINT "repair_orders_pkey" PRIMARY KEY (id);
ALTER TABLE public."repair_orders" ADD CONSTRAINT "repair_orders_status_check" CHECK (status = ANY (ARRAY['open'::text, 'in_progress'::text, 'waiting_parts'::text, 'completed'::text, 'closed'::text, 'cancelled'::text]));
ALTER TABLE public."subscription_catalog" ADD CONSTRAINT "subscription_catalog_pkey" PRIMARY KEY (id);
ALTER TABLE public."subscription_catalog" ADD CONSTRAINT "subscription_catalog_pricing_status_check" CHECK (pricing_status = ANY (ARRAY['needs_configuration'::text, 'configured'::text, 'quote_required'::text]));
ALTER TABLE public."subscription_catalog" ADD CONSTRAINT "subscription_catalog_product_code_key" UNIQUE (product_code);
ALTER TABLE public."subscription_catalog" ADD CONSTRAINT "subscription_catalog_product_type_check" CHECK (product_type = ANY (ARRAY['platform_module'::text, 'software_integration'::text, 'service_addon'::text]));
ALTER TABLE public."subscription_plans" ADD CONSTRAINT "subscription_plans_annual_nonnegative" CHECK (annual_price_cents IS NULL OR annual_price_cents >= 0);
ALTER TABLE public."subscription_plans" ADD CONSTRAINT "subscription_plans_pkey" PRIMARY KEY (id);
ALTER TABLE public."subscription_plans" ADD CONSTRAINT "subscription_plans_plan_code_key" UNIQUE (plan_code);
ALTER TABLE public."subscription_plans" ADD CONSTRAINT "subscription_plans_price_nonnegative" CHECK (monthly_price_cents IS NULL OR monthly_price_cents >= 0);
ALTER TABLE public."subscription_plans" ADD CONSTRAINT "subscription_plans_trial_nonnegative" CHECK (trial_days >= 0);
ALTER TABLE public."tow_company_profiles" ADD CONSTRAINT "tow_company_profiles_pkey" PRIMARY KEY (organization_id);
ALTER TABLE public."tow_company_profiles" ADD CONSTRAINT "tow_company_profiles_service_radius_miles_check" CHECK (service_radius_miles >= 1 AND service_radius_miles <= 500);
ALTER TABLE public."tow_company_profiles" ADD CONSTRAINT "tow_company_profiles_verification_status_check" CHECK (verification_status = ANY (ARRAY['pending'::text, 'under_review'::text, 'verified'::text, 'rejected'::text]));
ALTER TABLE public."tow_drivers" ADD CONSTRAINT "tow_drivers_driver_status_check" CHECK (driver_status = ANY (ARRAY['available'::text, 'on_job'::text, 'off_duty'::text, 'inactive'::text]));
ALTER TABLE public."tow_drivers" ADD CONSTRAINT "tow_drivers_id_org_unique" UNIQUE (id, organization_id);
ALTER TABLE public."tow_drivers" ADD CONSTRAINT "tow_drivers_pkey" PRIMARY KEY (id);
ALTER TABLE public."tow_jobs" ADD CONSTRAINT "tow_jobs_id_org_unique" UNIQUE (id, organization_id);
ALTER TABLE public."tow_jobs" ADD CONSTRAINT "tow_jobs_job_status_check" CHECK (job_status = ANY (ARRAY['requested'::text, 'dispatched'::text, 'en_route'::text, 'arrived'::text, 'loaded'::text, 'completed'::text, 'cancelled'::text]));
ALTER TABLE public."tow_jobs" ADD CONSTRAINT "tow_jobs_pkey" PRIMARY KEY (id);
ALTER TABLE public."tow_jobs" ADD CONSTRAINT "tow_jobs_quoted_price_check" CHECK (quoted_price >= 0::numeric);
ALTER TABLE public."tow_jobs" ADD CONSTRAINT "tow_jobs_tow_type_check" CHECK (tow_type = ANY (ARRAY['flatbed'::text, 'wheel_lift'::text, 'heavy_duty'::text, 'rotator'::text, 'roadside'::text, 'other'::text]));
ALTER TABLE public."tow_trucks" ADD CONSTRAINT "tow_trucks_id_org_unique" UNIQUE (id, organization_id);
ALTER TABLE public."tow_trucks" ADD CONSTRAINT "tow_trucks_organization_id_unit_number_key" UNIQUE (organization_id, unit_number);
ALTER TABLE public."tow_trucks" ADD CONSTRAINT "tow_trucks_pkey" PRIMARY KEY (id);
ALTER TABLE public."tow_trucks" ADD CONSTRAINT "tow_trucks_truck_status_check" CHECK (truck_status = ANY (ARRAY['available'::text, 'on_job'::text, 'maintenance'::text, 'out_of_service'::text]));
ALTER TABLE public."tow_trucks" ADD CONSTRAINT "tow_trucks_truck_type_check" CHECK (truck_type = ANY (ARRAY['flatbed'::text, 'wheel_lift'::text, 'heavy_duty'::text, 'rotator'::text, 'roadside'::text, 'other'::text]));
ALTER TABLE public."user_notifications" ADD CONSTRAINT "user_notifications_dedupe_key_key" UNIQUE (dedupe_key);
ALTER TABLE public."user_notifications" ADD CONSTRAINT "user_notifications_message_check" CHECK (length(btrim(message)) >= 1 AND length(btrim(message)) <= 1000);
ALTER TABLE public."user_notifications" ADD CONSTRAINT "user_notifications_notification_type_check" CHECK (notification_type = ANY (ARRAY['task_created'::text, 'task_escalation'::text]));
ALTER TABLE public."user_notifications" ADD CONSTRAINT "user_notifications_pkey" PRIMARY KEY (id);
ALTER TABLE public."user_notifications" ADD CONSTRAINT "user_notifications_title_check" CHECK (length(btrim(title)) >= 1 AND length(btrim(title)) <= 180);
ALTER TABLE public."user_preferences" ADD CONSTRAINT "user_preferences_pkey" PRIMARY KEY (user_id);
ALTER TABLE public."user_preferences" ADD CONSTRAINT "user_preferences_preferred_locale_check" CHECK (preferred_locale = ANY (ARRAY['en'::text, 'es'::text, 'ar'::text, 'fr'::text, 'de'::text, 'pt'::text]));
ALTER TABLE public."vehicle_appraisals" ADD CONSTRAINT "vehicle_appraisals_buyer_fee_fixed_check" CHECK (buyer_fee_fixed >= 0::numeric);
ALTER TABLE public."vehicle_appraisals" ADD CONSTRAINT "vehicle_appraisals_buyer_fee_percent_check" CHECK (buyer_fee_percent >= 0::numeric AND buyer_fee_percent <= 100::numeric);
ALTER TABLE public."vehicle_appraisals" ADD CONSTRAINT "vehicle_appraisals_comparables_check" CHECK (jsonb_typeof(comparables) = 'array'::text);
ALTER TABLE public."vehicle_appraisals" ADD CONSTRAINT "vehicle_appraisals_condition_grade_check" CHECK (condition_grade = ANY (ARRAY['excellent'::text, 'good'::text, 'fair'::text, 'poor'::text, 'unknown'::text]));
ALTER TABLE public."vehicle_appraisals" ADD CONSTRAINT "vehicle_appraisals_contingency_reserve_check" CHECK (contingency_reserve >= 0::numeric);
ALTER TABLE public."vehicle_appraisals" ADD CONSTRAINT "vehicle_appraisals_estimated_max_bid_check" CHECK (estimated_max_bid IS NULL OR estimated_max_bid >= 0::numeric);
ALTER TABLE public."vehicle_appraisals" ADD CONSTRAINT "vehicle_appraisals_exit_channel_check" CHECK (exit_channel = ANY (ARRAY['retail'::text, 'wholesale'::text]));
ALTER TABLE public."vehicle_appraisals" ADD CONSTRAINT "vehicle_appraisals_has_value" CHECK (retail_market_value IS NOT NULL OR wholesale_market_value IS NOT NULL OR trade_in_value IS NOT NULL);
ALTER TABLE public."vehicle_appraisals" ADD CONSTRAINT "vehicle_appraisals_odometer_check" CHECK (odometer IS NULL OR odometer >= 0);
ALTER TABLE public."vehicle_appraisals" ADD CONSTRAINT "vehicle_appraisals_other_costs_check" CHECK (other_costs >= 0::numeric);
ALTER TABLE public."vehicle_appraisals" ADD CONSTRAINT "vehicle_appraisals_pkey" PRIMARY KEY (id);
ALTER TABLE public."vehicle_appraisals" ADD CONSTRAINT "vehicle_appraisals_reconditioning_cost_check" CHECK (reconditioning_cost >= 0::numeric);
ALTER TABLE public."vehicle_appraisals" ADD CONSTRAINT "vehicle_appraisals_retail_market_value_check" CHECK (retail_market_value IS NULL OR retail_market_value >= 0::numeric);
ALTER TABLE public."vehicle_appraisals" ADD CONSTRAINT "vehicle_appraisals_target_gross_profit_check" CHECK (target_gross_profit >= 0::numeric);
ALTER TABLE public."vehicle_appraisals" ADD CONSTRAINT "vehicle_appraisals_title_registration_cost_check" CHECK (title_registration_cost >= 0::numeric);
ALTER TABLE public."vehicle_appraisals" ADD CONSTRAINT "vehicle_appraisals_trade_in_value_check" CHECK (trade_in_value IS NULL OR trade_in_value >= 0::numeric);
ALTER TABLE public."vehicle_appraisals" ADD CONSTRAINT "vehicle_appraisals_transportation_cost_check" CHECK (transportation_cost >= 0::numeric);
ALTER TABLE public."vehicle_appraisals" ADD CONSTRAINT "vehicle_appraisals_valuation_source_check" CHECK (valuation_source = ANY (ARRAY['manual'::text, 'market_comparables'::text, 'external_report'::text, 'auction_estimate'::text, 'trade_in_offer'::text]));
ALTER TABLE public."vehicle_appraisals" ADD CONSTRAINT "vehicle_appraisals_wholesale_market_value_check" CHECK (wholesale_market_value IS NULL OR wholesale_market_value >= 0::numeric);
ALTER TABLE public."vehicle_deal_records" ADD CONSTRAINT "vehicle_deal_records_acquisition_method_check" CHECK (acquisition_method = ANY (ARRAY['auction'::text, 'dealer'::text, 'private'::text, 'trade_in'::text, 'other'::text]));
ALTER TABLE public."vehicle_deal_records" ADD CONSTRAINT "vehicle_deal_records_org_vehicle_unique" UNIQUE (organization_id, vehicle_id);
ALTER TABLE public."vehicle_deal_records" ADD CONSTRAINT "vehicle_deal_records_pkey" PRIMARY KEY (id);
ALTER TABLE public."vehicle_deal_records" ADD CONSTRAINT "vehicle_deal_records_purchase_odometer_check" CHECK (purchase_odometer IS NULL OR purchase_odometer >= 0);
ALTER TABLE public."vehicle_deal_records" ADD CONSTRAINT "vehicle_deal_records_purchase_sale_date_check" CHECK (sold_at IS NULL OR purchased_at IS NULL OR sold_at >= purchased_at);
ALTER TABLE public."vehicle_deal_records" ADD CONSTRAINT "vehicle_deal_records_sale_channel_check" CHECK (sale_channel IS NULL OR (sale_channel = ANY (ARRAY['retail'::text, 'wholesale'::text, 'auction'::text, 'private'::text, 'other'::text])));
ALTER TABLE public."vehicle_deal_records" ADD CONSTRAINT "vehicle_deal_records_sale_odometer_check" CHECK (sale_odometer IS NULL OR sale_odometer >= 0);
ALTER TABLE public."vehicle_inspection_photos" ADD CONSTRAINT "vehicle_inspection_photos_path_check" CHECK (storage_path ~~ (((((organization_id::text || '/'::text) || vehicle_id::text) || '/'::text) || inspection_id::text) || '/%'::text));
ALTER TABLE public."vehicle_inspection_photos" ADD CONSTRAINT "vehicle_inspection_photos_photo_category_check" CHECK (photo_category = ANY (ARRAY['front'::text, 'rear'::text, 'driver_side'::text, 'passenger_side'::text, 'interior'::text, 'odometer'::text, 'damage'::text, 'documents'::text, 'other'::text]));
ALTER TABLE public."vehicle_inspection_photos" ADD CONSTRAINT "vehicle_inspection_photos_pkey" PRIMARY KEY (id);
ALTER TABLE public."vehicle_inspection_photos" ADD CONSTRAINT "vehicle_inspection_photos_storage_path_key" UNIQUE (storage_path);
ALTER TABLE public."vehicle_inspections" ADD CONSTRAINT "vehicle_inspections_checklist_check" CHECK (jsonb_typeof(checklist) = 'object'::text);
ALTER TABLE public."vehicle_inspections" ADD CONSTRAINT "vehicle_inspections_completed_fields_check" CHECK (status <> 'completed'::text OR completed_at IS NOT NULL AND completed_by IS NOT NULL);
ALTER TABLE public."vehicle_inspections" ADD CONSTRAINT "vehicle_inspections_id_org_vehicle_unique" UNIQUE (id, organization_id, vehicle_id);
ALTER TABLE public."vehicle_inspections" ADD CONSTRAINT "vehicle_inspections_inspection_type_check" CHECK (inspection_type = ANY (ARRAY['intake'::text, 'pre_purchase'::text, 'delivery'::text, 'rental_return'::text, 'service'::text, 'collision'::text, 'other'::text]));
ALTER TABLE public."vehicle_inspections" ADD CONSTRAINT "vehicle_inspections_odometer_check" CHECK (odometer IS NULL OR odometer >= 0);
ALTER TABLE public."vehicle_inspections" ADD CONSTRAINT "vehicle_inspections_overall_condition_check" CHECK (overall_condition = ANY (ARRAY['excellent'::text, 'good'::text, 'fair'::text, 'poor'::text, 'unsafe'::text, 'unknown'::text]));
ALTER TABLE public."vehicle_inspections" ADD CONSTRAINT "vehicle_inspections_pkey" PRIMARY KEY (id);
ALTER TABLE public."vehicle_inspections" ADD CONSTRAINT "vehicle_inspections_status_check" CHECK (status = ANY (ARRAY['draft'::text, 'completed'::text, 'cancelled'::text]));
ALTER TABLE public."vehicle_lifecycle_events" ADD CONSTRAINT "vehicle_lifecycle_events_amount_check" CHECK (amount IS NULL OR amount >= 0::numeric);
ALTER TABLE public."vehicle_lifecycle_events" ADD CONSTRAINT "vehicle_lifecycle_events_amount_kind_check" CHECK (amount_kind IS NULL OR (amount_kind = ANY (ARRAY['acquisition_cost'::text, 'reconditioning_cost'::text, 'sale_proceeds'::text, 'rental_revenue'::text, 'service_revenue'::text, 'operating_expense'::text, 'other_income'::text, 'other_expense'::text])));
ALTER TABLE public."vehicle_lifecycle_events" ADD CONSTRAINT "vehicle_lifecycle_events_check" CHECK (amount IS NULL AND amount_kind IS NULL OR amount IS NOT NULL AND amount_kind IS NOT NULL);
ALTER TABLE public."vehicle_lifecycle_events" ADD CONSTRAINT "vehicle_lifecycle_events_currency_check" CHECK (currency = 'USD'::text);
ALTER TABLE public."vehicle_lifecycle_events" ADD CONSTRAINT "vehicle_lifecycle_events_event_type_check" CHECK (event_type = ANY (ARRAY['auction_acquired'::text, 'inventory_received'::text, 'recon_started'::text, 'recon_completed'::text, 'retail_listed'::text, 'retail_sold'::text, 'service_opened'::text, 'service_completed'::text, 'rental_started'::text, 'rental_returned'::text, 'wholesale_sold'::text, 'disposed'::text, 'transported'::text, 'status_update'::text, 'tow_requested'::text, 'tow_completed'::text, 'tow_status_update'::text, 'estimate_created'::text, 'estimate_status_update'::text, 'financial_transaction_posted'::text, 'appraisal_created'::text, 'inspection_created'::text, 'inspection_completed'::text]));
ALTER TABLE public."vehicle_lifecycle_events" ADD CONSTRAINT "vehicle_lifecycle_events_lifecycle_stage_check" CHECK (lifecycle_stage = ANY (ARRAY['acquisition'::text, 'inventory'::text, 'reconditioning'::text, 'retail'::text, 'service'::text, 'rental'::text, 'wholesale'::text, 'disposed'::text]));
ALTER TABLE public."vehicle_lifecycle_events" ADD CONSTRAINT "vehicle_lifecycle_events_linked_entity_type_check" CHECK (linked_entity_type IS NULL OR (linked_entity_type = ANY (ARRAY['vehicle'::text, 'repair_order'::text, 'rental_contract'::text, 'tow_job'::text, 'maintenance'::text, 'estimate'::text, 'sale'::text, 'purchase_order'::text, 'financial_transaction'::text, 'vehicle_appraisal'::text, 'vehicle_inspection'::text, 'other'::text])));
ALTER TABLE public."vehicle_lifecycle_events" ADD CONSTRAINT "vehicle_lifecycle_events_odometer_check" CHECK (odometer IS NULL OR odometer >= 0);
ALTER TABLE public."vehicle_lifecycle_events" ADD CONSTRAINT "vehicle_lifecycle_events_pkey" PRIMARY KEY (id);
ALTER TABLE public."vehicle_maintenance" ADD CONSTRAINT "vehicle_maintenance_cost_check" CHECK (cost >= 0::numeric);
ALTER TABLE public."vehicle_maintenance" ADD CONSTRAINT "vehicle_maintenance_mileage_check" CHECK (mileage IS NULL OR mileage >= 0);
ALTER TABLE public."vehicle_maintenance" ADD CONSTRAINT "vehicle_maintenance_pkey" PRIMARY KEY (id);
ALTER TABLE public."vehicle_maintenance" ADD CONSTRAINT "vehicle_maintenance_status_check" CHECK (status = ANY (ARRAY['planned'::text, 'in_progress'::text, 'completed'::text, 'cancelled'::text]));
ALTER TABLE public."vehicle_ownership_events" ADD CONSTRAINT "vehicle_ownership_events_event_type_check" CHECK (event_type = ANY (ARRAY['acquired'::text, 'ownership_transfer'::text, 'sold'::text, 'title_update'::text, 'trade_in'::text, 'other'::text]));
ALTER TABLE public."vehicle_ownership_events" ADD CONSTRAINT "vehicle_ownership_events_odometer_check" CHECK (odometer IS NULL OR odometer >= 0);
ALTER TABLE public."vehicle_ownership_events" ADD CONSTRAINT "vehicle_ownership_events_pkey" PRIMARY KEY (id);
ALTER TABLE public."vehicle_recall_records" ADD CONSTRAINT "vehicle_recall_records_organization_id_vehicle_id_campaign__key" UNIQUE (organization_id, vehicle_id, campaign_number);
ALTER TABLE public."vehicle_recall_records" ADD CONSTRAINT "vehicle_recall_records_pkey" PRIMARY KEY (id);
ALTER TABLE public."vehicle_recall_records" ADD CONSTRAINT "vehicle_recall_records_status_check" CHECK (status = ANY (ARRAY['open'::text, 'repaired'::text, 'not_applicable'::text]));
ALTER TABLE public."vehicle_reports" ADD CONSTRAINT "vehicle_reports_pkey" PRIMARY KEY (id);
ALTER TABLE public."vehicle_reports" ADD CONSTRAINT "vehicle_reports_provider_check" CHECK (provider = ANY (ARRAY['nhtsa'::text, 'carfax'::text, 'autocheck'::text, 'other'::text]));
ALTER TABLE public."vehicle_reports" ADD CONSTRAINT "vehicle_reports_report_status_check" CHECK (report_status = ANY (ARRAY['pending'::text, 'available'::text, 'failed'::text, 'not_connected'::text]));
ALTER TABLE public."vehicle_service_reminders" ADD CONSTRAINT "vehicle_service_reminders_check" CHECK (due_date IS NOT NULL OR due_mileage IS NOT NULL);
ALTER TABLE public."vehicle_service_reminders" ADD CONSTRAINT "vehicle_service_reminders_description_check" CHECK (length(TRIM(BOTH FROM description)) >= 2 AND length(TRIM(BOTH FROM description)) <= 500);
ALTER TABLE public."vehicle_service_reminders" ADD CONSTRAINT "vehicle_service_reminders_due_mileage_check" CHECK (due_mileage IS NULL OR due_mileage >= 0);
ALTER TABLE public."vehicle_service_reminders" ADD CONSTRAINT "vehicle_service_reminders_pkey" PRIMARY KEY (id);
ALTER TABLE public."vehicle_service_reminders" ADD CONSTRAINT "vehicle_service_reminders_status_check" CHECK (status = ANY (ARRAY['pending'::text, 'completed'::text, 'dismissed'::text]));
ALTER TABLE public."vehicles" ADD CONSTRAINT "vehicles_mileage_check" CHECK (mileage IS NULL OR mileage >= 0);
ALTER TABLE public."vehicles" ADD CONSTRAINT "vehicles_organization_id_vin_key" UNIQUE (organization_id, vin);
ALTER TABLE public."vehicles" ADD CONSTRAINT "vehicles_pkey" PRIMARY KEY (id);
ALTER TABLE public."vehicles" ADD CONSTRAINT "vehicles_status_check" CHECK (status = ANY (ARRAY['in_stock'::text, 'in_repair'::text, 'sold'::text, 'rented'::text, 'archived'::text]));
ALTER TABLE public."vehicles" ADD CONSTRAINT "vehicles_vin_check" CHECK (length(regexp_replace(upper(vin), '[^A-HJ-NPR-Z0-9]'::text, ''::text, 'g'::text)) = 17);
ALTER TABLE public."vehicles" ADD CONSTRAINT "vehicles_year_check" CHECK (year >= 1886 AND year <= 2100);
CREATE INDEX activity_events_customer_idx ON public.activity_events USING btree (organization_id, customer_id, created_at DESC);
CREATE INDEX activity_events_org_created_idx ON public.activity_events USING btree (organization_id, created_at DESC);
CREATE INDEX activity_events_vehicle_idx ON public.activity_events USING btree (organization_id, vehicle_id, created_at DESC);
CREATE INDEX idx_fk_06eea820ca04fea6 ON public.activity_events USING btree (actor_user_id);
CREATE INDEX idx_fk_68d4e2a39e152d87 ON public.activity_events USING btree (customer_id, organization_id);
CREATE INDEX idx_fk_bad8e8c0d5a710c0 ON public.activity_events USING btree (vehicle_id, organization_id);
CREATE INDEX ai_action_approvals_org_status_idx ON public.ai_action_approvals USING btree (organization_id, status, created_at DESC);
CREATE INDEX idx_fk_304ccbfc63b844ab ON public.ai_action_approvals USING btree (reviewed_by);
CREATE INDEX idx_fk_323227c0dd734909 ON public.ai_action_approvals USING btree (requested_by);
CREATE INDEX idx_fk_cea2721119432f82 ON public.ai_action_approvals USING btree (conversation_id);
CREATE INDEX idx_fk_2987ca3db7e7ae28 ON public.ai_agent_profiles USING btree (created_by);
CREATE INDEX ai_conversations_customer_idx ON public.ai_conversations USING btree (organization_id, customer_id, created_at DESC);
CREATE INDEX ai_conversations_org_recent_idx ON public.ai_conversations USING btree (organization_id, created_at DESC);
CREATE INDEX idx_fk_6943a0a44af24cf0 ON public.ai_conversations USING btree (assigned_to);
CREATE INDEX idx_fk_bae04ca82618a39e ON public.ai_conversations USING btree (created_by);
CREATE INDEX idx_fk_dddc74a3b46d28e7 ON public.ai_conversations USING btree (customer_id, organization_id);
CREATE INDEX ai_messages_conversation_idx ON public.ai_messages USING btree (organization_id, conversation_id, created_at);
CREATE INDEX idx_fk_001b7a575e878ca1 ON public.ai_messages USING btree (conversation_id);
CREATE INDEX ai_usage_events_org_created_idx ON public.ai_usage_events USING btree (organization_id, created_at DESC);
CREATE INDEX ai_usage_events_user_created_idx ON public.ai_usage_events USING btree (user_id, created_at DESC);
CREATE INDEX idx_fk_604c280752e3a7d8 ON public.ai_usage_events USING btree (conversation_id);
CREATE INDEX ar_ap_adjustments_org_doc_idx ON public.ar_ap_adjustments USING btree (organization_id, document_id, status);
CREATE INDEX idx_fk_a2f7e48eacdce28f ON public.ar_ap_adjustments USING btree (created_by);
CREATE INDEX idx_fk_c746075a7f435766 ON public.ar_ap_adjustments USING btree (payment_id, organization_id);
CREATE INDEX idx_fk_e2f63714033b7751 ON public.ar_ap_adjustments USING btree (document_id, organization_id);
CREATE INDEX idx_fk_e6b6f46672096497 ON public.ar_ap_adjustments USING btree (approved_by);
CREATE INDEX ar_ap_documents_customer_idx ON public.ar_ap_documents USING btree (customer_id) WHERE (customer_id IS NOT NULL);
CREATE INDEX ar_ap_documents_org_branch_due_idx ON public.ar_ap_documents USING btree (organization_id, branch_id, due_date) WHERE (document_status = 'open'::text);
CREATE UNIQUE INDEX ar_ap_documents_org_direction_number_uidx ON public.ar_ap_documents USING btree (organization_id, direction, document_number) WHERE ((document_number IS NOT NULL) AND (length(TRIM(BOTH FROM document_number)) > 0));
CREATE INDEX ar_ap_documents_org_due_idx ON public.ar_ap_documents USING btree (organization_id, direction, due_date) WHERE (document_status = 'open'::text);
CREATE INDEX idx_fk_09c18ddc2949e49e ON public.ar_ap_documents USING btree (created_by);
CREATE INDEX idx_fk_3c6ab07159f21e2f ON public.ar_ap_documents USING btree (vehicle_id);
CREATE INDEX idx_fk_4eee2aa38e3d22be ON public.ar_ap_documents USING btree (organization_id);
CREATE INDEX idx_fk_612b4532ac5d6e14 ON public.ar_ap_documents USING btree (tow_job_id);
CREATE INDEX idx_fk_65eeb139d0e8d0fb ON public.ar_ap_documents USING btree (rental_contract_id);
CREATE INDEX idx_fk_85687996052b0d13 ON public.ar_ap_documents USING btree (repair_order_id);
CREATE INDEX idx_fk_8d6c6f9b896a891f ON public.ar_ap_documents USING btree (branch_id, organization_id);
CREATE INDEX idx_fk_ce5e7c195b944a07 ON public.ar_ap_documents USING btree (customer_id);
CREATE INDEX ar_ap_payment_links_org_status_idx ON public.ar_ap_payment_links USING btree (organization_id, status, created_at DESC);
CREATE INDEX idx_fk_3465957a921d0baf ON public.ar_ap_payment_links USING btree (created_by);
CREATE INDEX idx_fk_dd3bdeef14616ac2 ON public.ar_ap_payment_links USING btree (document_id, organization_id);
CREATE INDEX ar_ap_payments_document_idx ON public.ar_ap_payments USING btree (document_id);
CREATE INDEX ar_ap_payments_org_date_idx ON public.ar_ap_payments USING btree (organization_id, payment_date DESC);
CREATE UNIQUE INDEX ar_ap_payments_stripe_session_unique ON public.ar_ap_payments USING btree (reference_number) WHERE ((payment_method = 'card'::text) AND (reference_number IS NOT NULL));
CREATE INDEX idx_fk_37280927bf815201 ON public.ar_ap_payments USING btree (document_id, organization_id);
CREATE INDEX idx_fk_99598195121fc494 ON public.ar_ap_payments USING btree (created_by);
CREATE INDEX ar_ap_recurring_bills_due_idx ON public.ar_ap_recurring_bills USING btree (organization_id, is_active, next_issue_date);
CREATE INDEX ar_ap_recurring_bills_org_branch_active_idx ON public.ar_ap_recurring_bills USING btree (organization_id, branch_id, is_active, next_issue_date);
CREATE INDEX idx_fk_8e394c2930936567 ON public.ar_ap_recurring_bills USING btree (created_by);
CREATE INDEX idx_fk_960d2bcc60e55ae3 ON public.ar_ap_recurring_bills USING btree (branch_id, organization_id);
CREATE INDEX ar_ap_reminders_document_idx ON public.ar_ap_reminder_events USING btree (document_id, created_at DESC);
CREATE INDEX ar_ap_reminders_org_schedule_idx ON public.ar_ap_reminder_events USING btree (organization_id, status, scheduled_for);
CREATE INDEX idx_fk_1820f10535ade5c8 ON public.ar_ap_reminder_events USING btree (created_by);
CREATE INDEX idx_fk_f459b680082dc3e9 ON public.ar_ap_reminder_events USING btree (document_id, organization_id);
CREATE INDEX ar_ap_vendor_approvals_org_status_idx ON public.ar_ap_vendor_approvals USING btree (organization_id, status, requested_at DESC);
CREATE INDEX idx_fk_3a5adeaf34a4a293 ON public.ar_ap_vendor_approvals USING btree (approved_by);
CREATE INDEX idx_fk_488d80e9e563800f ON public.ar_ap_vendor_approvals USING btree (created_by);
CREATE INDEX idx_fk_54a3a23649e4fa95 ON public.ar_ap_vendor_approvals USING btree (requested_by);
CREATE INDEX idx_fk_bc72487623ccd7c5 ON public.ar_ap_vendor_approvals USING btree (document_id, organization_id);
CREATE INDEX billing_payment_records_org_created_idx ON public.billing_payment_records USING btree (organization_id, created_at DESC);
CREATE INDEX business_tasks_assignee_idx ON public.business_tasks USING btree (organization_id, assigned_to, status);
CREATE INDEX business_tasks_daily_escalation_due_idx ON public.business_tasks USING btree (due_at) WHERE ((due_at IS NOT NULL) AND (lower(status) <> ALL (ARRAY['completed'::text, 'complete'::text, 'cancelled'::text, 'canceled'::text, 'closed'::text])));
CREATE INDEX business_tasks_org_branch_due_idx ON public.business_tasks USING btree (organization_id, branch_id, due_at) WHERE (branch_id IS NOT NULL);
CREATE INDEX business_tasks_org_status_idx ON public.business_tasks USING btree (organization_id, status, due_at);
CREATE INDEX idx_fk_22b8a43474cee5f7 ON public.business_tasks USING btree (related_vehicle_id, organization_id);
CREATE INDEX idx_fk_52d865044add9ad3 ON public.business_tasks USING btree (assigned_to);
CREATE INDEX idx_fk_5886b8c5a156ff4c ON public.business_tasks USING btree (branch_id, organization_id);
CREATE INDEX idx_fk_de12a3e640e8e29a ON public.business_tasks USING btree (related_customer_id, organization_id);
CREATE INDEX idx_fk_e9c31b63a85d076f ON public.business_tasks USING btree (created_by);
CREATE INDEX collision_estimates_org_created_idx ON public.collision_estimates USING btree (organization_id, created_at DESC);
CREATE INDEX collision_estimates_org_customer_idx ON public.collision_estimates USING btree (organization_id, customer_id);
CREATE INDEX collision_estimates_vin_idx ON public.collision_estimates USING btree (vin);
CREATE INDEX idx_fk_096bf1e0f166c335 ON public.collision_estimates USING btree (parent_estimate_id);
CREATE INDEX idx_fk_7cbad533cfca71a7 ON public.collision_estimates USING btree (created_by);
CREATE INDEX idx_fk_9aed197013787af8 ON public.collision_estimates USING btree (customer_id, organization_id);
CREATE INDEX idx_fk_ffd0b9810d8b233c ON public.collision_estimates USING btree (vehicle_id);
CREATE INDEX customer_email_consent_events_org_customer_idx ON public.customer_email_consent_events USING btree (organization_id, customer_id, created_at DESC);
CREATE INDEX idx_fk_44ec10d5dfea20e2 ON public.customer_email_consent_events USING btree (customer_id);
CREATE INDEX idx_fk_8d9d8dc8b7f68c22 ON public.customer_email_consent_events USING btree (changed_by);
CREATE INDEX customer_portal_access_customer_idx ON public.customer_portal_access USING btree (organization_id, customer_id);
CREATE INDEX customer_portal_access_user_idx ON public.customer_portal_access USING btree (user_id, is_active);
CREATE INDEX idx_fk_0a1ee3792701c594 ON public.customer_portal_access USING btree (customer_id, organization_id);
CREATE INDEX idx_fk_1f7d2c317cb41b77 ON public.customer_portal_access USING btree (granted_by);
CREATE INDEX customer_portal_actions_customer_idx ON public.customer_portal_actions USING btree (organization_id, customer_id, created_at DESC);
CREATE INDEX customer_portal_actions_org_status_idx ON public.customer_portal_actions USING btree (organization_id, status, created_at DESC);
CREATE INDEX idx_fk_118fb68156221664 ON public.customer_portal_actions USING btree (responded_by);
CREATE INDEX idx_fk_4fe8f66d9a330659 ON public.customer_portal_actions USING btree (estimate_id, organization_id);
CREATE INDEX idx_fk_88993ca75ac42ece ON public.customer_portal_actions USING btree (vehicle_id, organization_id);
CREATE INDEX idx_fk_c769e893e0d43f68 ON public.customer_portal_actions USING btree (created_by);
CREATE INDEX idx_fk_f3486dd2b90c7276 ON public.customer_portal_actions USING btree (customer_id, organization_id);
CREATE INDEX customer_progress_link_events_link_time_idx ON public.customer_progress_link_events USING btree (link_id, created_at DESC);
CREATE INDEX customer_progress_links_expiry_idx ON public.customer_progress_links USING btree (expires_at) WHERE (revoked_at IS NULL);
CREATE INDEX customer_progress_links_org_repair_idx ON public.customer_progress_links USING btree (organization_id, repair_order_id);
CREATE INDEX customer_repair_updates_org_customer_created_idx ON public.customer_repair_updates USING btree (organization_id, customer_id, created_at DESC);
CREATE INDEX customer_repair_updates_org_repair_created_idx ON public.customer_repair_updates USING btree (organization_id, repair_order_id, created_at DESC);
CREATE INDEX idx_fk_3d9143744e0a5126 ON public.customer_repair_updates USING btree (created_by);
CREATE INDEX idx_fk_b8924b37078ece45 ON public.customer_repair_updates USING btree (customer_id, organization_id);
CREATE INDEX idx_fk_cd72f325ecb4c147 ON public.customer_repair_updates USING btree (repair_order_id, organization_id);
CREATE INDEX customers_org_email_idx ON public.customers USING btree (organization_id, lower(email));
CREATE INDEX customers_org_name_idx ON public.customers USING btree (organization_id, lower(display_name));
CREATE INDEX customers_org_phone_idx ON public.customers USING btree (organization_id, phone);
CREATE INDEX idx_fk_a7d6ba917a27f68c ON public.customers USING btree (created_by);
CREATE INDEX dealer_auction_connections_org_idx ON public.dealer_auction_connections USING btree (organization_id);
CREATE INDEX dealer_auction_connections_requested_by_idx ON public.dealer_auction_connections USING btree (requested_by);
CREATE INDEX dealer_auction_inventory_imported_vehicle_idx ON public.dealer_auction_inventory USING btree (imported_vehicle_id);
CREATE INDEX dealer_auction_inventory_org_seen_idx ON public.dealer_auction_inventory USING btree (organization_id, last_seen_at DESC);
CREATE INDEX dealer_auction_inventory_org_vin_idx ON public.dealer_auction_inventory USING btree (organization_id, vin);
CREATE INDEX idx_fk_0b21ebd0b1fe2e4d ON public.dealer_provider_connections USING btree (created_by);
CREATE INDEX idx_fk_3b16718d08685d11 ON public.dealer_provider_connections USING btree (updated_by);
CREATE UNIQUE INDEX employee_time_breaks_one_open_uidx ON public.employee_time_breaks USING btree (time_entry_id) WHERE (ended_at IS NULL);
CREATE INDEX employee_time_breaks_org_entry_idx ON public.employee_time_breaks USING btree (organization_id, time_entry_id, started_at);
CREATE INDEX idx_fk_e3c8bd488adf0d37 ON public.employee_time_breaks USING btree (time_entry_id, organization_id);
CREATE UNIQUE INDEX employee_time_entries_one_open_shift_uidx ON public.employee_time_entries USING btree (organization_id, user_id) WHERE (clocked_out_at IS NULL);
CREATE INDEX employee_time_entries_org_branch_time_idx ON public.employee_time_entries USING btree (organization_id, branch_id, clocked_in_at DESC);
CREATE INDEX employee_time_entries_org_user_time_idx ON public.employee_time_entries USING btree (organization_id, user_id, clocked_in_at DESC);
CREATE INDEX idx_fk_d5bc3cfe5db7de8f ON public.employee_time_entries USING btree (branch_id, organization_id);
CREATE INDEX employee_time_entry_audit_entry_idx ON public.employee_time_entry_audit USING btree (organization_id, time_entry_id, created_at DESC);
CREATE INDEX idx_fk_519c699ed51d3ba5 ON public.employee_time_entry_audit USING btree (actor_user_id);
CREATE INDEX idx_fk_d66b807c1e590010 ON public.employee_time_entry_audit USING btree (time_entry_id, organization_id);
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
CREATE INDEX idx_fk_191437f52eeed4c7 ON public.financial_transactions USING btree (branch_id, organization_id);
CREATE INDEX idx_fk_3120243f8cd16807 ON public.financial_transactions USING btree (tow_job_id);
CREATE INDEX idx_fk_68298afa8179e7f9 ON public.financial_transactions USING btree (repair_order_id);
CREATE INDEX idx_fk_8285026b86a69b6f ON public.financial_transactions USING btree (rental_contract_id);
CREATE INDEX idx_fk_856cea8074a73a9d ON public.financial_transactions USING btree (vehicle_id);
CREATE INDEX idx_fk_c08aa60f30ad93e4 ON public.financial_transactions USING btree (vehicle_id, organization_id);
CREATE INDEX follow_up_schedules_org_due_idx ON public.follow_up_schedules USING btree (organization_id, is_active, next_run_at);
CREATE INDEX idx_fk_f3007191f6680f52 ON public.follow_up_schedules USING btree (organization_id, assigned_to);
CREATE INDEX idx_fk_fb85f2b60ddbba85 ON public.follow_up_schedules USING btree (created_by);
CREATE INDEX network_provider_categories_gin_idx ON public.network_provider_profiles USING gin (categories);
CREATE INDEX network_provider_created_by_idx ON public.network_provider_profiles USING btree (created_by);
CREATE INDEX network_provider_listing_idx ON public.network_provider_profiles USING btree (is_listed, verification_status);
CREATE INDEX network_provider_location_idx ON public.network_provider_profiles USING btree (state, city);
CREATE INDEX network_provider_verified_by_idx ON public.network_provider_profiles USING btree (verified_by);
CREATE INDEX idx_fk_911ec1663fa8a961 ON public.organization_branch_memberships USING btree (branch_id, organization_id);
CREATE INDEX idx_fk_fc9b05a1743abeca ON public.organization_branch_memberships USING btree (assigned_by);
CREATE INDEX organization_branch_memberships_user_idx ON public.organization_branch_memberships USING btree (organization_id, user_id);
CREATE INDEX idx_fk_95509eb310ff7011 ON public.organization_branches USING btree (created_by);
CREATE UNIQUE INDEX organization_branches_one_primary_uidx ON public.organization_branches USING btree (organization_id) WHERE is_primary;
CREATE INDEX organization_branches_org_active_idx ON public.organization_branches USING btree (organization_id, is_active, name);
CREATE UNIQUE INDEX organization_branches_org_code_uidx ON public.organization_branches USING btree (organization_id, lower(branch_code)) WHERE (branch_code IS NOT NULL);
CREATE UNIQUE INDEX organization_branches_org_name_uidx ON public.organization_branches USING btree (organization_id, lower(name));
CREATE INDEX idx_fk_f6af12cbd33269d6 ON public.organization_employee_invites USING btree (invited_by);
CREATE INDEX organization_employee_invites_email_idx ON public.organization_employee_invites USING btree (lower(email), status);
CREATE INDEX organization_employee_invites_org_status_idx ON public.organization_employee_invites USING btree (organization_id, status);
CREATE INDEX organization_member_permissions_user_idx ON public.organization_member_permissions USING btree (user_id, organization_id);
CREATE INDEX organization_memberships_user_id_idx ON public.organization_memberships USING btree (user_id);
CREATE INDEX idx_fk_6f23c0c3cdcfe50d ON public.organization_plan_subscriptions USING btree (plan_id);
CREATE INDEX organization_plan_subscriptions_org_status_idx ON public.organization_plan_subscriptions USING btree (organization_id, status);
CREATE INDEX organization_subscription_requests_created_by_idx ON public.organization_subscription_requests USING btree (created_by);
CREATE INDEX organization_subscription_requests_org_created_idx ON public.organization_subscription_requests USING btree (organization_id, created_at DESC);
CREATE INDEX organization_subscription_requests_plan_id_idx ON public.organization_subscription_requests USING btree (plan_id);
CREATE INDEX organization_subscription_requests_product_id_idx ON public.organization_subscription_requests USING btree (catalog_product_id);
CREATE INDEX idx_fk_2a83b425ffafd9d2 ON public.organization_subscriptions USING btree (catalog_product_id);
CREATE INDEX org_subscriptions_org_idx ON public.organization_subscriptions USING btree (organization_id);
CREATE INDEX organization_subscriptions_org_status_idx ON public.organization_subscriptions USING btree (organization_id, status);
CREATE INDEX organizations_created_by_idx ON public.organizations USING btree (created_by);
CREATE UNIQUE INDEX organizations_founding_owner_unique_name ON public.organizations USING btree (created_by, lower(btrim(name))) WHERE (is_founding_owner IS TRUE);
CREATE INDEX idx_fk_4ff7258d93884090 ON public.parts_inventory USING btree (created_by);
CREATE INDEX idx_fk_971a12d63416d4ea ON public.parts_inventory USING btree (branch_id, organization_id);
CREATE INDEX parts_inventory_org_branch_active_idx ON public.parts_inventory USING btree (organization_id, branch_id, is_active);
CREATE INDEX parts_inventory_org_desc_idx ON public.parts_inventory USING btree (organization_id, description);
CREATE INDEX idx_fk_26a99a34a917d087 ON public.parts_inventory_movements USING btree (created_by);
CREATE INDEX idx_fk_2cd581b0678bf6a2 ON public.parts_inventory_movements USING btree (purchase_order_line_id, organization_id);
CREATE INDEX idx_fk_c96b60119cb8af4e ON public.parts_inventory_movements USING btree (inventory_item_id, organization_id);
CREATE INDEX parts_movements_inventory_idx ON public.parts_inventory_movements USING btree (organization_id, inventory_item_id, created_at DESC);
CREATE INDEX idx_fk_26830958d31a710d ON public.payment_provider_accounts USING btree (created_by);
CREATE INDEX payment_provider_accounts_org_idx ON public.payment_provider_accounts USING btree (organization_id);
CREATE UNIQUE INDEX payment_provider_accounts_provider_account_id_unique ON public.payment_provider_accounts USING btree (provider_account_id) WHERE (provider_account_id IS NOT NULL);
CREATE INDEX payment_receipt_deliveries_org_created_idx ON public.payment_receipt_deliveries USING btree (organization_id, created_at DESC);
CREATE INDEX idx_fk_49035f0c8d609195 ON public.purchase_order_lines USING btree (created_by);
CREATE INDEX idx_fk_901b47e3d565bec2 ON public.purchase_order_lines USING btree (organization_id);
CREATE INDEX idx_fk_ac9e7935d3f7f6a3 ON public.purchase_order_lines USING btree (inventory_item_id, organization_id);
CREATE INDEX idx_fk_b26f6497c0599349 ON public.purchase_order_lines USING btree (purchase_order_id, organization_id);
CREATE INDEX po_lines_order_idx ON public.purchase_order_lines USING btree (purchase_order_id);
CREATE INDEX idx_fk_9e25c529532fb02a ON public.purchase_orders USING btree (created_by);
CREATE INDEX idx_fk_b837e7e1ede1c5ce ON public.purchase_orders USING btree (branch_id, organization_id);
CREATE INDEX idx_fk_f9b5a55bf46c57d1 ON public.purchase_orders USING btree (requested_by);
CREATE INDEX idx_fk_fc0dd066a73b9f00 ON public.purchase_orders USING btree (approved_by);
CREATE INDEX purchase_orders_org_branch_status_idx ON public.purchase_orders USING btree (organization_id, branch_id, status);
CREATE INDEX purchase_orders_org_status_idx ON public.purchase_orders USING btree (organization_id, status, order_date DESC);
CREATE INDEX idx_fk_37114be4ef438685 ON public.rental_contracts USING btree (customer_id, organization_id);
CREATE INDEX idx_fk_4f3799ca75ce42cd ON public.rental_contracts USING btree (created_by);
CREATE INDEX idx_fk_5c2be020dc05feb7 ON public.rental_contracts USING btree (branch_id, organization_id);
CREATE INDEX idx_fk_fdee244deb29a054 ON public.rental_contracts USING btree (vehicle_id, organization_id);
CREATE INDEX rental_contracts_org_branch_due_idx ON public.rental_contracts USING btree (organization_id, branch_id, due_at);
CREATE INDEX rental_contracts_org_customer_idx ON public.rental_contracts USING btree (organization_id, customer_id);
CREATE INDEX rental_contracts_org_status_idx ON public.rental_contracts USING btree (organization_id, status, start_at);
CREATE INDEX rental_contracts_vehicle_idx ON public.rental_contracts USING btree (vehicle_id, start_at DESC);
CREATE INDEX idx_fk_8ae16c2d307ffcfc ON public.repair_estimates USING btree (customer_id, organization_id);
CREATE INDEX repair_estimates_created_by_idx ON public.repair_estimates USING btree (created_by);
CREATE INDEX repair_estimates_org_created_idx ON public.repair_estimates USING btree (organization_id, created_at DESC);
CREATE INDEX repair_estimates_org_customer_idx ON public.repair_estimates USING btree (organization_id, customer_id);
CREATE INDEX repair_estimates_repair_order_id_idx ON public.repair_estimates USING btree (repair_order_id);
CREATE INDEX repair_estimates_vehicle_id_idx ON public.repair_estimates USING btree (vehicle_id);
CREATE INDEX idx_fk_52bf69448c99cd5f ON public.repair_orders USING btree (branch_id, organization_id);
CREATE INDEX idx_fk_6fa6cd0ce9e97148 ON public.repair_orders USING btree (customer_id, organization_id);
CREATE INDEX repair_orders_created_by_idx ON public.repair_orders USING btree (created_by);
CREATE INDEX repair_orders_org_branch_status_idx ON public.repair_orders USING btree (organization_id, branch_id, status);
CREATE INDEX repair_orders_org_customer_idx ON public.repair_orders USING btree (organization_id, customer_id);
CREATE INDEX repair_orders_org_status_idx ON public.repair_orders USING btree (organization_id, status, created_at DESC);
CREATE INDEX repair_orders_vehicle_id_idx ON public.repair_orders USING btree (vehicle_id);
CREATE UNIQUE INDEX subscription_catalog_stripe_annual_price_uidx ON public.subscription_catalog USING btree (stripe_annual_price_id) WHERE (stripe_annual_price_id IS NOT NULL);
CREATE UNIQUE INDEX subscription_catalog_stripe_monthly_price_uidx ON public.subscription_catalog USING btree (stripe_monthly_price_id) WHERE (stripe_monthly_price_id IS NOT NULL);
CREATE INDEX tow_profiles_directory_idx ON public.tow_company_profiles USING btree (is_network_listed, verification_status, city, state);
CREATE INDEX idx_fk_3b58008b9600874b ON public.tow_drivers USING btree (created_by);
CREATE INDEX tow_drivers_org_idx ON public.tow_drivers USING btree (organization_id);
CREATE INDEX idx_fk_0d46bc397d63fb50 ON public.tow_jobs USING btree (assigned_driver_id);
CREATE INDEX idx_fk_20c70edaa47db4f3 ON public.tow_jobs USING btree (branch_id, organization_id);
CREATE INDEX idx_fk_4ad2a65cfee479e6 ON public.tow_jobs USING btree (customer_id, organization_id);
CREATE INDEX idx_fk_559e8302d5c1059d ON public.tow_jobs USING btree (assigned_truck_id);
CREATE INDEX idx_fk_7deeeecbed21cd7a ON public.tow_jobs USING btree (created_by);
CREATE INDEX tow_jobs_org_branch_status_idx ON public.tow_jobs USING btree (organization_id, branch_id, job_status);
CREATE INDEX tow_jobs_org_created_idx ON public.tow_jobs USING btree (organization_id, created_at DESC);
CREATE INDEX tow_jobs_org_customer_idx ON public.tow_jobs USING btree (organization_id, customer_id);
CREATE INDEX idx_fk_9aa106d2d37fb9ab ON public.tow_trucks USING btree (created_by);
CREATE INDEX tow_trucks_org_idx ON public.tow_trucks USING btree (organization_id);
CREATE INDEX idx_fk_78b14509c1adc336 ON public.user_notifications USING btree (organization_id);
CREATE INDEX user_notifications_unread_idx ON public.user_notifications USING btree (user_id, created_at DESC) WHERE (read_at IS NULL);
CREATE INDEX user_notifications_user_created_idx ON public.user_notifications USING btree (user_id, created_at DESC);
CREATE INDEX idx_fk_5e48ae009deb5580 ON public.vehicle_appraisals USING btree (created_by);
CREATE INDEX idx_fk_7cc5c17cbf790858 ON public.vehicle_appraisals USING btree (vehicle_id, organization_id);
CREATE INDEX vehicle_appraisals_org_vehicle_date_idx ON public.vehicle_appraisals USING btree (organization_id, vehicle_id, appraisal_date DESC, created_at DESC);
CREATE INDEX idx_fk_5fd21e48a5298800 ON public.vehicle_deal_records USING btree (vehicle_id, organization_id);
CREATE INDEX idx_fk_7394b8c1a69311bd ON public.vehicle_deal_records USING btree (created_by);
CREATE INDEX idx_fk_f635a9c4cefb9311 ON public.vehicle_deal_records USING btree (updated_by);
CREATE INDEX vehicle_deal_records_org_purchase_idx ON public.vehicle_deal_records USING btree (organization_id, purchased_at DESC);
CREATE INDEX vehicle_deal_records_org_sale_idx ON public.vehicle_deal_records USING btree (organization_id, sold_at DESC);
CREATE INDEX idx_fk_1156e7f7d5b677ad ON public.vehicle_inspection_photos USING btree (inspection_id, organization_id, vehicle_id);
CREATE INDEX idx_fk_71dbf9978a20cd07 ON public.vehicle_inspection_photos USING btree (created_by);
CREATE INDEX vehicle_inspection_photos_org_inspection_idx ON public.vehicle_inspection_photos USING btree (organization_id, inspection_id, created_at);
CREATE INDEX idx_fk_64d0cca2361450e4 ON public.vehicle_inspections USING btree (vehicle_id, organization_id);
CREATE INDEX idx_fk_ef64a64372a85b70 ON public.vehicle_inspections USING btree (completed_by);
CREATE INDEX idx_fk_f09f306694d9ddf1 ON public.vehicle_inspections USING btree (created_by);
CREATE INDEX vehicle_inspections_org_vehicle_date_idx ON public.vehicle_inspections USING btree (organization_id, vehicle_id, inspection_date DESC, created_at DESC);
CREATE INDEX idx_fk_2d9eade35d011cbb ON public.vehicle_lifecycle_events USING btree (vehicle_id);
CREATE INDEX idx_fk_e5aac0d4691cd30e ON public.vehicle_lifecycle_events USING btree (created_by);
CREATE UNIQUE INDEX vehicle_lifecycle_auto_event_dedupe_idx ON public.vehicle_lifecycle_events USING btree (linked_entity_type, linked_entity_id, event_type, event_date, source) WHERE ((linked_entity_id IS NOT NULL) AND (source ~~ 'auto:%'::text));
CREATE INDEX vehicle_lifecycle_events_stage_idx ON public.vehicle_lifecycle_events USING btree (organization_id, lifecycle_stage, event_date DESC);
CREATE INDEX vehicle_lifecycle_events_vehicle_date_idx ON public.vehicle_lifecycle_events USING btree (organization_id, vehicle_id, event_date DESC, created_at DESC);
CREATE INDEX idx_fk_0e5eb0aa26f6783d ON public.vehicle_maintenance USING btree (created_by);
CREATE INDEX idx_fk_558673cec7b406b4 ON public.vehicle_maintenance USING btree (vehicle_id, organization_id);
CREATE INDEX vehicle_maintenance_org_date_idx ON public.vehicle_maintenance USING btree (organization_id, service_date DESC);
CREATE INDEX vehicle_maintenance_vehicle_idx ON public.vehicle_maintenance USING btree (vehicle_id, service_date DESC);
CREATE INDEX idx_fk_263d4145af8d38ba ON public.vehicle_ownership_events USING btree (created_by);
CREATE INDEX idx_fk_d01bdb1a51b14a41 ON public.vehicle_ownership_events USING btree (vehicle_id);
CREATE INDEX vehicle_ownership_events_vehicle_date_idx ON public.vehicle_ownership_events USING btree (organization_id, vehicle_id, event_date DESC);
CREATE INDEX idx_fk_46ca8f560ecbbc00 ON public.vehicle_recall_records USING btree (vehicle_id);
CREATE INDEX idx_fk_d42234d88d324339 ON public.vehicle_recall_records USING btree (created_by);
CREATE INDEX vehicle_recall_records_vehicle_status_idx ON public.vehicle_recall_records USING btree (organization_id, vehicle_id, status);
CREATE INDEX idx_fk_1664f1d06abfcb21 ON public.vehicle_reports USING btree (organization_id, vehicle_id);
CREATE INDEX vehicle_reports_org_vin_idx ON public.vehicle_reports USING btree (organization_id, vin, created_at DESC);
CREATE INDEX vehicle_reports_requested_by_idx ON public.vehicle_reports USING btree (requested_by);
CREATE INDEX vehicle_reports_vehicle_id_idx ON public.vehicle_reports USING btree (vehicle_id);
CREATE INDEX idx_fk_6eb30518e1c06051 ON public.vehicle_service_reminders USING btree (organization_id, vehicle_id);
CREATE INDEX idx_fk_a6b4259dee7a6ad6 ON public.vehicle_service_reminders USING btree (completed_by);
CREATE INDEX idx_fk_aa63f8e259cbe9d9 ON public.vehicle_service_reminders USING btree (created_by);
CREATE INDEX idx_fk_e153b03ea3982894 ON public.vehicle_service_reminders USING btree (vehicle_id);
CREATE INDEX vehicle_service_reminders_due_idx ON public.vehicle_service_reminders USING btree (organization_id, status, due_date, due_mileage);
CREATE INDEX idx_fk_5a7bc8a945320459 ON public.vehicles USING btree (customer_id, organization_id);
CREATE INDEX idx_fk_9634663e4bf19a44 ON public.vehicles USING btree (branch_id, organization_id);
CREATE INDEX vehicles_created_by_idx ON public.vehicles USING btree (created_by);
CREATE UNIQUE INDEX vehicles_id_organization_id_uidx ON public.vehicles USING btree (id, organization_id);
CREATE INDEX vehicles_org_branch_status_idx ON public.vehicles USING btree (organization_id, branch_id, status);
CREATE INDEX vehicles_org_created_idx ON public.vehicles USING btree (organization_id, created_at DESC);
CREATE INDEX vehicles_org_customer_idx ON public.vehicles USING btree (organization_id, customer_id);
CREATE UNIQUE INDEX vehicles_organization_id_id_unique ON public.vehicles USING btree (organization_id, id);
CREATE INDEX vehicles_vin_idx ON public.vehicles USING btree (vin);
ALTER TABLE public."activity_events" ADD CONSTRAINT "activity_events_actor_user_id_fkey" FOREIGN KEY (actor_user_id) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public."activity_events" ADD CONSTRAINT "activity_events_customer_org_fk" FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id);
ALTER TABLE public."activity_events" ADD CONSTRAINT "activity_events_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."activity_events" ADD CONSTRAINT "activity_events_vehicle_org_fk" FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id);
ALTER TABLE public."ai_action_approvals" ADD CONSTRAINT "ai_action_approvals_conversation_org_fk" FOREIGN KEY (conversation_id, organization_id) REFERENCES ai_conversations(id, organization_id) ON DELETE SET NULL (conversation_id);
ALTER TABLE public."ai_action_approvals" ADD CONSTRAINT "ai_action_approvals_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."ai_action_approvals" ADD CONSTRAINT "ai_action_approvals_requested_by_fkey" FOREIGN KEY (requested_by) REFERENCES auth.users(id) ON DELETE RESTRICT;
ALTER TABLE public."ai_action_approvals" ADD CONSTRAINT "ai_action_approvals_reviewed_by_fkey" FOREIGN KEY (reviewed_by) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public."ai_agent_profiles" ADD CONSTRAINT "ai_agent_profiles_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public."ai_agent_profiles" ADD CONSTRAINT "ai_agent_profiles_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."ai_conversations" ADD CONSTRAINT "ai_conversations_assigned_to_fkey" FOREIGN KEY (assigned_to) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public."ai_conversations" ADD CONSTRAINT "ai_conversations_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public."ai_conversations" ADD CONSTRAINT "ai_conversations_customer_org_fk" FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id);
ALTER TABLE public."ai_conversations" ADD CONSTRAINT "ai_conversations_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."ai_messages" ADD CONSTRAINT "ai_messages_conversation_org_fk" FOREIGN KEY (conversation_id, organization_id) REFERENCES ai_conversations(id, organization_id) ON DELETE CASCADE;
ALTER TABLE public."ai_messages" ADD CONSTRAINT "ai_messages_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."ai_usage_events" ADD CONSTRAINT "ai_usage_events_conversation_org_fk" FOREIGN KEY (conversation_id, organization_id) REFERENCES ai_conversations(id, organization_id) ON DELETE SET NULL (conversation_id);
ALTER TABLE public."ai_usage_events" ADD CONSTRAINT "ai_usage_events_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."ai_usage_events" ADD CONSTRAINT "ai_usage_events_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE public."ar_ap_adjustments" ADD CONSTRAINT "ar_ap_adjustment_document_org_fk" FOREIGN KEY (document_id, organization_id) REFERENCES ar_ap_documents(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."ar_ap_adjustments" ADD CONSTRAINT "ar_ap_adjustment_payment_org_fk" FOREIGN KEY (payment_id, organization_id) REFERENCES ar_ap_payments(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."ar_ap_adjustments" ADD CONSTRAINT "ar_ap_adjustments_approved_by_fkey" FOREIGN KEY (approved_by) REFERENCES auth.users(id);
ALTER TABLE public."ar_ap_adjustments" ADD CONSTRAINT "ar_ap_adjustments_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."ar_ap_adjustments" ADD CONSTRAINT "ar_ap_adjustments_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;
ALTER TABLE public."ar_ap_adjustments" ADD CONSTRAINT "ar_ap_adjustments_payment_document_org_fk" FOREIGN KEY (payment_id, document_id, organization_id) REFERENCES ar_ap_payments(id, document_id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."ar_ap_documents" ADD CONSTRAINT "ar_ap_documents_branch_org_fk" FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."ar_ap_documents" ADD CONSTRAINT "ar_ap_documents_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."ar_ap_documents" ADD CONSTRAINT "ar_ap_documents_customer_id_org_fk" FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."ar_ap_documents" ADD CONSTRAINT "ar_ap_documents_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;
ALTER TABLE public."ar_ap_documents" ADD CONSTRAINT "ar_ap_documents_rental_contract_id_org_fk" FOREIGN KEY (rental_contract_id, organization_id) REFERENCES rental_contracts(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."ar_ap_documents" ADD CONSTRAINT "ar_ap_documents_repair_order_id_org_fk" FOREIGN KEY (repair_order_id, organization_id) REFERENCES repair_orders(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."ar_ap_documents" ADD CONSTRAINT "ar_ap_documents_tow_job_id_org_fk" FOREIGN KEY (tow_job_id, organization_id) REFERENCES tow_jobs(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."ar_ap_documents" ADD CONSTRAINT "ar_ap_documents_vehicle_id_org_fk" FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."ar_ap_payment_links" ADD CONSTRAINT "ar_ap_payment_link_document_org_fk" FOREIGN KEY (document_id, organization_id) REFERENCES ar_ap_documents(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."ar_ap_payment_links" ADD CONSTRAINT "ar_ap_payment_links_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."ar_ap_payment_links" ADD CONSTRAINT "ar_ap_payment_links_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;
ALTER TABLE public."ar_ap_payments" ADD CONSTRAINT "ar_ap_payments_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."ar_ap_payments" ADD CONSTRAINT "ar_ap_payments_document_org_fk" FOREIGN KEY (document_id, organization_id) REFERENCES ar_ap_documents(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."ar_ap_payments" ADD CONSTRAINT "ar_ap_payments_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;
ALTER TABLE public."ar_ap_recurring_bills" ADD CONSTRAINT "ar_ap_recurring_bills_branch_org_fk" FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."ar_ap_recurring_bills" ADD CONSTRAINT "ar_ap_recurring_bills_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."ar_ap_recurring_bills" ADD CONSTRAINT "ar_ap_recurring_bills_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;
ALTER TABLE public."ar_ap_reminder_events" ADD CONSTRAINT "ar_ap_reminder_document_org_fk" FOREIGN KEY (document_id, organization_id) REFERENCES ar_ap_documents(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."ar_ap_reminder_events" ADD CONSTRAINT "ar_ap_reminder_events_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."ar_ap_reminder_events" ADD CONSTRAINT "ar_ap_reminder_events_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;
ALTER TABLE public."ar_ap_vendor_approvals" ADD CONSTRAINT "ar_ap_approval_document_org_fk" FOREIGN KEY (document_id, organization_id) REFERENCES ar_ap_documents(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."ar_ap_vendor_approvals" ADD CONSTRAINT "ar_ap_vendor_approvals_approved_by_fkey" FOREIGN KEY (approved_by) REFERENCES auth.users(id);
ALTER TABLE public."ar_ap_vendor_approvals" ADD CONSTRAINT "ar_ap_vendor_approvals_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."ar_ap_vendor_approvals" ADD CONSTRAINT "ar_ap_vendor_approvals_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;
ALTER TABLE public."ar_ap_vendor_approvals" ADD CONSTRAINT "ar_ap_vendor_approvals_requested_by_fkey" FOREIGN KEY (requested_by) REFERENCES auth.users(id);
ALTER TABLE public."billing_customer_profiles" ADD CONSTRAINT "billing_customer_profiles_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."billing_payment_records" ADD CONSTRAINT "billing_payment_records_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."business_tasks" ADD CONSTRAINT "business_tasks_assigned_to_fkey" FOREIGN KEY (assigned_to) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public."business_tasks" ADD CONSTRAINT "business_tasks_branch_org_fk" FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."business_tasks" ADD CONSTRAINT "business_tasks_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public."business_tasks" ADD CONSTRAINT "business_tasks_customer_org_fk" FOREIGN KEY (related_customer_id, organization_id) REFERENCES customers(id, organization_id);
ALTER TABLE public."business_tasks" ADD CONSTRAINT "business_tasks_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."business_tasks" ADD CONSTRAINT "business_tasks_vehicle_org_fk" FOREIGN KEY (related_vehicle_id, organization_id) REFERENCES vehicles(id, organization_id);
ALTER TABLE public."collision_estimates" ADD CONSTRAINT "collision_estimates_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."collision_estimates" ADD CONSTRAINT "collision_estimates_customer_org_fk" FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id);
ALTER TABLE public."collision_estimates" ADD CONSTRAINT "collision_estimates_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."collision_estimates" ADD CONSTRAINT "collision_estimates_parent_estimate_id_org_fk" FOREIGN KEY (parent_estimate_id, organization_id) REFERENCES collision_estimates(id, organization_id) ON DELETE SET NULL (parent_estimate_id);
ALTER TABLE public."collision_estimates" ADD CONSTRAINT "collision_estimates_vehicle_org_fk" FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE SET NULL (vehicle_id);
ALTER TABLE public."customer_email_consent_events" ADD CONSTRAINT "customer_email_consent_events_changed_by_fkey" FOREIGN KEY (changed_by) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public."customer_email_consent_events" ADD CONSTRAINT "customer_email_consent_events_customer_id_org_fk" FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id) ON DELETE CASCADE;
ALTER TABLE public."customer_email_consent_events" ADD CONSTRAINT "customer_email_consent_events_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."customer_portal_access" ADD CONSTRAINT "customer_portal_access_customer_org_fk" FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."customer_portal_access" ADD CONSTRAINT "customer_portal_access_granted_by_fkey" FOREIGN KEY (granted_by) REFERENCES auth.users(id);
ALTER TABLE public."customer_portal_access" ADD CONSTRAINT "customer_portal_access_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;
ALTER TABLE public."customer_portal_access" ADD CONSTRAINT "customer_portal_access_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE public."customer_portal_actions" ADD CONSTRAINT "customer_portal_actions_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."customer_portal_actions" ADD CONSTRAINT "customer_portal_actions_customer_org_fk" FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."customer_portal_actions" ADD CONSTRAINT "customer_portal_actions_estimate_org_fk" FOREIGN KEY (estimate_id, organization_id) REFERENCES repair_estimates(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."customer_portal_actions" ADD CONSTRAINT "customer_portal_actions_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;
ALTER TABLE public."customer_portal_actions" ADD CONSTRAINT "customer_portal_actions_responded_by_fkey" FOREIGN KEY (responded_by) REFERENCES auth.users(id);
ALTER TABLE public."customer_portal_actions" ADD CONSTRAINT "customer_portal_actions_vehicle_org_fk" FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."customer_progress_link_events" ADD CONSTRAINT "customer_progress_link_events_actor_user_id_fkey" FOREIGN KEY (actor_user_id) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public."customer_progress_link_events" ADD CONSTRAINT "customer_progress_link_events_link_id_fkey" FOREIGN KEY (link_id) REFERENCES customer_progress_links(id) ON DELETE CASCADE;
ALTER TABLE public."customer_progress_link_events" ADD CONSTRAINT "customer_progress_link_events_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."customer_progress_links" ADD CONSTRAINT "customer_progress_links_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."customer_progress_links" ADD CONSTRAINT "customer_progress_links_customer_org_fk" FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id) ON DELETE CASCADE;
ALTER TABLE public."customer_progress_links" ADD CONSTRAINT "customer_progress_links_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."customer_progress_links" ADD CONSTRAINT "customer_progress_links_repair_org_fk" FOREIGN KEY (repair_order_id, organization_id) REFERENCES repair_orders(id, organization_id) ON DELETE CASCADE;
ALTER TABLE public."customer_repair_updates" ADD CONSTRAINT "customer_repair_updates_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."customer_repair_updates" ADD CONSTRAINT "customer_repair_updates_customer_org_fk" FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id) ON DELETE CASCADE;
ALTER TABLE public."customer_repair_updates" ADD CONSTRAINT "customer_repair_updates_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."customer_repair_updates" ADD CONSTRAINT "customer_repair_updates_repair_org_fk" FOREIGN KEY (repair_order_id, organization_id) REFERENCES repair_orders(id, organization_id) ON DELETE CASCADE;
ALTER TABLE public."customers" ADD CONSTRAINT "customers_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public."customers" ADD CONSTRAINT "customers_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."dealer_auction_connections" ADD CONSTRAINT "dealer_auction_connections_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."dealer_auction_connections" ADD CONSTRAINT "dealer_auction_connections_requested_by_fkey" FOREIGN KEY (requested_by) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public."dealer_auction_inventory" ADD CONSTRAINT "dealer_auction_inventory_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."dealer_auction_inventory" ADD CONSTRAINT "dealer_auction_inventory_vehicle_org_fk" FOREIGN KEY (imported_vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE SET NULL (imported_vehicle_id);
ALTER TABLE public."dealer_provider_connections" ADD CONSTRAINT "dealer_provider_connections_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public."dealer_provider_connections" ADD CONSTRAINT "dealer_provider_connections_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."dealer_provider_connections" ADD CONSTRAINT "dealer_provider_connections_updated_by_fkey" FOREIGN KEY (updated_by) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public."employee_time_breaks" ADD CONSTRAINT "employee_time_breaks_entry_fk" FOREIGN KEY (time_entry_id, organization_id) REFERENCES employee_time_entries(id, organization_id) ON DELETE CASCADE;
ALTER TABLE public."employee_time_entries" ADD CONSTRAINT "employee_time_entries_branch_fk" FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."employee_time_entries" ADD CONSTRAINT "employee_time_entries_member_fk" FOREIGN KEY (organization_id, user_id) REFERENCES organization_memberships(organization_id, user_id) ON DELETE RESTRICT;
ALTER TABLE public."employee_time_entries" ADD CONSTRAINT "employee_time_entries_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."employee_time_entry_audit" ADD CONSTRAINT "employee_time_entry_audit_actor_user_id_fkey" FOREIGN KEY (actor_user_id) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public."employee_time_entry_audit" ADD CONSTRAINT "employee_time_entry_audit_entry_fk" FOREIGN KEY (time_entry_id, organization_id) REFERENCES employee_time_entries(id, organization_id) ON DELETE CASCADE;
ALTER TABLE public."financial_transactions" ADD CONSTRAINT "financial_transactions_branch_org_fk" FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."financial_transactions" ADD CONSTRAINT "financial_transactions_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."financial_transactions" ADD CONSTRAINT "financial_transactions_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."financial_transactions" ADD CONSTRAINT "financial_transactions_rental_contract_id_org_fk" FOREIGN KEY (rental_contract_id, organization_id) REFERENCES rental_contracts(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."financial_transactions" ADD CONSTRAINT "financial_transactions_repair_order_id_org_fk" FOREIGN KEY (repair_order_id, organization_id) REFERENCES repair_orders(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."financial_transactions" ADD CONSTRAINT "financial_transactions_tow_job_id_org_fk" FOREIGN KEY (tow_job_id, organization_id) REFERENCES tow_jobs(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."financial_transactions" ADD CONSTRAINT "financial_transactions_vehicle_id_org_fk" FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."financial_transactions" ADD CONSTRAINT "financial_transactions_vehicle_org_fk" FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."follow_up_schedules" ADD CONSTRAINT "follow_up_schedules_assignee_membership_fk" FOREIGN KEY (organization_id, assigned_to) REFERENCES organization_memberships(organization_id, user_id) ON DELETE SET NULL (assigned_to);
ALTER TABLE public."follow_up_schedules" ADD CONSTRAINT "follow_up_schedules_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."follow_up_schedules" ADD CONSTRAINT "follow_up_schedules_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."network_provider_profiles" ADD CONSTRAINT "network_provider_profiles_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."network_provider_profiles" ADD CONSTRAINT "network_provider_profiles_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."network_provider_profiles" ADD CONSTRAINT "network_provider_profiles_verified_by_fkey" FOREIGN KEY (verified_by) REFERENCES auth.users(id);
ALTER TABLE public."organization_branch_memberships" ADD CONSTRAINT "organization_branch_memberships_assigned_by_fkey" FOREIGN KEY (assigned_by) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public."organization_branch_memberships" ADD CONSTRAINT "organization_branch_memberships_branch_fk" FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE CASCADE;
ALTER TABLE public."organization_branch_memberships" ADD CONSTRAINT "organization_branch_memberships_member_fk" FOREIGN KEY (organization_id, user_id) REFERENCES organization_memberships(organization_id, user_id) ON DELETE CASCADE;
ALTER TABLE public."organization_branches" ADD CONSTRAINT "organization_branches_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public."organization_branches" ADD CONSTRAINT "organization_branches_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."organization_employee_invites" ADD CONSTRAINT "organization_employee_invites_invited_by_fkey" FOREIGN KEY (invited_by) REFERENCES auth.users(id);
ALTER TABLE public."organization_employee_invites" ADD CONSTRAINT "organization_employee_invites_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."organization_member_permissions" ADD CONSTRAINT "organization_member_permissions_member_fk" FOREIGN KEY (organization_id, user_id) REFERENCES organization_memberships(organization_id, user_id) ON DELETE CASCADE;
ALTER TABLE public."organization_memberships" ADD CONSTRAINT "organization_memberships_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."organization_memberships" ADD CONSTRAINT "organization_memberships_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE public."organization_plan_subscriptions" ADD CONSTRAINT "organization_plan_subscriptions_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."organization_plan_subscriptions" ADD CONSTRAINT "organization_plan_subscriptions_plan_id_fkey" FOREIGN KEY (plan_id) REFERENCES subscription_plans(id);
ALTER TABLE public."organization_subscription_requests" ADD CONSTRAINT "organization_subscription_requests_catalog_product_id_fkey" FOREIGN KEY (catalog_product_id) REFERENCES subscription_catalog(id);
ALTER TABLE public."organization_subscription_requests" ADD CONSTRAINT "organization_subscription_requests_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."organization_subscription_requests" ADD CONSTRAINT "organization_subscription_requests_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."organization_subscription_requests" ADD CONSTRAINT "organization_subscription_requests_plan_id_fkey" FOREIGN KEY (plan_id) REFERENCES subscription_plans(id);
ALTER TABLE public."organization_subscriptions" ADD CONSTRAINT "organization_subscriptions_catalog_product_id_fkey" FOREIGN KEY (catalog_product_id) REFERENCES subscription_catalog(id);
ALTER TABLE public."organization_subscriptions" ADD CONSTRAINT "organization_subscriptions_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."organization_trial_claims" ADD CONSTRAINT "organization_trial_claims_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE SET NULL;
ALTER TABLE public."organization_trial_claims" ADD CONSTRAINT "organization_trial_claims_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE RESTRICT;
ALTER TABLE public."organizations" ADD CONSTRAINT "organizations_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE RESTRICT;
ALTER TABLE public."parts_inventory" ADD CONSTRAINT "parts_inventory_branch_org_fk" FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."parts_inventory" ADD CONSTRAINT "parts_inventory_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."parts_inventory" ADD CONSTRAINT "parts_inventory_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;
ALTER TABLE public."parts_inventory_movements" ADD CONSTRAINT "parts_inventory_movements_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."parts_inventory_movements" ADD CONSTRAINT "parts_inventory_movements_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;
ALTER TABLE public."parts_inventory_movements" ADD CONSTRAINT "parts_movement_inventory_org_fk" FOREIGN KEY (inventory_item_id, organization_id) REFERENCES parts_inventory(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."parts_inventory_movements" ADD CONSTRAINT "parts_movement_po_line_org_fk" FOREIGN KEY (purchase_order_line_id, organization_id) REFERENCES purchase_order_lines(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."payment_provider_accounts" ADD CONSTRAINT "payment_provider_accounts_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public."payment_provider_accounts" ADD CONSTRAINT "payment_provider_accounts_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."payment_receipt_deliveries" ADD CONSTRAINT "payment_receipt_deliveries_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."payment_receipt_deliveries" ADD CONSTRAINT "payment_receipt_deliveries_payment_id_org_fk" FOREIGN KEY (payment_id, organization_id) REFERENCES ar_ap_payments(id, organization_id) ON DELETE CASCADE;
ALTER TABLE public."platform_admins" ADD CONSTRAINT "platform_admins_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE public."purchase_order_lines" ADD CONSTRAINT "po_line_inventory_org_fk" FOREIGN KEY (inventory_item_id, organization_id) REFERENCES parts_inventory(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."purchase_order_lines" ADD CONSTRAINT "po_line_order_org_fk" FOREIGN KEY (purchase_order_id, organization_id) REFERENCES purchase_orders(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."purchase_order_lines" ADD CONSTRAINT "purchase_order_lines_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."purchase_order_lines" ADD CONSTRAINT "purchase_order_lines_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;
ALTER TABLE public."purchase_orders" ADD CONSTRAINT "purchase_orders_approved_by_fkey" FOREIGN KEY (approved_by) REFERENCES auth.users(id);
ALTER TABLE public."purchase_orders" ADD CONSTRAINT "purchase_orders_branch_org_fk" FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."purchase_orders" ADD CONSTRAINT "purchase_orders_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."purchase_orders" ADD CONSTRAINT "purchase_orders_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE RESTRICT;
ALTER TABLE public."purchase_orders" ADD CONSTRAINT "purchase_orders_requested_by_fkey" FOREIGN KEY (requested_by) REFERENCES auth.users(id);
ALTER TABLE public."rental_contracts" ADD CONSTRAINT "rental_contracts_branch_org_fk" FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."rental_contracts" ADD CONSTRAINT "rental_contracts_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."rental_contracts" ADD CONSTRAINT "rental_contracts_customer_org_fk" FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id);
ALTER TABLE public."rental_contracts" ADD CONSTRAINT "rental_contracts_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."rental_contracts" ADD CONSTRAINT "rental_contracts_vehicle_org_fk" FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."repair_estimates" ADD CONSTRAINT "repair_estimates_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."repair_estimates" ADD CONSTRAINT "repair_estimates_customer_org_fk" FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id);
ALTER TABLE public."repair_estimates" ADD CONSTRAINT "repair_estimates_order_org_fk" FOREIGN KEY (repair_order_id, organization_id) REFERENCES repair_orders(id, organization_id) ON DELETE SET NULL (repair_order_id);
ALTER TABLE public."repair_estimates" ADD CONSTRAINT "repair_estimates_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."repair_estimates" ADD CONSTRAINT "repair_estimates_vehicle_org_fk" FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE SET NULL (vehicle_id);
ALTER TABLE public."repair_orders" ADD CONSTRAINT "repair_orders_branch_org_fk" FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."repair_orders" ADD CONSTRAINT "repair_orders_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."repair_orders" ADD CONSTRAINT "repair_orders_customer_org_fk" FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id);
ALTER TABLE public."repair_orders" ADD CONSTRAINT "repair_orders_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."repair_orders" ADD CONSTRAINT "repair_orders_vehicle_org_fk" FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE SET NULL (vehicle_id);
ALTER TABLE public."tow_company_profiles" ADD CONSTRAINT "tow_company_profiles_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."tow_drivers" ADD CONSTRAINT "tow_drivers_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public."tow_drivers" ADD CONSTRAINT "tow_drivers_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."tow_jobs" ADD CONSTRAINT "tow_jobs_branch_org_fk" FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."tow_jobs" ADD CONSTRAINT "tow_jobs_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public."tow_jobs" ADD CONSTRAINT "tow_jobs_customer_org_fk" FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id);
ALTER TABLE public."tow_jobs" ADD CONSTRAINT "tow_jobs_driver_org_fk" FOREIGN KEY (assigned_driver_id, organization_id) REFERENCES tow_drivers(id, organization_id) ON DELETE SET NULL (assigned_driver_id);
ALTER TABLE public."tow_jobs" ADD CONSTRAINT "tow_jobs_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."tow_jobs" ADD CONSTRAINT "tow_jobs_truck_org_fk" FOREIGN KEY (assigned_truck_id, organization_id) REFERENCES tow_trucks(id, organization_id) ON DELETE SET NULL (assigned_truck_id);
ALTER TABLE public."tow_trucks" ADD CONSTRAINT "tow_trucks_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public."tow_trucks" ADD CONSTRAINT "tow_trucks_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."user_notifications" ADD CONSTRAINT "user_notifications_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."user_notifications" ADD CONSTRAINT "user_notifications_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE public."user_preferences" ADD CONSTRAINT "user_preferences_user_id_fkey" FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE public."vehicle_appraisals" ADD CONSTRAINT "vehicle_appraisals_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."vehicle_appraisals" ADD CONSTRAINT "vehicle_appraisals_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."vehicle_appraisals" ADD CONSTRAINT "vehicle_appraisals_vehicle_org_fk" FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."vehicle_deal_records" ADD CONSTRAINT "vehicle_deal_records_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."vehicle_deal_records" ADD CONSTRAINT "vehicle_deal_records_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."vehicle_deal_records" ADD CONSTRAINT "vehicle_deal_records_updated_by_fkey" FOREIGN KEY (updated_by) REFERENCES auth.users(id);
ALTER TABLE public."vehicle_deal_records" ADD CONSTRAINT "vehicle_deal_records_vehicle_org_fk" FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."vehicle_inspection_photos" ADD CONSTRAINT "vehicle_inspection_photos_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."vehicle_inspection_photos" ADD CONSTRAINT "vehicle_inspection_photos_inspection_fk" FOREIGN KEY (inspection_id, organization_id, vehicle_id) REFERENCES vehicle_inspections(id, organization_id, vehicle_id) ON DELETE RESTRICT;
ALTER TABLE public."vehicle_inspections" ADD CONSTRAINT "vehicle_inspections_completed_by_fkey" FOREIGN KEY (completed_by) REFERENCES auth.users(id);
ALTER TABLE public."vehicle_inspections" ADD CONSTRAINT "vehicle_inspections_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."vehicle_inspections" ADD CONSTRAINT "vehicle_inspections_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."vehicle_inspections" ADD CONSTRAINT "vehicle_inspections_vehicle_org_fk" FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."vehicle_lifecycle_events" ADD CONSTRAINT "vehicle_lifecycle_events_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."vehicle_lifecycle_events" ADD CONSTRAINT "vehicle_lifecycle_events_org_vehicle_fk" FOREIGN KEY (organization_id, vehicle_id) REFERENCES vehicles(organization_id, id) ON DELETE CASCADE;
ALTER TABLE public."vehicle_lifecycle_events" ADD CONSTRAINT "vehicle_lifecycle_events_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."vehicle_lifecycle_events" ADD CONSTRAINT "vehicle_lifecycle_events_vehicle_id_org_fk" FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE CASCADE;
ALTER TABLE public."vehicle_maintenance" ADD CONSTRAINT "vehicle_maintenance_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."vehicle_maintenance" ADD CONSTRAINT "vehicle_maintenance_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."vehicle_maintenance" ADD CONSTRAINT "vehicle_maintenance_vehicle_org_fk" FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."vehicle_ownership_events" ADD CONSTRAINT "vehicle_ownership_events_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."vehicle_ownership_events" ADD CONSTRAINT "vehicle_ownership_events_org_vehicle_fk" FOREIGN KEY (organization_id, vehicle_id) REFERENCES vehicles(organization_id, id) ON DELETE CASCADE;
ALTER TABLE public."vehicle_ownership_events" ADD CONSTRAINT "vehicle_ownership_events_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."vehicle_ownership_events" ADD CONSTRAINT "vehicle_ownership_events_vehicle_id_org_fk" FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE CASCADE;
ALTER TABLE public."vehicle_recall_records" ADD CONSTRAINT "vehicle_recall_records_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."vehicle_recall_records" ADD CONSTRAINT "vehicle_recall_records_org_vehicle_fk" FOREIGN KEY (organization_id, vehicle_id) REFERENCES vehicles(organization_id, id) ON DELETE CASCADE;
ALTER TABLE public."vehicle_recall_records" ADD CONSTRAINT "vehicle_recall_records_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."vehicle_recall_records" ADD CONSTRAINT "vehicle_recall_records_vehicle_id_org_fk" FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE CASCADE;
ALTER TABLE public."vehicle_reports" ADD CONSTRAINT "vehicle_reports_org_vehicle_fk" FOREIGN KEY (organization_id, vehicle_id) REFERENCES vehicles(organization_id, id) ON DELETE CASCADE;
ALTER TABLE public."vehicle_reports" ADD CONSTRAINT "vehicle_reports_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."vehicle_reports" ADD CONSTRAINT "vehicle_reports_requested_by_fkey" FOREIGN KEY (requested_by) REFERENCES auth.users(id);
ALTER TABLE public."vehicle_reports" ADD CONSTRAINT "vehicle_reports_vehicle_id_org_fk" FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE SET NULL (vehicle_id);
ALTER TABLE public."vehicle_service_reminders" ADD CONSTRAINT "vehicle_service_reminders_completed_by_fkey" FOREIGN KEY (completed_by) REFERENCES auth.users(id);
ALTER TABLE public."vehicle_service_reminders" ADD CONSTRAINT "vehicle_service_reminders_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."vehicle_service_reminders" ADD CONSTRAINT "vehicle_service_reminders_org_vehicle_fk" FOREIGN KEY (organization_id, vehicle_id) REFERENCES vehicles(organization_id, id) ON DELETE CASCADE;
ALTER TABLE public."vehicle_service_reminders" ADD CONSTRAINT "vehicle_service_reminders_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
ALTER TABLE public."vehicle_service_reminders" ADD CONSTRAINT "vehicle_service_reminders_vehicle_id_org_fk" FOREIGN KEY (vehicle_id, organization_id) REFERENCES vehicles(id, organization_id) ON DELETE CASCADE;
ALTER TABLE public."vehicles" ADD CONSTRAINT "vehicles_branch_org_fk" FOREIGN KEY (branch_id, organization_id) REFERENCES organization_branches(id, organization_id) ON DELETE RESTRICT;
ALTER TABLE public."vehicles" ADD CONSTRAINT "vehicles_created_by_fkey" FOREIGN KEY (created_by) REFERENCES auth.users(id);
ALTER TABLE public."vehicles" ADD CONSTRAINT "vehicles_customer_org_fk" FOREIGN KEY (customer_id, organization_id) REFERENCES customers(id, organization_id);
ALTER TABLE public."vehicles" ADD CONSTRAINT "vehicles_organization_id_fkey" FOREIGN KEY (organization_id) REFERENCES organizations(id) ON DELETE CASCADE;
CREATE VIEW public."customer_portal_estimates" WITH (security_barrier=true, security_invoker=true) AS  SELECT e.id,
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
  WHERE a.user_id = (( SELECT auth.uid() AS uid)) AND a.is_active;
REVOKE ALL ON public."customer_portal_estimates" FROM PUBLIC, anon, authenticated, service_role;
CREATE VIEW public."customer_portal_invoices" WITH (security_barrier=true, security_invoker=true) AS  SELECT d.id,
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
  WHERE a.user_id = (( SELECT auth.uid() AS uid)) AND a.is_active AND d.direction = 'receivable'::text;
REVOKE ALL ON public."customer_portal_invoices" FROM PUBLIC, anon, authenticated, service_role;
CREATE VIEW public."customer_portal_payment_links" WITH (security_barrier=true, security_invoker=true) AS  SELECT l.id,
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
  WHERE a.user_id = (( SELECT auth.uid() AS uid)) AND a.is_active AND d.direction = 'receivable'::text AND l.status = 'active'::text;
REVOKE ALL ON public."customer_portal_payment_links" FROM PUBLIC, anon, authenticated, service_role;
CREATE VIEW public."customer_portal_payments" WITH (security_barrier=true, security_invoker=true) AS  SELECT p.id,
    p.organization_id,
    p.document_id,
    p.payment_date,
    p.amount,
    p.payment_method,
    p.reference_number
   FROM ar_ap_payments p
     JOIN ar_ap_documents d ON d.id = p.document_id AND d.organization_id = p.organization_id
     JOIN customer_portal_access a ON a.organization_id = d.organization_id AND a.customer_id = d.customer_id
  WHERE a.user_id = (( SELECT auth.uid() AS uid)) AND a.is_active AND d.direction = 'receivable'::text;
REVOKE ALL ON public."customer_portal_payments" FROM PUBLIC, anon, authenticated, service_role;
CREATE VIEW public."customer_portal_profile" WITH (security_barrier=true, security_invoker=true) AS  SELECT c.id AS customer_id,
    c.organization_id,
    c.display_name,
    c.email,
    c.phone
   FROM customers c
     JOIN customer_portal_access a ON a.organization_id = c.organization_id AND a.customer_id = c.id
  WHERE a.user_id = (( SELECT auth.uid() AS uid)) AND a.is_active;
REVOKE ALL ON public."customer_portal_profile" FROM PUBLIC, anon, authenticated, service_role;
CREATE VIEW public."customer_portal_rentals" WITH (security_barrier=true, security_invoker=true) AS  SELECT r.id,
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
  WHERE a.user_id = (( SELECT auth.uid() AS uid)) AND a.is_active;
REVOKE ALL ON public."customer_portal_rentals" FROM PUBLIC, anon, authenticated, service_role;
CREATE VIEW public."customer_portal_repairs" WITH (security_barrier=true, security_invoker=true) AS  SELECT r.id,
    r.organization_id,
    r.customer_id,
    r.repair_order_number,
    r.status,
    r.opened_at,
    r.completed_at,
    r.vehicle_id
   FROM repair_orders r
     JOIN customer_portal_access a ON a.organization_id = r.organization_id AND a.customer_id = r.customer_id
  WHERE a.user_id = (( SELECT auth.uid() AS uid)) AND a.is_active;
REVOKE ALL ON public."customer_portal_repairs" FROM PUBLIC, anon, authenticated, service_role;
CREATE VIEW public."customer_portal_requests" WITH (security_barrier=true, security_invoker=true) AS  SELECT r.id,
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
  WHERE a.user_id = (( SELECT auth.uid() AS uid)) AND a.is_active;
REVOKE ALL ON public."customer_portal_requests" FROM PUBLIC, anon, authenticated, service_role;
CREATE VIEW public."customer_portal_vehicles" WITH (security_barrier=true, security_invoker=true) AS  SELECT v.id,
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
  WHERE a.user_id = (( SELECT auth.uid() AS uid)) AND a.is_active;
REVOKE ALL ON public."customer_portal_vehicles" FROM PUBLIC, anon, authenticated, service_role;
DROP POLICY IF EXISTS "Organization members can append activity events" ON "public"."activity_events";
CREATE POLICY "Organization members can append activity events" ON "public"."activity_events" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((actor_user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = activity_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Organization members can view activity events" ON "public"."activity_events";
CREATE POLICY "Organization members can view activity events" ON "public"."activity_events" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = activity_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "Organization admins can review AI actions" ON "public"."ai_action_approvals";
CREATE POLICY "Organization admins can review AI actions" ON "public"."ai_action_approvals" AS PERMISSIVE FOR UPDATE TO "authenticated" USING (private.is_org_admin(organization_id)) WITH CHECK (private.is_org_admin(organization_id));
DROP POLICY IF EXISTS "Organization members can request AI actions" ON "public"."ai_action_approvals";
CREATE POLICY "Organization members can request AI actions" ON "public"."ai_action_approvals" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((requested_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_action_approvals.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Requesters and admins can view AI action approvals" ON "public"."ai_action_approvals";
CREATE POLICY "Requesters and admins can view AI action approvals" ON "public"."ai_action_approvals" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((requested_by = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(organization_id)));
DROP POLICY IF EXISTS "Organization admins manage AI agent profile" ON "public"."ai_agent_profiles";
CREATE POLICY "Organization admins manage AI agent profile" ON "public"."ai_agent_profiles" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (private.is_org_admin(organization_id));
DROP POLICY IF EXISTS "Organization admins update AI agent profile" ON "public"."ai_agent_profiles";
CREATE POLICY "Organization admins update AI agent profile" ON "public"."ai_agent_profiles" AS PERMISSIVE FOR UPDATE TO "authenticated" USING (private.is_org_admin(organization_id)) WITH CHECK (private.is_org_admin(organization_id));
DROP POLICY IF EXISTS "Organization members can view AI agent profile" ON "public"."ai_agent_profiles";
CREATE POLICY "Organization members can view AI agent profile" ON "public"."ai_agent_profiles" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_agent_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "Organization members can create AI conversations" ON "public"."ai_conversations";
CREATE POLICY "Organization members can create AI conversations" ON "public"."ai_conversations" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((((created_by IS NULL) OR (created_by = ( SELECT auth.uid() AS uid))) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_conversations.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Organization members can update AI conversations" ON "public"."ai_conversations";
CREATE POLICY "Organization members can update AI conversations" ON "public"."ai_conversations" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_conversations.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_conversations.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "Organization members can view AI conversations" ON "public"."ai_conversations";
CREATE POLICY "Organization members can view AI conversations" ON "public"."ai_conversations" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_conversations.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "copilot_private_conversations_insert" ON "public"."ai_conversations";
CREATE POLICY "copilot_private_conversations_insert" ON "public"."ai_conversations" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (((direction IS DISTINCT FROM 'internal'::text) OR (created_by = ( SELECT auth.uid() AS uid))));
DROP POLICY IF EXISTS "copilot_private_conversations_select" ON "public"."ai_conversations";
CREATE POLICY "copilot_private_conversations_select" ON "public"."ai_conversations" AS RESTRICTIVE FOR SELECT TO "authenticated" USING (((direction IS DISTINCT FROM 'internal'::text) OR (created_by = ( SELECT auth.uid() AS uid))));
DROP POLICY IF EXISTS "copilot_private_conversations_update" ON "public"."ai_conversations";
CREATE POLICY "copilot_private_conversations_update" ON "public"."ai_conversations" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (((direction IS DISTINCT FROM 'internal'::text) OR (created_by = ( SELECT auth.uid() AS uid)))) WITH CHECK (((direction IS DISTINCT FROM 'internal'::text) OR (created_by = ( SELECT auth.uid() AS uid))));
DROP POLICY IF EXISTS "Organization members can add AI messages" ON "public"."ai_messages";
CREATE POLICY "Organization members can add AI messages" ON "public"."ai_messages" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_messages.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))) AND (EXISTS ( SELECT 1
   FROM ai_conversations c
  WHERE ((c.id = ai_messages.conversation_id) AND (c.organization_id = ai_messages.organization_id))))));
DROP POLICY IF EXISTS "Organization members can view AI messages" ON "public"."ai_messages";
CREATE POLICY "Organization members can view AI messages" ON "public"."ai_messages" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_messages.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "copilot_internal_user_message_only" ON "public"."ai_messages";
CREATE POLICY "copilot_internal_user_message_only" ON "public"."ai_messages" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (((role = 'user'::text) OR (EXISTS ( SELECT 1
   FROM ai_conversations c
  WHERE ((c.id = ai_messages.conversation_id) AND (c.organization_id = ai_messages.organization_id) AND (c.direction <> 'internal'::text))))));
DROP POLICY IF EXISTS "copilot_private_messages_insert" ON "public"."ai_messages";
CREATE POLICY "copilot_private_messages_insert" ON "public"."ai_messages" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK ((EXISTS ( SELECT 1
   FROM ai_conversations c
  WHERE ((c.id = ai_messages.conversation_id) AND (c.organization_id = ai_messages.organization_id)))));
DROP POLICY IF EXISTS "copilot_private_messages_select" ON "public"."ai_messages";
CREATE POLICY "copilot_private_messages_select" ON "public"."ai_messages" AS RESTRICTIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM ai_conversations c
  WHERE ((c.id = ai_messages.conversation_id) AND (c.organization_id = ai_messages.organization_id)))));
DROP POLICY IF EXISTS "Users and organization admins can view AI usage" ON "public"."ai_usage_events";
CREATE POLICY "Users and organization admins can view AI usage" ON "public"."ai_usage_events" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((private.is_org_admin(organization_id) OR ((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_usage_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))));
DROP POLICY IF EXISTS "Users can log their own AI usage" ON "public"."ai_usage_events";
CREATE POLICY "Users can log their own AI usage" ON "public"."ai_usage_events" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_usage_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "ar_ap_adjustments_combined_select" ON "public"."ar_ap_adjustments";
CREATE POLICY "ar_ap_adjustments_combined_select" ON "public"."ar_ap_adjustments" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_adjustments.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))) OR ((status = 'applied'::text) AND private.is_customer_portal_document(organization_id, document_id))));
DROP POLICY IF EXISTS "ar_ap_adjustments_owner_admin_insert" ON "public"."ar_ap_adjustments";
CREATE POLICY "ar_ap_adjustments_owner_admin_insert" ON "public"."ar_ap_adjustments" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_adjustments.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "ar_ap_adjustments_owner_admin_update" ON "public"."ar_ap_adjustments";
CREATE POLICY "ar_ap_adjustments_owner_admin_update" ON "public"."ar_ap_adjustments" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_adjustments.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_adjustments.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "AR AP document branch scope insert" ON "public"."ar_ap_documents";
CREATE POLICY "AR AP document branch scope insert" ON "public"."ar_ap_documents" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (((branch_id IS NULL) OR private.is_org_admin(organization_id)));
DROP POLICY IF EXISTS "AR AP document branch scope select" ON "public"."ar_ap_documents";
CREATE POLICY "AR AP document branch scope select" ON "public"."ar_ap_documents" AS RESTRICTIVE FOR SELECT TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (NOT (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_documents.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))) OR (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = ar_ap_documents.organization_id) AND (a.customer_id = ar_ap_documents.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active)))));
DROP POLICY IF EXISTS "AR AP document branch scope update" ON "public"."ar_ap_documents";
CREATE POLICY "AR AP document branch scope update" ON "public"."ar_ap_documents" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id))) WITH CHECK (((branch_id IS NULL) OR private.is_org_admin(organization_id)));
DROP POLICY IF EXISTS "Owners and admins can create AR AP documents" ON "public"."ar_ap_documents";
CREATE POLICY "Owners and admins can create AR AP documents" ON "public"."ar_ap_documents" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_documents.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "Owners and admins can update AR AP documents" ON "public"."ar_ap_documents";
CREATE POLICY "Owners and admins can update AR AP documents" ON "public"."ar_ap_documents" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_documents.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_documents.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "ar_ap_documents_combined_select" ON "public"."ar_ap_documents";
CREATE POLICY "ar_ap_documents_combined_select" ON "public"."ar_ap_documents" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_documents.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))) OR ((direction = 'receivable'::text) AND (customer_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = ar_ap_documents.organization_id) AND (a.customer_id = ar_ap_documents.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active))))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_ar_ap_documents_delete" ON "public"."ar_ap_documents";
CREATE POLICY "employee_branch_scope_gate_ar_ap_documents_delete" ON "public"."ar_ap_documents" AS RESTRICTIVE FOR DELETE TO "authenticated" USING (private.has_org_branch_access(organization_id, branch_id, NULL::text));
DROP POLICY IF EXISTS "employee_branch_scope_gate_ar_ap_documents_insert" ON "public"."ar_ap_documents";
CREATE POLICY "employee_branch_scope_gate_ar_ap_documents_insert" ON "public"."ar_ap_documents" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (private.has_org_branch_access(organization_id, branch_id, NULL::text));
DROP POLICY IF EXISTS "employee_branch_scope_gate_ar_ap_documents_select" ON "public"."ar_ap_documents";
CREATE POLICY "employee_branch_scope_gate_ar_ap_documents_select" ON "public"."ar_ap_documents" AS RESTRICTIVE FOR SELECT TO "authenticated" USING ((private.has_org_branch_access(organization_id, branch_id, NULL::text) OR ((direction = 'receivable'::text) AND private.is_customer_portal_customer(organization_id, customer_id))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_ar_ap_documents_update" ON "public"."ar_ap_documents";
CREATE POLICY "employee_branch_scope_gate_ar_ap_documents_update" ON "public"."ar_ap_documents" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (private.has_org_branch_access(organization_id, branch_id, NULL::text)) WITH CHECK (private.has_org_branch_access(organization_id, branch_id, NULL::text));
DROP POLICY IF EXISTS "ar_ap_payment_links_combined_select" ON "public"."ar_ap_payment_links";
CREATE POLICY "ar_ap_payment_links_combined_select" ON "public"."ar_ap_payment_links" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_payment_links.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))) OR ((status = 'active'::text) AND (EXISTS ( SELECT 1
   FROM (ar_ap_documents d
     JOIN customer_portal_access a ON (((a.organization_id = d.organization_id) AND (a.customer_id = d.customer_id))))
  WHERE ((d.id = ar_ap_payment_links.document_id) AND (d.organization_id = ar_ap_payment_links.organization_id) AND (d.direction = 'receivable'::text) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active))))));
DROP POLICY IF EXISTS "ar_ap_payment_links_owner_admin_insert" ON "public"."ar_ap_payment_links";
CREATE POLICY "ar_ap_payment_links_owner_admin_insert" ON "public"."ar_ap_payment_links" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_payment_links.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "ar_ap_payment_links_owner_admin_update" ON "public"."ar_ap_payment_links";
CREATE POLICY "ar_ap_payment_links_owner_admin_update" ON "public"."ar_ap_payment_links" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_payment_links.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_payment_links.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_ar_ap_payment_links_delete" ON "public"."ar_ap_payment_links";
CREATE POLICY "employee_branch_scope_gate_ar_ap_payment_links_delete" ON "public"."ar_ap_payment_links" AS RESTRICTIVE FOR DELETE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM ar_ap_documents d
  WHERE ((d.id = ar_ap_payment_links.document_id) AND (d.organization_id = ar_ap_payment_links.organization_id) AND private.has_org_branch_access(d.organization_id, d.branch_id, NULL::text)))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_ar_ap_payment_links_insert" ON "public"."ar_ap_payment_links";
CREATE POLICY "employee_branch_scope_gate_ar_ap_payment_links_insert" ON "public"."ar_ap_payment_links" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK ((EXISTS ( SELECT 1
   FROM ar_ap_documents d
  WHERE ((d.id = ar_ap_payment_links.document_id) AND (d.organization_id = ar_ap_payment_links.organization_id) AND private.has_org_branch_access(d.organization_id, d.branch_id, NULL::text)))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_ar_ap_payment_links_select" ON "public"."ar_ap_payment_links";
CREATE POLICY "employee_branch_scope_gate_ar_ap_payment_links_select" ON "public"."ar_ap_payment_links" AS RESTRICTIVE FOR SELECT TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM ar_ap_documents d
  WHERE ((d.id = ar_ap_payment_links.document_id) AND (d.organization_id = ar_ap_payment_links.organization_id) AND private.has_org_branch_access(d.organization_id, d.branch_id, NULL::text)))) OR private.is_customer_portal_document(organization_id, document_id)));
DROP POLICY IF EXISTS "employee_branch_scope_gate_ar_ap_payment_links_update" ON "public"."ar_ap_payment_links";
CREATE POLICY "employee_branch_scope_gate_ar_ap_payment_links_update" ON "public"."ar_ap_payment_links" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM ar_ap_documents d
  WHERE ((d.id = ar_ap_payment_links.document_id) AND (d.organization_id = ar_ap_payment_links.organization_id) AND private.has_org_branch_access(d.organization_id, d.branch_id, NULL::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM ar_ap_documents d
  WHERE ((d.id = ar_ap_payment_links.document_id) AND (d.organization_id = ar_ap_payment_links.organization_id) AND private.has_org_branch_access(d.organization_id, d.branch_id, NULL::text)))));
DROP POLICY IF EXISTS "Owners and admins can record AR AP payments" ON "public"."ar_ap_payments";
CREATE POLICY "Owners and admins can record AR AP payments" ON "public"."ar_ap_payments" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_payments.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "ar_ap_payments_combined_select" ON "public"."ar_ap_payments";
CREATE POLICY "ar_ap_payments_combined_select" ON "public"."ar_ap_payments" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_payments.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))) OR (EXISTS ( SELECT 1
   FROM (ar_ap_documents d
     JOIN customer_portal_access a ON (((a.organization_id = d.organization_id) AND (a.customer_id = d.customer_id))))
  WHERE ((d.id = ar_ap_payments.document_id) AND (d.organization_id = ar_ap_payments.organization_id) AND (d.direction = 'receivable'::text) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active)))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_ar_ap_payments_delete" ON "public"."ar_ap_payments";
CREATE POLICY "employee_branch_scope_gate_ar_ap_payments_delete" ON "public"."ar_ap_payments" AS RESTRICTIVE FOR DELETE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM ar_ap_documents d
  WHERE ((d.id = ar_ap_payments.document_id) AND (d.organization_id = ar_ap_payments.organization_id) AND private.has_org_branch_access(d.organization_id, d.branch_id, NULL::text)))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_ar_ap_payments_insert" ON "public"."ar_ap_payments";
CREATE POLICY "employee_branch_scope_gate_ar_ap_payments_insert" ON "public"."ar_ap_payments" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK ((EXISTS ( SELECT 1
   FROM ar_ap_documents d
  WHERE ((d.id = ar_ap_payments.document_id) AND (d.organization_id = ar_ap_payments.organization_id) AND private.has_org_branch_access(d.organization_id, d.branch_id, NULL::text)))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_ar_ap_payments_select" ON "public"."ar_ap_payments";
CREATE POLICY "employee_branch_scope_gate_ar_ap_payments_select" ON "public"."ar_ap_payments" AS RESTRICTIVE FOR SELECT TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM ar_ap_documents d
  WHERE ((d.id = ar_ap_payments.document_id) AND (d.organization_id = ar_ap_payments.organization_id) AND private.has_org_branch_access(d.organization_id, d.branch_id, NULL::text)))) OR private.is_customer_portal_document(organization_id, document_id)));
DROP POLICY IF EXISTS "employee_branch_scope_gate_ar_ap_payments_update" ON "public"."ar_ap_payments";
CREATE POLICY "employee_branch_scope_gate_ar_ap_payments_update" ON "public"."ar_ap_payments" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM ar_ap_documents d
  WHERE ((d.id = ar_ap_payments.document_id) AND (d.organization_id = ar_ap_payments.organization_id) AND private.has_org_branch_access(d.organization_id, d.branch_id, NULL::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM ar_ap_documents d
  WHERE ((d.id = ar_ap_payments.document_id) AND (d.organization_id = ar_ap_payments.organization_id) AND private.has_org_branch_access(d.organization_id, d.branch_id, NULL::text)))));
DROP POLICY IF EXISTS "member_permission_gate_ar_ap_payments_delete" ON "public"."ar_ap_payments";
CREATE POLICY "member_permission_gate_ar_ap_payments_delete" ON "public"."ar_ap_payments" AS RESTRICTIVE FOR DELETE TO "authenticated" USING (private.has_org_permission(organization_id, 'financials'::text));
DROP POLICY IF EXISTS "member_permission_gate_ar_ap_payments_insert" ON "public"."ar_ap_payments";
CREATE POLICY "member_permission_gate_ar_ap_payments_insert" ON "public"."ar_ap_payments" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (private.has_org_permission(organization_id, 'financials'::text));
DROP POLICY IF EXISTS "member_permission_gate_ar_ap_payments_select" ON "public"."ar_ap_payments";
CREATE POLICY "member_permission_gate_ar_ap_payments_select" ON "public"."ar_ap_payments" AS RESTRICTIVE FOR SELECT TO "authenticated" USING ((private.has_org_permission(organization_id, 'financials'::text) OR private.is_customer_portal_document(organization_id, document_id)));
DROP POLICY IF EXISTS "member_permission_gate_ar_ap_payments_update" ON "public"."ar_ap_payments";
CREATE POLICY "member_permission_gate_ar_ap_payments_update" ON "public"."ar_ap_payments" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (private.has_org_permission(organization_id, 'financials'::text)) WITH CHECK (private.has_org_permission(organization_id, 'financials'::text));
DROP POLICY IF EXISTS "AR AP recurring bill branch scope insert" ON "public"."ar_ap_recurring_bills";
CREATE POLICY "AR AP recurring bill branch scope insert" ON "public"."ar_ap_recurring_bills" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (((branch_id IS NULL) OR private.is_org_admin(organization_id)));
DROP POLICY IF EXISTS "AR AP recurring bill branch scope select" ON "public"."ar_ap_recurring_bills";
CREATE POLICY "AR AP recurring bill branch scope select" ON "public"."ar_ap_recurring_bills" AS RESTRICTIVE FOR SELECT TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id)));
DROP POLICY IF EXISTS "AR AP recurring bill branch scope update" ON "public"."ar_ap_recurring_bills";
CREATE POLICY "AR AP recurring bill branch scope update" ON "public"."ar_ap_recurring_bills" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id))) WITH CHECK (((branch_id IS NULL) OR private.is_org_admin(organization_id)));
DROP POLICY IF EXISTS "ar_ap_recurring_bills_owner_admin_insert" ON "public"."ar_ap_recurring_bills";
CREATE POLICY "ar_ap_recurring_bills_owner_admin_insert" ON "public"."ar_ap_recurring_bills" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_recurring_bills.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "ar_ap_recurring_bills_owner_admin_select" ON "public"."ar_ap_recurring_bills";
CREATE POLICY "ar_ap_recurring_bills_owner_admin_select" ON "public"."ar_ap_recurring_bills" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_recurring_bills.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "ar_ap_recurring_bills_owner_admin_update" ON "public"."ar_ap_recurring_bills";
CREATE POLICY "ar_ap_recurring_bills_owner_admin_update" ON "public"."ar_ap_recurring_bills" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_recurring_bills.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_recurring_bills.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_ar_ap_recurring_bills" ON "public"."ar_ap_recurring_bills";
CREATE POLICY "employee_branch_scope_gate_ar_ap_recurring_bills" ON "public"."ar_ap_recurring_bills" AS RESTRICTIVE FOR ALL TO "authenticated" USING (private.has_org_branch_access(organization_id, branch_id, NULL::text)) WITH CHECK (private.has_org_branch_access(organization_id, branch_id, NULL::text));
DROP POLICY IF EXISTS "ar_ap_reminder_events_owner_admin_insert" ON "public"."ar_ap_reminder_events";
CREATE POLICY "ar_ap_reminder_events_owner_admin_insert" ON "public"."ar_ap_reminder_events" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_reminder_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "ar_ap_reminder_events_owner_admin_select" ON "public"."ar_ap_reminder_events";
CREATE POLICY "ar_ap_reminder_events_owner_admin_select" ON "public"."ar_ap_reminder_events" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_reminder_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "ar_ap_reminder_events_owner_admin_update" ON "public"."ar_ap_reminder_events";
CREATE POLICY "ar_ap_reminder_events_owner_admin_update" ON "public"."ar_ap_reminder_events" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_reminder_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_reminder_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "ar_ap_vendor_approvals_owner_admin_insert" ON "public"."ar_ap_vendor_approvals";
CREATE POLICY "ar_ap_vendor_approvals_owner_admin_insert" ON "public"."ar_ap_vendor_approvals" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_vendor_approvals.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "ar_ap_vendor_approvals_owner_admin_select" ON "public"."ar_ap_vendor_approvals";
CREATE POLICY "ar_ap_vendor_approvals_owner_admin_select" ON "public"."ar_ap_vendor_approvals" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_vendor_approvals.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "ar_ap_vendor_approvals_owner_admin_update" ON "public"."ar_ap_vendor_approvals";
CREATE POLICY "ar_ap_vendor_approvals_owner_admin_update" ON "public"."ar_ap_vendor_approvals" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_vendor_approvals.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_vendor_approvals.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "Org admins can view billing customer profile" ON "public"."billing_customer_profiles";
CREATE POLICY "Org admins can view billing customer profile" ON "public"."billing_customer_profiles" AS PERMISSIVE FOR SELECT TO "authenticated" USING (private.is_org_admin(organization_id));
DROP POLICY IF EXISTS "Org admins can view payment history" ON "public"."billing_payment_records";
CREATE POLICY "Org admins can view payment history" ON "public"."billing_payment_records" AS PERMISSIVE FOR SELECT TO "authenticated" USING (private.is_org_admin(organization_id));
DROP POLICY IF EXISTS "billing_webhook_events_deny_client_access" ON "public"."billing_webhook_events";
CREATE POLICY "billing_webhook_events_deny_client_access" ON "public"."billing_webhook_events" AS PERMISSIVE FOR ALL TO "anon", "authenticated" USING (false) WITH CHECK (false);
DROP POLICY IF EXISTS "Assignees and admins can update business tasks" ON "public"."business_tasks";
CREATE POLICY "Assignees and admins can update business tasks" ON "public"."business_tasks" AS PERMISSIVE FOR UPDATE TO "authenticated" USING (((assigned_to = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(organization_id))) WITH CHECK (((assigned_to = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(organization_id)));
DROP POLICY IF EXISTS "Branch department scope delete" ON "public"."business_tasks";
CREATE POLICY "Branch department scope delete" ON "public"."business_tasks" AS RESTRICTIVE FOR DELETE TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND ((COALESCE(bm.department, 'general'::text) = 'general'::text) OR (bm.department = business_tasks.department) OR ((bm.department = 'towing'::text) AND (business_tasks.department = 'tow'::text)) OR ((bm.department = 'transportation'::text) AND (business_tasks.department = 'transport'::text))))))));
DROP POLICY IF EXISTS "Branch department scope insert" ON "public"."business_tasks";
CREATE POLICY "Branch department scope insert" ON "public"."business_tasks" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND ((COALESCE(bm.department, 'general'::text) = 'general'::text) OR (bm.department = business_tasks.department) OR ((bm.department = 'towing'::text) AND (business_tasks.department = 'tow'::text)) OR ((bm.department = 'transportation'::text) AND (business_tasks.department = 'transport'::text))))))));
DROP POLICY IF EXISTS "Branch department scope select" ON "public"."business_tasks";
CREATE POLICY "Branch department scope select" ON "public"."business_tasks" AS RESTRICTIVE FOR SELECT TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND ((COALESCE(bm.department, 'general'::text) = 'general'::text) OR (bm.department = business_tasks.department) OR ((bm.department = 'towing'::text) AND (business_tasks.department = 'tow'::text)) OR ((bm.department = 'transportation'::text) AND (business_tasks.department = 'transport'::text))))))));
DROP POLICY IF EXISTS "Branch department scope update" ON "public"."business_tasks";
CREATE POLICY "Branch department scope update" ON "public"."business_tasks" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND ((COALESCE(bm.department, 'general'::text) = 'general'::text) OR (bm.department = business_tasks.department) OR ((bm.department = 'towing'::text) AND (business_tasks.department = 'tow'::text)) OR ((bm.department = 'transportation'::text) AND (business_tasks.department = 'transport'::text)))))))) WITH CHECK (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND ((COALESCE(bm.department, 'general'::text) = 'general'::text) OR (bm.department = business_tasks.department) OR ((bm.department = 'towing'::text) AND (business_tasks.department = 'tow'::text)) OR ((bm.department = 'transportation'::text) AND (business_tasks.department = 'transport'::text))))))));
DROP POLICY IF EXISTS "Branch scope delete" ON "public"."business_tasks";
CREATE POLICY "Branch scope delete" ON "public"."business_tasks" AS RESTRICTIVE FOR DELETE TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Branch scope insert" ON "public"."business_tasks";
CREATE POLICY "Branch scope insert" ON "public"."business_tasks" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Branch scope select" ON "public"."business_tasks";
CREATE POLICY "Branch scope select" ON "public"."business_tasks" AS RESTRICTIVE FOR SELECT TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))) OR (NOT (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = business_tasks.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))));
DROP POLICY IF EXISTS "Branch scope update" ON "public"."business_tasks";
CREATE POLICY "Branch scope update" ON "public"."business_tasks" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))))) WITH CHECK (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Organization members can create business tasks" ON "public"."business_tasks";
CREATE POLICY "Organization members can create business tasks" ON "public"."business_tasks" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = business_tasks.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Organization members can view business tasks" ON "public"."business_tasks";
CREATE POLICY "Organization members can view business tasks" ON "public"."business_tasks" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = business_tasks.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_business_tasks" ON "public"."business_tasks";
CREATE POLICY "employee_branch_scope_gate_business_tasks" ON "public"."business_tasks" AS RESTRICTIVE FOR ALL TO "authenticated" USING (private.has_org_branch_access(organization_id, branch_id, department)) WITH CHECK (private.has_org_branch_access(organization_id, branch_id, department));
DROP POLICY IF EXISTS "collision estimates authorized roles can delete" ON "public"."collision_estimates";
CREATE POLICY "collision estimates authorized roles can delete" ON "public"."collision_estimates" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = collision_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "collision estimates authorized roles can insert" ON "public"."collision_estimates";
CREATE POLICY "collision estimates authorized roles can insert" ON "public"."collision_estimates" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = collision_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text])))))));
DROP POLICY IF EXISTS "collision estimates authorized roles can update" ON "public"."collision_estimates";
CREATE POLICY "collision estimates authorized roles can update" ON "public"."collision_estimates" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = collision_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = collision_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text]))))));
DROP POLICY IF EXISTS "collision estimates members can view" ON "public"."collision_estimates";
CREATE POLICY "collision estimates members can view" ON "public"."collision_estimates" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = collision_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "member_permission_gate_collision_estimates" ON "public"."collision_estimates";
CREATE POLICY "member_permission_gate_collision_estimates" ON "public"."collision_estimates" AS RESTRICTIVE FOR ALL TO "authenticated" USING (private.has_org_permission(organization_id, 'collision'::text)) WITH CHECK (private.has_org_permission(organization_id, 'collision'::text));
DROP POLICY IF EXISTS "module_entitlement_gate_collision_estimates" ON "public"."collision_estimates";
CREATE POLICY "module_entitlement_gate_collision_estimates" ON "public"."collision_estimates" AS RESTRICTIVE FOR ALL TO "authenticated" USING (private.has_org_module_access(organization_id, ARRAY['collision_suite'::text])) WITH CHECK (private.has_org_module_access(organization_id, ARRAY['collision_suite'::text]));
DROP POLICY IF EXISTS "customer_email_consent_events_owner_admin_select" ON "public"."customer_email_consent_events";
CREATE POLICY "customer_email_consent_events_owner_admin_select" ON "public"."customer_email_consent_events" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customer_email_consent_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "customer_portal_access_admin_insert" ON "public"."customer_portal_access";
CREATE POLICY "customer_portal_access_admin_insert" ON "public"."customer_portal_access" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((granted_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customer_portal_access.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "customer_portal_access_admin_update" ON "public"."customer_portal_access";
CREATE POLICY "customer_portal_access_admin_update" ON "public"."customer_portal_access" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customer_portal_access.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customer_portal_access.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "customer_portal_access_combined_select" ON "public"."customer_portal_access";
CREATE POLICY "customer_portal_access_combined_select" ON "public"."customer_portal_access" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((private.is_org_admin(organization_id) OR (user_id = ( SELECT auth.uid() AS uid)) OR (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customer_portal_access.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "customer_portal_actions_admin_update" ON "public"."customer_portal_actions";
CREATE POLICY "customer_portal_actions_admin_update" ON "public"."customer_portal_actions" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customer_portal_actions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customer_portal_actions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "customer_portal_actions_combined_select" ON "public"."customer_portal_actions";
CREATE POLICY "customer_portal_actions_combined_select" ON "public"."customer_portal_actions" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customer_portal_actions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))) OR (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = customer_portal_actions.organization_id) AND (a.customer_id = customer_portal_actions.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active)))));
DROP POLICY IF EXISTS "customer_portal_actions_customer_insert" ON "public"."customer_portal_actions";
CREATE POLICY "customer_portal_actions_customer_insert" ON "public"."customer_portal_actions" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = customer_portal_actions.organization_id) AND (a.customer_id = customer_portal_actions.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active))) AND ((estimate_id IS NULL) OR (EXISTS ( SELECT 1
   FROM repair_estimates e
  WHERE ((e.id = customer_portal_actions.estimate_id) AND (e.organization_id = customer_portal_actions.organization_id) AND (e.customer_id = customer_portal_actions.customer_id))))) AND ((vehicle_id IS NULL) OR (EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = customer_portal_actions.vehicle_id) AND (v.organization_id = customer_portal_actions.organization_id) AND (v.customer_id = customer_portal_actions.customer_id)))))));
DROP POLICY IF EXISTS "customer_repair_updates_admin_insert" ON "public"."customer_repair_updates";
CREATE POLICY "customer_repair_updates_admin_insert" ON "public"."customer_repair_updates" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((private.is_org_admin(organization_id) AND (created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM repair_orders ro
  WHERE ((ro.id = customer_repair_updates.repair_order_id) AND (ro.organization_id = customer_repair_updates.organization_id) AND (ro.customer_id = customer_repair_updates.customer_id))))));
DROP POLICY IF EXISTS "customer_repair_updates_scoped_select" ON "public"."customer_repair_updates";
CREATE POLICY "customer_repair_updates_scoped_select" ON "public"."customer_repair_updates" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((private.is_org_admin(organization_id) OR (private.is_customer_portal_customer(organization_id, customer_id) AND (EXISTS ( SELECT 1
   FROM repair_orders ro
  WHERE ((ro.id = customer_repair_updates.repair_order_id) AND (ro.organization_id = customer_repair_updates.organization_id) AND (ro.customer_id = customer_repair_updates.customer_id)))))));
DROP POLICY IF EXISTS "Authorized staff can create customers" ON "public"."customers";
CREATE POLICY "Authorized staff can create customers" ON "public"."customers" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customers.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'staff'::text])))))));
DROP POLICY IF EXISTS "Authorized staff can update customers" ON "public"."customers";
CREATE POLICY "Authorized staff can update customers" ON "public"."customers" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customers.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'staff'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customers.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'staff'::text]))))));
DROP POLICY IF EXISTS "customers_combined_select" ON "public"."customers";
CREATE POLICY "customers_combined_select" ON "public"."customers" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customers.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))) OR (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = customers.organization_id) AND (a.customer_id = customers.id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active)))));
DROP POLICY IF EXISTS "member_permission_gate_customers_delete" ON "public"."customers";
CREATE POLICY "member_permission_gate_customers_delete" ON "public"."customers" AS RESTRICTIVE FOR DELETE TO "authenticated" USING (private.has_org_permission(organization_id, 'customers'::text));
DROP POLICY IF EXISTS "member_permission_gate_customers_insert" ON "public"."customers";
CREATE POLICY "member_permission_gate_customers_insert" ON "public"."customers" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (private.has_org_permission(organization_id, 'customers'::text));
DROP POLICY IF EXISTS "member_permission_gate_customers_select" ON "public"."customers";
CREATE POLICY "member_permission_gate_customers_select" ON "public"."customers" AS RESTRICTIVE FOR SELECT TO "authenticated" USING ((private.has_org_permission(organization_id, 'customers'::text) OR private.is_customer_portal_customer(organization_id, id)));
DROP POLICY IF EXISTS "member_permission_gate_customers_update" ON "public"."customers";
CREATE POLICY "member_permission_gate_customers_update" ON "public"."customers" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (private.has_org_permission(organization_id, 'customers'::text)) WITH CHECK (private.has_org_permission(organization_id, 'customers'::text));
DROP POLICY IF EXISTS "Auction connection members can view their organization" ON "public"."dealer_auction_connections";
CREATE POLICY "Auction connection members can view their organization" ON "public"."dealer_auction_connections" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = dealer_auction_connections.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "Auction owners and admins can request connections" ON "public"."dealer_auction_connections";
CREATE POLICY "Auction owners and admins can request connections" ON "public"."dealer_auction_connections" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((status = 'requested'::text) AND (requested_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = dealer_auction_connections.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "Auction owners and admins can update connection preferences" ON "public"."dealer_auction_connections";
CREATE POLICY "Auction owners and admins can update connection preferences" ON "public"."dealer_auction_connections" AS PERMISSIVE FOR UPDATE TO "authenticated" USING (((status = ANY (ARRAY['requested'::text, 'connected'::text])) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = dealer_auction_connections.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))))) WITH CHECK (((status = ANY (ARRAY['requested'::text, 'connected'::text])) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = dealer_auction_connections.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "Auction inventory members can view their organization" ON "public"."dealer_auction_inventory";
CREATE POLICY "Auction inventory members can view their organization" ON "public"."dealer_auction_inventory" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = dealer_auction_inventory.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "Organization members can view provider connection status" ON "public"."dealer_provider_connections";
CREATE POLICY "Organization members can view provider connection status" ON "public"."dealer_provider_connections" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = dealer_provider_connections.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "Organization owners and admins can request provider connections" ON "public"."dealer_provider_connections";
CREATE POLICY "Organization owners and admins can request provider connections" ON "public"."dealer_provider_connections" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((status = 'requested'::text) AND (created_by = ( SELECT auth.uid() AS uid)) AND (updated_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = dealer_provider_connections.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "Organization owners and admins can update pending provider requ" ON "public"."dealer_provider_connections";
CREATE POLICY "Organization owners and admins can update pending provider requ" ON "public"."dealer_provider_connections" AS PERMISSIVE FOR UPDATE TO "authenticated" USING (((status = 'requested'::text) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = dealer_provider_connections.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))))) WITH CHECK (((status = 'requested'::text) AND (updated_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = dealer_provider_connections.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "Employees admins and branch managers view time breaks" ON "public"."employee_time_breaks";
CREATE POLICY "Employees admins and branch managers view time breaks" ON "public"."employee_time_breaks" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM employee_time_entries e
  WHERE ((e.id = employee_time_breaks.time_entry_id) AND (e.organization_id = employee_time_breaks.organization_id) AND ((e.user_id = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(e.organization_id) OR ((e.branch_id IS NOT NULL) AND private.is_branch_manager(e.organization_id, e.branch_id)))))));
DROP POLICY IF EXISTS "Employees end own breaks" ON "public"."employee_time_breaks";
CREATE POLICY "Employees end own breaks" ON "public"."employee_time_breaks" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM employee_time_entries e
  WHERE ((e.id = employee_time_breaks.time_entry_id) AND (e.organization_id = employee_time_breaks.organization_id) AND (e.user_id = ( SELECT auth.uid() AS uid)) AND (e.clocked_out_at IS NULL))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM employee_time_entries e
  WHERE ((e.id = employee_time_breaks.time_entry_id) AND (e.organization_id = employee_time_breaks.organization_id) AND (e.user_id = ( SELECT auth.uid() AS uid)) AND (e.clocked_out_at IS NULL)))));
DROP POLICY IF EXISTS "Employees start own breaks" ON "public"."employee_time_breaks";
CREATE POLICY "Employees start own breaks" ON "public"."employee_time_breaks" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((EXISTS ( SELECT 1
   FROM employee_time_entries e
  WHERE ((e.id = employee_time_breaks.time_entry_id) AND (e.organization_id = employee_time_breaks.organization_id) AND (e.user_id = ( SELECT auth.uid() AS uid)) AND (e.clocked_out_at IS NULL)))));
DROP POLICY IF EXISTS "Employees admins and branch managers view time entries" ON "public"."employee_time_entries";
CREATE POLICY "Employees admins and branch managers view time entries" ON "public"."employee_time_entries" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((user_id = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(organization_id) OR ((branch_id IS NOT NULL) AND private.is_branch_manager(organization_id, branch_id))));
DROP POLICY IF EXISTS "Employees and admins update time entries" ON "public"."employee_time_entries";
CREATE POLICY "Employees and admins update time entries" ON "public"."employee_time_entries" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((((user_id = ( SELECT auth.uid() AS uid)) AND (clocked_out_at IS NULL)) OR private.is_org_admin(organization_id))) WITH CHECK (((user_id = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(organization_id)));
DROP POLICY IF EXISTS "Employees clock in for themselves" ON "public"."employee_time_entries";
CREATE POLICY "Employees clock in for themselves" ON "public"."employee_time_entries" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = employee_time_entries.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))) AND ((branch_id IS NULL) OR ((EXISTS ( SELECT 1
   FROM organization_branches b
  WHERE ((b.id = employee_time_entries.branch_id) AND (b.organization_id = employee_time_entries.organization_id) AND b.is_active))) AND (private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = employee_time_entries.organization_id) AND (bm.branch_id = employee_time_entries.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND ((COALESCE(bm.department, 'general'::text) = 'general'::text) OR (bm.department = employee_time_entries.department) OR ((bm.department = 'towing'::text) AND (employee_time_entries.department = 'tow'::text)) OR ((bm.department = 'transportation'::text) AND (employee_time_entries.department = 'transport'::text)))))))))));
DROP POLICY IF EXISTS "Employees admins and branch managers view time audit" ON "public"."employee_time_entry_audit";
CREATE POLICY "Employees admins and branch managers view time audit" ON "public"."employee_time_entry_audit" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM employee_time_entries e
  WHERE ((e.id = employee_time_entry_audit.time_entry_id) AND (e.organization_id = employee_time_entry_audit.organization_id) AND ((e.user_id = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(e.organization_id) OR ((e.branch_id IS NOT NULL) AND private.is_branch_manager(e.organization_id, e.branch_id)))))));
DROP POLICY IF EXISTS "Branch scope delete" ON "public"."financial_transactions";
CREATE POLICY "Branch scope delete" ON "public"."financial_transactions" AS RESTRICTIVE FOR DELETE TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = financial_transactions.organization_id) AND (bm.branch_id = financial_transactions.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Branch scope insert" ON "public"."financial_transactions";
CREATE POLICY "Branch scope insert" ON "public"."financial_transactions" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = financial_transactions.organization_id) AND (bm.branch_id = financial_transactions.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Branch scope select" ON "public"."financial_transactions";
CREATE POLICY "Branch scope select" ON "public"."financial_transactions" AS RESTRICTIVE FOR SELECT TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = financial_transactions.organization_id) AND (bm.branch_id = financial_transactions.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))) OR (NOT (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = financial_transactions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))));
DROP POLICY IF EXISTS "Branch scope update" ON "public"."financial_transactions";
CREATE POLICY "Branch scope update" ON "public"."financial_transactions" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = financial_transactions.organization_id) AND (bm.branch_id = financial_transactions.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))))) WITH CHECK (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = financial_transactions.organization_id) AND (bm.branch_id = financial_transactions.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Owners and admins can create organization financial transaction" ON "public"."financial_transactions";
CREATE POLICY "Owners and admins can create organization financial transaction" ON "public"."financial_transactions" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = financial_transactions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "Owners and admins can view organization financial transactions" ON "public"."financial_transactions";
CREATE POLICY "Owners and admins can view organization financial transactions" ON "public"."financial_transactions" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = financial_transactions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "Owners and admins can void organization financial transactions" ON "public"."financial_transactions";
CREATE POLICY "Owners and admins can void organization financial transactions" ON "public"."financial_transactions" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = financial_transactions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = financial_transactions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_financial_transactions" ON "public"."financial_transactions";
CREATE POLICY "employee_branch_scope_gate_financial_transactions" ON "public"."financial_transactions" AS RESTRICTIVE FOR ALL TO "authenticated" USING (private.has_org_branch_access(organization_id, branch_id, NULL::text)) WITH CHECK (private.has_org_branch_access(organization_id, branch_id, NULL::text));
DROP POLICY IF EXISTS "follow_up_schedules_admin_delete" ON "public"."follow_up_schedules";
CREATE POLICY "follow_up_schedules_admin_delete" ON "public"."follow_up_schedules" AS PERMISSIVE FOR DELETE TO "authenticated" USING (private.is_org_admin(organization_id));
DROP POLICY IF EXISTS "follow_up_schedules_admin_insert" ON "public"."follow_up_schedules";
CREATE POLICY "follow_up_schedules_admin_insert" ON "public"."follow_up_schedules" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (private.is_org_admin(organization_id));
DROP POLICY IF EXISTS "follow_up_schedules_admin_update" ON "public"."follow_up_schedules";
CREATE POLICY "follow_up_schedules_admin_update" ON "public"."follow_up_schedules" AS PERMISSIVE FOR UPDATE TO "authenticated" USING (private.is_org_admin(organization_id)) WITH CHECK (private.is_org_admin(organization_id));
DROP POLICY IF EXISTS "follow_up_schedules_combined_select" ON "public"."follow_up_schedules";
CREATE POLICY "follow_up_schedules_combined_select" ON "public"."follow_up_schedules" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = follow_up_schedules.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Network providers are visible to members or verified listings" ON "public"."network_provider_profiles";
CREATE POLICY "Network providers are visible to members or verified listings" ON "public"."network_provider_profiles" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = network_provider_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))) OR ((is_listed = true) AND (verification_status = 'verified'::text))));
DROP POLICY IF EXISTS "Organization owners and admins register network providers" ON "public"."network_provider_profiles";
CREATE POLICY "Organization owners and admins register network providers" ON "public"."network_provider_profiles" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (verification_status = 'pending'::text) AND (is_listed = false) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = network_provider_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "Organization owners and admins update their network provider pr" ON "public"."network_provider_profiles";
CREATE POLICY "Organization owners and admins update their network provider pr" ON "public"."network_provider_profiles" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = network_provider_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = network_provider_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "Admins create branch assignments" ON "public"."organization_branch_memberships";
CREATE POLICY "Admins create branch assignments" ON "public"."organization_branch_memberships" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((private.is_org_admin(organization_id) AND ((assigned_by IS NULL) OR (assigned_by = ( SELECT auth.uid() AS uid)))));
DROP POLICY IF EXISTS "Admins delete branch assignments" ON "public"."organization_branch_memberships";
CREATE POLICY "Admins delete branch assignments" ON "public"."organization_branch_memberships" AS PERMISSIVE FOR DELETE TO "authenticated" USING (private.is_org_admin(organization_id));
DROP POLICY IF EXISTS "Admins update branch assignments" ON "public"."organization_branch_memberships";
CREATE POLICY "Admins update branch assignments" ON "public"."organization_branch_memberships" AS PERMISSIVE FOR UPDATE TO "authenticated" USING (private.is_org_admin(organization_id)) WITH CHECK (private.is_org_admin(organization_id));
DROP POLICY IF EXISTS "Members view own branch assignments" ON "public"."organization_branch_memberships";
CREATE POLICY "Members view own branch assignments" ON "public"."organization_branch_memberships" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((user_id = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(organization_id)));
DROP POLICY IF EXISTS "Workspace admins create organization branches" ON "public"."organization_branches";
CREATE POLICY "Workspace admins create organization branches" ON "public"."organization_branches" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((private.is_org_admin(organization_id) AND ((created_by IS NULL) OR (created_by = ( SELECT auth.uid() AS uid)))));
DROP POLICY IF EXISTS "Workspace admins update organization branches" ON "public"."organization_branches";
CREATE POLICY "Workspace admins update organization branches" ON "public"."organization_branches" AS PERMISSIVE FOR UPDATE TO "authenticated" USING (private.is_org_admin(organization_id)) WITH CHECK ((private.is_org_admin(organization_id) AND ((created_by IS NULL) OR (created_by = ( SELECT auth.uid() AS uid)))));
DROP POLICY IF EXISTS "Workspace members view organization branches" ON "public"."organization_branches";
CREATE POLICY "Workspace members view organization branches" ON "public"."organization_branches" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((private.is_org_owner(organization_id) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = organization_branches.organization_id) AND (bm.branch_id = organization_branches.id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Workspace owners delete organization branches" ON "public"."organization_branches";
CREATE POLICY "Workspace owners delete organization branches" ON "public"."organization_branches" AS PERMISSIVE FOR DELETE TO "authenticated" USING (private.is_org_owner(organization_id));
DROP POLICY IF EXISTS "Org admins view employee invites" ON "public"."organization_employee_invites";
CREATE POLICY "Org admins view employee invites" ON "public"."organization_employee_invites" AS PERMISSIVE FOR SELECT TO "authenticated" USING (private.is_org_admin(organization_id));
DROP POLICY IF EXISTS "Members can read their own permission profile" ON "public"."organization_member_permissions";
CREATE POLICY "Members can read their own permission profile" ON "public"."organization_member_permissions" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((user_id = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(organization_id)));
DROP POLICY IF EXISTS "Org admins update team roles" ON "public"."organization_memberships";
CREATE POLICY "Org admins update team roles" ON "public"."organization_memberships" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((private.is_org_admin(organization_id) AND (role <> 'owner'::text))) WITH CHECK ((private.is_org_admin(organization_id) AND (role <> 'owner'::text) AND ((role <> 'admin'::text) OR private.is_org_owner(organization_id))));
DROP POLICY IF EXISTS "Org owners remove team members" ON "public"."organization_memberships";
CREATE POLICY "Org owners remove team members" ON "public"."organization_memberships" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((private.is_org_owner(organization_id) AND (user_id <> ( SELECT auth.uid() AS uid)) AND (role <> 'owner'::text)));
DROP POLICY IF EXISTS "organization creator can add themselves as owner" ON "public"."organization_memberships";
CREATE POLICY "organization creator can add themselves as owner" ON "public"."organization_memberships" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((user_id = ( SELECT auth.uid() AS uid)) AND (role = 'owner'::text) AND private.is_org_creator_for_membership(organization_id)));
DROP POLICY IF EXISTS "organization_memberships_combined_select" ON "public"."organization_memberships";
CREATE POLICY "organization_memberships_combined_select" ON "public"."organization_memberships" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((private.is_org_admin(organization_id) OR (user_id = ( SELECT auth.uid() AS uid))));
DROP POLICY IF EXISTS "organization_plan_subscriptions_admin_delete" ON "public"."organization_plan_subscriptions";
CREATE POLICY "organization_plan_subscriptions_admin_delete" ON "public"."organization_plan_subscriptions" AS PERMISSIVE FOR DELETE TO "authenticated" USING (private.is_platform_admin());
DROP POLICY IF EXISTS "organization_plan_subscriptions_admin_insert" ON "public"."organization_plan_subscriptions";
CREATE POLICY "organization_plan_subscriptions_admin_insert" ON "public"."organization_plan_subscriptions" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (private.is_platform_admin());
DROP POLICY IF EXISTS "organization_plan_subscriptions_admin_update" ON "public"."organization_plan_subscriptions";
CREATE POLICY "organization_plan_subscriptions_admin_update" ON "public"."organization_plan_subscriptions" AS PERMISSIVE FOR UPDATE TO "authenticated" USING (private.is_platform_admin()) WITH CHECK (private.is_platform_admin());
DROP POLICY IF EXISTS "organization_plan_subscriptions_combined_select" ON "public"."organization_plan_subscriptions";
CREATE POLICY "organization_plan_subscriptions_combined_select" ON "public"."organization_plan_subscriptions" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((private.is_platform_admin() OR (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organization_plan_subscriptions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "subscription_requests_admin_delete" ON "public"."organization_subscription_requests";
CREATE POLICY "subscription_requests_admin_delete" ON "public"."organization_subscription_requests" AS PERMISSIVE FOR DELETE TO "authenticated" USING (private.is_platform_admin());
DROP POLICY IF EXISTS "subscription_requests_admin_update" ON "public"."organization_subscription_requests";
CREATE POLICY "subscription_requests_admin_update" ON "public"."organization_subscription_requests" AS PERMISSIVE FOR UPDATE TO "authenticated" USING (private.is_platform_admin()) WITH CHECK (private.is_platform_admin());
DROP POLICY IF EXISTS "subscription_requests_combined_insert" ON "public"."organization_subscription_requests";
CREATE POLICY "subscription_requests_combined_insert" ON "public"."organization_subscription_requests" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((private.is_platform_admin() OR ((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organization_subscription_requests.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))))));
DROP POLICY IF EXISTS "subscription_requests_combined_select" ON "public"."organization_subscription_requests";
CREATE POLICY "subscription_requests_combined_select" ON "public"."organization_subscription_requests" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((private.is_platform_admin() OR (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organization_subscription_requests.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "organization_subscriptions_combined_delete" ON "public"."organization_subscriptions";
CREATE POLICY "organization_subscriptions_combined_delete" ON "public"."organization_subscriptions" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((private.is_platform_admin() OR (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organization_subscriptions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "organization_subscriptions_combined_insert" ON "public"."organization_subscriptions";
CREATE POLICY "organization_subscriptions_combined_insert" ON "public"."organization_subscriptions" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((private.is_platform_admin() OR (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organization_subscriptions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "organization_subscriptions_combined_select" ON "public"."organization_subscriptions";
CREATE POLICY "organization_subscriptions_combined_select" ON "public"."organization_subscriptions" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((private.is_platform_admin() OR (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organization_subscriptions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "organization_subscriptions_combined_update" ON "public"."organization_subscriptions";
CREATE POLICY "organization_subscriptions_combined_update" ON "public"."organization_subscriptions" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((private.is_platform_admin() OR (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organization_subscriptions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))))) WITH CHECK ((private.is_platform_admin() OR (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organization_subscriptions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "authenticated users can create organizations for themselves" ON "public"."organizations";
CREATE POLICY "authenticated users can create organizations for themselves" ON "public"."organizations" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((created_by = ( SELECT auth.uid() AS uid)));
DROP POLICY IF EXISTS "organization members can view their organizations" ON "public"."organizations";
CREATE POLICY "organization members can view their organizations" ON "public"."organizations" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((created_by = ( SELECT auth.uid() AS uid)) OR (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organizations.id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "organization owners can update their organizations" ON "public"."organizations";
CREATE POLICY "organization owners can update their organizations" ON "public"."organizations" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organizations.id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organizations.id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "Parts department branch scope" ON "public"."parts_inventory";
CREATE POLICY "Parts department branch scope" ON "public"."parts_inventory" AS RESTRICTIVE FOR SELECT TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = parts_inventory.organization_id) AND (bm.branch_id = parts_inventory.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'parts'::text])))))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_parts_inventory" ON "public"."parts_inventory";
CREATE POLICY "employee_branch_scope_gate_parts_inventory" ON "public"."parts_inventory" AS RESTRICTIVE FOR ALL TO "authenticated" USING (private.has_org_branch_access(organization_id, branch_id, NULL::text)) WITH CHECK (private.has_org_branch_access(organization_id, branch_id, NULL::text));
DROP POLICY IF EXISTS "member_permission_gate_parts_inventory" ON "public"."parts_inventory";
CREATE POLICY "member_permission_gate_parts_inventory" ON "public"."parts_inventory" AS RESTRICTIVE FOR ALL TO "authenticated" USING (private.has_org_permission(organization_id, 'parts'::text)) WITH CHECK (private.has_org_permission(organization_id, 'parts'::text));
DROP POLICY IF EXISTS "module_entitlement_gate_parts_inventory" ON "public"."parts_inventory";
CREATE POLICY "module_entitlement_gate_parts_inventory" ON "public"."parts_inventory" AS RESTRICTIVE FOR ALL TO "authenticated" USING (private.has_org_module_access(organization_id, ARRAY['parts_inventory'::text])) WITH CHECK (private.has_org_module_access(organization_id, ARRAY['parts_inventory'::text]));
DROP POLICY IF EXISTS "parts_inventory_owner_admin_insert" ON "public"."parts_inventory";
CREATE POLICY "parts_inventory_owner_admin_insert" ON "public"."parts_inventory" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = parts_inventory.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "parts_inventory_owner_admin_select" ON "public"."parts_inventory";
CREATE POLICY "parts_inventory_owner_admin_select" ON "public"."parts_inventory" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = parts_inventory.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))) OR ((branch_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = parts_inventory.organization_id) AND (bm.branch_id = parts_inventory.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'parts'::text]))))))));
DROP POLICY IF EXISTS "parts_inventory_owner_admin_update" ON "public"."parts_inventory";
CREATE POLICY "parts_inventory_owner_admin_update" ON "public"."parts_inventory" AS PERMISSIVE FOR UPDATE TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = parts_inventory.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))) OR ((branch_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = parts_inventory.organization_id) AND (bm.branch_id = parts_inventory.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (bm.department = 'parts'::text))))))) WITH CHECK (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = parts_inventory.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))) OR ((branch_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = parts_inventory.organization_id) AND (bm.branch_id = parts_inventory.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (bm.department = 'parts'::text)))))));
DROP POLICY IF EXISTS "module_entitlement_gate_parts_inventory_movements" ON "public"."parts_inventory_movements";
CREATE POLICY "module_entitlement_gate_parts_inventory_movements" ON "public"."parts_inventory_movements" AS RESTRICTIVE FOR ALL TO "authenticated" USING (private.has_org_module_access(organization_id, ARRAY['parts_inventory'::text])) WITH CHECK (private.has_org_module_access(organization_id, ARRAY['parts_inventory'::text]));
DROP POLICY IF EXISTS "parts_inventory_movements_owner_admin_insert" ON "public"."parts_inventory_movements";
CREATE POLICY "parts_inventory_movements_owner_admin_insert" ON "public"."parts_inventory_movements" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = parts_inventory_movements.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))) OR (EXISTS ( SELECT 1
   FROM (organization_branch_memberships bm
     JOIN parts_inventory i ON (((i.id = parts_inventory_movements.inventory_item_id) AND (i.organization_id = parts_inventory_movements.organization_id))))
  WHERE ((bm.organization_id = parts_inventory_movements.organization_id) AND (bm.branch_id = i.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (bm.department = 'parts'::text)))))));
DROP POLICY IF EXISTS "parts_inventory_movements_owner_admin_select" ON "public"."parts_inventory_movements";
CREATE POLICY "parts_inventory_movements_owner_admin_select" ON "public"."parts_inventory_movements" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = parts_inventory_movements.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))) OR (EXISTS ( SELECT 1
   FROM (organization_branch_memberships bm
     JOIN parts_inventory i ON (((i.id = parts_inventory_movements.inventory_item_id) AND (i.organization_id = parts_inventory_movements.organization_id))))
  WHERE ((bm.organization_id = parts_inventory_movements.organization_id) AND (bm.branch_id = i.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (bm.department = 'parts'::text))))));
DROP POLICY IF EXISTS "payment_provider_accounts_owner_admin_select" ON "public"."payment_provider_accounts";
CREATE POLICY "payment_provider_accounts_owner_admin_select" ON "public"."payment_provider_accounts" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = payment_provider_accounts.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "payment_receipt_deliveries_owner_admin_select" ON "public"."payment_receipt_deliveries";
CREATE POLICY "payment_receipt_deliveries_owner_admin_select" ON "public"."payment_receipt_deliveries" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = payment_receipt_deliveries.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "Platform admins view own admin profile" ON "public"."platform_admins";
CREATE POLICY "Platform admins view own admin profile" ON "public"."platform_admins" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((user_id = ( SELECT auth.uid() AS uid)));
DROP POLICY IF EXISTS "employee_branch_scope_gate_purchase_order_lines" ON "public"."purchase_order_lines";
CREATE POLICY "employee_branch_scope_gate_purchase_order_lines" ON "public"."purchase_order_lines" AS RESTRICTIVE FOR ALL TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM purchase_orders po
  WHERE ((po.id = purchase_order_lines.purchase_order_id) AND (po.organization_id = purchase_order_lines.organization_id) AND private.has_org_branch_access(po.organization_id, po.branch_id, NULL::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM purchase_orders po
  WHERE ((po.id = purchase_order_lines.purchase_order_id) AND (po.organization_id = purchase_order_lines.organization_id) AND private.has_org_branch_access(po.organization_id, po.branch_id, NULL::text)))));
DROP POLICY IF EXISTS "module_entitlement_gate_purchase_order_lines" ON "public"."purchase_order_lines";
CREATE POLICY "module_entitlement_gate_purchase_order_lines" ON "public"."purchase_order_lines" AS RESTRICTIVE FOR ALL TO "authenticated" USING (private.has_org_module_access(organization_id, ARRAY['parts_inventory'::text])) WITH CHECK (private.has_org_module_access(organization_id, ARRAY['parts_inventory'::text]));
DROP POLICY IF EXISTS "purchase_order_lines_owner_admin_insert" ON "public"."purchase_order_lines";
CREATE POLICY "purchase_order_lines_owner_admin_insert" ON "public"."purchase_order_lines" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_order_lines.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "purchase_order_lines_owner_admin_select" ON "public"."purchase_order_lines";
CREATE POLICY "purchase_order_lines_owner_admin_select" ON "public"."purchase_order_lines" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_order_lines.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "purchase_order_lines_owner_admin_update" ON "public"."purchase_order_lines";
CREATE POLICY "purchase_order_lines_owner_admin_update" ON "public"."purchase_order_lines" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_order_lines.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_order_lines.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_purchase_orders" ON "public"."purchase_orders";
CREATE POLICY "employee_branch_scope_gate_purchase_orders" ON "public"."purchase_orders" AS RESTRICTIVE FOR ALL TO "authenticated" USING (private.has_org_branch_access(organization_id, branch_id, NULL::text)) WITH CHECK (private.has_org_branch_access(organization_id, branch_id, NULL::text));
DROP POLICY IF EXISTS "module_entitlement_gate_purchase_orders" ON "public"."purchase_orders";
CREATE POLICY "module_entitlement_gate_purchase_orders" ON "public"."purchase_orders" AS RESTRICTIVE FOR ALL TO "authenticated" USING (private.has_org_module_access(organization_id, ARRAY['parts_inventory'::text])) WITH CHECK (private.has_org_module_access(organization_id, ARRAY['parts_inventory'::text]));
DROP POLICY IF EXISTS "purchase_orders_owner_admin_insert" ON "public"."purchase_orders";
CREATE POLICY "purchase_orders_owner_admin_insert" ON "public"."purchase_orders" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "purchase_orders_owner_admin_select" ON "public"."purchase_orders";
CREATE POLICY "purchase_orders_owner_admin_select" ON "public"."purchase_orders" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "purchase_orders_owner_admin_update" ON "public"."purchase_orders";
CREATE POLICY "purchase_orders_owner_admin_update" ON "public"."purchase_orders" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "Branch scope delete" ON "public"."rental_contracts";
CREATE POLICY "Branch scope delete" ON "public"."rental_contracts" AS RESTRICTIVE FOR DELETE TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Branch scope insert" ON "public"."rental_contracts";
CREATE POLICY "Branch scope insert" ON "public"."rental_contracts" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Branch scope select" ON "public"."rental_contracts";
CREATE POLICY "Branch scope select" ON "public"."rental_contracts" AS RESTRICTIVE FOR SELECT TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))) OR (NOT (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = rental_contracts.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))));
DROP POLICY IF EXISTS "Branch scope update" ON "public"."rental_contracts";
CREATE POLICY "Branch scope update" ON "public"."rental_contracts" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))))) WITH CHECK (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Rental department scope insert" ON "public"."rental_contracts";
CREATE POLICY "Rental department scope insert" ON "public"."rental_contracts" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'rental'::text])))))));
DROP POLICY IF EXISTS "Rental department scope select" ON "public"."rental_contracts";
CREATE POLICY "Rental department scope select" ON "public"."rental_contracts" AS RESTRICTIVE FOR SELECT TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'rental'::text])))))));
DROP POLICY IF EXISTS "Rental department scope update" ON "public"."rental_contracts";
CREATE POLICY "Rental department scope update" ON "public"."rental_contracts" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'rental'::text]))))))) WITH CHECK (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'rental'::text])))))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_rental_contracts_delete" ON "public"."rental_contracts";
CREATE POLICY "employee_branch_scope_gate_rental_contracts_delete" ON "public"."rental_contracts" AS RESTRICTIVE FOR DELETE TO "authenticated" USING (private.has_org_branch_access(organization_id, branch_id, NULL::text));
DROP POLICY IF EXISTS "employee_branch_scope_gate_rental_contracts_insert" ON "public"."rental_contracts";
CREATE POLICY "employee_branch_scope_gate_rental_contracts_insert" ON "public"."rental_contracts" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (private.has_org_branch_access(organization_id, branch_id, NULL::text));
DROP POLICY IF EXISTS "employee_branch_scope_gate_rental_contracts_select" ON "public"."rental_contracts";
CREATE POLICY "employee_branch_scope_gate_rental_contracts_select" ON "public"."rental_contracts" AS RESTRICTIVE FOR SELECT TO "authenticated" USING ((private.has_org_branch_access(organization_id, branch_id, NULL::text) OR private.is_customer_portal_customer(organization_id, customer_id)));
DROP POLICY IF EXISTS "employee_branch_scope_gate_rental_contracts_update" ON "public"."rental_contracts";
CREATE POLICY "employee_branch_scope_gate_rental_contracts_update" ON "public"."rental_contracts" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (private.has_org_branch_access(organization_id, branch_id, NULL::text)) WITH CHECK (private.has_org_branch_access(organization_id, branch_id, NULL::text));
DROP POLICY IF EXISTS "fleet roles can create rental contracts" ON "public"."rental_contracts";
CREATE POLICY "fleet roles can create rental contracts" ON "public"."rental_contracts" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = rental_contracts.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'fleet'::text])))))));
DROP POLICY IF EXISTS "fleet roles can update rental contracts" ON "public"."rental_contracts";
CREATE POLICY "fleet roles can update rental contracts" ON "public"."rental_contracts" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = rental_contracts.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'fleet'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = rental_contracts.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'fleet'::text]))))));
DROP POLICY IF EXISTS "member_permission_gate_rental_contracts_delete" ON "public"."rental_contracts";
CREATE POLICY "member_permission_gate_rental_contracts_delete" ON "public"."rental_contracts" AS RESTRICTIVE FOR DELETE TO "authenticated" USING (private.has_org_permission(organization_id, 'rentals'::text));
DROP POLICY IF EXISTS "member_permission_gate_rental_contracts_insert" ON "public"."rental_contracts";
CREATE POLICY "member_permission_gate_rental_contracts_insert" ON "public"."rental_contracts" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (private.has_org_permission(organization_id, 'rentals'::text));
DROP POLICY IF EXISTS "member_permission_gate_rental_contracts_select" ON "public"."rental_contracts";
CREATE POLICY "member_permission_gate_rental_contracts_select" ON "public"."rental_contracts" AS RESTRICTIVE FOR SELECT TO "authenticated" USING ((private.has_org_permission(organization_id, 'rentals'::text) OR private.is_customer_portal_customer(organization_id, customer_id)));
DROP POLICY IF EXISTS "member_permission_gate_rental_contracts_update" ON "public"."rental_contracts";
CREATE POLICY "member_permission_gate_rental_contracts_update" ON "public"."rental_contracts" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (private.has_org_permission(organization_id, 'rentals'::text)) WITH CHECK (private.has_org_permission(organization_id, 'rentals'::text));
DROP POLICY IF EXISTS "module_entitlement_gate_rental_contracts_delete" ON "public"."rental_contracts";
CREATE POLICY "module_entitlement_gate_rental_contracts_delete" ON "public"."rental_contracts" AS RESTRICTIVE FOR DELETE TO "authenticated" USING (private.has_org_module_access(organization_id, ARRAY['rental_fleet'::text, 'loaner_management'::text]));
DROP POLICY IF EXISTS "module_entitlement_gate_rental_contracts_insert" ON "public"."rental_contracts";
CREATE POLICY "module_entitlement_gate_rental_contracts_insert" ON "public"."rental_contracts" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (private.has_org_module_access(organization_id, ARRAY['rental_fleet'::text, 'loaner_management'::text]));
DROP POLICY IF EXISTS "module_entitlement_gate_rental_contracts_select" ON "public"."rental_contracts";
CREATE POLICY "module_entitlement_gate_rental_contracts_select" ON "public"."rental_contracts" AS RESTRICTIVE FOR SELECT TO "authenticated" USING ((private.has_org_module_access(organization_id, ARRAY['rental_fleet'::text, 'loaner_management'::text]) OR private.is_customer_portal_customer(organization_id, customer_id)));
DROP POLICY IF EXISTS "module_entitlement_gate_rental_contracts_update" ON "public"."rental_contracts";
CREATE POLICY "module_entitlement_gate_rental_contracts_update" ON "public"."rental_contracts" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (private.has_org_module_access(organization_id, ARRAY['rental_fleet'::text, 'loaner_management'::text])) WITH CHECK (private.has_org_module_access(organization_id, ARRAY['rental_fleet'::text, 'loaner_management'::text]));
DROP POLICY IF EXISTS "owners and admins can delete rental contracts" ON "public"."rental_contracts";
CREATE POLICY "owners and admins can delete rental contracts" ON "public"."rental_contracts" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = rental_contracts.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "rental_contracts_combined_select" ON "public"."rental_contracts";
CREATE POLICY "rental_contracts_combined_select" ON "public"."rental_contracts" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = rental_contracts.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'fleet'::text]))))) OR ((customer_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = rental_contracts.organization_id) AND (a.customer_id = rental_contracts.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active))))));
DROP POLICY IF EXISTS "body shop roles can create estimates" ON "public"."repair_estimates";
CREATE POLICY "body shop roles can create estimates" ON "public"."repair_estimates" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text])))))));
DROP POLICY IF EXISTS "body shop roles can update estimates" ON "public"."repair_estimates";
CREATE POLICY "body shop roles can update estimates" ON "public"."repair_estimates" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text]))))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_repair_estimates_delete" ON "public"."repair_estimates";
CREATE POLICY "employee_branch_scope_gate_repair_estimates_delete" ON "public"."repair_estimates" AS RESTRICTIVE FOR DELETE TO "authenticated" USING ((((repair_order_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM repair_orders ro
  WHERE ((ro.id = repair_estimates.repair_order_id) AND (ro.organization_id = repair_estimates.organization_id) AND private.has_org_branch_access(ro.organization_id, ro.branch_id, NULL::text))))) OR ((repair_order_id IS NULL) AND (vehicle_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = repair_estimates.vehicle_id) AND (v.organization_id = repair_estimates.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text))))) OR ((repair_order_id IS NULL) AND (vehicle_id IS NULL) AND private.has_org_branch_access(organization_id, NULL::uuid, NULL::text))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_repair_estimates_insert" ON "public"."repair_estimates";
CREATE POLICY "employee_branch_scope_gate_repair_estimates_insert" ON "public"."repair_estimates" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK ((((repair_order_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM repair_orders ro
  WHERE ((ro.id = repair_estimates.repair_order_id) AND (ro.organization_id = repair_estimates.organization_id) AND private.has_org_branch_access(ro.organization_id, ro.branch_id, NULL::text))))) OR ((repair_order_id IS NULL) AND (vehicle_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = repair_estimates.vehicle_id) AND (v.organization_id = repair_estimates.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text))))) OR ((repair_order_id IS NULL) AND (vehicle_id IS NULL) AND private.has_org_branch_access(organization_id, NULL::uuid, NULL::text))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_repair_estimates_select" ON "public"."repair_estimates";
CREATE POLICY "employee_branch_scope_gate_repair_estimates_select" ON "public"."repair_estimates" AS RESTRICTIVE FOR SELECT TO "authenticated" USING ((((repair_order_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM repair_orders ro
  WHERE ((ro.id = repair_estimates.repair_order_id) AND (ro.organization_id = repair_estimates.organization_id) AND private.has_org_branch_access(ro.organization_id, ro.branch_id, NULL::text))))) OR ((repair_order_id IS NULL) AND (vehicle_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = repair_estimates.vehicle_id) AND (v.organization_id = repair_estimates.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text))))) OR ((repair_order_id IS NULL) AND (vehicle_id IS NULL) AND private.has_org_branch_access(organization_id, NULL::uuid, NULL::text)) OR private.is_customer_portal_customer(organization_id, customer_id)));
DROP POLICY IF EXISTS "employee_branch_scope_gate_repair_estimates_update" ON "public"."repair_estimates";
CREATE POLICY "employee_branch_scope_gate_repair_estimates_update" ON "public"."repair_estimates" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING ((((repair_order_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM repair_orders ro
  WHERE ((ro.id = repair_estimates.repair_order_id) AND (ro.organization_id = repair_estimates.organization_id) AND private.has_org_branch_access(ro.organization_id, ro.branch_id, NULL::text))))) OR ((repair_order_id IS NULL) AND (vehicle_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = repair_estimates.vehicle_id) AND (v.organization_id = repair_estimates.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text))))) OR ((repair_order_id IS NULL) AND (vehicle_id IS NULL) AND private.has_org_branch_access(organization_id, NULL::uuid, NULL::text)))) WITH CHECK ((((repair_order_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM repair_orders ro
  WHERE ((ro.id = repair_estimates.repair_order_id) AND (ro.organization_id = repair_estimates.organization_id) AND private.has_org_branch_access(ro.organization_id, ro.branch_id, NULL::text))))) OR ((repair_order_id IS NULL) AND (vehicle_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = repair_estimates.vehicle_id) AND (v.organization_id = repair_estimates.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text))))) OR ((repair_order_id IS NULL) AND (vehicle_id IS NULL) AND private.has_org_branch_access(organization_id, NULL::uuid, NULL::text))));
DROP POLICY IF EXISTS "member_permission_gate_repair_estimates_delete" ON "public"."repair_estimates";
CREATE POLICY "member_permission_gate_repair_estimates_delete" ON "public"."repair_estimates" AS RESTRICTIVE FOR DELETE TO "authenticated" USING (private.has_org_permission(organization_id, 'service'::text));
DROP POLICY IF EXISTS "member_permission_gate_repair_estimates_insert" ON "public"."repair_estimates";
CREATE POLICY "member_permission_gate_repair_estimates_insert" ON "public"."repair_estimates" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (private.has_org_permission(organization_id, 'service'::text));
DROP POLICY IF EXISTS "member_permission_gate_repair_estimates_select" ON "public"."repair_estimates";
CREATE POLICY "member_permission_gate_repair_estimates_select" ON "public"."repair_estimates" AS RESTRICTIVE FOR SELECT TO "authenticated" USING ((private.has_org_permission(organization_id, 'service'::text) OR private.is_customer_portal_customer(organization_id, customer_id)));
DROP POLICY IF EXISTS "member_permission_gate_repair_estimates_update" ON "public"."repair_estimates";
CREATE POLICY "member_permission_gate_repair_estimates_update" ON "public"."repair_estimates" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (private.has_org_permission(organization_id, 'service'::text)) WITH CHECK (private.has_org_permission(organization_id, 'service'::text));
DROP POLICY IF EXISTS "module_entitlement_gate_repair_estimates_delete" ON "public"."repair_estimates";
CREATE POLICY "module_entitlement_gate_repair_estimates_delete" ON "public"."repair_estimates" AS RESTRICTIVE FOR DELETE TO "authenticated" USING (private.has_org_module_access(organization_id, ARRAY['service_management'::text, 'mechanical_suite'::text, 'collision_suite'::text]));
DROP POLICY IF EXISTS "module_entitlement_gate_repair_estimates_insert" ON "public"."repair_estimates";
CREATE POLICY "module_entitlement_gate_repair_estimates_insert" ON "public"."repair_estimates" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (private.has_org_module_access(organization_id, ARRAY['service_management'::text, 'mechanical_suite'::text, 'collision_suite'::text]));
DROP POLICY IF EXISTS "module_entitlement_gate_repair_estimates_select" ON "public"."repair_estimates";
CREATE POLICY "module_entitlement_gate_repair_estimates_select" ON "public"."repair_estimates" AS RESTRICTIVE FOR SELECT TO "authenticated" USING ((private.has_org_module_access(organization_id, ARRAY['service_management'::text, 'mechanical_suite'::text, 'collision_suite'::text]) OR private.is_customer_portal_customer(organization_id, customer_id)));
DROP POLICY IF EXISTS "module_entitlement_gate_repair_estimates_update" ON "public"."repair_estimates";
CREATE POLICY "module_entitlement_gate_repair_estimates_update" ON "public"."repair_estimates" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (private.has_org_module_access(organization_id, ARRAY['service_management'::text, 'mechanical_suite'::text, 'collision_suite'::text])) WITH CHECK (private.has_org_module_access(organization_id, ARRAY['service_management'::text, 'mechanical_suite'::text, 'collision_suite'::text]));
DROP POLICY IF EXISTS "repair_estimates_combined_select" ON "public"."repair_estimates";
CREATE POLICY "repair_estimates_combined_select" ON "public"."repair_estimates" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))) OR ((customer_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = repair_estimates.organization_id) AND (a.customer_id = repair_estimates.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active))))));
DROP POLICY IF EXISTS "Branch scope delete" ON "public"."repair_orders";
CREATE POLICY "Branch scope delete" ON "public"."repair_orders" AS RESTRICTIVE FOR DELETE TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Branch scope insert" ON "public"."repair_orders";
CREATE POLICY "Branch scope insert" ON "public"."repair_orders" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Branch scope select" ON "public"."repair_orders";
CREATE POLICY "Branch scope select" ON "public"."repair_orders" AS RESTRICTIVE FOR SELECT TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))) OR (NOT (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))));
DROP POLICY IF EXISTS "Branch scope update" ON "public"."repair_orders";
CREATE POLICY "Branch scope update" ON "public"."repair_orders" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))))) WITH CHECK (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Repair department scope insert" ON "public"."repair_orders";
CREATE POLICY "Repair department scope insert" ON "public"."repair_orders" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'service'::text, 'collision'::text])))))));
DROP POLICY IF EXISTS "Repair department scope select" ON "public"."repair_orders";
CREATE POLICY "Repair department scope select" ON "public"."repair_orders" AS RESTRICTIVE FOR SELECT TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'service'::text, 'collision'::text, 'parts'::text])))))));
DROP POLICY IF EXISTS "Repair department scope update" ON "public"."repair_orders";
CREATE POLICY "Repair department scope update" ON "public"."repair_orders" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'service'::text, 'collision'::text]))))))) WITH CHECK (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'service'::text, 'collision'::text])))))));
DROP POLICY IF EXISTS "body shop roles can create repair orders" ON "public"."repair_orders";
CREATE POLICY "body shop roles can create repair orders" ON "public"."repair_orders" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text])))))));
DROP POLICY IF EXISTS "body shop roles can update repair orders" ON "public"."repair_orders";
CREATE POLICY "body shop roles can update repair orders" ON "public"."repair_orders" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text]))))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_repair_orders_delete" ON "public"."repair_orders";
CREATE POLICY "employee_branch_scope_gate_repair_orders_delete" ON "public"."repair_orders" AS RESTRICTIVE FOR DELETE TO "authenticated" USING (private.has_org_branch_access(organization_id, branch_id, NULL::text));
DROP POLICY IF EXISTS "employee_branch_scope_gate_repair_orders_insert" ON "public"."repair_orders";
CREATE POLICY "employee_branch_scope_gate_repair_orders_insert" ON "public"."repair_orders" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (private.has_org_branch_access(organization_id, branch_id, NULL::text));
DROP POLICY IF EXISTS "employee_branch_scope_gate_repair_orders_select" ON "public"."repair_orders";
CREATE POLICY "employee_branch_scope_gate_repair_orders_select" ON "public"."repair_orders" AS RESTRICTIVE FOR SELECT TO "authenticated" USING ((private.has_org_branch_access(organization_id, branch_id, NULL::text) OR private.is_customer_portal_customer(organization_id, customer_id)));
DROP POLICY IF EXISTS "employee_branch_scope_gate_repair_orders_update" ON "public"."repair_orders";
CREATE POLICY "employee_branch_scope_gate_repair_orders_update" ON "public"."repair_orders" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (private.has_org_branch_access(organization_id, branch_id, NULL::text)) WITH CHECK (private.has_org_branch_access(organization_id, branch_id, NULL::text));
DROP POLICY IF EXISTS "member_permission_gate_repair_orders_delete" ON "public"."repair_orders";
CREATE POLICY "member_permission_gate_repair_orders_delete" ON "public"."repair_orders" AS RESTRICTIVE FOR DELETE TO "authenticated" USING (private.has_org_permission(organization_id, 'service'::text));
DROP POLICY IF EXISTS "member_permission_gate_repair_orders_insert" ON "public"."repair_orders";
CREATE POLICY "member_permission_gate_repair_orders_insert" ON "public"."repair_orders" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (private.has_org_permission(organization_id, 'service'::text));
DROP POLICY IF EXISTS "member_permission_gate_repair_orders_select" ON "public"."repair_orders";
CREATE POLICY "member_permission_gate_repair_orders_select" ON "public"."repair_orders" AS RESTRICTIVE FOR SELECT TO "authenticated" USING ((private.has_org_permission(organization_id, 'service'::text) OR private.is_customer_portal_customer(organization_id, customer_id)));
DROP POLICY IF EXISTS "member_permission_gate_repair_orders_update" ON "public"."repair_orders";
CREATE POLICY "member_permission_gate_repair_orders_update" ON "public"."repair_orders" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (private.has_org_permission(organization_id, 'service'::text)) WITH CHECK (private.has_org_permission(organization_id, 'service'::text));
DROP POLICY IF EXISTS "module_entitlement_gate_repair_orders_delete" ON "public"."repair_orders";
CREATE POLICY "module_entitlement_gate_repair_orders_delete" ON "public"."repair_orders" AS RESTRICTIVE FOR DELETE TO "authenticated" USING (private.has_org_module_access(organization_id, ARRAY['service_management'::text, 'mechanical_suite'::text]));
DROP POLICY IF EXISTS "module_entitlement_gate_repair_orders_insert" ON "public"."repair_orders";
CREATE POLICY "module_entitlement_gate_repair_orders_insert" ON "public"."repair_orders" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (private.has_org_module_access(organization_id, ARRAY['service_management'::text, 'mechanical_suite'::text]));
DROP POLICY IF EXISTS "module_entitlement_gate_repair_orders_select" ON "public"."repair_orders";
CREATE POLICY "module_entitlement_gate_repair_orders_select" ON "public"."repair_orders" AS RESTRICTIVE FOR SELECT TO "authenticated" USING ((private.has_org_module_access(organization_id, ARRAY['service_management'::text, 'mechanical_suite'::text]) OR private.is_customer_portal_customer(organization_id, customer_id)));
DROP POLICY IF EXISTS "module_entitlement_gate_repair_orders_update" ON "public"."repair_orders";
CREATE POLICY "module_entitlement_gate_repair_orders_update" ON "public"."repair_orders" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (private.has_org_module_access(organization_id, ARRAY['service_management'::text, 'mechanical_suite'::text])) WITH CHECK (private.has_org_module_access(organization_id, ARRAY['service_management'::text, 'mechanical_suite'::text]));
DROP POLICY IF EXISTS "repair_orders_combined_select" ON "public"."repair_orders";
CREATE POLICY "repair_orders_combined_select" ON "public"."repair_orders" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))) OR ((customer_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = repair_orders.organization_id) AND (a.customer_id = repair_orders.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active))))));
DROP POLICY IF EXISTS "subscription catalog visible to authenticated" ON "public"."subscription_catalog";
CREATE POLICY "subscription catalog visible to authenticated" ON "public"."subscription_catalog" AS PERMISSIVE FOR SELECT TO "authenticated" USING (true);
DROP POLICY IF EXISTS "subscription_catalog_admin_delete" ON "public"."subscription_catalog";
CREATE POLICY "subscription_catalog_admin_delete" ON "public"."subscription_catalog" AS PERMISSIVE FOR DELETE TO "authenticated" USING (private.is_platform_admin());
DROP POLICY IF EXISTS "subscription_catalog_admin_insert" ON "public"."subscription_catalog";
CREATE POLICY "subscription_catalog_admin_insert" ON "public"."subscription_catalog" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (private.is_platform_admin());
DROP POLICY IF EXISTS "subscription_catalog_admin_update" ON "public"."subscription_catalog";
CREATE POLICY "subscription_catalog_admin_update" ON "public"."subscription_catalog" AS PERMISSIVE FOR UPDATE TO "authenticated" USING (private.is_platform_admin()) WITH CHECK (private.is_platform_admin());
DROP POLICY IF EXISTS "subscription_plans_admin_delete" ON "public"."subscription_plans";
CREATE POLICY "subscription_plans_admin_delete" ON "public"."subscription_plans" AS PERMISSIVE FOR DELETE TO "authenticated" USING (private.is_platform_admin());
DROP POLICY IF EXISTS "subscription_plans_admin_insert" ON "public"."subscription_plans";
CREATE POLICY "subscription_plans_admin_insert" ON "public"."subscription_plans" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (private.is_platform_admin());
DROP POLICY IF EXISTS "subscription_plans_admin_update" ON "public"."subscription_plans";
CREATE POLICY "subscription_plans_admin_update" ON "public"."subscription_plans" AS PERMISSIVE FOR UPDATE TO "authenticated" USING (private.is_platform_admin()) WITH CHECK (private.is_platform_admin());
DROP POLICY IF EXISTS "subscription_plans_combined_select" ON "public"."subscription_plans";
CREATE POLICY "subscription_plans_combined_select" ON "public"."subscription_plans" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((private.is_platform_admin() OR (is_active = true)));
DROP POLICY IF EXISTS "module_entitlement_gate_tow_company_profiles" ON "public"."tow_company_profiles";
CREATE POLICY "module_entitlement_gate_tow_company_profiles" ON "public"."tow_company_profiles" AS RESTRICTIVE FOR ALL TO "authenticated" USING (private.has_org_module_access(organization_id, ARRAY['tow_center'::text, 'tow_network'::text])) WITH CHECK (private.has_org_module_access(organization_id, ARRAY['tow_center'::text]));
DROP POLICY IF EXISTS "tow_company_profiles_combined_select" ON "public"."tow_company_profiles";
CREATE POLICY "tow_company_profiles_combined_select" ON "public"."tow_company_profiles" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_company_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))) OR ((is_network_listed = true) AND (verification_status = 'verified'::text))));
DROP POLICY IF EXISTS "tow_company_profiles_member_delete" ON "public"."tow_company_profiles";
CREATE POLICY "tow_company_profiles_member_delete" ON "public"."tow_company_profiles" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_company_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "tow_company_profiles_member_insert" ON "public"."tow_company_profiles";
CREATE POLICY "tow_company_profiles_member_insert" ON "public"."tow_company_profiles" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_company_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "tow_company_profiles_member_update" ON "public"."tow_company_profiles";
CREATE POLICY "tow_company_profiles_member_update" ON "public"."tow_company_profiles" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_company_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_company_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "members can manage own tow drivers" ON "public"."tow_drivers";
CREATE POLICY "members can manage own tow drivers" ON "public"."tow_drivers" AS PERMISSIVE FOR ALL TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_drivers.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_drivers.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "module_entitlement_gate_tow_drivers" ON "public"."tow_drivers";
CREATE POLICY "module_entitlement_gate_tow_drivers" ON "public"."tow_drivers" AS RESTRICTIVE FOR ALL TO "authenticated" USING (private.has_org_module_access(organization_id, ARRAY['tow_center'::text])) WITH CHECK (private.has_org_module_access(organization_id, ARRAY['tow_center'::text]));
DROP POLICY IF EXISTS "Branch scope delete" ON "public"."tow_jobs";
CREATE POLICY "Branch scope delete" ON "public"."tow_jobs" AS RESTRICTIVE FOR DELETE TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = tow_jobs.organization_id) AND (bm.branch_id = tow_jobs.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Branch scope insert" ON "public"."tow_jobs";
CREATE POLICY "Branch scope insert" ON "public"."tow_jobs" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = tow_jobs.organization_id) AND (bm.branch_id = tow_jobs.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Branch scope select" ON "public"."tow_jobs";
CREATE POLICY "Branch scope select" ON "public"."tow_jobs" AS RESTRICTIVE FOR SELECT TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = tow_jobs.organization_id) AND (bm.branch_id = tow_jobs.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))) OR (NOT (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_jobs.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))));
DROP POLICY IF EXISTS "Branch scope update" ON "public"."tow_jobs";
CREATE POLICY "Branch scope update" ON "public"."tow_jobs" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = tow_jobs.organization_id) AND (bm.branch_id = tow_jobs.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))))) WITH CHECK (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = tow_jobs.organization_id) AND (bm.branch_id = tow_jobs.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Tow department scope" ON "public"."tow_jobs";
CREATE POLICY "Tow department scope" ON "public"."tow_jobs" AS RESTRICTIVE FOR ALL TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = tow_jobs.organization_id) AND (bm.branch_id = tow_jobs.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'towing'::text, 'transportation'::text]))))))) WITH CHECK (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = tow_jobs.organization_id) AND (bm.branch_id = tow_jobs.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'towing'::text, 'transportation'::text])))))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_tow_jobs" ON "public"."tow_jobs";
CREATE POLICY "employee_branch_scope_gate_tow_jobs" ON "public"."tow_jobs" AS RESTRICTIVE FOR ALL TO "authenticated" USING (private.has_org_branch_access(organization_id, branch_id, NULL::text)) WITH CHECK (private.has_org_branch_access(organization_id, branch_id, NULL::text));
DROP POLICY IF EXISTS "members can manage own tow jobs" ON "public"."tow_jobs";
CREATE POLICY "members can manage own tow jobs" ON "public"."tow_jobs" AS PERMISSIVE FOR ALL TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_jobs.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_jobs.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "module_entitlement_gate_tow_jobs" ON "public"."tow_jobs";
CREATE POLICY "module_entitlement_gate_tow_jobs" ON "public"."tow_jobs" AS RESTRICTIVE FOR ALL TO "authenticated" USING (private.has_org_module_access(organization_id, ARRAY['tow_center'::text])) WITH CHECK (private.has_org_module_access(organization_id, ARRAY['tow_center'::text]));
DROP POLICY IF EXISTS "members can manage own tow trucks" ON "public"."tow_trucks";
CREATE POLICY "members can manage own tow trucks" ON "public"."tow_trucks" AS PERMISSIVE FOR ALL TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_trucks.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_trucks.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "module_entitlement_gate_tow_trucks" ON "public"."tow_trucks";
CREATE POLICY "module_entitlement_gate_tow_trucks" ON "public"."tow_trucks" AS RESTRICTIVE FOR ALL TO "authenticated" USING (private.has_org_module_access(organization_id, ARRAY['tow_center'::text])) WITH CHECK (private.has_org_module_access(organization_id, ARRAY['tow_center'::text]));
DROP POLICY IF EXISTS "Users mark their own workspace notifications read" ON "public"."user_notifications";
CREATE POLICY "Users mark their own workspace notifications read" ON "public"."user_notifications" AS PERMISSIVE FOR UPDATE TO "authenticated" USING (((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = user_notifications.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))) WITH CHECK (((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = user_notifications.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Users view their own workspace notifications" ON "public"."user_notifications";
CREATE POLICY "Users view their own workspace notifications" ON "public"."user_notifications" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = user_notifications.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Users can insert their own preferences" ON "public"."user_preferences";
CREATE POLICY "Users can insert their own preferences" ON "public"."user_preferences" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK ((( SELECT auth.uid() AS uid) = user_id));
DROP POLICY IF EXISTS "Users can read their own preferences" ON "public"."user_preferences";
CREATE POLICY "Users can read their own preferences" ON "public"."user_preferences" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id));
DROP POLICY IF EXISTS "Users can update their own preferences" ON "public"."user_preferences";
CREATE POLICY "Users can update their own preferences" ON "public"."user_preferences" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id));
DROP POLICY IF EXISTS "Organization members view vehicle appraisals" ON "public"."vehicle_appraisals";
CREATE POLICY "Organization members view vehicle appraisals" ON "public"."vehicle_appraisals" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_appraisals.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "Owners and admins create vehicle appraisals" ON "public"."vehicle_appraisals";
CREATE POLICY "Owners and admins create vehicle appraisals" ON "public"."vehicle_appraisals" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_appraisals.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "employee_branch_scope_vehicle_parent_vehicle_appraisals" ON "public"."vehicle_appraisals";
CREATE POLICY "employee_branch_scope_vehicle_parent_vehicle_appraisals" ON "public"."vehicle_appraisals" AS RESTRICTIVE FOR ALL TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_appraisals.vehicle_id) AND (v.organization_id = vehicle_appraisals.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_appraisals.vehicle_id) AND (v.organization_id = vehicle_appraisals.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text)))));
DROP POLICY IF EXISTS "vehicle_appraisals_release_guard" ON "public"."vehicle_appraisals";
CREATE POLICY "vehicle_appraisals_release_guard" ON "public"."vehicle_appraisals" AS RESTRICTIVE FOR ALL TO "authenticated" USING ((private.has_org_permission(organization_id, 'sales'::text) AND (EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_appraisals.vehicle_id) AND (v.organization_id = vehicle_appraisals.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, 'sales'::text)))))) WITH CHECK ((private.has_org_permission(organization_id, 'sales'::text) AND (EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_appraisals.vehicle_id) AND (v.organization_id = vehicle_appraisals.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, 'sales'::text))))));
DROP POLICY IF EXISTS "Organization members view vehicle deal records" ON "public"."vehicle_deal_records";
CREATE POLICY "Organization members view vehicle deal records" ON "public"."vehicle_deal_records" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_deal_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "Owners and admins create vehicle deal records" ON "public"."vehicle_deal_records";
CREATE POLICY "Owners and admins create vehicle deal records" ON "public"."vehicle_deal_records" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (updated_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_deal_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "Owners and admins update vehicle deal records" ON "public"."vehicle_deal_records";
CREATE POLICY "Owners and admins update vehicle deal records" ON "public"."vehicle_deal_records" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_deal_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) WITH CHECK (((updated_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_deal_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));
DROP POLICY IF EXISTS "employee_branch_scope_vehicle_parent_vehicle_deal_records" ON "public"."vehicle_deal_records";
CREATE POLICY "employee_branch_scope_vehicle_parent_vehicle_deal_records" ON "public"."vehicle_deal_records" AS RESTRICTIVE FOR ALL TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_deal_records.vehicle_id) AND (v.organization_id = vehicle_deal_records.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_deal_records.vehicle_id) AND (v.organization_id = vehicle_deal_records.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text)))));
DROP POLICY IF EXISTS "vehicle_deal_records_release_guard" ON "public"."vehicle_deal_records";
CREATE POLICY "vehicle_deal_records_release_guard" ON "public"."vehicle_deal_records" AS RESTRICTIVE FOR ALL TO "authenticated" USING ((private.has_org_permission(organization_id, 'sales'::text) AND (EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_deal_records.vehicle_id) AND (v.organization_id = vehicle_deal_records.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, 'sales'::text)))))) WITH CHECK ((private.has_org_permission(organization_id, 'sales'::text) AND (EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_deal_records.vehicle_id) AND (v.organization_id = vehicle_deal_records.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, 'sales'::text))))));
DROP POLICY IF EXISTS "Organization members add inspection photos" ON "public"."vehicle_inspection_photos";
CREATE POLICY "Organization members add inspection photos" ON "public"."vehicle_inspection_photos" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM (organization_memberships m
     JOIN vehicle_inspections i ON ((i.organization_id = m.organization_id)))
  WHERE ((m.organization_id = vehicle_inspection_photos.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (i.id = vehicle_inspection_photos.inspection_id) AND (i.vehicle_id = vehicle_inspection_photos.vehicle_id) AND (i.status = 'draft'::text))))));
DROP POLICY IF EXISTS "Organization members view inspection photos" ON "public"."vehicle_inspection_photos";
CREATE POLICY "Organization members view inspection photos" ON "public"."vehicle_inspection_photos" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_inspection_photos.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_vehicle_inspection_photos" ON "public"."vehicle_inspection_photos";
CREATE POLICY "employee_branch_scope_gate_vehicle_inspection_photos" ON "public"."vehicle_inspection_photos" AS RESTRICTIVE FOR ALL TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_inspection_photos.vehicle_id) AND (v.organization_id = vehicle_inspection_photos.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_inspection_photos.vehicle_id) AND (v.organization_id = vehicle_inspection_photos.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text)))));
DROP POLICY IF EXISTS "employee_branch_scope_vehicle_parent_vehicle_inspection_photos" ON "public"."vehicle_inspection_photos";
CREATE POLICY "employee_branch_scope_vehicle_parent_vehicle_inspection_photos" ON "public"."vehicle_inspection_photos" AS RESTRICTIVE FOR ALL TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_inspection_photos.vehicle_id) AND (v.organization_id = vehicle_inspection_photos.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_inspection_photos.vehicle_id) AND (v.organization_id = vehicle_inspection_photos.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text)))));
DROP POLICY IF EXISTS "Organization members create vehicle inspections" ON "public"."vehicle_inspections";
CREATE POLICY "Organization members create vehicle inspections" ON "public"."vehicle_inspections" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_inspections.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Organization members update vehicle inspections" ON "public"."vehicle_inspections";
CREATE POLICY "Organization members update vehicle inspections" ON "public"."vehicle_inspections" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_inspections.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_inspections.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "Organization members view vehicle inspections" ON "public"."vehicle_inspections";
CREATE POLICY "Organization members view vehicle inspections" ON "public"."vehicle_inspections" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_inspections.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "Organization members add vehicle lifecycle events" ON "public"."vehicle_lifecycle_events";
CREATE POLICY "Organization members add vehicle lifecycle events" ON "public"."vehicle_lifecycle_events" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_lifecycle_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Organization members view vehicle lifecycle" ON "public"."vehicle_lifecycle_events";
CREATE POLICY "Organization members view vehicle lifecycle" ON "public"."vehicle_lifecycle_events" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_lifecycle_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "Owners and admins delete vehicle lifecycle events" ON "public"."vehicle_lifecycle_events";
CREATE POLICY "Owners and admins delete vehicle lifecycle events" ON "public"."vehicle_lifecycle_events" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_lifecycle_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_vehicle_lifecycle_events" ON "public"."vehicle_lifecycle_events";
CREATE POLICY "employee_branch_scope_gate_vehicle_lifecycle_events" ON "public"."vehicle_lifecycle_events" AS RESTRICTIVE FOR ALL TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_lifecycle_events.vehicle_id) AND (v.organization_id = vehicle_lifecycle_events.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_lifecycle_events.vehicle_id) AND (v.organization_id = vehicle_lifecycle_events.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text)))));
DROP POLICY IF EXISTS "employee_branch_scope_vehicle_parent_vehicle_lifecycle_events" ON "public"."vehicle_lifecycle_events";
CREATE POLICY "employee_branch_scope_vehicle_parent_vehicle_lifecycle_events" ON "public"."vehicle_lifecycle_events" AS RESTRICTIVE FOR ALL TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_lifecycle_events.vehicle_id) AND (v.organization_id = vehicle_lifecycle_events.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_lifecycle_events.vehicle_id) AND (v.organization_id = vehicle_lifecycle_events.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text)))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_vehicle_maintenance" ON "public"."vehicle_maintenance";
CREATE POLICY "employee_branch_scope_gate_vehicle_maintenance" ON "public"."vehicle_maintenance" AS RESTRICTIVE FOR ALL TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_maintenance.vehicle_id) AND (v.organization_id = vehicle_maintenance.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_maintenance.vehicle_id) AND (v.organization_id = vehicle_maintenance.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text)))));
DROP POLICY IF EXISTS "employee_branch_scope_vehicle_parent_vehicle_maintenance" ON "public"."vehicle_maintenance";
CREATE POLICY "employee_branch_scope_vehicle_parent_vehicle_maintenance" ON "public"."vehicle_maintenance" AS RESTRICTIVE FOR ALL TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_maintenance.vehicle_id) AND (v.organization_id = vehicle_maintenance.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_maintenance.vehicle_id) AND (v.organization_id = vehicle_maintenance.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text)))));
DROP POLICY IF EXISTS "owners and admins can delete maintenance" ON "public"."vehicle_maintenance";
CREATE POLICY "owners and admins can delete maintenance" ON "public"."vehicle_maintenance" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_maintenance.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "vehicle service roles can create maintenance" ON "public"."vehicle_maintenance";
CREATE POLICY "vehicle service roles can create maintenance" ON "public"."vehicle_maintenance" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_maintenance.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'fleet'::text, 'body_shop'::text, 'technician'::text])))))));
DROP POLICY IF EXISTS "vehicle service roles can update maintenance" ON "public"."vehicle_maintenance";
CREATE POLICY "vehicle service roles can update maintenance" ON "public"."vehicle_maintenance" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_maintenance.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'fleet'::text, 'body_shop'::text, 'technician'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_maintenance.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'fleet'::text, 'body_shop'::text, 'technician'::text]))))));
DROP POLICY IF EXISTS "vehicle service roles can view maintenance" ON "public"."vehicle_maintenance";
CREATE POLICY "vehicle service roles can view maintenance" ON "public"."vehicle_maintenance" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_maintenance.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "Authorized vehicle staff add ownership events" ON "public"."vehicle_ownership_events";
CREATE POLICY "Authorized vehicle staff add ownership events" ON "public"."vehicle_ownership_events" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_ownership_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text])))))));
DROP POLICY IF EXISTS "Authorized vehicle staff update ownership events" ON "public"."vehicle_ownership_events";
CREATE POLICY "Authorized vehicle staff update ownership events" ON "public"."vehicle_ownership_events" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_ownership_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_ownership_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text]))))));
DROP POLICY IF EXISTS "Organization members view vehicle ownership history" ON "public"."vehicle_ownership_events";
CREATE POLICY "Organization members view vehicle ownership history" ON "public"."vehicle_ownership_events" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_ownership_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "Owners and admins delete ownership events" ON "public"."vehicle_ownership_events";
CREATE POLICY "Owners and admins delete ownership events" ON "public"."vehicle_ownership_events" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_ownership_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_vehicle_ownership_events" ON "public"."vehicle_ownership_events";
CREATE POLICY "employee_branch_scope_gate_vehicle_ownership_events" ON "public"."vehicle_ownership_events" AS RESTRICTIVE FOR ALL TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_ownership_events.vehicle_id) AND (v.organization_id = vehicle_ownership_events.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_ownership_events.vehicle_id) AND (v.organization_id = vehicle_ownership_events.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text)))));
DROP POLICY IF EXISTS "employee_branch_scope_vehicle_parent_vehicle_ownership_events" ON "public"."vehicle_ownership_events";
CREATE POLICY "employee_branch_scope_vehicle_parent_vehicle_ownership_events" ON "public"."vehicle_ownership_events" AS RESTRICTIVE FOR ALL TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_ownership_events.vehicle_id) AND (v.organization_id = vehicle_ownership_events.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_ownership_events.vehicle_id) AND (v.organization_id = vehicle_ownership_events.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text)))));
DROP POLICY IF EXISTS "Authorized vehicle staff add recall records" ON "public"."vehicle_recall_records";
CREATE POLICY "Authorized vehicle staff add recall records" ON "public"."vehicle_recall_records" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_recall_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text])))))));
DROP POLICY IF EXISTS "Authorized vehicle staff update recall records" ON "public"."vehicle_recall_records";
CREATE POLICY "Authorized vehicle staff update recall records" ON "public"."vehicle_recall_records" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_recall_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_recall_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text]))))));
DROP POLICY IF EXISTS "Organization members view vehicle recalls" ON "public"."vehicle_recall_records";
CREATE POLICY "Organization members view vehicle recalls" ON "public"."vehicle_recall_records" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_recall_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "Owners and admins delete recall records" ON "public"."vehicle_recall_records";
CREATE POLICY "Owners and admins delete recall records" ON "public"."vehicle_recall_records" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_recall_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "employee_branch_scope_vehicle_parent_vehicle_recall_records" ON "public"."vehicle_recall_records";
CREATE POLICY "employee_branch_scope_vehicle_parent_vehicle_recall_records" ON "public"."vehicle_recall_records" AS RESTRICTIVE FOR ALL TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_recall_records.vehicle_id) AND (v.organization_id = vehicle_recall_records.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_recall_records.vehicle_id) AND (v.organization_id = vehicle_recall_records.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text)))));
DROP POLICY IF EXISTS "Owners and admins delete vehicle report imports" ON "public"."vehicle_reports";
CREATE POLICY "Owners and admins delete vehicle report imports" ON "public"."vehicle_reports" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_reports.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "Owners and admins update vehicle report imports" ON "public"."vehicle_reports";
CREATE POLICY "Owners and admins update vehicle report imports" ON "public"."vehicle_reports" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_reports.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_reports.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text]))))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_vehicle_reports" ON "public"."vehicle_reports";
CREATE POLICY "employee_branch_scope_gate_vehicle_reports" ON "public"."vehicle_reports" AS RESTRICTIVE FOR ALL TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_reports.vehicle_id) AND (v.organization_id = vehicle_reports.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_reports.vehicle_id) AND (v.organization_id = vehicle_reports.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text)))));
DROP POLICY IF EXISTS "employee_branch_scope_vehicle_parent_vehicle_reports" ON "public"."vehicle_reports";
CREATE POLICY "employee_branch_scope_vehicle_parent_vehicle_reports" ON "public"."vehicle_reports" AS RESTRICTIVE FOR ALL TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_reports.vehicle_id) AND (v.organization_id = vehicle_reports.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_reports.vehicle_id) AND (v.organization_id = vehicle_reports.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text)))));
DROP POLICY IF EXISTS "members can request vehicle reports" ON "public"."vehicle_reports";
CREATE POLICY "members can request vehicle reports" ON "public"."vehicle_reports" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((requested_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_reports.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "members can view vehicle reports" ON "public"."vehicle_reports";
CREATE POLICY "members can view vehicle reports" ON "public"."vehicle_reports" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_reports.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "vehicle_reports_release_guard" ON "public"."vehicle_reports";
CREATE POLICY "vehicle_reports_release_guard" ON "public"."vehicle_reports" AS RESTRICTIVE FOR ALL TO "authenticated" USING ((private.has_org_permission(organization_id, 'vehicles'::text) AND (EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_reports.vehicle_id) AND (v.organization_id = vehicle_reports.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text)))))) WITH CHECK ((private.has_org_permission(organization_id, 'vehicles'::text) AND (EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_reports.vehicle_id) AND (v.organization_id = vehicle_reports.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text))))));
DROP POLICY IF EXISTS "Authorized vehicle staff add reminders" ON "public"."vehicle_service_reminders";
CREATE POLICY "Authorized vehicle staff add reminders" ON "public"."vehicle_service_reminders" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_service_reminders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text])))))));
DROP POLICY IF EXISTS "Authorized vehicle staff update reminders" ON "public"."vehicle_service_reminders";
CREATE POLICY "Authorized vehicle staff update reminders" ON "public"."vehicle_service_reminders" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_service_reminders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_service_reminders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text]))))));
DROP POLICY IF EXISTS "Organization members view vehicle reminders" ON "public"."vehicle_service_reminders";
CREATE POLICY "Organization members view vehicle reminders" ON "public"."vehicle_service_reminders" AS PERMISSIVE FOR SELECT TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_service_reminders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));
DROP POLICY IF EXISTS "Owners and admins delete reminders" ON "public"."vehicle_service_reminders";
CREATE POLICY "Owners and admins delete reminders" ON "public"."vehicle_service_reminders" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_service_reminders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "employee_branch_scope_vehicle_parent_vehicle_service_reminders" ON "public"."vehicle_service_reminders";
CREATE POLICY "employee_branch_scope_vehicle_parent_vehicle_service_reminders" ON "public"."vehicle_service_reminders" AS RESTRICTIVE FOR ALL TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_service_reminders.vehicle_id) AND (v.organization_id = vehicle_service_reminders.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = vehicle_service_reminders.vehicle_id) AND (v.organization_id = vehicle_service_reminders.organization_id) AND private.has_org_branch_access(v.organization_id, v.branch_id, NULL::text)))));
DROP POLICY IF EXISTS "Branch scope delete" ON "public"."vehicles";
CREATE POLICY "Branch scope delete" ON "public"."vehicles" AS RESTRICTIVE FOR DELETE TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = vehicles.organization_id) AND (bm.branch_id = vehicles.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Branch scope insert" ON "public"."vehicles";
CREATE POLICY "Branch scope insert" ON "public"."vehicles" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = vehicles.organization_id) AND (bm.branch_id = vehicles.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "Branch scope select" ON "public"."vehicles";
CREATE POLICY "Branch scope select" ON "public"."vehicles" AS RESTRICTIVE FOR SELECT TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = vehicles.organization_id) AND (bm.branch_id = vehicles.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))) OR (NOT (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))));
DROP POLICY IF EXISTS "Branch scope update" ON "public"."vehicles";
CREATE POLICY "Branch scope update" ON "public"."vehicles" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = vehicles.organization_id) AND (bm.branch_id = vehicles.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))))) WITH CHECK (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = vehicles.organization_id) AND (bm.branch_id = vehicles.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));
DROP POLICY IF EXISTS "authorized organization roles can add vehicles" ON "public"."vehicles";
CREATE POLICY "authorized organization roles can add vehicles" ON "public"."vehicles" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text])))))));
DROP POLICY IF EXISTS "authorized organization roles can delete vehicles" ON "public"."vehicles";
CREATE POLICY "authorized organization roles can delete vehicles" ON "public"."vehicles" AS PERMISSIVE FOR DELETE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));
DROP POLICY IF EXISTS "authorized organization roles can update vehicles" ON "public"."vehicles";
CREATE POLICY "authorized organization roles can update vehicles" ON "public"."vehicles" AS PERMISSIVE FOR UPDATE TO "authenticated" USING ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text])))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text]))))));
DROP POLICY IF EXISTS "employee_branch_scope_gate_vehicles_delete" ON "public"."vehicles";
CREATE POLICY "employee_branch_scope_gate_vehicles_delete" ON "public"."vehicles" AS RESTRICTIVE FOR DELETE TO "authenticated" USING (private.has_org_branch_access(organization_id, branch_id, NULL::text));
DROP POLICY IF EXISTS "employee_branch_scope_gate_vehicles_insert" ON "public"."vehicles";
CREATE POLICY "employee_branch_scope_gate_vehicles_insert" ON "public"."vehicles" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (private.has_org_branch_access(organization_id, branch_id, NULL::text));
DROP POLICY IF EXISTS "employee_branch_scope_gate_vehicles_select" ON "public"."vehicles";
CREATE POLICY "employee_branch_scope_gate_vehicles_select" ON "public"."vehicles" AS RESTRICTIVE FOR SELECT TO "authenticated" USING ((private.has_org_branch_access(organization_id, branch_id, NULL::text) OR private.is_customer_portal_customer(organization_id, customer_id)));
DROP POLICY IF EXISTS "employee_branch_scope_gate_vehicles_update" ON "public"."vehicles";
CREATE POLICY "employee_branch_scope_gate_vehicles_update" ON "public"."vehicles" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (private.has_org_branch_access(organization_id, branch_id, NULL::text)) WITH CHECK (private.has_org_branch_access(organization_id, branch_id, NULL::text));
DROP POLICY IF EXISTS "member_permission_gate_vehicles_delete" ON "public"."vehicles";
CREATE POLICY "member_permission_gate_vehicles_delete" ON "public"."vehicles" AS RESTRICTIVE FOR DELETE TO "authenticated" USING (private.has_org_permission(organization_id, 'vehicles'::text));
DROP POLICY IF EXISTS "member_permission_gate_vehicles_insert" ON "public"."vehicles";
CREATE POLICY "member_permission_gate_vehicles_insert" ON "public"."vehicles" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (private.has_org_permission(organization_id, 'vehicles'::text));
DROP POLICY IF EXISTS "member_permission_gate_vehicles_select" ON "public"."vehicles";
CREATE POLICY "member_permission_gate_vehicles_select" ON "public"."vehicles" AS RESTRICTIVE FOR SELECT TO "authenticated" USING ((private.has_org_permission(organization_id, 'vehicles'::text) OR private.is_customer_portal_customer(organization_id, customer_id)));
DROP POLICY IF EXISTS "member_permission_gate_vehicles_update" ON "public"."vehicles";
CREATE POLICY "member_permission_gate_vehicles_update" ON "public"."vehicles" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING (private.has_org_permission(organization_id, 'vehicles'::text)) WITH CHECK (private.has_org_permission(organization_id, 'vehicles'::text));
DROP POLICY IF EXISTS "vehicles_combined_select" ON "public"."vehicles";
CREATE POLICY "vehicles_combined_select" ON "public"."vehicles" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))) OR ((customer_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = vehicles.organization_id) AND (a.customer_id = vehicles.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active))))));
DROP POLICY IF EXISTS "vehicles_release_delete_guard" ON "public"."vehicles";
CREATE POLICY "vehicles_release_delete_guard" ON "public"."vehicles" AS RESTRICTIVE FOR DELETE TO "authenticated" USING ((private.has_org_permission(organization_id, 'vehicles'::text) AND private.has_org_branch_access(organization_id, branch_id, NULL::text)));
DROP POLICY IF EXISTS "vehicles_release_insert_guard" ON "public"."vehicles";
CREATE POLICY "vehicles_release_insert_guard" ON "public"."vehicles" AS RESTRICTIVE FOR INSERT TO "authenticated" WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) AND private.has_org_permission(organization_id, 'vehicles'::text) AND private.has_org_branch_access(organization_id, branch_id, NULL::text)));
DROP POLICY IF EXISTS "vehicles_release_select_guard" ON "public"."vehicles";
CREATE POLICY "vehicles_release_select_guard" ON "public"."vehicles" AS RESTRICTIVE FOR SELECT TO "authenticated" USING (((private.has_org_permission(organization_id, 'vehicles'::text) AND private.has_org_branch_access(organization_id, branch_id, NULL::text)) OR ((customer_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = vehicles.organization_id) AND (a.customer_id = vehicles.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active))))));
DROP POLICY IF EXISTS "vehicles_release_update_guard" ON "public"."vehicles";
CREATE POLICY "vehicles_release_update_guard" ON "public"."vehicles" AS RESTRICTIVE FOR UPDATE TO "authenticated" USING ((private.has_org_permission(organization_id, 'vehicles'::text) AND private.has_org_branch_access(organization_id, branch_id, NULL::text))) WITH CHECK ((private.has_org_permission(organization_id, 'vehicles'::text) AND private.has_org_branch_access(organization_id, branch_id, NULL::text)));
DROP POLICY IF EXISTS "Organization members upload vehicle inspection media" ON "storage"."objects";
CREATE POLICY "Organization members upload vehicle inspection media" ON "storage"."objects" AS PERMISSIVE FOR INSERT TO "authenticated" WITH CHECK (((bucket_id = 'vehicle-inspection-media'::text) AND
CASE
    WHEN (((storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'::text) AND ((storage.foldername(name))[2] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'::text) AND ((storage.foldername(name))[3] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'::text)) THEN (EXISTS ( SELECT 1
       FROM (vehicle_inspections i
         JOIN organization_memberships m ON ((m.organization_id = i.organization_id)))
      WHERE ((i.organization_id = ((storage.foldername(objects.name))[1])::uuid) AND (i.vehicle_id = ((storage.foldername(objects.name))[2])::uuid) AND (i.id = ((storage.foldername(objects.name))[3])::uuid) AND (i.status = 'draft'::text) AND (m.user_id = ( SELECT auth.uid() AS uid)))))
    ELSE false
END));
DROP POLICY IF EXISTS "Organization members view vehicle inspection media" ON "storage"."objects";
CREATE POLICY "Organization members view vehicle inspection media" ON "storage"."objects" AS PERMISSIVE FOR SELECT TO "authenticated" USING (((bucket_id = 'vehicle-inspection-media'::text) AND
CASE
    WHEN (((storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'::text) AND ((storage.foldername(name))[2] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'::text) AND ((storage.foldername(name))[3] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'::text)) THEN (EXISTS ( SELECT 1
       FROM (vehicle_inspections i
         JOIN organization_memberships m ON ((m.organization_id = i.organization_id)))
      WHERE ((i.organization_id = ((storage.foldername(objects.name))[1])::uuid) AND (i.vehicle_id = ((storage.foldername(objects.name))[2])::uuid) AND (i.id = ((storage.foldername(objects.name))[3])::uuid) AND (m.user_id = ( SELECT auth.uid() AS uid)))))
    ELSE false
END));
CREATE TRIGGER ar_ap_adjustment_reversal_limit BEFORE INSERT OR UPDATE ON ar_ap_adjustments FOR EACH ROW EXECUTE FUNCTION private.guard_applied_reversal_total();
ALTER TABLE public."ar_ap_adjustments" ENABLE TRIGGER "ar_ap_adjustment_reversal_limit";
CREATE TRIGGER ar_ap_applied_adjustments_immutable BEFORE DELETE OR UPDATE ON ar_ap_adjustments FOR EACH ROW EXECUTE FUNCTION private.prevent_applied_adjustment_mutation();
ALTER TABLE public."ar_ap_adjustments" ENABLE TRIGGER "ar_ap_applied_adjustments_immutable";
CREATE TRIGGER trg_guard_adjustment_posting BEFORE INSERT OR UPDATE ON ar_ap_adjustments FOR EACH ROW EXECUTE FUNCTION guard_collections_client_transitions();
ALTER TABLE public."ar_ap_adjustments" ENABLE TRIGGER "trg_guard_adjustment_posting";
CREATE TRIGGER ar_ap_documents_validate BEFORE INSERT OR UPDATE ON ar_ap_documents FOR EACH ROW EXECUTE FUNCTION validate_ar_ap_document();
ALTER TABLE public."ar_ap_documents" ENABLE TRIGGER "ar_ap_documents_validate";
CREATE TRIGGER trg_guard_payment_link_status BEFORE INSERT OR UPDATE ON ar_ap_payment_links FOR EACH ROW EXECUTE FUNCTION guard_collections_client_transitions();
ALTER TABLE public."ar_ap_payment_links" ENABLE TRIGGER "trg_guard_payment_link_status";
CREATE TRIGGER ar_ap_payment_adjusted_balance AFTER INSERT ON ar_ap_payments FOR EACH ROW EXECUTE FUNCTION private.validate_adjusted_payment_balance();
ALTER TABLE public."ar_ap_payments" ENABLE TRIGGER "ar_ap_payment_adjusted_balance";
CREATE TRIGGER ar_ap_payment_post_to_ledger AFTER INSERT ON ar_ap_payments FOR EACH ROW EXECUTE FUNCTION post_ar_ap_payment_to_ledger();
ALTER TABLE public."ar_ap_payments" ENABLE TRIGGER "ar_ap_payment_post_to_ledger";
CREATE TRIGGER ar_ap_payments_immutable BEFORE DELETE OR UPDATE ON ar_ap_payments FOR EACH ROW EXECUTE FUNCTION prevent_ar_ap_payment_mutation();
ALTER TABLE public."ar_ap_payments" ENABLE TRIGGER "ar_ap_payments_immutable";
CREATE TRIGGER trg_guard_reminder_delivery_status BEFORE INSERT OR UPDATE ON ar_ap_reminder_events FOR EACH ROW EXECUTE FUNCTION guard_collections_client_transitions();
ALTER TABLE public."ar_ap_reminder_events" ENABLE TRIGGER "trg_guard_reminder_delivery_status";
CREATE TRIGGER trg_guard_vendor_approval_transitions BEFORE INSERT OR UPDATE ON ar_ap_vendor_approvals FOR EACH ROW EXECUTE FUNCTION guard_collections_client_transitions();
ALTER TABLE public."ar_ap_vendor_approvals" ENABLE TRIGGER "trg_guard_vendor_approval_transitions";
CREATE TRIGGER activity_collision_estimate_created AFTER INSERT ON collision_estimates FOR EACH ROW EXECUTE FUNCTION private.record_activity_event('collision');
ALTER TABLE public."collision_estimates" ENABLE TRIGGER "activity_collision_estimate_created";
CREATE TRIGGER collision_estimate_lifecycle_sync AFTER INSERT OR UPDATE OF status ON collision_estimates FOR EACH ROW EXECUTE FUNCTION private.sync_vehicle_estimate_lifecycle_event();
ALTER TABLE public."collision_estimates" ENABLE TRIGGER "collision_estimate_lifecycle_sync";
CREATE TRIGGER trg_apply_customer_estimate_approval BEFORE UPDATE OF status ON customer_portal_actions FOR EACH ROW EXECUTE FUNCTION private.apply_customer_estimate_approval();
ALTER TABLE public."customer_portal_actions" ENABLE TRIGGER "trg_apply_customer_estimate_approval";
CREATE TRIGGER trg_guard_customer_portal_action_insert BEFORE INSERT ON customer_portal_actions FOR EACH ROW EXECUTE FUNCTION private.guard_customer_portal_action_insert();
ALTER TABLE public."customer_portal_actions" ENABLE TRIGGER "trg_guard_customer_portal_action_insert";
CREATE TRIGGER activity_customer_created AFTER INSERT ON customers FOR EACH ROW EXECUTE FUNCTION private.record_activity_event('crm');
ALTER TABLE public."customers" ENABLE TRIGGER "activity_customer_created";
CREATE TRIGGER employee_time_breaks_audit AFTER INSERT OR UPDATE ON employee_time_breaks FOR EACH ROW EXECUTE FUNCTION private.audit_employee_time_change();
ALTER TABLE public."employee_time_breaks" ENABLE TRIGGER "employee_time_breaks_audit";
CREATE TRIGGER employee_time_breaks_enforce BEFORE UPDATE ON employee_time_breaks FOR EACH ROW EXECUTE FUNCTION private.enforce_employee_time_changes();
ALTER TABLE public."employee_time_breaks" ENABLE TRIGGER "employee_time_breaks_enforce";
CREATE TRIGGER employee_time_entries_audit AFTER INSERT OR UPDATE ON employee_time_entries FOR EACH ROW EXECUTE FUNCTION private.audit_employee_time_change();
ALTER TABLE public."employee_time_entries" ENABLE TRIGGER "employee_time_entries_audit";
CREATE TRIGGER employee_time_entries_enforce BEFORE UPDATE ON employee_time_entries FOR EACH ROW EXECUTE FUNCTION private.enforce_employee_time_changes();
ALTER TABLE public."employee_time_entries" ENABLE TRIGGER "employee_time_entries_enforce";
CREATE TRIGGER financial_transaction_vehicle_lifecycle_sync AFTER INSERT ON financial_transactions FOR EACH ROW EXECUTE FUNCTION private.sync_vehicle_financial_transaction_lifecycle_event();
ALTER TABLE public."financial_transactions" ENABLE TRIGGER "financial_transaction_vehicle_lifecycle_sync";
CREATE TRIGGER financial_transactions_guard_update BEFORE UPDATE ON financial_transactions FOR EACH ROW EXECUTE FUNCTION guard_financial_transaction_update();
ALTER TABLE public."financial_transactions" ENABLE TRIGGER "financial_transactions_guard_update";
CREATE TRIGGER financial_transactions_validate_links BEFORE INSERT OR UPDATE OF organization_id, vehicle_id, repair_order_id, rental_contract_id, tow_job_id ON financial_transactions FOR EACH ROW EXECUTE FUNCTION validate_financial_transaction_links();
ALTER TABLE public."financial_transactions" ENABLE TRIGGER "financial_transactions_validate_links";
CREATE TRIGGER organization_owner_starts_first_trial AFTER INSERT ON organization_memberships FOR EACH ROW EXECUTE FUNCTION start_first_workspace_trial();
ALTER TABLE public."organization_memberships" ENABLE TRIGGER "organization_owner_starts_first_trial";
CREATE TRIGGER organizations_guard_founding_owner_flag BEFORE INSERT OR UPDATE OF is_founding_owner ON organizations FOR EACH ROW EXECUTE FUNCTION guard_founding_owner_flag();
ALTER TABLE public."organizations" ENABLE TRIGGER "organizations_guard_founding_owner_flag";
CREATE TRIGGER organizations_set_updated_at BEFORE UPDATE ON organizations FOR EACH ROW EXECUTE FUNCTION set_updated_at();
ALTER TABLE public."organizations" ENABLE TRIGGER "organizations_set_updated_at";
CREATE TRIGGER parts_inventory_on_hand_guard BEFORE UPDATE ON parts_inventory FOR EACH ROW EXECUTE FUNCTION private.enforce_parts_inventory_on_hand_change();
ALTER TABLE public."parts_inventory" ENABLE TRIGGER "parts_inventory_on_hand_guard";
CREATE TRIGGER parts_inventory_movement_cost_guard BEFORE INSERT ON parts_inventory_movements FOR EACH ROW EXECUTE FUNCTION private.fill_parts_inventory_movement_cost();
ALTER TABLE public."parts_inventory_movements" ENABLE TRIGGER "parts_inventory_movement_cost_guard";
CREATE TRIGGER trg_apply_po_receipt_to_inventory AFTER UPDATE OF received_quantity ON purchase_order_lines FOR EACH ROW EXECUTE FUNCTION apply_po_receipt_to_inventory();
ALTER TABLE public."purchase_order_lines" ENABLE TRIGGER "trg_apply_po_receipt_to_inventory";
CREATE TRIGGER activity_rental_contract_created AFTER INSERT ON rental_contracts FOR EACH ROW EXECUTE FUNCTION private.record_activity_event('rental');
ALTER TABLE public."rental_contracts" ENABLE TRIGGER "activity_rental_contract_created";
CREATE TRIGGER rental_contract_lifecycle_sync AFTER INSERT OR UPDATE OF status ON rental_contracts FOR EACH ROW EXECUTE FUNCTION private.sync_vehicle_lifecycle_event();
ALTER TABLE public."rental_contracts" ENABLE TRIGGER "rental_contract_lifecycle_sync";
CREATE TRIGGER rental_contracts_set_updated_at BEFORE UPDATE ON rental_contracts FOR EACH ROW EXECUTE FUNCTION set_updated_at();
ALTER TABLE public."rental_contracts" ENABLE TRIGGER "rental_contracts_set_updated_at";
CREATE TRIGGER activity_repair_estimate_created AFTER INSERT ON repair_estimates FOR EACH ROW EXECUTE FUNCTION private.record_activity_event('service');
ALTER TABLE public."repair_estimates" ENABLE TRIGGER "activity_repair_estimate_created";
CREATE TRIGGER repair_estimate_lifecycle_sync AFTER INSERT OR UPDATE OF status ON repair_estimates FOR EACH ROW EXECUTE FUNCTION private.sync_vehicle_estimate_lifecycle_event();
ALTER TABLE public."repair_estimates" ENABLE TRIGGER "repair_estimate_lifecycle_sync";
CREATE TRIGGER repair_estimates_set_updated_at BEFORE UPDATE ON repair_estimates FOR EACH ROW EXECUTE FUNCTION set_updated_at();
ALTER TABLE public."repair_estimates" ENABLE TRIGGER "repair_estimates_set_updated_at";
CREATE TRIGGER activity_repair_order_created AFTER INSERT ON repair_orders FOR EACH ROW EXECUTE FUNCTION private.record_activity_event('service');
ALTER TABLE public."repair_orders" ENABLE TRIGGER "activity_repair_order_created";
CREATE TRIGGER repair_order_lifecycle_sync AFTER INSERT OR UPDATE OF status ON repair_orders FOR EACH ROW EXECUTE FUNCTION private.sync_vehicle_lifecycle_event();
ALTER TABLE public."repair_orders" ENABLE TRIGGER "repair_order_lifecycle_sync";
CREATE TRIGGER repair_orders_set_updated_at BEFORE UPDATE ON repair_orders FOR EACH ROW EXECUTE FUNCTION set_updated_at();
ALTER TABLE public."repair_orders" ENABLE TRIGGER "repair_orders_set_updated_at";
CREATE TRIGGER activity_tow_job_created AFTER INSERT ON tow_jobs FOR EACH ROW EXECUTE FUNCTION private.record_activity_event('tow');
ALTER TABLE public."tow_jobs" ENABLE TRIGGER "activity_tow_job_created";
CREATE TRIGGER tow_job_lifecycle_sync AFTER INSERT OR UPDATE OF job_status ON tow_jobs FOR EACH ROW EXECUTE FUNCTION private.sync_vehicle_lifecycle_event();
ALTER TABLE public."tow_jobs" ENABLE TRIGGER "tow_job_lifecycle_sync";
CREATE TRIGGER vehicle_appraisal_lifecycle_sync AFTER INSERT ON vehicle_appraisals FOR EACH ROW EXECUTE FUNCTION private.sync_vehicle_appraisal_lifecycle_event();
ALTER TABLE public."vehicle_appraisals" ENABLE TRIGGER "vehicle_appraisal_lifecycle_sync";
CREATE TRIGGER vehicle_deal_record_lifecycle_sync AFTER INSERT OR UPDATE OF purchased_at, acquisition_method, sold_at, sale_channel ON vehicle_deal_records FOR EACH ROW EXECUTE FUNCTION private.sync_vehicle_deal_record_lifecycle_event();
ALTER TABLE public."vehicle_deal_records" ENABLE TRIGGER "vehicle_deal_record_lifecycle_sync";
CREATE TRIGGER vehicle_inspection_immutable_after_completion BEFORE UPDATE ON vehicle_inspections FOR EACH ROW EXECUTE FUNCTION private.guard_vehicle_inspection_update();
ALTER TABLE public."vehicle_inspections" ENABLE TRIGGER "vehicle_inspection_immutable_after_completion";
CREATE TRIGGER vehicle_inspection_lifecycle_sync AFTER INSERT OR UPDATE OF status ON vehicle_inspections FOR EACH ROW EXECUTE FUNCTION private.sync_vehicle_inspection_lifecycle_event();
ALTER TABLE public."vehicle_inspections" ENABLE TRIGGER "vehicle_inspection_lifecycle_sync";
CREATE TRIGGER vehicle_maintenance_lifecycle_sync AFTER INSERT OR UPDATE OF status ON vehicle_maintenance FOR EACH ROW EXECUTE FUNCTION private.sync_vehicle_lifecycle_event();
ALTER TABLE public."vehicle_maintenance" ENABLE TRIGGER "vehicle_maintenance_lifecycle_sync";
CREATE TRIGGER vehicle_maintenance_set_updated_at BEFORE UPDATE ON vehicle_maintenance FOR EACH ROW EXECUTE FUNCTION set_updated_at();
ALTER TABLE public."vehicle_maintenance" ENABLE TRIGGER "vehicle_maintenance_set_updated_at";
CREATE TRIGGER activity_vehicle_created AFTER INSERT ON vehicles FOR EACH ROW EXECUTE FUNCTION private.record_activity_event('dealer');
ALTER TABLE public."vehicles" ENABLE TRIGGER "activity_vehicle_created";
CREATE TRIGGER vehicle_lifecycle_sync AFTER INSERT OR UPDATE OF status ON vehicles FOR EACH ROW EXECUTE FUNCTION private.sync_vehicle_lifecycle_event();
ALTER TABLE public."vehicles" ENABLE TRIGGER "vehicle_lifecycle_sync";
CREATE TRIGGER vehicles_set_updated_at BEFORE UPDATE ON vehicles FOR EACH ROW EXECUTE FUNCTION set_updated_at();
ALTER TABLE public."vehicles" ENABLE TRIGGER "vehicles_set_updated_at";
GRANT DELETE ON TABLE public."activity_events" TO "anon";
GRANT INSERT ON TABLE public."activity_events" TO "anon";
GRANT SELECT ON TABLE public."activity_events" TO "anon";
GRANT UPDATE ON TABLE public."activity_events" TO "anon";
GRANT DELETE ON TABLE public."activity_events" TO "authenticated";
GRANT INSERT ON TABLE public."activity_events" TO "authenticated";
GRANT SELECT ON TABLE public."activity_events" TO "authenticated";
GRANT UPDATE ON TABLE public."activity_events" TO "authenticated";
GRANT DELETE ON TABLE public."activity_events" TO "service_role";
GRANT INSERT ON TABLE public."activity_events" TO "service_role";
GRANT REFERENCES ON TABLE public."activity_events" TO "service_role";
GRANT SELECT ON TABLE public."activity_events" TO "service_role";
GRANT TRIGGER ON TABLE public."activity_events" TO "service_role";
GRANT TRUNCATE ON TABLE public."activity_events" TO "service_role";
GRANT UPDATE ON TABLE public."activity_events" TO "service_role";
GRANT DELETE ON TABLE public."ai_action_approvals" TO "anon";
GRANT INSERT ON TABLE public."ai_action_approvals" TO "anon";
GRANT SELECT ON TABLE public."ai_action_approvals" TO "anon";
GRANT UPDATE ON TABLE public."ai_action_approvals" TO "anon";
GRANT DELETE ON TABLE public."ai_action_approvals" TO "authenticated";
GRANT INSERT ON TABLE public."ai_action_approvals" TO "authenticated";
GRANT SELECT ON TABLE public."ai_action_approvals" TO "authenticated";
GRANT UPDATE ON TABLE public."ai_action_approvals" TO "authenticated";
GRANT DELETE ON TABLE public."ai_action_approvals" TO "service_role";
GRANT INSERT ON TABLE public."ai_action_approvals" TO "service_role";
GRANT REFERENCES ON TABLE public."ai_action_approvals" TO "service_role";
GRANT SELECT ON TABLE public."ai_action_approvals" TO "service_role";
GRANT TRIGGER ON TABLE public."ai_action_approvals" TO "service_role";
GRANT TRUNCATE ON TABLE public."ai_action_approvals" TO "service_role";
GRANT UPDATE ON TABLE public."ai_action_approvals" TO "service_role";
GRANT DELETE ON TABLE public."ai_agent_profiles" TO "anon";
GRANT INSERT ON TABLE public."ai_agent_profiles" TO "anon";
GRANT SELECT ON TABLE public."ai_agent_profiles" TO "anon";
GRANT UPDATE ON TABLE public."ai_agent_profiles" TO "anon";
GRANT DELETE ON TABLE public."ai_agent_profiles" TO "authenticated";
GRANT INSERT ON TABLE public."ai_agent_profiles" TO "authenticated";
GRANT SELECT ON TABLE public."ai_agent_profiles" TO "authenticated";
GRANT UPDATE ON TABLE public."ai_agent_profiles" TO "authenticated";
GRANT DELETE ON TABLE public."ai_agent_profiles" TO "service_role";
GRANT INSERT ON TABLE public."ai_agent_profiles" TO "service_role";
GRANT REFERENCES ON TABLE public."ai_agent_profiles" TO "service_role";
GRANT SELECT ON TABLE public."ai_agent_profiles" TO "service_role";
GRANT TRIGGER ON TABLE public."ai_agent_profiles" TO "service_role";
GRANT TRUNCATE ON TABLE public."ai_agent_profiles" TO "service_role";
GRANT UPDATE ON TABLE public."ai_agent_profiles" TO "service_role";
GRANT INSERT ON TABLE public."ai_conversations" TO "authenticated";
GRANT SELECT ON TABLE public."ai_conversations" TO "authenticated";
GRANT DELETE ON TABLE public."ai_conversations" TO "service_role";
GRANT INSERT ON TABLE public."ai_conversations" TO "service_role";
GRANT REFERENCES ON TABLE public."ai_conversations" TO "service_role";
GRANT SELECT ON TABLE public."ai_conversations" TO "service_role";
GRANT TRIGGER ON TABLE public."ai_conversations" TO "service_role";
GRANT TRUNCATE ON TABLE public."ai_conversations" TO "service_role";
GRANT UPDATE ON TABLE public."ai_conversations" TO "service_role";
GRANT INSERT ON TABLE public."ai_messages" TO "authenticated";
GRANT SELECT ON TABLE public."ai_messages" TO "authenticated";
GRANT DELETE ON TABLE public."ai_messages" TO "service_role";
GRANT INSERT ON TABLE public."ai_messages" TO "service_role";
GRANT REFERENCES ON TABLE public."ai_messages" TO "service_role";
GRANT SELECT ON TABLE public."ai_messages" TO "service_role";
GRANT TRIGGER ON TABLE public."ai_messages" TO "service_role";
GRANT TRUNCATE ON TABLE public."ai_messages" TO "service_role";
GRANT UPDATE ON TABLE public."ai_messages" TO "service_role";
GRANT INSERT ON TABLE public."ai_usage_events" TO "authenticated";
GRANT SELECT ON TABLE public."ai_usage_events" TO "authenticated";
GRANT DELETE ON TABLE public."ai_usage_events" TO "service_role";
GRANT INSERT ON TABLE public."ai_usage_events" TO "service_role";
GRANT REFERENCES ON TABLE public."ai_usage_events" TO "service_role";
GRANT SELECT ON TABLE public."ai_usage_events" TO "service_role";
GRANT TRIGGER ON TABLE public."ai_usage_events" TO "service_role";
GRANT TRUNCATE ON TABLE public."ai_usage_events" TO "service_role";
GRANT UPDATE ON TABLE public."ai_usage_events" TO "service_role";
GRANT DELETE ON TABLE public."ar_ap_adjustments" TO "anon";
GRANT INSERT ON TABLE public."ar_ap_adjustments" TO "anon";
GRANT SELECT ON TABLE public."ar_ap_adjustments" TO "anon";
GRANT UPDATE ON TABLE public."ar_ap_adjustments" TO "anon";
GRANT INSERT ON TABLE public."ar_ap_adjustments" TO "authenticated";
GRANT SELECT ON TABLE public."ar_ap_adjustments" TO "authenticated";
GRANT UPDATE ON TABLE public."ar_ap_adjustments" TO "authenticated";
GRANT DELETE ON TABLE public."ar_ap_adjustments" TO "service_role";
GRANT INSERT ON TABLE public."ar_ap_adjustments" TO "service_role";
GRANT REFERENCES ON TABLE public."ar_ap_adjustments" TO "service_role";
GRANT SELECT ON TABLE public."ar_ap_adjustments" TO "service_role";
GRANT TRIGGER ON TABLE public."ar_ap_adjustments" TO "service_role";
GRANT TRUNCATE ON TABLE public."ar_ap_adjustments" TO "service_role";
GRANT UPDATE ON TABLE public."ar_ap_adjustments" TO "service_role";
GRANT INSERT ON TABLE public."ar_ap_documents" TO "authenticated";
GRANT SELECT ON TABLE public."ar_ap_documents" TO "authenticated";
GRANT UPDATE ON TABLE public."ar_ap_documents" TO "authenticated";
GRANT DELETE ON TABLE public."ar_ap_documents" TO "service_role";
GRANT INSERT ON TABLE public."ar_ap_documents" TO "service_role";
GRANT REFERENCES ON TABLE public."ar_ap_documents" TO "service_role";
GRANT SELECT ON TABLE public."ar_ap_documents" TO "service_role";
GRANT TRIGGER ON TABLE public."ar_ap_documents" TO "service_role";
GRANT TRUNCATE ON TABLE public."ar_ap_documents" TO "service_role";
GRANT UPDATE ON TABLE public."ar_ap_documents" TO "service_role";
GRANT DELETE ON TABLE public."ar_ap_payment_links" TO "anon";
GRANT INSERT ON TABLE public."ar_ap_payment_links" TO "anon";
GRANT SELECT ON TABLE public."ar_ap_payment_links" TO "anon";
GRANT UPDATE ON TABLE public."ar_ap_payment_links" TO "anon";
GRANT INSERT ON TABLE public."ar_ap_payment_links" TO "authenticated";
GRANT SELECT ON TABLE public."ar_ap_payment_links" TO "authenticated";
GRANT UPDATE ON TABLE public."ar_ap_payment_links" TO "authenticated";
GRANT DELETE ON TABLE public."ar_ap_payment_links" TO "service_role";
GRANT INSERT ON TABLE public."ar_ap_payment_links" TO "service_role";
GRANT REFERENCES ON TABLE public."ar_ap_payment_links" TO "service_role";
GRANT SELECT ON TABLE public."ar_ap_payment_links" TO "service_role";
GRANT TRIGGER ON TABLE public."ar_ap_payment_links" TO "service_role";
GRANT TRUNCATE ON TABLE public."ar_ap_payment_links" TO "service_role";
GRANT UPDATE ON TABLE public."ar_ap_payment_links" TO "service_role";
GRANT INSERT ON TABLE public."ar_ap_payments" TO "authenticated";
GRANT SELECT ON TABLE public."ar_ap_payments" TO "authenticated";
GRANT DELETE ON TABLE public."ar_ap_payments" TO "service_role";
GRANT INSERT ON TABLE public."ar_ap_payments" TO "service_role";
GRANT REFERENCES ON TABLE public."ar_ap_payments" TO "service_role";
GRANT SELECT ON TABLE public."ar_ap_payments" TO "service_role";
GRANT TRIGGER ON TABLE public."ar_ap_payments" TO "service_role";
GRANT TRUNCATE ON TABLE public."ar_ap_payments" TO "service_role";
GRANT UPDATE ON TABLE public."ar_ap_payments" TO "service_role";
GRANT DELETE ON TABLE public."ar_ap_recurring_bills" TO "anon";
GRANT INSERT ON TABLE public."ar_ap_recurring_bills" TO "anon";
GRANT SELECT ON TABLE public."ar_ap_recurring_bills" TO "anon";
GRANT UPDATE ON TABLE public."ar_ap_recurring_bills" TO "anon";
GRANT INSERT ON TABLE public."ar_ap_recurring_bills" TO "authenticated";
GRANT SELECT ON TABLE public."ar_ap_recurring_bills" TO "authenticated";
GRANT UPDATE ON TABLE public."ar_ap_recurring_bills" TO "authenticated";
GRANT DELETE ON TABLE public."ar_ap_recurring_bills" TO "service_role";
GRANT INSERT ON TABLE public."ar_ap_recurring_bills" TO "service_role";
GRANT REFERENCES ON TABLE public."ar_ap_recurring_bills" TO "service_role";
GRANT SELECT ON TABLE public."ar_ap_recurring_bills" TO "service_role";
GRANT TRIGGER ON TABLE public."ar_ap_recurring_bills" TO "service_role";
GRANT TRUNCATE ON TABLE public."ar_ap_recurring_bills" TO "service_role";
GRANT UPDATE ON TABLE public."ar_ap_recurring_bills" TO "service_role";
GRANT DELETE ON TABLE public."ar_ap_reminder_events" TO "anon";
GRANT INSERT ON TABLE public."ar_ap_reminder_events" TO "anon";
GRANT SELECT ON TABLE public."ar_ap_reminder_events" TO "anon";
GRANT UPDATE ON TABLE public."ar_ap_reminder_events" TO "anon";
GRANT INSERT ON TABLE public."ar_ap_reminder_events" TO "authenticated";
GRANT SELECT ON TABLE public."ar_ap_reminder_events" TO "authenticated";
GRANT UPDATE ON TABLE public."ar_ap_reminder_events" TO "authenticated";
GRANT DELETE ON TABLE public."ar_ap_reminder_events" TO "service_role";
GRANT INSERT ON TABLE public."ar_ap_reminder_events" TO "service_role";
GRANT REFERENCES ON TABLE public."ar_ap_reminder_events" TO "service_role";
GRANT SELECT ON TABLE public."ar_ap_reminder_events" TO "service_role";
GRANT TRIGGER ON TABLE public."ar_ap_reminder_events" TO "service_role";
GRANT TRUNCATE ON TABLE public."ar_ap_reminder_events" TO "service_role";
GRANT UPDATE ON TABLE public."ar_ap_reminder_events" TO "service_role";
GRANT DELETE ON TABLE public."ar_ap_vendor_approvals" TO "anon";
GRANT INSERT ON TABLE public."ar_ap_vendor_approvals" TO "anon";
GRANT SELECT ON TABLE public."ar_ap_vendor_approvals" TO "anon";
GRANT UPDATE ON TABLE public."ar_ap_vendor_approvals" TO "anon";
GRANT INSERT ON TABLE public."ar_ap_vendor_approvals" TO "authenticated";
GRANT SELECT ON TABLE public."ar_ap_vendor_approvals" TO "authenticated";
GRANT UPDATE ON TABLE public."ar_ap_vendor_approvals" TO "authenticated";
GRANT DELETE ON TABLE public."ar_ap_vendor_approvals" TO "service_role";
GRANT INSERT ON TABLE public."ar_ap_vendor_approvals" TO "service_role";
GRANT REFERENCES ON TABLE public."ar_ap_vendor_approvals" TO "service_role";
GRANT SELECT ON TABLE public."ar_ap_vendor_approvals" TO "service_role";
GRANT TRIGGER ON TABLE public."ar_ap_vendor_approvals" TO "service_role";
GRANT TRUNCATE ON TABLE public."ar_ap_vendor_approvals" TO "service_role";
GRANT UPDATE ON TABLE public."ar_ap_vendor_approvals" TO "service_role";
GRANT DELETE ON TABLE public."billing_customer_profiles" TO "anon";
GRANT INSERT ON TABLE public."billing_customer_profiles" TO "anon";
GRANT SELECT ON TABLE public."billing_customer_profiles" TO "anon";
GRANT UPDATE ON TABLE public."billing_customer_profiles" TO "anon";
GRANT DELETE ON TABLE public."billing_customer_profiles" TO "authenticated";
GRANT INSERT ON TABLE public."billing_customer_profiles" TO "authenticated";
GRANT SELECT ON TABLE public."billing_customer_profiles" TO "authenticated";
GRANT UPDATE ON TABLE public."billing_customer_profiles" TO "authenticated";
GRANT DELETE ON TABLE public."billing_customer_profiles" TO "service_role";
GRANT INSERT ON TABLE public."billing_customer_profiles" TO "service_role";
GRANT REFERENCES ON TABLE public."billing_customer_profiles" TO "service_role";
GRANT SELECT ON TABLE public."billing_customer_profiles" TO "service_role";
GRANT TRIGGER ON TABLE public."billing_customer_profiles" TO "service_role";
GRANT TRUNCATE ON TABLE public."billing_customer_profiles" TO "service_role";
GRANT UPDATE ON TABLE public."billing_customer_profiles" TO "service_role";
GRANT DELETE ON TABLE public."billing_payment_records" TO "anon";
GRANT INSERT ON TABLE public."billing_payment_records" TO "anon";
GRANT SELECT ON TABLE public."billing_payment_records" TO "anon";
GRANT UPDATE ON TABLE public."billing_payment_records" TO "anon";
GRANT DELETE ON TABLE public."billing_payment_records" TO "authenticated";
GRANT INSERT ON TABLE public."billing_payment_records" TO "authenticated";
GRANT SELECT ON TABLE public."billing_payment_records" TO "authenticated";
GRANT UPDATE ON TABLE public."billing_payment_records" TO "authenticated";
GRANT DELETE ON TABLE public."billing_payment_records" TO "service_role";
GRANT INSERT ON TABLE public."billing_payment_records" TO "service_role";
GRANT REFERENCES ON TABLE public."billing_payment_records" TO "service_role";
GRANT SELECT ON TABLE public."billing_payment_records" TO "service_role";
GRANT TRIGGER ON TABLE public."billing_payment_records" TO "service_role";
GRANT TRUNCATE ON TABLE public."billing_payment_records" TO "service_role";
GRANT UPDATE ON TABLE public."billing_payment_records" TO "service_role";
GRANT DELETE ON TABLE public."billing_webhook_events" TO "service_role";
GRANT INSERT ON TABLE public."billing_webhook_events" TO "service_role";
GRANT REFERENCES ON TABLE public."billing_webhook_events" TO "service_role";
GRANT SELECT ON TABLE public."billing_webhook_events" TO "service_role";
GRANT TRIGGER ON TABLE public."billing_webhook_events" TO "service_role";
GRANT TRUNCATE ON TABLE public."billing_webhook_events" TO "service_role";
GRANT UPDATE ON TABLE public."billing_webhook_events" TO "service_role";
GRANT DELETE ON TABLE public."business_tasks" TO "anon";
GRANT INSERT ON TABLE public."business_tasks" TO "anon";
GRANT SELECT ON TABLE public."business_tasks" TO "anon";
GRANT UPDATE ON TABLE public."business_tasks" TO "anon";
GRANT DELETE ON TABLE public."business_tasks" TO "authenticated";
GRANT INSERT ON TABLE public."business_tasks" TO "authenticated";
GRANT SELECT ON TABLE public."business_tasks" TO "authenticated";
GRANT UPDATE ON TABLE public."business_tasks" TO "authenticated";
GRANT DELETE ON TABLE public."business_tasks" TO "service_role";
GRANT INSERT ON TABLE public."business_tasks" TO "service_role";
GRANT REFERENCES ON TABLE public."business_tasks" TO "service_role";
GRANT SELECT ON TABLE public."business_tasks" TO "service_role";
GRANT TRIGGER ON TABLE public."business_tasks" TO "service_role";
GRANT TRUNCATE ON TABLE public."business_tasks" TO "service_role";
GRANT UPDATE ON TABLE public."business_tasks" TO "service_role";
GRANT DELETE ON TABLE public."collision_estimates" TO "anon";
GRANT INSERT ON TABLE public."collision_estimates" TO "anon";
GRANT SELECT ON TABLE public."collision_estimates" TO "anon";
GRANT UPDATE ON TABLE public."collision_estimates" TO "anon";
GRANT DELETE ON TABLE public."collision_estimates" TO "authenticated";
GRANT INSERT ON TABLE public."collision_estimates" TO "authenticated";
GRANT SELECT ON TABLE public."collision_estimates" TO "authenticated";
GRANT UPDATE ON TABLE public."collision_estimates" TO "authenticated";
GRANT DELETE ON TABLE public."collision_estimates" TO "service_role";
GRANT INSERT ON TABLE public."collision_estimates" TO "service_role";
GRANT REFERENCES ON TABLE public."collision_estimates" TO "service_role";
GRANT SELECT ON TABLE public."collision_estimates" TO "service_role";
GRANT TRIGGER ON TABLE public."collision_estimates" TO "service_role";
GRANT TRUNCATE ON TABLE public."collision_estimates" TO "service_role";
GRANT UPDATE ON TABLE public."collision_estimates" TO "service_role";
GRANT SELECT ON TABLE public."customer_email_consent_events" TO "authenticated";
GRANT DELETE ON TABLE public."customer_email_consent_events" TO "service_role";
GRANT INSERT ON TABLE public."customer_email_consent_events" TO "service_role";
GRANT REFERENCES ON TABLE public."customer_email_consent_events" TO "service_role";
GRANT SELECT ON TABLE public."customer_email_consent_events" TO "service_role";
GRANT TRIGGER ON TABLE public."customer_email_consent_events" TO "service_role";
GRANT TRUNCATE ON TABLE public."customer_email_consent_events" TO "service_role";
GRANT UPDATE ON TABLE public."customer_email_consent_events" TO "service_role";
GRANT INSERT ON TABLE public."customer_portal_access" TO "authenticated";
GRANT SELECT ON TABLE public."customer_portal_access" TO "authenticated";
GRANT UPDATE ON TABLE public."customer_portal_access" TO "authenticated";
GRANT DELETE ON TABLE public."customer_portal_access" TO "service_role";
GRANT INSERT ON TABLE public."customer_portal_access" TO "service_role";
GRANT REFERENCES ON TABLE public."customer_portal_access" TO "service_role";
GRANT SELECT ON TABLE public."customer_portal_access" TO "service_role";
GRANT TRIGGER ON TABLE public."customer_portal_access" TO "service_role";
GRANT TRUNCATE ON TABLE public."customer_portal_access" TO "service_role";
GRANT UPDATE ON TABLE public."customer_portal_access" TO "service_role";
GRANT INSERT ON TABLE public."customer_portal_actions" TO "authenticated";
GRANT SELECT ON TABLE public."customer_portal_actions" TO "authenticated";
GRANT UPDATE ON TABLE public."customer_portal_actions" TO "authenticated";
GRANT DELETE ON TABLE public."customer_portal_actions" TO "service_role";
GRANT INSERT ON TABLE public."customer_portal_actions" TO "service_role";
GRANT REFERENCES ON TABLE public."customer_portal_actions" TO "service_role";
GRANT SELECT ON TABLE public."customer_portal_actions" TO "service_role";
GRANT TRIGGER ON TABLE public."customer_portal_actions" TO "service_role";
GRANT TRUNCATE ON TABLE public."customer_portal_actions" TO "service_role";
GRANT UPDATE ON TABLE public."customer_portal_actions" TO "service_role";
GRANT SELECT ON TABLE public."customer_portal_estimates" TO "authenticated";
GRANT DELETE ON TABLE public."customer_portal_estimates" TO "service_role";
GRANT INSERT ON TABLE public."customer_portal_estimates" TO "service_role";
GRANT REFERENCES ON TABLE public."customer_portal_estimates" TO "service_role";
GRANT SELECT ON TABLE public."customer_portal_estimates" TO "service_role";
GRANT TRIGGER ON TABLE public."customer_portal_estimates" TO "service_role";
GRANT TRUNCATE ON TABLE public."customer_portal_estimates" TO "service_role";
GRANT UPDATE ON TABLE public."customer_portal_estimates" TO "service_role";
GRANT SELECT ON TABLE public."customer_portal_invoices" TO "authenticated";
GRANT DELETE ON TABLE public."customer_portal_invoices" TO "service_role";
GRANT INSERT ON TABLE public."customer_portal_invoices" TO "service_role";
GRANT REFERENCES ON TABLE public."customer_portal_invoices" TO "service_role";
GRANT SELECT ON TABLE public."customer_portal_invoices" TO "service_role";
GRANT TRIGGER ON TABLE public."customer_portal_invoices" TO "service_role";
GRANT TRUNCATE ON TABLE public."customer_portal_invoices" TO "service_role";
GRANT UPDATE ON TABLE public."customer_portal_invoices" TO "service_role";
GRANT SELECT ON TABLE public."customer_portal_payment_links" TO "authenticated";
GRANT DELETE ON TABLE public."customer_portal_payment_links" TO "service_role";
GRANT INSERT ON TABLE public."customer_portal_payment_links" TO "service_role";
GRANT REFERENCES ON TABLE public."customer_portal_payment_links" TO "service_role";
GRANT SELECT ON TABLE public."customer_portal_payment_links" TO "service_role";
GRANT TRIGGER ON TABLE public."customer_portal_payment_links" TO "service_role";
GRANT TRUNCATE ON TABLE public."customer_portal_payment_links" TO "service_role";
GRANT UPDATE ON TABLE public."customer_portal_payment_links" TO "service_role";
GRANT SELECT ON TABLE public."customer_portal_payments" TO "authenticated";
GRANT DELETE ON TABLE public."customer_portal_payments" TO "service_role";
GRANT INSERT ON TABLE public."customer_portal_payments" TO "service_role";
GRANT REFERENCES ON TABLE public."customer_portal_payments" TO "service_role";
GRANT SELECT ON TABLE public."customer_portal_payments" TO "service_role";
GRANT TRIGGER ON TABLE public."customer_portal_payments" TO "service_role";
GRANT TRUNCATE ON TABLE public."customer_portal_payments" TO "service_role";
GRANT UPDATE ON TABLE public."customer_portal_payments" TO "service_role";
GRANT SELECT ON TABLE public."customer_portal_profile" TO "authenticated";
GRANT DELETE ON TABLE public."customer_portal_profile" TO "service_role";
GRANT INSERT ON TABLE public."customer_portal_profile" TO "service_role";
GRANT REFERENCES ON TABLE public."customer_portal_profile" TO "service_role";
GRANT SELECT ON TABLE public."customer_portal_profile" TO "service_role";
GRANT TRIGGER ON TABLE public."customer_portal_profile" TO "service_role";
GRANT TRUNCATE ON TABLE public."customer_portal_profile" TO "service_role";
GRANT UPDATE ON TABLE public."customer_portal_profile" TO "service_role";
GRANT SELECT ON TABLE public."customer_portal_rentals" TO "authenticated";
GRANT DELETE ON TABLE public."customer_portal_rentals" TO "service_role";
GRANT INSERT ON TABLE public."customer_portal_rentals" TO "service_role";
GRANT REFERENCES ON TABLE public."customer_portal_rentals" TO "service_role";
GRANT SELECT ON TABLE public."customer_portal_rentals" TO "service_role";
GRANT TRIGGER ON TABLE public."customer_portal_rentals" TO "service_role";
GRANT TRUNCATE ON TABLE public."customer_portal_rentals" TO "service_role";
GRANT UPDATE ON TABLE public."customer_portal_rentals" TO "service_role";
GRANT SELECT ON TABLE public."customer_portal_repairs" TO "authenticated";
GRANT DELETE ON TABLE public."customer_portal_repairs" TO "service_role";
GRANT INSERT ON TABLE public."customer_portal_repairs" TO "service_role";
GRANT REFERENCES ON TABLE public."customer_portal_repairs" TO "service_role";
GRANT SELECT ON TABLE public."customer_portal_repairs" TO "service_role";
GRANT TRIGGER ON TABLE public."customer_portal_repairs" TO "service_role";
GRANT TRUNCATE ON TABLE public."customer_portal_repairs" TO "service_role";
GRANT UPDATE ON TABLE public."customer_portal_repairs" TO "service_role";
GRANT SELECT ON TABLE public."customer_portal_requests" TO "authenticated";
GRANT DELETE ON TABLE public."customer_portal_requests" TO "service_role";
GRANT INSERT ON TABLE public."customer_portal_requests" TO "service_role";
GRANT REFERENCES ON TABLE public."customer_portal_requests" TO "service_role";
GRANT SELECT ON TABLE public."customer_portal_requests" TO "service_role";
GRANT TRIGGER ON TABLE public."customer_portal_requests" TO "service_role";
GRANT TRUNCATE ON TABLE public."customer_portal_requests" TO "service_role";
GRANT UPDATE ON TABLE public."customer_portal_requests" TO "service_role";
GRANT SELECT ON TABLE public."customer_portal_vehicles" TO "authenticated";
GRANT DELETE ON TABLE public."customer_portal_vehicles" TO "service_role";
GRANT INSERT ON TABLE public."customer_portal_vehicles" TO "service_role";
GRANT REFERENCES ON TABLE public."customer_portal_vehicles" TO "service_role";
GRANT SELECT ON TABLE public."customer_portal_vehicles" TO "service_role";
GRANT TRIGGER ON TABLE public."customer_portal_vehicles" TO "service_role";
GRANT TRUNCATE ON TABLE public."customer_portal_vehicles" TO "service_role";
GRANT UPDATE ON TABLE public."customer_portal_vehicles" TO "service_role";
GRANT DELETE ON TABLE public."customer_progress_link_events" TO "service_role";
GRANT INSERT ON TABLE public."customer_progress_link_events" TO "service_role";
GRANT REFERENCES ON TABLE public."customer_progress_link_events" TO "service_role";
GRANT SELECT ON TABLE public."customer_progress_link_events" TO "service_role";
GRANT TRIGGER ON TABLE public."customer_progress_link_events" TO "service_role";
GRANT TRUNCATE ON TABLE public."customer_progress_link_events" TO "service_role";
GRANT UPDATE ON TABLE public."customer_progress_link_events" TO "service_role";
GRANT DELETE ON TABLE public."customer_progress_links" TO "service_role";
GRANT INSERT ON TABLE public."customer_progress_links" TO "service_role";
GRANT REFERENCES ON TABLE public."customer_progress_links" TO "service_role";
GRANT SELECT ON TABLE public."customer_progress_links" TO "service_role";
GRANT TRIGGER ON TABLE public."customer_progress_links" TO "service_role";
GRANT TRUNCATE ON TABLE public."customer_progress_links" TO "service_role";
GRANT UPDATE ON TABLE public."customer_progress_links" TO "service_role";
GRANT INSERT ON TABLE public."customer_repair_updates" TO "authenticated";
GRANT SELECT ON TABLE public."customer_repair_updates" TO "authenticated";
GRANT DELETE ON TABLE public."customer_repair_updates" TO "service_role";
GRANT INSERT ON TABLE public."customer_repair_updates" TO "service_role";
GRANT REFERENCES ON TABLE public."customer_repair_updates" TO "service_role";
GRANT SELECT ON TABLE public."customer_repair_updates" TO "service_role";
GRANT TRIGGER ON TABLE public."customer_repair_updates" TO "service_role";
GRANT TRUNCATE ON TABLE public."customer_repair_updates" TO "service_role";
GRANT UPDATE ON TABLE public."customer_repair_updates" TO "service_role";
GRANT DELETE ON TABLE public."customers" TO "anon";
GRANT INSERT ON TABLE public."customers" TO "anon";
GRANT SELECT ON TABLE public."customers" TO "anon";
GRANT UPDATE ON TABLE public."customers" TO "anon";
GRANT DELETE ON TABLE public."customers" TO "authenticated";
GRANT INSERT ON TABLE public."customers" TO "authenticated";
GRANT SELECT ON TABLE public."customers" TO "authenticated";
GRANT UPDATE ON TABLE public."customers" TO "authenticated";
GRANT DELETE ON TABLE public."customers" TO "service_role";
GRANT INSERT ON TABLE public."customers" TO "service_role";
GRANT REFERENCES ON TABLE public."customers" TO "service_role";
GRANT SELECT ON TABLE public."customers" TO "service_role";
GRANT TRIGGER ON TABLE public."customers" TO "service_role";
GRANT TRUNCATE ON TABLE public."customers" TO "service_role";
GRANT UPDATE ON TABLE public."customers" TO "service_role";
GRANT SELECT ON TABLE public."dealer_auction_connections" TO "authenticated";
GRANT DELETE ON TABLE public."dealer_auction_connections" TO "service_role";
GRANT INSERT ON TABLE public."dealer_auction_connections" TO "service_role";
GRANT REFERENCES ON TABLE public."dealer_auction_connections" TO "service_role";
GRANT SELECT ON TABLE public."dealer_auction_connections" TO "service_role";
GRANT TRIGGER ON TABLE public."dealer_auction_connections" TO "service_role";
GRANT TRUNCATE ON TABLE public."dealer_auction_connections" TO "service_role";
GRANT UPDATE ON TABLE public."dealer_auction_connections" TO "service_role";
GRANT SELECT ON TABLE public."dealer_auction_inventory" TO "authenticated";
GRANT DELETE ON TABLE public."dealer_auction_inventory" TO "service_role";
GRANT INSERT ON TABLE public."dealer_auction_inventory" TO "service_role";
GRANT REFERENCES ON TABLE public."dealer_auction_inventory" TO "service_role";
GRANT SELECT ON TABLE public."dealer_auction_inventory" TO "service_role";
GRANT TRIGGER ON TABLE public."dealer_auction_inventory" TO "service_role";
GRANT TRUNCATE ON TABLE public."dealer_auction_inventory" TO "service_role";
GRANT UPDATE ON TABLE public."dealer_auction_inventory" TO "service_role";
GRANT DELETE ON TABLE public."dealer_provider_connections" TO "authenticated";
GRANT INSERT ON TABLE public."dealer_provider_connections" TO "authenticated";
GRANT SELECT ON TABLE public."dealer_provider_connections" TO "authenticated";
GRANT UPDATE ON TABLE public."dealer_provider_connections" TO "authenticated";
GRANT DELETE ON TABLE public."dealer_provider_connections" TO "service_role";
GRANT INSERT ON TABLE public."dealer_provider_connections" TO "service_role";
GRANT REFERENCES ON TABLE public."dealer_provider_connections" TO "service_role";
GRANT SELECT ON TABLE public."dealer_provider_connections" TO "service_role";
GRANT TRIGGER ON TABLE public."dealer_provider_connections" TO "service_role";
GRANT TRUNCATE ON TABLE public."dealer_provider_connections" TO "service_role";
GRANT UPDATE ON TABLE public."dealer_provider_connections" TO "service_role";
GRANT SELECT ON TABLE public."employee_time_breaks" TO "anon";
GRANT SELECT ON TABLE public."employee_time_breaks" TO "authenticated";
GRANT DELETE ON TABLE public."employee_time_breaks" TO "service_role";
GRANT INSERT ON TABLE public."employee_time_breaks" TO "service_role";
GRANT REFERENCES ON TABLE public."employee_time_breaks" TO "service_role";
GRANT SELECT ON TABLE public."employee_time_breaks" TO "service_role";
GRANT TRIGGER ON TABLE public."employee_time_breaks" TO "service_role";
GRANT TRUNCATE ON TABLE public."employee_time_breaks" TO "service_role";
GRANT UPDATE ON TABLE public."employee_time_breaks" TO "service_role";
GRANT SELECT ON TABLE public."employee_time_entries" TO "anon";
GRANT SELECT ON TABLE public."employee_time_entries" TO "authenticated";
GRANT DELETE ON TABLE public."employee_time_entries" TO "service_role";
GRANT INSERT ON TABLE public."employee_time_entries" TO "service_role";
GRANT REFERENCES ON TABLE public."employee_time_entries" TO "service_role";
GRANT SELECT ON TABLE public."employee_time_entries" TO "service_role";
GRANT TRIGGER ON TABLE public."employee_time_entries" TO "service_role";
GRANT TRUNCATE ON TABLE public."employee_time_entries" TO "service_role";
GRANT UPDATE ON TABLE public."employee_time_entries" TO "service_role";
GRANT SELECT ON TABLE public."employee_time_entry_audit" TO "anon";
GRANT SELECT ON TABLE public."employee_time_entry_audit" TO "authenticated";
GRANT DELETE ON TABLE public."employee_time_entry_audit" TO "service_role";
GRANT INSERT ON TABLE public."employee_time_entry_audit" TO "service_role";
GRANT REFERENCES ON TABLE public."employee_time_entry_audit" TO "service_role";
GRANT SELECT ON TABLE public."employee_time_entry_audit" TO "service_role";
GRANT TRIGGER ON TABLE public."employee_time_entry_audit" TO "service_role";
GRANT TRUNCATE ON TABLE public."employee_time_entry_audit" TO "service_role";
GRANT UPDATE ON TABLE public."employee_time_entry_audit" TO "service_role";
GRANT DELETE ON TABLE public."financial_transactions" TO "anon";
GRANT INSERT ON TABLE public."financial_transactions" TO "anon";
GRANT SELECT ON TABLE public."financial_transactions" TO "anon";
GRANT UPDATE ON TABLE public."financial_transactions" TO "anon";
GRANT INSERT ON TABLE public."financial_transactions" TO "authenticated";
GRANT SELECT ON TABLE public."financial_transactions" TO "authenticated";
GRANT UPDATE ON TABLE public."financial_transactions" TO "authenticated";
GRANT DELETE ON TABLE public."financial_transactions" TO "service_role";
GRANT INSERT ON TABLE public."financial_transactions" TO "service_role";
GRANT REFERENCES ON TABLE public."financial_transactions" TO "service_role";
GRANT SELECT ON TABLE public."financial_transactions" TO "service_role";
GRANT TRIGGER ON TABLE public."financial_transactions" TO "service_role";
GRANT TRUNCATE ON TABLE public."financial_transactions" TO "service_role";
GRANT UPDATE ON TABLE public."financial_transactions" TO "service_role";
GRANT DELETE ON TABLE public."follow_up_schedules" TO "anon";
GRANT INSERT ON TABLE public."follow_up_schedules" TO "anon";
GRANT SELECT ON TABLE public."follow_up_schedules" TO "anon";
GRANT UPDATE ON TABLE public."follow_up_schedules" TO "anon";
GRANT DELETE ON TABLE public."follow_up_schedules" TO "authenticated";
GRANT INSERT ON TABLE public."follow_up_schedules" TO "authenticated";
GRANT SELECT ON TABLE public."follow_up_schedules" TO "authenticated";
GRANT UPDATE ON TABLE public."follow_up_schedules" TO "authenticated";
GRANT DELETE ON TABLE public."follow_up_schedules" TO "service_role";
GRANT INSERT ON TABLE public."follow_up_schedules" TO "service_role";
GRANT REFERENCES ON TABLE public."follow_up_schedules" TO "service_role";
GRANT SELECT ON TABLE public."follow_up_schedules" TO "service_role";
GRANT TRIGGER ON TABLE public."follow_up_schedules" TO "service_role";
GRANT TRUNCATE ON TABLE public."follow_up_schedules" TO "service_role";
GRANT UPDATE ON TABLE public."follow_up_schedules" TO "service_role";
GRANT SELECT ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT DELETE ON TABLE public."network_provider_profiles" TO "service_role";
GRANT INSERT ON TABLE public."network_provider_profiles" TO "service_role";
GRANT REFERENCES ON TABLE public."network_provider_profiles" TO "service_role";
GRANT SELECT ON TABLE public."network_provider_profiles" TO "service_role";
GRANT TRIGGER ON TABLE public."network_provider_profiles" TO "service_role";
GRANT TRUNCATE ON TABLE public."network_provider_profiles" TO "service_role";
GRANT UPDATE ON TABLE public."network_provider_profiles" TO "service_role";
GRANT DELETE ON TABLE public."organization_branch_memberships" TO "anon";
GRANT INSERT ON TABLE public."organization_branch_memberships" TO "anon";
GRANT SELECT ON TABLE public."organization_branch_memberships" TO "anon";
GRANT UPDATE ON TABLE public."organization_branch_memberships" TO "anon";
GRANT DELETE ON TABLE public."organization_branch_memberships" TO "authenticated";
GRANT INSERT ON TABLE public."organization_branch_memberships" TO "authenticated";
GRANT SELECT ON TABLE public."organization_branch_memberships" TO "authenticated";
GRANT UPDATE ON TABLE public."organization_branch_memberships" TO "authenticated";
GRANT DELETE ON TABLE public."organization_branch_memberships" TO "service_role";
GRANT INSERT ON TABLE public."organization_branch_memberships" TO "service_role";
GRANT REFERENCES ON TABLE public."organization_branch_memberships" TO "service_role";
GRANT SELECT ON TABLE public."organization_branch_memberships" TO "service_role";
GRANT TRIGGER ON TABLE public."organization_branch_memberships" TO "service_role";
GRANT TRUNCATE ON TABLE public."organization_branch_memberships" TO "service_role";
GRANT UPDATE ON TABLE public."organization_branch_memberships" TO "service_role";
GRANT DELETE ON TABLE public."organization_branches" TO "anon";
GRANT INSERT ON TABLE public."organization_branches" TO "anon";
GRANT SELECT ON TABLE public."organization_branches" TO "anon";
GRANT UPDATE ON TABLE public."organization_branches" TO "anon";
GRANT DELETE ON TABLE public."organization_branches" TO "authenticated";
GRANT INSERT ON TABLE public."organization_branches" TO "authenticated";
GRANT SELECT ON TABLE public."organization_branches" TO "authenticated";
GRANT UPDATE ON TABLE public."organization_branches" TO "authenticated";
GRANT DELETE ON TABLE public."organization_branches" TO "service_role";
GRANT INSERT ON TABLE public."organization_branches" TO "service_role";
GRANT REFERENCES ON TABLE public."organization_branches" TO "service_role";
GRANT SELECT ON TABLE public."organization_branches" TO "service_role";
GRANT TRIGGER ON TABLE public."organization_branches" TO "service_role";
GRANT TRUNCATE ON TABLE public."organization_branches" TO "service_role";
GRANT UPDATE ON TABLE public."organization_branches" TO "service_role";
GRANT DELETE ON TABLE public."organization_employee_invites" TO "authenticated";
GRANT INSERT ON TABLE public."organization_employee_invites" TO "authenticated";
GRANT SELECT ON TABLE public."organization_employee_invites" TO "authenticated";
GRANT UPDATE ON TABLE public."organization_employee_invites" TO "authenticated";
GRANT DELETE ON TABLE public."organization_employee_invites" TO "service_role";
GRANT INSERT ON TABLE public."organization_employee_invites" TO "service_role";
GRANT REFERENCES ON TABLE public."organization_employee_invites" TO "service_role";
GRANT SELECT ON TABLE public."organization_employee_invites" TO "service_role";
GRANT TRIGGER ON TABLE public."organization_employee_invites" TO "service_role";
GRANT TRUNCATE ON TABLE public."organization_employee_invites" TO "service_role";
GRANT UPDATE ON TABLE public."organization_employee_invites" TO "service_role";
GRANT SELECT ON TABLE public."organization_member_permissions" TO "authenticated";
GRANT DELETE ON TABLE public."organization_member_permissions" TO "service_role";
GRANT INSERT ON TABLE public."organization_member_permissions" TO "service_role";
GRANT REFERENCES ON TABLE public."organization_member_permissions" TO "service_role";
GRANT SELECT ON TABLE public."organization_member_permissions" TO "service_role";
GRANT TRIGGER ON TABLE public."organization_member_permissions" TO "service_role";
GRANT TRUNCATE ON TABLE public."organization_member_permissions" TO "service_role";
GRANT UPDATE ON TABLE public."organization_member_permissions" TO "service_role";
GRANT DELETE ON TABLE public."organization_memberships" TO "anon";
GRANT INSERT ON TABLE public."organization_memberships" TO "anon";
GRANT SELECT ON TABLE public."organization_memberships" TO "anon";
GRANT UPDATE ON TABLE public."organization_memberships" TO "anon";
GRANT DELETE ON TABLE public."organization_memberships" TO "authenticated";
GRANT INSERT ON TABLE public."organization_memberships" TO "authenticated";
GRANT SELECT ON TABLE public."organization_memberships" TO "authenticated";
GRANT DELETE ON TABLE public."organization_memberships" TO "service_role";
GRANT INSERT ON TABLE public."organization_memberships" TO "service_role";
GRANT REFERENCES ON TABLE public."organization_memberships" TO "service_role";
GRANT SELECT ON TABLE public."organization_memberships" TO "service_role";
GRANT TRIGGER ON TABLE public."organization_memberships" TO "service_role";
GRANT TRUNCATE ON TABLE public."organization_memberships" TO "service_role";
GRANT UPDATE ON TABLE public."organization_memberships" TO "service_role";
GRANT DELETE ON TABLE public."organization_plan_subscriptions" TO "authenticated";
GRANT INSERT ON TABLE public."organization_plan_subscriptions" TO "authenticated";
GRANT SELECT ON TABLE public."organization_plan_subscriptions" TO "authenticated";
GRANT UPDATE ON TABLE public."organization_plan_subscriptions" TO "authenticated";
GRANT DELETE ON TABLE public."organization_plan_subscriptions" TO "service_role";
GRANT INSERT ON TABLE public."organization_plan_subscriptions" TO "service_role";
GRANT REFERENCES ON TABLE public."organization_plan_subscriptions" TO "service_role";
GRANT SELECT ON TABLE public."organization_plan_subscriptions" TO "service_role";
GRANT TRIGGER ON TABLE public."organization_plan_subscriptions" TO "service_role";
GRANT TRUNCATE ON TABLE public."organization_plan_subscriptions" TO "service_role";
GRANT UPDATE ON TABLE public."organization_plan_subscriptions" TO "service_role";
GRANT DELETE ON TABLE public."organization_subscription_requests" TO "authenticated";
GRANT INSERT ON TABLE public."organization_subscription_requests" TO "authenticated";
GRANT SELECT ON TABLE public."organization_subscription_requests" TO "authenticated";
GRANT UPDATE ON TABLE public."organization_subscription_requests" TO "authenticated";
GRANT DELETE ON TABLE public."organization_subscription_requests" TO "service_role";
GRANT INSERT ON TABLE public."organization_subscription_requests" TO "service_role";
GRANT REFERENCES ON TABLE public."organization_subscription_requests" TO "service_role";
GRANT SELECT ON TABLE public."organization_subscription_requests" TO "service_role";
GRANT TRIGGER ON TABLE public."organization_subscription_requests" TO "service_role";
GRANT TRUNCATE ON TABLE public."organization_subscription_requests" TO "service_role";
GRANT UPDATE ON TABLE public."organization_subscription_requests" TO "service_role";
GRANT DELETE ON TABLE public."organization_subscriptions" TO "authenticated";
GRANT INSERT ON TABLE public."organization_subscriptions" TO "authenticated";
GRANT SELECT ON TABLE public."organization_subscriptions" TO "authenticated";
GRANT UPDATE ON TABLE public."organization_subscriptions" TO "authenticated";
GRANT DELETE ON TABLE public."organization_subscriptions" TO "service_role";
GRANT INSERT ON TABLE public."organization_subscriptions" TO "service_role";
GRANT REFERENCES ON TABLE public."organization_subscriptions" TO "service_role";
GRANT SELECT ON TABLE public."organization_subscriptions" TO "service_role";
GRANT TRIGGER ON TABLE public."organization_subscriptions" TO "service_role";
GRANT TRUNCATE ON TABLE public."organization_subscriptions" TO "service_role";
GRANT UPDATE ON TABLE public."organization_subscriptions" TO "service_role";
GRANT DELETE ON TABLE public."organization_trial_claims" TO "service_role";
GRANT INSERT ON TABLE public."organization_trial_claims" TO "service_role";
GRANT REFERENCES ON TABLE public."organization_trial_claims" TO "service_role";
GRANT SELECT ON TABLE public."organization_trial_claims" TO "service_role";
GRANT TRIGGER ON TABLE public."organization_trial_claims" TO "service_role";
GRANT TRUNCATE ON TABLE public."organization_trial_claims" TO "service_role";
GRANT UPDATE ON TABLE public."organization_trial_claims" TO "service_role";
GRANT DELETE ON TABLE public."organizations" TO "anon";
GRANT INSERT ON TABLE public."organizations" TO "anon";
GRANT SELECT ON TABLE public."organizations" TO "anon";
GRANT UPDATE ON TABLE public."organizations" TO "anon";
GRANT DELETE ON TABLE public."organizations" TO "authenticated";
GRANT INSERT ON TABLE public."organizations" TO "authenticated";
GRANT SELECT ON TABLE public."organizations" TO "authenticated";
GRANT DELETE ON TABLE public."organizations" TO "service_role";
GRANT INSERT ON TABLE public."organizations" TO "service_role";
GRANT REFERENCES ON TABLE public."organizations" TO "service_role";
GRANT SELECT ON TABLE public."organizations" TO "service_role";
GRANT TRIGGER ON TABLE public."organizations" TO "service_role";
GRANT TRUNCATE ON TABLE public."organizations" TO "service_role";
GRANT UPDATE ON TABLE public."organizations" TO "service_role";
GRANT DELETE ON TABLE public."parts_inventory" TO "anon";
GRANT INSERT ON TABLE public."parts_inventory" TO "anon";
GRANT SELECT ON TABLE public."parts_inventory" TO "anon";
GRANT UPDATE ON TABLE public."parts_inventory" TO "anon";
GRANT INSERT ON TABLE public."parts_inventory" TO "authenticated";
GRANT DELETE ON TABLE public."parts_inventory" TO "service_role";
GRANT INSERT ON TABLE public."parts_inventory" TO "service_role";
GRANT REFERENCES ON TABLE public."parts_inventory" TO "service_role";
GRANT SELECT ON TABLE public."parts_inventory" TO "service_role";
GRANT TRIGGER ON TABLE public."parts_inventory" TO "service_role";
GRANT TRUNCATE ON TABLE public."parts_inventory" TO "service_role";
GRANT UPDATE ON TABLE public."parts_inventory" TO "service_role";
GRANT DELETE ON TABLE public."parts_inventory_movements" TO "anon";
GRANT INSERT ON TABLE public."parts_inventory_movements" TO "anon";
GRANT SELECT ON TABLE public."parts_inventory_movements" TO "anon";
GRANT UPDATE ON TABLE public."parts_inventory_movements" TO "anon";
GRANT INSERT ON TABLE public."parts_inventory_movements" TO "authenticated";
GRANT DELETE ON TABLE public."parts_inventory_movements" TO "service_role";
GRANT INSERT ON TABLE public."parts_inventory_movements" TO "service_role";
GRANT REFERENCES ON TABLE public."parts_inventory_movements" TO "service_role";
GRANT SELECT ON TABLE public."parts_inventory_movements" TO "service_role";
GRANT TRIGGER ON TABLE public."parts_inventory_movements" TO "service_role";
GRANT TRUNCATE ON TABLE public."parts_inventory_movements" TO "service_role";
GRANT UPDATE ON TABLE public."parts_inventory_movements" TO "service_role";
GRANT SELECT ON TABLE public."payment_provider_accounts" TO "authenticated";
GRANT DELETE ON TABLE public."payment_provider_accounts" TO "service_role";
GRANT INSERT ON TABLE public."payment_provider_accounts" TO "service_role";
GRANT REFERENCES ON TABLE public."payment_provider_accounts" TO "service_role";
GRANT SELECT ON TABLE public."payment_provider_accounts" TO "service_role";
GRANT TRIGGER ON TABLE public."payment_provider_accounts" TO "service_role";
GRANT TRUNCATE ON TABLE public."payment_provider_accounts" TO "service_role";
GRANT UPDATE ON TABLE public."payment_provider_accounts" TO "service_role";
GRANT SELECT ON TABLE public."payment_receipt_deliveries" TO "authenticated";
GRANT DELETE ON TABLE public."payment_receipt_deliveries" TO "service_role";
GRANT INSERT ON TABLE public."payment_receipt_deliveries" TO "service_role";
GRANT REFERENCES ON TABLE public."payment_receipt_deliveries" TO "service_role";
GRANT SELECT ON TABLE public."payment_receipt_deliveries" TO "service_role";
GRANT TRIGGER ON TABLE public."payment_receipt_deliveries" TO "service_role";
GRANT TRUNCATE ON TABLE public."payment_receipt_deliveries" TO "service_role";
GRANT UPDATE ON TABLE public."payment_receipt_deliveries" TO "service_role";
GRANT DELETE ON TABLE public."platform_admins" TO "anon";
GRANT INSERT ON TABLE public."platform_admins" TO "anon";
GRANT SELECT ON TABLE public."platform_admins" TO "anon";
GRANT UPDATE ON TABLE public."platform_admins" TO "anon";
GRANT DELETE ON TABLE public."platform_admins" TO "authenticated";
GRANT INSERT ON TABLE public."platform_admins" TO "authenticated";
GRANT SELECT ON TABLE public."platform_admins" TO "authenticated";
GRANT UPDATE ON TABLE public."platform_admins" TO "authenticated";
GRANT DELETE ON TABLE public."platform_admins" TO "service_role";
GRANT INSERT ON TABLE public."platform_admins" TO "service_role";
GRANT REFERENCES ON TABLE public."platform_admins" TO "service_role";
GRANT SELECT ON TABLE public."platform_admins" TO "service_role";
GRANT TRIGGER ON TABLE public."platform_admins" TO "service_role";
GRANT TRUNCATE ON TABLE public."platform_admins" TO "service_role";
GRANT UPDATE ON TABLE public."platform_admins" TO "service_role";
GRANT DELETE ON TABLE public."purchase_order_lines" TO "anon";
GRANT INSERT ON TABLE public."purchase_order_lines" TO "anon";
GRANT SELECT ON TABLE public."purchase_order_lines" TO "anon";
GRANT UPDATE ON TABLE public."purchase_order_lines" TO "anon";
GRANT INSERT ON TABLE public."purchase_order_lines" TO "authenticated";
GRANT SELECT ON TABLE public."purchase_order_lines" TO "authenticated";
GRANT UPDATE ON TABLE public."purchase_order_lines" TO "authenticated";
GRANT DELETE ON TABLE public."purchase_order_lines" TO "service_role";
GRANT INSERT ON TABLE public."purchase_order_lines" TO "service_role";
GRANT REFERENCES ON TABLE public."purchase_order_lines" TO "service_role";
GRANT SELECT ON TABLE public."purchase_order_lines" TO "service_role";
GRANT TRIGGER ON TABLE public."purchase_order_lines" TO "service_role";
GRANT TRUNCATE ON TABLE public."purchase_order_lines" TO "service_role";
GRANT UPDATE ON TABLE public."purchase_order_lines" TO "service_role";
GRANT DELETE ON TABLE public."purchase_orders" TO "anon";
GRANT INSERT ON TABLE public."purchase_orders" TO "anon";
GRANT SELECT ON TABLE public."purchase_orders" TO "anon";
GRANT UPDATE ON TABLE public."purchase_orders" TO "anon";
GRANT INSERT ON TABLE public."purchase_orders" TO "authenticated";
GRANT SELECT ON TABLE public."purchase_orders" TO "authenticated";
GRANT UPDATE ON TABLE public."purchase_orders" TO "authenticated";
GRANT DELETE ON TABLE public."purchase_orders" TO "service_role";
GRANT INSERT ON TABLE public."purchase_orders" TO "service_role";
GRANT REFERENCES ON TABLE public."purchase_orders" TO "service_role";
GRANT SELECT ON TABLE public."purchase_orders" TO "service_role";
GRANT TRIGGER ON TABLE public."purchase_orders" TO "service_role";
GRANT TRUNCATE ON TABLE public."purchase_orders" TO "service_role";
GRANT UPDATE ON TABLE public."purchase_orders" TO "service_role";
GRANT DELETE ON TABLE public."rental_contracts" TO "anon";
GRANT INSERT ON TABLE public."rental_contracts" TO "anon";
GRANT SELECT ON TABLE public."rental_contracts" TO "anon";
GRANT UPDATE ON TABLE public."rental_contracts" TO "anon";
GRANT DELETE ON TABLE public."rental_contracts" TO "authenticated";
GRANT INSERT ON TABLE public."rental_contracts" TO "authenticated";
GRANT SELECT ON TABLE public."rental_contracts" TO "authenticated";
GRANT UPDATE ON TABLE public."rental_contracts" TO "authenticated";
GRANT DELETE ON TABLE public."rental_contracts" TO "service_role";
GRANT INSERT ON TABLE public."rental_contracts" TO "service_role";
GRANT REFERENCES ON TABLE public."rental_contracts" TO "service_role";
GRANT SELECT ON TABLE public."rental_contracts" TO "service_role";
GRANT TRIGGER ON TABLE public."rental_contracts" TO "service_role";
GRANT TRUNCATE ON TABLE public."rental_contracts" TO "service_role";
GRANT UPDATE ON TABLE public."rental_contracts" TO "service_role";
GRANT DELETE ON TABLE public."repair_estimates" TO "anon";
GRANT INSERT ON TABLE public."repair_estimates" TO "anon";
GRANT SELECT ON TABLE public."repair_estimates" TO "anon";
GRANT UPDATE ON TABLE public."repair_estimates" TO "anon";
GRANT DELETE ON TABLE public."repair_estimates" TO "authenticated";
GRANT INSERT ON TABLE public."repair_estimates" TO "authenticated";
GRANT SELECT ON TABLE public."repair_estimates" TO "authenticated";
GRANT UPDATE ON TABLE public."repair_estimates" TO "authenticated";
GRANT DELETE ON TABLE public."repair_estimates" TO "service_role";
GRANT INSERT ON TABLE public."repair_estimates" TO "service_role";
GRANT REFERENCES ON TABLE public."repair_estimates" TO "service_role";
GRANT SELECT ON TABLE public."repair_estimates" TO "service_role";
GRANT TRIGGER ON TABLE public."repair_estimates" TO "service_role";
GRANT TRUNCATE ON TABLE public."repair_estimates" TO "service_role";
GRANT UPDATE ON TABLE public."repair_estimates" TO "service_role";
GRANT DELETE ON TABLE public."repair_orders" TO "anon";
GRANT INSERT ON TABLE public."repair_orders" TO "anon";
GRANT SELECT ON TABLE public."repair_orders" TO "anon";
GRANT UPDATE ON TABLE public."repair_orders" TO "anon";
GRANT DELETE ON TABLE public."repair_orders" TO "authenticated";
GRANT INSERT ON TABLE public."repair_orders" TO "authenticated";
GRANT SELECT ON TABLE public."repair_orders" TO "authenticated";
GRANT UPDATE ON TABLE public."repair_orders" TO "authenticated";
GRANT DELETE ON TABLE public."repair_orders" TO "service_role";
GRANT INSERT ON TABLE public."repair_orders" TO "service_role";
GRANT REFERENCES ON TABLE public."repair_orders" TO "service_role";
GRANT SELECT ON TABLE public."repair_orders" TO "service_role";
GRANT TRIGGER ON TABLE public."repair_orders" TO "service_role";
GRANT TRUNCATE ON TABLE public."repair_orders" TO "service_role";
GRANT UPDATE ON TABLE public."repair_orders" TO "service_role";
GRANT DELETE ON TABLE public."subscription_catalog" TO "authenticated";
GRANT INSERT ON TABLE public."subscription_catalog" TO "authenticated";
GRANT SELECT ON TABLE public."subscription_catalog" TO "authenticated";
GRANT UPDATE ON TABLE public."subscription_catalog" TO "authenticated";
GRANT DELETE ON TABLE public."subscription_catalog" TO "service_role";
GRANT INSERT ON TABLE public."subscription_catalog" TO "service_role";
GRANT REFERENCES ON TABLE public."subscription_catalog" TO "service_role";
GRANT SELECT ON TABLE public."subscription_catalog" TO "service_role";
GRANT TRIGGER ON TABLE public."subscription_catalog" TO "service_role";
GRANT TRUNCATE ON TABLE public."subscription_catalog" TO "service_role";
GRANT UPDATE ON TABLE public."subscription_catalog" TO "service_role";
GRANT DELETE ON TABLE public."subscription_plans" TO "authenticated";
GRANT INSERT ON TABLE public."subscription_plans" TO "authenticated";
GRANT SELECT ON TABLE public."subscription_plans" TO "authenticated";
GRANT UPDATE ON TABLE public."subscription_plans" TO "authenticated";
GRANT DELETE ON TABLE public."subscription_plans" TO "service_role";
GRANT INSERT ON TABLE public."subscription_plans" TO "service_role";
GRANT REFERENCES ON TABLE public."subscription_plans" TO "service_role";
GRANT SELECT ON TABLE public."subscription_plans" TO "service_role";
GRANT TRIGGER ON TABLE public."subscription_plans" TO "service_role";
GRANT TRUNCATE ON TABLE public."subscription_plans" TO "service_role";
GRANT UPDATE ON TABLE public."subscription_plans" TO "service_role";
GRANT DELETE ON TABLE public."tow_company_profiles" TO "anon";
GRANT INSERT ON TABLE public."tow_company_profiles" TO "anon";
GRANT SELECT ON TABLE public."tow_company_profiles" TO "anon";
GRANT UPDATE ON TABLE public."tow_company_profiles" TO "anon";
GRANT DELETE ON TABLE public."tow_company_profiles" TO "authenticated";
GRANT INSERT ON TABLE public."tow_company_profiles" TO "authenticated";
GRANT SELECT ON TABLE public."tow_company_profiles" TO "authenticated";
GRANT UPDATE ON TABLE public."tow_company_profiles" TO "authenticated";
GRANT DELETE ON TABLE public."tow_company_profiles" TO "service_role";
GRANT INSERT ON TABLE public."tow_company_profiles" TO "service_role";
GRANT REFERENCES ON TABLE public."tow_company_profiles" TO "service_role";
GRANT SELECT ON TABLE public."tow_company_profiles" TO "service_role";
GRANT TRIGGER ON TABLE public."tow_company_profiles" TO "service_role";
GRANT TRUNCATE ON TABLE public."tow_company_profiles" TO "service_role";
GRANT UPDATE ON TABLE public."tow_company_profiles" TO "service_role";
GRANT DELETE ON TABLE public."tow_drivers" TO "anon";
GRANT INSERT ON TABLE public."tow_drivers" TO "anon";
GRANT SELECT ON TABLE public."tow_drivers" TO "anon";
GRANT UPDATE ON TABLE public."tow_drivers" TO "anon";
GRANT DELETE ON TABLE public."tow_drivers" TO "authenticated";
GRANT INSERT ON TABLE public."tow_drivers" TO "authenticated";
GRANT SELECT ON TABLE public."tow_drivers" TO "authenticated";
GRANT UPDATE ON TABLE public."tow_drivers" TO "authenticated";
GRANT DELETE ON TABLE public."tow_drivers" TO "service_role";
GRANT INSERT ON TABLE public."tow_drivers" TO "service_role";
GRANT REFERENCES ON TABLE public."tow_drivers" TO "service_role";
GRANT SELECT ON TABLE public."tow_drivers" TO "service_role";
GRANT TRIGGER ON TABLE public."tow_drivers" TO "service_role";
GRANT TRUNCATE ON TABLE public."tow_drivers" TO "service_role";
GRANT UPDATE ON TABLE public."tow_drivers" TO "service_role";
GRANT DELETE ON TABLE public."tow_jobs" TO "anon";
GRANT INSERT ON TABLE public."tow_jobs" TO "anon";
GRANT SELECT ON TABLE public."tow_jobs" TO "anon";
GRANT UPDATE ON TABLE public."tow_jobs" TO "anon";
GRANT DELETE ON TABLE public."tow_jobs" TO "authenticated";
GRANT INSERT ON TABLE public."tow_jobs" TO "authenticated";
GRANT SELECT ON TABLE public."tow_jobs" TO "authenticated";
GRANT UPDATE ON TABLE public."tow_jobs" TO "authenticated";
GRANT DELETE ON TABLE public."tow_jobs" TO "service_role";
GRANT INSERT ON TABLE public."tow_jobs" TO "service_role";
GRANT REFERENCES ON TABLE public."tow_jobs" TO "service_role";
GRANT SELECT ON TABLE public."tow_jobs" TO "service_role";
GRANT TRIGGER ON TABLE public."tow_jobs" TO "service_role";
GRANT TRUNCATE ON TABLE public."tow_jobs" TO "service_role";
GRANT UPDATE ON TABLE public."tow_jobs" TO "service_role";
GRANT DELETE ON TABLE public."tow_trucks" TO "anon";
GRANT INSERT ON TABLE public."tow_trucks" TO "anon";
GRANT SELECT ON TABLE public."tow_trucks" TO "anon";
GRANT UPDATE ON TABLE public."tow_trucks" TO "anon";
GRANT DELETE ON TABLE public."tow_trucks" TO "authenticated";
GRANT INSERT ON TABLE public."tow_trucks" TO "authenticated";
GRANT SELECT ON TABLE public."tow_trucks" TO "authenticated";
GRANT UPDATE ON TABLE public."tow_trucks" TO "authenticated";
GRANT DELETE ON TABLE public."tow_trucks" TO "service_role";
GRANT INSERT ON TABLE public."tow_trucks" TO "service_role";
GRANT REFERENCES ON TABLE public."tow_trucks" TO "service_role";
GRANT SELECT ON TABLE public."tow_trucks" TO "service_role";
GRANT TRIGGER ON TABLE public."tow_trucks" TO "service_role";
GRANT TRUNCATE ON TABLE public."tow_trucks" TO "service_role";
GRANT UPDATE ON TABLE public."tow_trucks" TO "service_role";
GRANT DELETE ON TABLE public."user_notifications" TO "anon";
GRANT INSERT ON TABLE public."user_notifications" TO "anon";
GRANT SELECT ON TABLE public."user_notifications" TO "anon";
GRANT UPDATE ON TABLE public."user_notifications" TO "anon";
GRANT DELETE ON TABLE public."user_notifications" TO "authenticated";
GRANT INSERT ON TABLE public."user_notifications" TO "authenticated";
GRANT SELECT ON TABLE public."user_notifications" TO "authenticated";
GRANT UPDATE ON TABLE public."user_notifications" TO "authenticated";
GRANT DELETE ON TABLE public."user_notifications" TO "service_role";
GRANT INSERT ON TABLE public."user_notifications" TO "service_role";
GRANT REFERENCES ON TABLE public."user_notifications" TO "service_role";
GRANT SELECT ON TABLE public."user_notifications" TO "service_role";
GRANT TRIGGER ON TABLE public."user_notifications" TO "service_role";
GRANT TRUNCATE ON TABLE public."user_notifications" TO "service_role";
GRANT UPDATE ON TABLE public."user_notifications" TO "service_role";
GRANT DELETE ON TABLE public."user_preferences" TO "authenticated";
GRANT INSERT ON TABLE public."user_preferences" TO "authenticated";
GRANT SELECT ON TABLE public."user_preferences" TO "authenticated";
GRANT UPDATE ON TABLE public."user_preferences" TO "authenticated";
GRANT DELETE ON TABLE public."user_preferences" TO "service_role";
GRANT INSERT ON TABLE public."user_preferences" TO "service_role";
GRANT REFERENCES ON TABLE public."user_preferences" TO "service_role";
GRANT SELECT ON TABLE public."user_preferences" TO "service_role";
GRANT TRIGGER ON TABLE public."user_preferences" TO "service_role";
GRANT TRUNCATE ON TABLE public."user_preferences" TO "service_role";
GRANT UPDATE ON TABLE public."user_preferences" TO "service_role";
GRANT INSERT ON TABLE public."vehicle_appraisals" TO "anon";
GRANT SELECT ON TABLE public."vehicle_appraisals" TO "anon";
GRANT INSERT ON TABLE public."vehicle_appraisals" TO "authenticated";
GRANT SELECT ON TABLE public."vehicle_appraisals" TO "authenticated";
GRANT DELETE ON TABLE public."vehicle_appraisals" TO "service_role";
GRANT INSERT ON TABLE public."vehicle_appraisals" TO "service_role";
GRANT REFERENCES ON TABLE public."vehicle_appraisals" TO "service_role";
GRANT SELECT ON TABLE public."vehicle_appraisals" TO "service_role";
GRANT TRIGGER ON TABLE public."vehicle_appraisals" TO "service_role";
GRANT TRUNCATE ON TABLE public."vehicle_appraisals" TO "service_role";
GRANT UPDATE ON TABLE public."vehicle_appraisals" TO "service_role";
GRANT INSERT ON TABLE public."vehicle_deal_records" TO "anon";
GRANT SELECT ON TABLE public."vehicle_deal_records" TO "anon";
GRANT INSERT ON TABLE public."vehicle_deal_records" TO "authenticated";
GRANT SELECT ON TABLE public."vehicle_deal_records" TO "authenticated";
GRANT DELETE ON TABLE public."vehicle_deal_records" TO "service_role";
GRANT INSERT ON TABLE public."vehicle_deal_records" TO "service_role";
GRANT REFERENCES ON TABLE public."vehicle_deal_records" TO "service_role";
GRANT SELECT ON TABLE public."vehicle_deal_records" TO "service_role";
GRANT TRIGGER ON TABLE public."vehicle_deal_records" TO "service_role";
GRANT TRUNCATE ON TABLE public."vehicle_deal_records" TO "service_role";
GRANT UPDATE ON TABLE public."vehicle_deal_records" TO "service_role";
GRANT INSERT ON TABLE public."vehicle_inspection_photos" TO "anon";
GRANT SELECT ON TABLE public."vehicle_inspection_photos" TO "anon";
GRANT INSERT ON TABLE public."vehicle_inspection_photos" TO "authenticated";
GRANT SELECT ON TABLE public."vehicle_inspection_photos" TO "authenticated";
GRANT DELETE ON TABLE public."vehicle_inspection_photos" TO "service_role";
GRANT INSERT ON TABLE public."vehicle_inspection_photos" TO "service_role";
GRANT REFERENCES ON TABLE public."vehicle_inspection_photos" TO "service_role";
GRANT SELECT ON TABLE public."vehicle_inspection_photos" TO "service_role";
GRANT TRIGGER ON TABLE public."vehicle_inspection_photos" TO "service_role";
GRANT TRUNCATE ON TABLE public."vehicle_inspection_photos" TO "service_role";
GRANT UPDATE ON TABLE public."vehicle_inspection_photos" TO "service_role";
GRANT INSERT ON TABLE public."vehicle_inspections" TO "anon";
GRANT SELECT ON TABLE public."vehicle_inspections" TO "anon";
GRANT UPDATE ON TABLE public."vehicle_inspections" TO "anon";
GRANT INSERT ON TABLE public."vehicle_inspections" TO "authenticated";
GRANT SELECT ON TABLE public."vehicle_inspections" TO "authenticated";
GRANT DELETE ON TABLE public."vehicle_inspections" TO "service_role";
GRANT INSERT ON TABLE public."vehicle_inspections" TO "service_role";
GRANT REFERENCES ON TABLE public."vehicle_inspections" TO "service_role";
GRANT SELECT ON TABLE public."vehicle_inspections" TO "service_role";
GRANT TRIGGER ON TABLE public."vehicle_inspections" TO "service_role";
GRANT TRUNCATE ON TABLE public."vehicle_inspections" TO "service_role";
GRANT UPDATE ON TABLE public."vehicle_inspections" TO "service_role";
GRANT DELETE ON TABLE public."vehicle_lifecycle_events" TO "authenticated";
GRANT INSERT ON TABLE public."vehicle_lifecycle_events" TO "authenticated";
GRANT SELECT ON TABLE public."vehicle_lifecycle_events" TO "authenticated";
GRANT DELETE ON TABLE public."vehicle_lifecycle_events" TO "service_role";
GRANT INSERT ON TABLE public."vehicle_lifecycle_events" TO "service_role";
GRANT REFERENCES ON TABLE public."vehicle_lifecycle_events" TO "service_role";
GRANT SELECT ON TABLE public."vehicle_lifecycle_events" TO "service_role";
GRANT TRIGGER ON TABLE public."vehicle_lifecycle_events" TO "service_role";
GRANT TRUNCATE ON TABLE public."vehicle_lifecycle_events" TO "service_role";
GRANT UPDATE ON TABLE public."vehicle_lifecycle_events" TO "service_role";
GRANT DELETE ON TABLE public."vehicle_maintenance" TO "anon";
GRANT INSERT ON TABLE public."vehicle_maintenance" TO "anon";
GRANT SELECT ON TABLE public."vehicle_maintenance" TO "anon";
GRANT UPDATE ON TABLE public."vehicle_maintenance" TO "anon";
GRANT DELETE ON TABLE public."vehicle_maintenance" TO "authenticated";
GRANT INSERT ON TABLE public."vehicle_maintenance" TO "authenticated";
GRANT SELECT ON TABLE public."vehicle_maintenance" TO "authenticated";
GRANT UPDATE ON TABLE public."vehicle_maintenance" TO "authenticated";
GRANT DELETE ON TABLE public."vehicle_maintenance" TO "service_role";
GRANT INSERT ON TABLE public."vehicle_maintenance" TO "service_role";
GRANT REFERENCES ON TABLE public."vehicle_maintenance" TO "service_role";
GRANT SELECT ON TABLE public."vehicle_maintenance" TO "service_role";
GRANT TRIGGER ON TABLE public."vehicle_maintenance" TO "service_role";
GRANT TRUNCATE ON TABLE public."vehicle_maintenance" TO "service_role";
GRANT UPDATE ON TABLE public."vehicle_maintenance" TO "service_role";
GRANT DELETE ON TABLE public."vehicle_ownership_events" TO "authenticated";
GRANT INSERT ON TABLE public."vehicle_ownership_events" TO "authenticated";
GRANT SELECT ON TABLE public."vehicle_ownership_events" TO "authenticated";
GRANT DELETE ON TABLE public."vehicle_ownership_events" TO "service_role";
GRANT INSERT ON TABLE public."vehicle_ownership_events" TO "service_role";
GRANT REFERENCES ON TABLE public."vehicle_ownership_events" TO "service_role";
GRANT SELECT ON TABLE public."vehicle_ownership_events" TO "service_role";
GRANT TRIGGER ON TABLE public."vehicle_ownership_events" TO "service_role";
GRANT TRUNCATE ON TABLE public."vehicle_ownership_events" TO "service_role";
GRANT UPDATE ON TABLE public."vehicle_ownership_events" TO "service_role";
GRANT DELETE ON TABLE public."vehicle_recall_records" TO "authenticated";
GRANT INSERT ON TABLE public."vehicle_recall_records" TO "authenticated";
GRANT SELECT ON TABLE public."vehicle_recall_records" TO "authenticated";
GRANT DELETE ON TABLE public."vehicle_recall_records" TO "service_role";
GRANT INSERT ON TABLE public."vehicle_recall_records" TO "service_role";
GRANT REFERENCES ON TABLE public."vehicle_recall_records" TO "service_role";
GRANT SELECT ON TABLE public."vehicle_recall_records" TO "service_role";
GRANT TRIGGER ON TABLE public."vehicle_recall_records" TO "service_role";
GRANT TRUNCATE ON TABLE public."vehicle_recall_records" TO "service_role";
GRANT UPDATE ON TABLE public."vehicle_recall_records" TO "service_role";
GRANT DELETE ON TABLE public."vehicle_reports" TO "anon";
GRANT INSERT ON TABLE public."vehicle_reports" TO "anon";
GRANT SELECT ON TABLE public."vehicle_reports" TO "anon";
GRANT UPDATE ON TABLE public."vehicle_reports" TO "anon";
GRANT DELETE ON TABLE public."vehicle_reports" TO "authenticated";
GRANT INSERT ON TABLE public."vehicle_reports" TO "authenticated";
GRANT SELECT ON TABLE public."vehicle_reports" TO "authenticated";
GRANT DELETE ON TABLE public."vehicle_reports" TO "service_role";
GRANT INSERT ON TABLE public."vehicle_reports" TO "service_role";
GRANT REFERENCES ON TABLE public."vehicle_reports" TO "service_role";
GRANT SELECT ON TABLE public."vehicle_reports" TO "service_role";
GRANT TRIGGER ON TABLE public."vehicle_reports" TO "service_role";
GRANT TRUNCATE ON TABLE public."vehicle_reports" TO "service_role";
GRANT UPDATE ON TABLE public."vehicle_reports" TO "service_role";
GRANT DELETE ON TABLE public."vehicle_service_reminders" TO "authenticated";
GRANT INSERT ON TABLE public."vehicle_service_reminders" TO "authenticated";
GRANT SELECT ON TABLE public."vehicle_service_reminders" TO "authenticated";
GRANT DELETE ON TABLE public."vehicle_service_reminders" TO "service_role";
GRANT INSERT ON TABLE public."vehicle_service_reminders" TO "service_role";
GRANT REFERENCES ON TABLE public."vehicle_service_reminders" TO "service_role";
GRANT SELECT ON TABLE public."vehicle_service_reminders" TO "service_role";
GRANT TRIGGER ON TABLE public."vehicle_service_reminders" TO "service_role";
GRANT TRUNCATE ON TABLE public."vehicle_service_reminders" TO "service_role";
GRANT UPDATE ON TABLE public."vehicle_service_reminders" TO "service_role";
GRANT DELETE ON TABLE public."vehicles" TO "anon";
GRANT INSERT ON TABLE public."vehicles" TO "anon";
GRANT SELECT ON TABLE public."vehicles" TO "anon";
GRANT UPDATE ON TABLE public."vehicles" TO "anon";
GRANT DELETE ON TABLE public."vehicles" TO "authenticated";
GRANT INSERT ON TABLE public."vehicles" TO "authenticated";
GRANT SELECT ON TABLE public."vehicles" TO "authenticated";
GRANT UPDATE ON TABLE public."vehicles" TO "authenticated";
GRANT DELETE ON TABLE public."vehicles" TO "service_role";
GRANT INSERT ON TABLE public."vehicles" TO "service_role";
GRANT REFERENCES ON TABLE public."vehicles" TO "service_role";
GRANT SELECT ON TABLE public."vehicles" TO "service_role";
GRANT TRIGGER ON TABLE public."vehicles" TO "service_role";
GRANT TRUNCATE ON TABLE public."vehicles" TO "service_role";
GRANT UPDATE ON TABLE public."vehicles" TO "service_role";
GRANT UPDATE ("assigned_to") ON TABLE public."ai_conversations" TO "authenticated";
GRANT UPDATE ("ended_at") ON TABLE public."ai_conversations" TO "authenticated";
GRANT UPDATE ("metadata") ON TABLE public."ai_conversations" TO "authenticated";
GRANT UPDATE ("status") ON TABLE public."ai_conversations" TO "authenticated";
GRANT UPDATE ("subject") ON TABLE public."ai_conversations" TO "authenticated";
GRANT INSERT ("account_label") ON TABLE public."dealer_auction_connections" TO "authenticated";
GRANT UPDATE ("account_label") ON TABLE public."dealer_auction_connections" TO "authenticated";
GRANT INSERT ("auction_key") ON TABLE public."dealer_auction_connections" TO "authenticated";
GRANT INSERT ("auction_name") ON TABLE public."dealer_auction_connections" TO "authenticated";
GRANT UPDATE ("enabled_for_search") ON TABLE public."dealer_auction_connections" TO "authenticated";
GRANT INSERT ("organization_id") ON TABLE public."dealer_auction_connections" TO "authenticated";
GRANT INSERT ("requested_by") ON TABLE public."dealer_auction_connections" TO "authenticated";
GRANT UPDATE ("updated_at") ON TABLE public."dealer_auction_connections" TO "authenticated";
GRANT INSERT ("break_type") ON TABLE public."employee_time_breaks" TO "authenticated";
GRANT UPDATE ("ended_at") ON TABLE public."employee_time_breaks" TO "authenticated";
GRANT INSERT ("organization_id") ON TABLE public."employee_time_breaks" TO "authenticated";
GRANT INSERT ("time_entry_id") ON TABLE public."employee_time_breaks" TO "authenticated";
GRANT INSERT ("branch_id") ON TABLE public."employee_time_entries" TO "authenticated";
GRANT UPDATE ("clocked_in_at") ON TABLE public."employee_time_entries" TO "authenticated";
GRANT UPDATE ("clocked_out_at") ON TABLE public."employee_time_entries" TO "authenticated";
GRANT INSERT ("department") ON TABLE public."employee_time_entries" TO "authenticated";
GRANT INSERT ("organization_id") ON TABLE public."employee_time_entries" TO "authenticated";
GRANT INSERT ("user_id") ON TABLE public."employee_time_entries" TO "authenticated";
GRANT INSERT ("accepts_referrals") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT UPDATE ("accepts_referrals") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT INSERT ("categories") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT UPDATE ("categories") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT INSERT ("city") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT UPDATE ("city") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT INSERT ("company_name") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT UPDATE ("company_name") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT INSERT ("contact_email") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT UPDATE ("contact_email") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT INSERT ("contact_phone") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT UPDATE ("contact_phone") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT INSERT ("created_by") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT INSERT ("description") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT UPDATE ("description") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT INSERT ("organization_id") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT INSERT ("postal_code") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT UPDATE ("postal_code") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT INSERT ("service_radius_miles") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT UPDATE ("service_radius_miles") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT INSERT ("state") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT UPDATE ("state") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT INSERT ("street_address") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT UPDATE ("street_address") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT UPDATE ("updated_at") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT INSERT ("website_url") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT UPDATE ("website_url") ON TABLE public."network_provider_profiles" TO "authenticated";
GRANT UPDATE ("job_title") ON TABLE public."organization_memberships" TO "authenticated";
GRANT UPDATE ("role") ON TABLE public."organization_memberships" TO "authenticated";
GRANT UPDATE ("name") ON TABLE public."organizations" TO "authenticated";
GRANT UPDATE ("organization_type") ON TABLE public."organizations" TO "authenticated";
GRANT SELECT ("branch_id") ON TABLE public."parts_inventory" TO "authenticated";
GRANT SELECT ("category") ON TABLE public."parts_inventory" TO "authenticated";
GRANT SELECT ("created_at") ON TABLE public."parts_inventory" TO "authenticated";
GRANT SELECT ("created_by") ON TABLE public."parts_inventory" TO "authenticated";
GRANT SELECT ("description") ON TABLE public."parts_inventory" TO "authenticated";
GRANT SELECT ("id") ON TABLE public."parts_inventory" TO "authenticated";
GRANT SELECT ("is_active") ON TABLE public."parts_inventory" TO "authenticated";
GRANT SELECT ("location") ON TABLE public."parts_inventory" TO "authenticated";
GRANT SELECT ("on_hand") ON TABLE public."parts_inventory" TO "authenticated";
GRANT UPDATE ("on_hand") ON TABLE public."parts_inventory" TO "authenticated";
GRANT SELECT ("organization_id") ON TABLE public."parts_inventory" TO "authenticated";
GRANT SELECT ("part_number") ON TABLE public."parts_inventory" TO "authenticated";
GRANT SELECT ("reorder_point") ON TABLE public."parts_inventory" TO "authenticated";
GRANT SELECT ("sku") ON TABLE public."parts_inventory" TO "authenticated";
GRANT SELECT ("updated_at") ON TABLE public."parts_inventory" TO "authenticated";
GRANT UPDATE ("updated_at") ON TABLE public."parts_inventory" TO "authenticated";
GRANT SELECT ("created_at") ON TABLE public."parts_inventory_movements" TO "authenticated";
GRANT SELECT ("created_by") ON TABLE public."parts_inventory_movements" TO "authenticated";
GRANT SELECT ("id") ON TABLE public."parts_inventory_movements" TO "authenticated";
GRANT SELECT ("inventory_item_id") ON TABLE public."parts_inventory_movements" TO "authenticated";
GRANT SELECT ("movement_type") ON TABLE public."parts_inventory_movements" TO "authenticated";
GRANT SELECT ("notes") ON TABLE public."parts_inventory_movements" TO "authenticated";
GRANT SELECT ("organization_id") ON TABLE public."parts_inventory_movements" TO "authenticated";
GRANT SELECT ("purchase_order_line_id") ON TABLE public."parts_inventory_movements" TO "authenticated";
GRANT SELECT ("quantity_delta") ON TABLE public."parts_inventory_movements" TO "authenticated";
GRANT UPDATE ("acquisition_method") ON TABLE public."vehicle_deal_records" TO "authenticated";
GRANT UPDATE ("auction_lot_number") ON TABLE public."vehicle_deal_records" TO "authenticated";
GRANT UPDATE ("auction_name") ON TABLE public."vehicle_deal_records" TO "authenticated";
GRANT UPDATE ("buyer_name") ON TABLE public."vehicle_deal_records" TO "authenticated";
GRANT UPDATE ("notes") ON TABLE public."vehicle_deal_records" TO "authenticated";
GRANT UPDATE ("purchase_odometer") ON TABLE public."vehicle_deal_records" TO "authenticated";
GRANT UPDATE ("purchased_at") ON TABLE public."vehicle_deal_records" TO "authenticated";
GRANT UPDATE ("sale_channel") ON TABLE public."vehicle_deal_records" TO "authenticated";
GRANT UPDATE ("sale_odometer") ON TABLE public."vehicle_deal_records" TO "authenticated";
GRANT UPDATE ("seller_name") ON TABLE public."vehicle_deal_records" TO "authenticated";
GRANT UPDATE ("sold_at") ON TABLE public."vehicle_deal_records" TO "authenticated";
GRANT UPDATE ("updated_at") ON TABLE public."vehicle_deal_records" TO "authenticated";
GRANT UPDATE ("updated_by") ON TABLE public."vehicle_deal_records" TO "authenticated";
GRANT UPDATE ("checklist") ON TABLE public."vehicle_inspections" TO "authenticated";
GRANT UPDATE ("completed_at") ON TABLE public."vehicle_inspections" TO "authenticated";
GRANT UPDATE ("completed_by") ON TABLE public."vehicle_inspections" TO "authenticated";
GRANT UPDATE ("damage_summary") ON TABLE public."vehicle_inspections" TO "authenticated";
GRANT UPDATE ("inspection_date") ON TABLE public."vehicle_inspections" TO "authenticated";
GRANT UPDATE ("inspection_type") ON TABLE public."vehicle_inspections" TO "authenticated";
GRANT UPDATE ("notes") ON TABLE public."vehicle_inspections" TO "authenticated";
GRANT UPDATE ("odometer") ON TABLE public."vehicle_inspections" TO "authenticated";
GRANT UPDATE ("overall_condition") ON TABLE public."vehicle_inspections" TO "authenticated";
GRANT UPDATE ("status") ON TABLE public."vehicle_inspections" TO "authenticated";
GRANT UPDATE ("updated_at") ON TABLE public."vehicle_inspections" TO "authenticated";
GRANT UPDATE ("last_checked_at") ON TABLE public."vehicle_recall_records" TO "authenticated";
GRANT UPDATE ("notes") ON TABLE public."vehicle_recall_records" TO "authenticated";
GRANT UPDATE ("status") ON TABLE public."vehicle_recall_records" TO "authenticated";
GRANT UPDATE ("updated_at") ON TABLE public."vehicle_recall_records" TO "authenticated";
GRANT UPDATE ("verified_at") ON TABLE public."vehicle_recall_records" TO "authenticated";
GRANT UPDATE ("imported_at") ON TABLE public."vehicle_reports" TO "authenticated";
GRANT UPDATE ("provider_order_id") ON TABLE public."vehicle_reports" TO "authenticated";
GRANT UPDATE ("provider_reference") ON TABLE public."vehicle_reports" TO "authenticated";
GRANT UPDATE ("report_data") ON TABLE public."vehicle_reports" TO "authenticated";
GRANT UPDATE ("report_notes") ON TABLE public."vehicle_reports" TO "authenticated";
GRANT UPDATE ("report_status") ON TABLE public."vehicle_reports" TO "authenticated";
GRANT UPDATE ("report_type") ON TABLE public."vehicle_reports" TO "authenticated";
GRANT UPDATE ("source_url") ON TABLE public."vehicle_reports" TO "authenticated";
GRANT UPDATE ("completed_at") ON TABLE public."vehicle_service_reminders" TO "authenticated";
GRANT UPDATE ("completed_by") ON TABLE public."vehicle_service_reminders" TO "authenticated";
GRANT UPDATE ("description") ON TABLE public."vehicle_service_reminders" TO "authenticated";
GRANT UPDATE ("due_date") ON TABLE public."vehicle_service_reminders" TO "authenticated";
GRANT UPDATE ("due_mileage") ON TABLE public."vehicle_service_reminders" TO "authenticated";
GRANT UPDATE ("reminder_type") ON TABLE public."vehicle_service_reminders" TO "authenticated";
GRANT UPDATE ("status") ON TABLE public."vehicle_service_reminders" TO "authenticated";
GRANT UPDATE ("updated_at") ON TABLE public."vehicle_service_reminders" TO "authenticated";
GRANT EXECUTE ON FUNCTION "private"."employee_manager_correct_time"(p_time_entry_id uuid, p_clocked_in_at timestamp with time zone, p_clocked_out_at timestamp with time zone, p_reason text) TO "authenticated";
GRANT EXECUTE ON FUNCTION "private"."has_org_branch_access"(p_organization_id uuid, p_branch_id uuid, p_department text) TO "authenticated";
GRANT EXECUTE ON FUNCTION "private"."has_org_module_access"(p_organization_id uuid, p_product_codes text[]) TO "authenticated";
GRANT EXECUTE ON FUNCTION "private"."has_org_permission"(p_organization_id uuid, p_permission text) TO "authenticated";
GRANT EXECUTE ON FUNCTION "private"."is_branch_manager"(p_organization_id uuid, p_branch_id uuid) TO "authenticated";
GRANT EXECUTE ON FUNCTION "private"."is_customer_portal_customer"(p_organization_id uuid, p_customer_id uuid) TO "authenticated";
GRANT EXECUTE ON FUNCTION "private"."is_customer_portal_document"(p_organization_id uuid, p_document_id uuid) TO "authenticated";
GRANT EXECUTE ON FUNCTION "private"."is_org_admin"(p_organization_id uuid) TO "authenticated";
GRANT EXECUTE ON FUNCTION "private"."is_org_creator_for_membership"(p_organization_id uuid) TO "authenticated";
GRANT EXECUTE ON FUNCTION "private"."is_org_owner"(p_organization_id uuid) TO "authenticated";
GRANT EXECUTE ON FUNCTION "private"."is_platform_admin"() TO "authenticated";
GRANT EXECUTE ON FUNCTION "private"."record_activity_event"() TO PUBLIC;
GRANT EXECUTE ON FUNCTION "public"."apply_po_receipt_to_inventory"() TO PUBLIC;
GRANT EXECUTE ON FUNCTION "public"."apply_po_receipt_to_inventory"() TO "anon";
GRANT EXECUTE ON FUNCTION "public"."apply_po_receipt_to_inventory"() TO "authenticated";
GRANT EXECUTE ON FUNCTION "public"."apply_po_receipt_to_inventory"() TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."consume_customer_progress_view"(p_link_id uuid, p_organization_id uuid, p_max_per_minute integer) TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."create_parts_purchase_order"(p_organization_id uuid, p_po_number text, p_vendor_name text, p_expected_date date, p_branch_id uuid, p_tax_amount numeric, p_notes text, p_lines jsonb) TO "authenticated";
GRANT EXECUTE ON FUNCTION "public"."create_parts_purchase_order"(p_organization_id uuid, p_po_number text, p_vendor_name text, p_expected_date date, p_branch_id uuid, p_tax_amount numeric, p_notes text, p_lines jsonb) TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."employee_clock_in"(p_organization_id uuid, p_branch_id uuid, p_department text) TO "authenticated";
GRANT EXECUTE ON FUNCTION "public"."employee_clock_in"(p_organization_id uuid, p_branch_id uuid, p_department text) TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."employee_clock_out"(p_time_entry_id uuid) TO "authenticated";
GRANT EXECUTE ON FUNCTION "public"."employee_clock_out"(p_time_entry_id uuid) TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."employee_end_break"(p_time_entry_id uuid) TO "authenticated";
GRANT EXECUTE ON FUNCTION "public"."employee_end_break"(p_time_entry_id uuid) TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."employee_manager_correct_time"(p_time_entry_id uuid, p_clocked_in_at timestamp with time zone, p_clocked_out_at timestamp with time zone, p_reason text) TO "authenticated";
GRANT EXECUTE ON FUNCTION "public"."employee_manager_correct_time"(p_time_entry_id uuid, p_clocked_in_at timestamp with time zone, p_clocked_out_at timestamp with time zone, p_reason text) TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."employee_start_break"(p_time_entry_id uuid, p_break_type text) TO "authenticated";
GRANT EXECUTE ON FUNCTION "public"."employee_start_break"(p_time_entry_id uuid, p_break_type text) TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."generate_due_follow_up_task"(p_schedule_id uuid) TO "authenticated";
GRANT EXECUTE ON FUNCTION "public"."generate_due_follow_up_task"(p_schedule_id uuid) TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."guard_collections_client_transitions"() TO PUBLIC;
GRANT EXECUTE ON FUNCTION "public"."guard_collections_client_transitions"() TO "anon";
GRANT EXECUTE ON FUNCTION "public"."guard_collections_client_transitions"() TO "authenticated";
GRANT EXECUTE ON FUNCTION "public"."guard_collections_client_transitions"() TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."guard_financial_transaction_update"() TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."guard_financial_transaction_update"() TO "authenticated";
GRANT EXECUTE ON FUNCTION "public"."guard_founding_owner_flag"() TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."post_ar_ap_payment_to_ledger"() TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."prevent_ar_ap_payment_mutation"() TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."receive_purchase_order_line"(p_purchase_order_line_id uuid, p_quantity_received numeric, p_notes text) TO "authenticated";
GRANT EXECUTE ON FUNCTION "public"."receive_purchase_order_line"(p_purchase_order_line_id uuid, p_quantity_received numeric, p_notes text) TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."receive_purchase_order_stock"(p_line_id uuid, p_quantity numeric) TO "authenticated";
GRANT EXECUTE ON FUNCTION "public"."receive_purchase_order_stock"(p_line_id uuid, p_quantity numeric) TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."record_customer_email_consent"(p_organization_id uuid, p_customer_id uuid, p_enabled boolean, p_source text, p_notes text, p_actor_user_id uuid) TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."record_parts_inventory_movement"(p_inventory_item_id uuid, p_quantity_delta numeric, p_movement_type text, p_unit_cost numeric, p_notes text) TO "authenticated";
GRANT EXECUTE ON FUNCTION "public"."record_parts_inventory_movement"(p_inventory_item_id uuid, p_quantity_delta numeric, p_movement_type text, p_unit_cost numeric, p_notes text) TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."run_autointel_daily_workflows"() TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."set_updated_at"() TO PUBLIC;
GRANT EXECUTE ON FUNCTION "public"."set_updated_at"() TO "anon";
GRANT EXECUTE ON FUNCTION "public"."set_updated_at"() TO "authenticated";
GRANT EXECUTE ON FUNCTION "public"."set_updated_at"() TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."start_first_workspace_trial"() TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."validate_ar_ap_document"() TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."validate_financial_transaction_links"() TO "service_role";
GRANT EXECUTE ON FUNCTION "public"."validate_financial_transaction_links"() TO "authenticated";
REVOKE ALL ON SCHEMA private FROM PUBLIC, anon, authenticated, service_role;
GRANT USAGE ON SCHEMA private TO authenticated;
DO $verify$
BEGIN
 IF (SELECT count(*) FROM pg_tables WHERE schemaname='public') <> 73 THEN RAISE EXCEPTION 'table count mismatch'; END IF;
 IF EXISTS (SELECT 1 FROM pg_tables WHERE schemaname='public' AND NOT rowsecurity) THEN RAISE EXCEPTION 'RLS missing'; END IF;
 IF (SELECT count(*) FROM pg_policies WHERE schemaname='public') <> 342 THEN RAISE EXCEPTION 'policy count mismatch'; END IF;
 IF (SELECT count(*) FROM pg_views WHERE schemaname='public') <> 9 THEN RAISE EXCEPTION 'view count mismatch'; END IF;
END $verify$;
COMMIT;
