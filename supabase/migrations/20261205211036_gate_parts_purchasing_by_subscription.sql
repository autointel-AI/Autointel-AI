-- Enforce the Parts Inventory subscription at the database boundary.
-- These restrictive policies compose with existing organization, role, and branch policies.
CREATE POLICY module_entitlement_gate_parts_inventory
  ON public.parts_inventory
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (private.has_org_module_access(organization_id, ARRAY['parts_inventory']::text[]))
  WITH CHECK (private.has_org_module_access(organization_id, ARRAY['parts_inventory']::text[]));

CREATE POLICY module_entitlement_gate_parts_inventory_movements
  ON public.parts_inventory_movements
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (private.has_org_module_access(organization_id, ARRAY['parts_inventory']::text[]))
  WITH CHECK (private.has_org_module_access(organization_id, ARRAY['parts_inventory']::text[]));

CREATE POLICY module_entitlement_gate_purchase_orders
  ON public.purchase_orders
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (private.has_org_module_access(organization_id, ARRAY['parts_inventory']::text[]))
  WITH CHECK (private.has_org_module_access(organization_id, ARRAY['parts_inventory']::text[]));

CREATE POLICY module_entitlement_gate_purchase_order_lines
  ON public.purchase_order_lines
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (private.has_org_module_access(organization_id, ARRAY['parts_inventory']::text[]))
  WITH CHECK (private.has_org_module_access(organization_id, ARRAY['parts_inventory']::text[]));
