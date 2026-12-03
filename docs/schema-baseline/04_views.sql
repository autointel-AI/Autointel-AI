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
