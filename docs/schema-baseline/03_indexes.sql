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
