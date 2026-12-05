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
