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
