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
