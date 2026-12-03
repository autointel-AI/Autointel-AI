# Function ownership and database object inventory

Read-only catalog metadata captured 2026-12-02. No business data.

## Function security and ownership

- `private.apply_customer_estimate_approval()`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=public, private`
- `private.audit_employee_time_change()`: owner `postgres`; SECURITY DEFINER = true; settings: `search_path=public, private, pg_temp`
- `private.enforce_employee_time_changes()`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=public, private, pg_temp`
- `private.enforce_parts_inventory_on_hand_change()`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=public, private, pg_temp`
- `private.fill_parts_inventory_movement_cost()`: owner `postgres`; SECURITY DEFINER = true; settings: `search_path=public, private, pg_temp`
- `private.guard_customer_portal_action_insert()`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=public, private`
- `private.guard_vehicle_inspection_update()`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=""`
- `private.has_org_module_access(p_organization_id uuid, p_product_codes text[])`: owner `postgres`; SECURITY DEFINER = true; settings: `search_path=""`
- `private.is_org_admin(p_organization_id uuid)`: owner `postgres`; SECURITY DEFINER = true; settings: `search_path=""`
- `private.is_org_creator_for_membership(p_organization_id uuid)`: owner `postgres`; SECURITY DEFINER = true; settings: `search_path=""`
- `private.is_org_owner(p_organization_id uuid)`: owner `postgres`; SECURITY DEFINER = true; settings: `search_path=""`
- `private.is_platform_admin()`: owner `postgres`; SECURITY DEFINER = true; settings: `search_path=""`
- `private.record_activity_event()`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=""`
- `private.sync_vehicle_appraisal_lifecycle_event()`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=""`
- `private.sync_vehicle_deal_record_lifecycle_event()`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=""`
- `private.sync_vehicle_estimate_lifecycle_event()`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=""`
- `private.sync_vehicle_financial_transaction_lifecycle_event()`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=""`
- `private.sync_vehicle_inspection_lifecycle_event()`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=""`
- `private.sync_vehicle_lifecycle_event()`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=""`
- `public.apply_po_receipt_to_inventory()`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=public`
- `public.create_parts_purchase_order(p_organization_id uuid, p_po_number text, p_vendor_name text, p_expected_date date, p_branch_id uuid, p_tax_amount numeric, p_notes text, p_lines jsonb)`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=public, private, pg_temp`
- `public.employee_clock_in(p_organization_id uuid, p_branch_id uuid, p_department text)`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=public, private, pg_temp`
- `public.employee_clock_out(p_time_entry_id uuid)`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=public, private, pg_temp`
- `public.employee_end_break(p_time_entry_id uuid)`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=public, private, pg_temp`
- `public.employee_manager_correct_time(p_time_entry_id uuid, p_clocked_in_at timestamp with time zone, p_clocked_out_at timestamp with time zone, p_reason text)`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=public, private, pg_temp`
- `public.employee_start_break(p_time_entry_id uuid, p_break_type text)`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=public, private, pg_temp`
- `public.generate_due_follow_up_task(p_schedule_id uuid)`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=public, pg_temp`
- `public.guard_collections_client_transitions()`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=public`
- `public.guard_financial_transaction_update()`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=pg_catalog, public`
- `public.post_ar_ap_payment_to_ledger()`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=pg_catalog, public`
- `public.prevent_ar_ap_payment_mutation()`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=pg_catalog, public`
- `public.receive_purchase_order_line(p_purchase_order_line_id uuid, p_quantity_received numeric, p_notes text)`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=public, private, pg_temp`
- `public.receive_purchase_order_stock(p_line_id uuid, p_quantity numeric)`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=public, pg_temp`
- `public.record_parts_inventory_movement(p_inventory_item_id uuid, p_quantity_delta numeric, p_movement_type text, p_unit_cost numeric, p_notes text)`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=public, private, pg_temp`
- `public.rls_auto_enable()`: owner `postgres`; SECURITY DEFINER = true; settings: `search_path=pg_catalog`
- `public.run_autointel_daily_workflows()`: owner `postgres`; SECURITY DEFINER = true; settings: `search_path=public, pg_temp`
- `public.set_updated_at()`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=""`
- `public.validate_ar_ap_document()`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=pg_catalog, public`
- `public.validate_financial_transaction_links()`: owner `postgres`; SECURITY DEFINER = false; settings: `search_path=pg_catalog, public`

## Additional relation kinds

- None found.

## User-defined types

- No standalone public/private enum, domain, composite, or range types were found. PostgreSQL's automatically generated row types for tables and views are excluded.
