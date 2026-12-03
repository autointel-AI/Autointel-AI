# Production schema inventory — public tables

Read-only catalog inventory captured 2026-12-02 from Supabase project `iseyjqytytbsdzshsqpz`. This document contains schema metadata only; no business records are included. It is an inventory aid, not executable DDL. Column nullability and every constraint must still be verified against PostgreSQL catalogs before generating a baseline.

### public.organizations

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `name`: `text` check `length(TRIM(BOTH FROM name)) >= 2 AND length(TRIM(BOTH FROM name)) <= 160`
- `organization_type`: `text` check `organization_type = ANY (ARRAY['dealer'::text, 'body_shop'::text, 'fleet'::text, 'platform'::text, 'towing_company'::text])`
- `created_by`: `uuid`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
- `subscription_enforcement_enabled`: `boolean` default `false`
Primary key: `id`

Foreign keys:
- `organizations_created_by_fkey`: (`created_by`) → `auth.users` (`id`)

### public.organization_memberships

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `user_id`: `uuid`
- `role`: `text` check `role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text, 'staff'::text, 'dispatcher'::text, 'driver'::text])`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `organization_memberships_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `organization_memberships_user_id_fkey`: (`user_id`) → `auth.users` (`id`)

### public.vehicles

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `vin`: `text` check `length(regexp_replace(upper(vin), '[^A-HJ-NPR-Z0-9]'::text, ''::text, 'g'::text)) = 17`
- `year`: `integer` check `year >= 1886 AND year <= 2100`
- `make`: `text`
- `model`: `text`
- `trim`: `text`
- `mileage`: `integer` check `mileage IS NULL OR mileage >= 0`
- `stock_number`: `text`
- `status`: `text` default `'in_stock'::text` check `status = ANY (ARRAY['in_stock'::text, 'in_repair'::text, 'sold'::text, 'rented'::text, 'archived'::text])`
- `notes`: `text`
- `created_by`: `uuid`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
- `exterior_color`: `text`
- `interior_color`: `text`
- `body_style`: `text`
- `drivetrain`: `text`
- `engine`: `text`
- `transmission`: `text`
- `customer_id`: `uuid`
- `branch_id`: `uuid`
Primary key: `id`

Foreign keys:
- `vehicles_branch_org_fk`: (`branch_id`, `organization_id`) → `public.organization_branches` (`id`, `organization_id`)
- `vehicles_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `vehicles_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `vehicles_customer_org_fk`: (`customer_id`, `organization_id`) → `public.customers` (`id`, `organization_id`)

### public.repair_orders

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `vehicle_id`: `uuid`
- `repair_order_number`: `text`
- `customer_name`: `text`
- `customer_email`: `text`
- `customer_phone`: `text`
- `complaint`: `text`
- `diagnosis`: `text`
- `status`: `text` default `'open'::text` check `status = ANY (ARRAY['open'::text, 'in_progress'::text, 'waiting_parts'::text, 'completed'::text, 'closed'::text, 'cancelled'::text])`
- `opened_at`: `timestamp with time zone` default `now()`
- `completed_at`: `timestamp with time zone`
- `created_by`: `uuid`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
- `customer_id`: `uuid`
- `branch_id`: `uuid`
Primary key: `id`

Foreign keys:
- `repair_orders_customer_org_fk`: (`customer_id`, `organization_id`) → `public.customers` (`id`, `organization_id`)
- `repair_orders_branch_org_fk`: (`branch_id`, `organization_id`) → `public.organization_branches` (`id`, `organization_id`)
- `repair_orders_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `repair_orders_vehicle_id_fkey`: (`vehicle_id`) → `public.vehicles` (`id`)
- `repair_orders_created_by_fkey`: (`created_by`) → `auth.users` (`id`)

### public.repair_estimates

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `repair_order_id`: `uuid`
- `vehicle_id`: `uuid`
- `estimate_number`: `text`
- `labor_total`: `numeric` default `0` check `labor_total >= 0::numeric`
- `parts_total`: `numeric` default `0` check `parts_total >= 0::numeric`
- `materials_total`: `numeric` default `0` check `materials_total >= 0::numeric`
- `tax_total`: `numeric` default `0` check `tax_total >= 0::numeric`
- `grand_total`: `numeric` default `0` check `grand_total >= 0::numeric`
- `status`: `text` default `'draft'::text` check `status = ANY (ARRAY['draft'::text, 'submitted'::text, 'approved'::text, 'declined'::text, 'completed'::text])`
- `line_items`: `jsonb` default `'[]'::jsonb`
- `created_by`: `uuid`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
- `customer_id`: `uuid`
Primary key: `id`

Foreign keys:
- `repair_estimates_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `repair_estimates_repair_order_id_fkey`: (`repair_order_id`) → `public.repair_orders` (`id`)
- `repair_estimates_vehicle_id_fkey`: (`vehicle_id`) → `public.vehicles` (`id`)
- `repair_estimates_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `repair_estimates_customer_org_fk`: (`customer_id`, `organization_id`) → `public.customers` (`id`, `organization_id`)

### public.vehicle_reports

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `vehicle_id`: `uuid`
- `vin`: `text`
- `provider`: `text` check `provider = ANY (ARRAY['nhtsa'::text, 'carfax'::text, 'autocheck'::text, 'other'::text])`
- `report_status`: `text` default `'pending'::text` check `report_status = ANY (ARRAY['pending'::text, 'available'::text, 'failed'::text, 'not_connected'::text])`
- `provider_reference`: `text`
- `report_data`: `jsonb`
- `requested_by`: `uuid`
- `created_at`: `timestamp with time zone` default `now()`
- `report_type`: `text` default `'history'::text`
- `provider_order_id`: `text`
- `imported_at`: `timestamp with time zone`
- `source_url`: `text`
- `report_notes`: `text`
Primary key: `id`

Foreign keys:
- `vehicle_reports_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `vehicle_reports_vehicle_id_fkey`: (`vehicle_id`) → `public.vehicles` (`id`)
- `vehicle_reports_requested_by_fkey`: (`requested_by`) → `auth.users` (`id`)
- `vehicle_reports_org_vehicle_fk`: (`organization_id`, `vehicle_id`) → `public.vehicles` (`organization_id`, `id`)

### public.rental_contracts

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `vehicle_id`: `uuid`
- `customer_name`: `text`
- `customer_email`: `text`
- `customer_phone`: `text`
- `start_at`: `timestamp with time zone`
- `due_at`: `timestamp with time zone`
- `returned_at`: `timestamp with time zone`
- `daily_rate`: `numeric` default `0` check `daily_rate >= 0::numeric`
- `deposit_amount`: `numeric` default `0` check `deposit_amount >= 0::numeric`
- `total_amount`: `numeric` check `total_amount IS NULL OR total_amount >= 0::numeric`
- `odometer_out`: `integer` check `odometer_out IS NULL OR odometer_out >= 0`
- `odometer_in`: `integer` check `odometer_in IS NULL OR odometer_in >= 0`
- `status`: `text` default `'active'::text` check `status = ANY (ARRAY['reserved'::text, 'active'::text, 'completed'::text, 'cancelled'::text, 'overdue'::text])`
- `notes`: `text`
- `created_by`: `uuid`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
- `customer_id`: `uuid`
- `branch_id`: `uuid`
Primary key: `id`

Foreign keys:
- `rental_contracts_branch_org_fk`: (`branch_id`, `organization_id`) → `public.organization_branches` (`id`, `organization_id`)
- `rental_contracts_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `rental_contracts_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `rental_contracts_vehicle_org_fk`: (`vehicle_id`, `organization_id`) → `public.vehicles` (`id`, `organization_id`)
- `rental_contracts_customer_org_fk`: (`customer_id`, `organization_id`) → `public.customers` (`id`, `organization_id`)

### public.vehicle_maintenance

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `vehicle_id`: `uuid`
- `service_date`: `date` default `CURRENT_DATE`
- `mileage`: `integer` check `mileage IS NULL OR mileage >= 0`
- `category`: `text` default `'general'::text`
- `description`: `text`
- `vendor`: `text`
- `cost`: `numeric` default `0` check `cost >= 0::numeric`
- `status`: `text` default `'completed'::text` check `status = ANY (ARRAY['planned'::text, 'in_progress'::text, 'completed'::text, 'cancelled'::text])`
- `next_service_date`: `date`
- `notes`: `text`
- `created_by`: `uuid`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `vehicle_maintenance_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `vehicle_maintenance_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `vehicle_maintenance_vehicle_org_fk`: (`vehicle_id`, `organization_id`) → `public.vehicles` (`id`, `organization_id`)

### public.tow_company_profiles

RLS enabled: true

Columns:
- `organization_id`: `uuid`
- `company_name`: `text`
- `phone`: `text`
- `email`: `text`
- `street_address`: `text`
- `city`: `text`
- `state`: `text`
- `postal_code`: `text`
- `latitude`: `double precision`
- `longitude`: `double precision`
- `service_radius_miles`: `integer` default `25` check `service_radius_miles >= 1 AND service_radius_miles <= 500`
- `service_types`: `ARRAY` default `ARRAY['flatbed'::text, 'wheel_lift'::text, 'roadside'::text]`
- `is_network_listed`: `boolean` default `false`
- `verification_status`: `text` default `'pending'::text` check `verification_status = ANY (ARRAY['pending'::text, 'under_review'::text, 'verified'::text, 'rejected'::text])`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
Primary key: `organization_id`

Foreign keys:
- `tow_company_profiles_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)

### public.tow_drivers

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `full_name`: `text`
- `phone`: `text`
- `email`: `text`
- `driver_status`: `text` default `'available'::text` check `driver_status = ANY (ARRAY['available'::text, 'on_job'::text, 'off_duty'::text, 'inactive'::text])`
- `notes`: `text`
- `created_by`: `uuid`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `tow_drivers_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `tow_drivers_created_by_fkey`: (`created_by`) → `auth.users` (`id`)

### public.tow_trucks

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `unit_number`: `text`
- `truck_type`: `text` check `truck_type = ANY (ARRAY['flatbed'::text, 'wheel_lift'::text, 'heavy_duty'::text, 'rotator'::text, 'roadside'::text, 'other'::text])`
- `license_plate`: `text`
- `vin`: `text`
- `truck_status`: `text` default `'available'::text` check `truck_status = ANY (ARRAY['available'::text, 'on_job'::text, 'maintenance'::text, 'out_of_service'::text])`
- `capacity_notes`: `text`
- `created_by`: `uuid`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `tow_trucks_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `tow_trucks_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)

### public.tow_jobs

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `job_number`: `text`
- `customer_name`: `text`
- `customer_phone`: `text`
- `pickup_address`: `text`
- `delivery_address`: `text`
- `vehicle_year`: `integer`
- `vehicle_make`: `text`
- `vehicle_model`: `text`
- `vehicle_vin`: `text`
- `tow_type`: `text` default `'flatbed'::text` check `tow_type = ANY (ARRAY['flatbed'::text, 'wheel_lift'::text, 'heavy_duty'::text, 'rotator'::text, 'roadside'::text, 'other'::text])`
- `job_status`: `text` default `'requested'::text` check `job_status = ANY (ARRAY['requested'::text, 'dispatched'::text, 'en_route'::text, 'arrived'::text, 'loaded'::text, 'completed'::text, 'cancelled'::text])`
- `quoted_price`: `numeric` default `0` check `quoted_price >= 0::numeric`
- `assigned_driver_id`: `uuid`
- `assigned_truck_id`: `uuid`
- `scheduled_at`: `timestamp with time zone`
- `notes`: `text`
- `created_by`: `uuid`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
- `customer_id`: `uuid`
- `branch_id`: `uuid`
Primary key: `id`

Foreign keys:
- `tow_jobs_assigned_driver_id_fkey`: (`assigned_driver_id`) → `public.tow_drivers` (`id`)
- `tow_jobs_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `tow_jobs_assigned_truck_id_fkey`: (`assigned_truck_id`) → `public.tow_trucks` (`id`)
- `tow_jobs_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `tow_jobs_customer_org_fk`: (`customer_id`, `organization_id`) → `public.customers` (`id`, `organization_id`)
- `tow_jobs_branch_org_fk`: (`branch_id`, `organization_id`) → `public.organization_branches` (`id`, `organization_id`)

### public.collision_estimates

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `created_by`: `uuid`
- `vehicle_id`: `uuid`
- `parent_estimate_id`: `uuid`
- `estimate_number`: `text`
- `estimate_type`: `text` default `'initial'::text` check `estimate_type = ANY (ARRAY['initial'::text, 'supplement'::text, 'reinspection'::text])`
- `version_number`: `integer` default `1`
- `customer_name`: `text`
- `customer_phone`: `text`
- `insurer_name`: `text`
- `claim_number`: `text`
- `vin`: `text`
- `vehicle_year`: `integer`
- `vehicle_make`: `text`
- `vehicle_model`: `text`
- `vehicle_trim`: `text`
- `mileage`: `integer`
- `labor_hours`: `numeric` default `0`
- `body_labor_rate`: `numeric` default `0`
- `paint_labor_rate`: `numeric` default `0`
- `mechanical_labor_rate`: `numeric` default `0`
- `labor_total`: `numeric` default `0`
- `parts_total`: `numeric` default `0`
- `materials_total`: `numeric` default `0`
- `other_charges`: `numeric` default `0`
- `tax_total`: `numeric` default `0`
- `grand_total`: `numeric` default `0`
- `line_items`: `jsonb` default `'[]'::jsonb`
- `notes`: `text`
- `status`: `text` default `'draft'::text` check `status = ANY (ARRAY['draft'::text, 'submitted'::text, 'approved'::text, 'supplement_requested'::text, 'completed'::text, 'cancelled'::text])`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
- `customer_id`: `uuid`
Primary key: `id`

Foreign keys:
- `collision_estimates_customer_org_fk`: (`customer_id`, `organization_id`) → `public.customers` (`id`, `organization_id`)
- `collision_estimates_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `collision_estimates_vehicle_id_fkey`: (`vehicle_id`) → `public.vehicles` (`id`)
- `collision_estimates_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `collision_estimates_parent_estimate_id_fkey`: (`parent_estimate_id`) → `public.collision_estimates` (`id`)

### public.subscription_catalog

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `product_code`: `text`
- `product_name`: `text`
- `product_type`: `text` check `product_type = ANY (ARRAY['platform_module'::text, 'software_integration'::text, 'service_addon'::text])`
- `description`: `text`
- `monthly_price_cents`: `integer`
- `annual_price_cents`: `integer`
- `vendor_name`: `text`
- `requires_vendor_account`: `boolean` default `false`
- `pricing_status`: `text` default `'needs_configuration'::text` check `pricing_status = ANY (ARRAY['needs_configuration'::text, 'configured'::text, 'quote_required'::text])`
- `is_active`: `boolean` default `true`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
- `stripe_monthly_price_id`: `text`
- `stripe_annual_price_id`: `text`
Primary key: `id`

Foreign keys:
- None listed

### public.organization_subscriptions

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `catalog_product_id`: `uuid`
- `status`: `text` default `'pending'::text` check `status = ANY (ARRAY['pending'::text, 'trialing'::text, 'active'::text, 'past_due'::text, 'cancelled'::text, 'suspended'::text])`
- `billing_interval`: `text` default `'monthly'::text` check `billing_interval = ANY (ARRAY['monthly'::text, 'annual'::text, 'custom'::text])`
- `agreed_price_cents`: `integer`
- `currency`: `text` default `'USD'::text`
- `external_subscription_id`: `text`
- `starts_at`: `timestamp with time zone`
- `renews_at`: `timestamp with time zone`
- `ends_at`: `timestamp with time zone`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `organization_subscriptions_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `organization_subscriptions_catalog_product_id_fkey`: (`catalog_product_id`) → `public.subscription_catalog` (`id`)

### public.subscription_plans

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `plan_code`: `text`
- `plan_name`: `text`
- `description`: `text`
- `monthly_price_cents`: `integer` check `monthly_price_cents IS NULL OR monthly_price_cents >= 0`
- `annual_price_cents`: `integer` check `annual_price_cents IS NULL OR annual_price_cents >= 0`
- `trial_days`: `integer` default `14` check `trial_days >= 0`
- `included_modules`: `jsonb` default `'[]'::jsonb`
- `included_locations`: `integer`
- `included_users`: `integer`
- `pricing_status`: `text` default `'configured'::text`
- `is_active`: `boolean` default `true`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- None listed

### public.organization_subscription_requests

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `request_type`: `text` check `request_type = ANY (ARRAY['plan'::text, 'module'::text, 'integration'::text])`
- `plan_id`: `uuid`
- `catalog_product_id`: `uuid`
- `billing_interval`: `text` default `'monthly'::text` check `billing_interval = ANY (ARRAY['monthly'::text, 'annual'::text])`
- `requested_price_cents`: `integer` check `requested_price_cents IS NULL OR requested_price_cents >= 0`
- `status`: `text` default `'pending'::text` check `status = ANY (ARRAY['pending'::text, 'approved'::text, 'declined'::text, 'cancelled'::text])`
- `notes`: `text`
- `created_by`: `uuid`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `organization_subscription_requests_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `organization_subscription_requests_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `organization_subscription_requests_plan_id_fkey`: (`plan_id`) → `public.subscription_plans` (`id`)
- `organization_subscription_requests_catalog_product_id_fkey`: (`catalog_product_id`) → `public.subscription_catalog` (`id`)

### public.organization_plan_subscriptions

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `plan_id`: `uuid`
- `status`: `text` default `'pending'::text` check `status = ANY (ARRAY['pending'::text, 'trialing'::text, 'active'::text, 'past_due'::text, 'cancelled'::text, 'suspended'::text])`
- `billing_interval`: `text` default `'monthly'::text` check `billing_interval = ANY (ARRAY['monthly'::text, 'annual'::text, 'custom'::text])`
- `agreed_price_cents`: `integer` check `agreed_price_cents IS NULL OR agreed_price_cents >= 0`
- `currency`: `text` default `'USD'::text`
- `external_subscription_id`: `text`
- `starts_at`: `timestamp with time zone`
- `renews_at`: `timestamp with time zone`
- `ends_at`: `timestamp with time zone`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `organization_plan_subscriptions_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `organization_plan_subscriptions_plan_id_fkey`: (`plan_id`) → `public.subscription_plans` (`id`)

### public.platform_admins

RLS enabled: true

Columns:
- `user_id`: `uuid`
- `admin_role`: `text` default `'super_admin'::text` check `admin_role = ANY (ARRAY['super_admin'::text, 'support'::text, 'billing'::text])`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `user_id`

Foreign keys:
- `platform_admins_user_id_fkey`: (`user_id`) → `auth.users` (`id`)

### public.organization_employee_invites

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `email`: `text`
- `role`: `text` check `role = ANY (ARRAY['admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text, 'staff'::text, 'dispatcher'::text, 'driver'::text])`
- `status`: `text` default `'pending'::text` check `status = ANY (ARRAY['pending'::text, 'accepted'::text, 'revoked'::text, 'expired'::text])`
- `invited_by`: `uuid`
- `auth_invite_id`: `uuid`
- `expires_at`: `timestamp with time zone` default `(now() + '7 days'::interval)`
- `accepted_at`: `timestamp with time zone`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `organization_employee_invites_invited_by_fkey`: (`invited_by`) → `auth.users` (`id`)
- `organization_employee_invites_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)

### public.billing_customer_profiles

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `stripe_customer_id`: `text`
- `billing_email`: `text`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `billing_customer_profiles_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)

### public.billing_webhook_events

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `stripe_event_id`: `text`
- `event_type`: `text`
- `processed_at`: `timestamp with time zone`
- `processing_status`: `text` default `'received'::text` check `processing_status = ANY (ARRAY['received'::text, 'processed'::text, 'failed'::text])`
- `error_message`: `text`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- None listed

### public.billing_payment_records

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `stripe_customer_id`: `text`
- `stripe_checkout_session_id`: `text`
- `stripe_invoice_id`: `text`
- `stripe_payment_intent_id`: `text`
- `amount_paid_cents`: `integer` default `0` check `amount_paid_cents >= 0`
- `currency`: `text` default `'usd'::text`
- `payment_status`: `text` default `'pending'::text`
- `description`: `text`
- `paid_at`: `timestamp with time zone`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `billing_payment_records_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)

### public.customers

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `customer_type`: `text` default `'individual'::text` check `customer_type = ANY (ARRAY['individual'::text, 'business'::text, 'fleet'::text, 'insurance'::text, 'other'::text])`
- `first_name`: `text`
- `last_name`: `text`
- `display_name`: `text`
- `company_name`: `text`
- `email`: `text`
- `phone`: `text`
- `alternate_phone`: `text`
- `street_address`: `text`
- `city`: `text`
- `state`: `text`
- `postal_code`: `text`
- `preferred_contact_method`: `text` default `'phone'::text` check `preferred_contact_method = ANY (ARRAY['phone'::text, 'sms'::text, 'email'::text, 'none'::text])`
- `status`: `text` default `'active'::text` check `status = ANY (ARRAY['active'::text, 'inactive'::text, 'do_not_contact'::text])`
- `notes`: `text`
- `created_by`: `uuid`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `customers_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `customers_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)

### public.activity_events

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `customer_id`: `uuid`
- `vehicle_id`: `uuid`
- `event_type`: `text`
- `source_module`: `text`
- `entity_type`: `text`
- `entity_id`: `uuid`
- `summary`: `text`
- `details`: `jsonb` default `'{}'::jsonb`
- `actor_user_id`: `uuid`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `activity_events_vehicle_org_fk`: (`vehicle_id`, `organization_id`) → `public.vehicles` (`id`, `organization_id`)
- `activity_events_customer_org_fk`: (`customer_id`, `organization_id`) → `public.customers` (`id`, `organization_id`)
- `activity_events_actor_user_id_fkey`: (`actor_user_id`) → `auth.users` (`id`)
- `activity_events_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)

### public.ai_agent_profiles

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `agent_name`: `text` default `'AutoIntel AI Assistant'::text`
- `business_name`: `text`
- `greeting`: `text`
- `enabled`: `boolean` default `true`
- `enabled_channels`: `ARRAY` default `ARRAY['web'::text]`
- `supported_languages`: `ARRAY` default `ARRAY['en'::text]`
- `voice_style`: `text` default `'professional_friendly'::text`
- `business_hours`: `jsonb` default `'{}'::jsonb`
- `allowed_modules`: `ARRAY` default `ARRAY['dealer_management'::text, 'service_management'::text, 'collision_suite'::text, 'rental_fleet'::text, 'tow_center'::text]`
- `allowed_actions`: `ARRAY` default `ARRAY['read_records'::text, 'summarize'::text, 'draft_message'::text, 'create_followup_task'::text]`
- `require_approval_for`: `ARRAY` default `ARRAY['send_external_message'::text, 'change_price'::text, 'issue_refund'::text, 'approve_financing'::text, 'submit_insurance_claim'::text, 'dispatch_tow'::text, 'book_paid_service'::text]`
- `handoff_phone`: `text`
- `system_instructions`: `text`
- `created_by`: `uuid`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `ai_agent_profiles_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `ai_agent_profiles_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)

### public.ai_conversations

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `customer_id`: `uuid`
- `channel`: `text` default `'web'::text` check `channel = ANY (ARRAY['web'::text, 'voice'::text, 'sms'::text, 'email'::text, 'whatsapp'::text, 'internal'::text])`
- `direction`: `text` default `'internal'::text` check `direction = ANY (ARRAY['inbound'::text, 'outbound'::text, 'internal'::text])`
- `agent_type`: `text` default `'executive_assistant'::text`
- `status`: `text` default `'open'::text` check `status = ANY (ARRAY['open'::text, 'waiting'::text, 'handed_off'::text, 'closed'::text, 'failed'::text])`
- `subject`: `text`
- `external_reference`: `text`
- `assigned_to`: `uuid`
- `started_at`: `timestamp with time zone` default `now()`
- `ended_at`: `timestamp with time zone`
- `metadata`: `jsonb` default `'{}'::jsonb`
- `created_by`: `uuid`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `ai_conversations_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `ai_conversations_assigned_to_fkey`: (`assigned_to`) → `auth.users` (`id`)
- `ai_conversations_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `ai_conversations_customer_org_fk`: (`customer_id`, `organization_id`) → `public.customers` (`id`, `organization_id`)

### public.ai_messages

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `conversation_id`: `uuid`
- `role`: `text` check `role = ANY (ARRAY['system'::text, 'user'::text, 'assistant'::text, 'tool'::text])`
- `content`: `text` default `''::text`
- `parts`: `jsonb` default `'[]'::jsonb`
- `provider_message_id`: `text`
- `usage`: `jsonb` default `'{}'::jsonb`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `ai_messages_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `ai_messages_conversation_id_fkey`: (`conversation_id`) → `public.ai_conversations` (`id`)

### public.ai_action_approvals

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `conversation_id`: `uuid`
- `requested_by`: `uuid`
- `action_type`: `text`
- `action_payload`: `jsonb` default `'{}'::jsonb`
- `status`: `text` default `'pending'::text` check `status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text, 'executed'::text, 'failed'::text, 'expired'::text])`
- `reviewed_by`: `uuid`
- `reviewed_at`: `timestamp with time zone`
- `executed_at`: `timestamp with time zone`
- `execution_result`: `jsonb` default `'{}'::jsonb`
- `expires_at`: `timestamp with time zone`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `ai_action_approvals_reviewed_by_fkey`: (`reviewed_by`) → `auth.users` (`id`)
- `ai_action_approvals_requested_by_fkey`: (`requested_by`) → `auth.users` (`id`)
- `ai_action_approvals_conversation_id_fkey`: (`conversation_id`) → `public.ai_conversations` (`id`)
- `ai_action_approvals_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)

### public.business_tasks

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `title`: `text`
- `description`: `text`
- `department`: `text` default `'general'::text`
- `priority`: `text` default `'normal'::text` check `priority = ANY (ARRAY['low'::text, 'normal'::text, 'high'::text, 'urgent'::text])`
- `status`: `text` default `'open'::text` check `status = ANY (ARRAY['open'::text, 'in_progress'::text, 'blocked'::text, 'completed'::text, 'cancelled'::text])`
- `due_at`: `timestamp with time zone`
- `assigned_to`: `uuid`
- `related_customer_id`: `uuid`
- `related_vehicle_id`: `uuid`
- `source`: `text` default `'manual'::text` check `source = ANY (ARRAY['manual'::text, 'ai'::text, 'workflow'::text, 'integration'::text])`
- `created_by`: `uuid`
- `completed_at`: `timestamp with time zone`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
- `branch_id`: `uuid`
Primary key: `id`

Foreign keys:
- `business_tasks_branch_org_fk`: (`branch_id`, `organization_id`) → `public.organization_branches` (`id`, `organization_id`)
- `business_tasks_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `business_tasks_assigned_to_fkey`: (`assigned_to`) → `auth.users` (`id`)
- `business_tasks_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `business_tasks_customer_org_fk`: (`related_customer_id`, `organization_id`) → `public.customers` (`id`, `organization_id`)
- `business_tasks_vehicle_org_fk`: (`related_vehicle_id`, `organization_id`) → `public.vehicles` (`id`, `organization_id`)

### public.ai_usage_events

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `user_id`: `uuid`
- `conversation_id`: `uuid`
- `provider`: `text` default `'vercel_ai_gateway'::text`
- `model`: `text`
- `input_tokens`: `integer` default `0`
- `output_tokens`: `integer` default `0`
- `total_tokens`: `integer` default `0`
- `request_status`: `text` default `'success'::text` check `request_status = ANY (ARRAY['success'::text, 'failed'::text, 'rate_limited'::text])`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `ai_usage_events_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `ai_usage_events_user_id_fkey`: (`user_id`) → `auth.users` (`id`)
- `ai_usage_events_conversation_id_fkey`: (`conversation_id`) → `public.ai_conversations` (`id`)

### public.network_provider_profiles

RLS enabled: true

Columns:
- `organization_id`: `uuid`
- `company_name`: `text` check `length(TRIM(BOTH FROM company_name)) >= 2 AND length(TRIM(BOTH FROM company_name)) <= 160`
- `categories`: `ARRAY` default `'{}'::text[]` check `cardinality(categories) > 0 AND categories <@ ARRAY['dealership'::text, 'body_shop'::text, 'mechanic'::text, 'parts_supplier'::text, 'towing'::text, 'rental'::text, 'transport'::text, 'insurance_support'::text, 'finance_provider'::text]`
- `description`: `text`
- `contact_phone`: `text`
- `contact_email`: `text`
- `website_url`: `text`
- `street_address`: `text`
- `city`: `text`
- `state`: `text`
- `postal_code`: `text`
- `service_radius_miles`: `integer` default `25` check `service_radius_miles >= 1 AND service_radius_miles <= 1000`
- `accepts_referrals`: `boolean` default `false`
- `verification_status`: `text` default `'pending'::text` check `verification_status = ANY (ARRAY['pending'::text, 'verified'::text, 'rejected'::text, 'suspended'::text])`
- `is_listed`: `boolean` default `false`
- `verified_at`: `timestamp with time zone`
- `verified_by`: `uuid`
- `created_by`: `uuid`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
Primary key: `organization_id`

Foreign keys:
- `network_provider_profiles_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `network_provider_profiles_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `network_provider_profiles_verified_by_fkey`: (`verified_by`) → `auth.users` (`id`)

### public.financial_transactions

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `transaction_date`: `date` default `CURRENT_DATE`
- `direction`: `text` check `direction = ANY (ARRAY['income'::text, 'expense'::text])`
- `department`: `text` check `department = ANY (ARRAY['dealership'::text, 'service'::text, 'collision'::text, 'rental'::text, 'towing'::text, 'transport'::text, 'parts'::text, 'general'::text])`
- `category`: `text` check `length(TRIM(BOTH FROM category)) > 0`
- `amount`: `numeric` check `amount > 0::numeric`
- `currency`: `text` default `'USD'::text` check `currency = 'USD'::text`
- `description`: `text` check `length(TRIM(BOTH FROM description)) > 0`
- `reference_number`: `text`
- `counterparty`: `text`
- `payment_method`: `text`
- `vehicle_id`: `uuid`
- `repair_order_id`: `uuid`
- `rental_contract_id`: `uuid`
- `tow_job_id`: `uuid`
- `status`: `text` default `'posted'::text` check `status = ANY (ARRAY['posted'::text, 'void'::text])`
- `notes`: `text`
- `created_by`: `uuid` default `auth.uid()`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
- `branch_id`: `uuid`
Primary key: `id`

Foreign keys:
- `financial_transactions_vehicle_id_fkey`: (`vehicle_id`) → `public.vehicles` (`id`)
- `financial_transactions_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `financial_transactions_tow_job_id_fkey`: (`tow_job_id`) → `public.tow_jobs` (`id`)
- `financial_transactions_vehicle_org_fk`: (`vehicle_id`, `organization_id`) → `public.vehicles` (`id`, `organization_id`)
- `financial_transactions_branch_org_fk`: (`branch_id`, `organization_id`) → `public.organization_branches` (`id`, `organization_id`)
- `financial_transactions_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `financial_transactions_rental_contract_id_fkey`: (`rental_contract_id`) → `public.rental_contracts` (`id`)
- `financial_transactions_repair_order_id_fkey`: (`repair_order_id`) → `public.repair_orders` (`id`)

### public.ar_ap_documents

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `direction`: `text` check `direction = ANY (ARRAY['receivable'::text, 'payable'::text])`
- `document_number`: `text`
- `party_name`: `text` check `length(TRIM(BOTH FROM party_name)) >= 1 AND length(TRIM(BOTH FROM party_name)) <= 200`
- `customer_id`: `uuid`
- `issue_date`: `date` default `CURRENT_DATE`
- `due_date`: `date`
- `department`: `text` default `'general'::text` check `department = ANY (ARRAY['dealership'::text, 'service'::text, 'collision'::text, 'rental'::text, 'towing'::text, 'transport'::text, 'parts'::text, 'general'::text])`
- `description`: `text` check `length(TRIM(BOTH FROM description)) > 0`
- `subtotal`: `numeric` check `subtotal >= 0::numeric`
- `tax_amount`: `numeric` default `0` check `tax_amount >= 0::numeric`
- `total_amount`: `numeric`
- `document_status`: `text` default `'open'::text` check `document_status = ANY (ARRAY['open'::text, 'void'::text])`
- `vehicle_id`: `uuid`
- `repair_order_id`: `uuid`
- `rental_contract_id`: `uuid`
- `tow_job_id`: `uuid`
- `reference_number`: `text`
- `notes`: `text`
- `created_by`: `uuid` default `auth.uid()`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
- `branch_id`: `uuid`
Primary key: `id`

Foreign keys:
- `ar_ap_documents_branch_org_fk`: (`branch_id`, `organization_id`) → `public.organization_branches` (`id`, `organization_id`)
- `ar_ap_documents_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `ar_ap_documents_tow_job_id_fkey`: (`tow_job_id`) → `public.tow_jobs` (`id`)
- `ar_ap_documents_rental_contract_id_fkey`: (`rental_contract_id`) → `public.rental_contracts` (`id`)
- `ar_ap_documents_repair_order_id_fkey`: (`repair_order_id`) → `public.repair_orders` (`id`)
- `ar_ap_documents_vehicle_id_fkey`: (`vehicle_id`) → `public.vehicles` (`id`)
- `ar_ap_documents_customer_id_fkey`: (`customer_id`) → `public.customers` (`id`)
- `ar_ap_documents_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)

### public.ar_ap_payments

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `document_id`: `uuid`
- `payment_date`: `date` default `CURRENT_DATE`
- `amount`: `numeric` check `amount > 0::numeric`
- `payment_method`: `text` check `payment_method IS NULL OR (payment_method = ANY (ARRAY['cash'::text, 'card'::text, 'ach'::text, 'check'::text, 'wire'::text, 'other'::text]))`
- `reference_number`: `text`
- `notes`: `text`
- `created_by`: `uuid` default `auth.uid()`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `ar_ap_payments_document_org_fk`: (`document_id`, `organization_id`) → `public.ar_ap_documents` (`id`, `organization_id`)
- `ar_ap_payments_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `ar_ap_payments_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)

### public.ar_ap_reminder_events

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `document_id`: `uuid`
- `channel`: `text` check `channel = ANY (ARRAY['email'::text, 'sms'::text, 'phone'::text, 'manual'::text])`
- `reminder_stage`: `text` check `reminder_stage = ANY (ARRAY['before_due'::text, 'due_today'::text, '1_30_days'::text, '31_60_days'::text, '61_90_days'::text, '90_plus'::text, 'custom'::text])`
- `scheduled_for`: `timestamp with time zone` default `now()`
- `status`: `text` default `'queued'::text` check `status = ANY (ARRAY['queued'::text, 'sent'::text, 'failed'::text, 'cancelled'::text])`
- `recipient`: `text`
- `message_preview`: `text`
- `provider_reference`: `text`
- `sent_at`: `timestamp with time zone`
- `error_message`: `text`
- `created_by`: `uuid` default `auth.uid()`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `ar_ap_reminder_events_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `ar_ap_reminder_document_org_fk`: (`document_id`, `organization_id`) → `public.ar_ap_documents` (`id`, `organization_id`)
- `ar_ap_reminder_events_created_by_fkey`: (`created_by`) → `auth.users` (`id`)

### public.ar_ap_vendor_approvals

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `document_id`: `uuid`
- `requested_by`: `uuid` default `auth.uid()`
- `requested_at`: `timestamp with time zone` default `now()`
- `status`: `text` default `'pending'::text` check `status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text, 'paid'::text, 'cancelled'::text])`
- `approved_by`: `uuid`
- `approved_at`: `timestamp with time zone`
- `rejection_reason`: `text`
- `approval_notes`: `text`
- `created_by`: `uuid` default `auth.uid()`
Primary key: `id`

Foreign keys:
- `ar_ap_approval_document_org_fk`: (`document_id`, `organization_id`) → `public.ar_ap_documents` (`id`, `organization_id`)
- `ar_ap_vendor_approvals_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `ar_ap_vendor_approvals_requested_by_fkey`: (`requested_by`) → `auth.users` (`id`)
- `ar_ap_vendor_approvals_approved_by_fkey`: (`approved_by`) → `auth.users` (`id`)
- `ar_ap_vendor_approvals_created_by_fkey`: (`created_by`) → `auth.users` (`id`)

### public.ar_ap_recurring_bills

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `vendor_name`: `text`
- `description`: `text`
- `department`: `text` default `'general'::text`
- `subtotal`: `numeric` check `subtotal >= 0::numeric`
- `tax_amount`: `numeric` default `0` check `tax_amount >= 0::numeric`
- `interval`: `text` check `"interval" = ANY (ARRAY['weekly'::text, 'monthly'::text, 'quarterly'::text, 'yearly'::text])`
- `next_issue_date`: `date`
- `payment_terms_days`: `integer` default `30` check `payment_terms_days >= 0 AND payment_terms_days <= 365`
- `reference_number`: `text`
- `notes`: `text`
- `is_active`: `boolean` default `true`
- `last_generated_at`: `timestamp with time zone`
- `created_by`: `uuid` default `auth.uid()`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
- `branch_id`: `uuid`
Primary key: `id`

Foreign keys:
- `ar_ap_recurring_bills_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `ar_ap_recurring_bills_branch_org_fk`: (`branch_id`, `organization_id`) → `public.organization_branches` (`id`, `organization_id`)
- `ar_ap_recurring_bills_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)

### public.ar_ap_payment_links

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `document_id`: `uuid`
- `provider`: `text` default `'unconfigured'::text` check `provider = ANY (ARRAY['unconfigured'::text, 'stripe'::text, 'square'::text, 'other'::text])`
- `provider_reference`: `text`
- `checkout_url`: `text`
- `status`: `text` default `'draft'::text` check `status = ANY (ARRAY['draft'::text, 'active'::text, 'paid'::text, 'expired'::text, 'cancelled'::text, 'failed'::text])`
- `amount`: `numeric` check `amount > 0::numeric`
- `currency`: `text` default `'USD'::text` check `currency = 'USD'::text`
- `expires_at`: `timestamp with time zone`
- `created_by`: `uuid` default `auth.uid()`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `ar_ap_payment_links_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `ar_ap_payment_links_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `ar_ap_payment_link_document_org_fk`: (`document_id`, `organization_id`) → `public.ar_ap_documents` (`id`, `organization_id`)

### public.ar_ap_adjustments

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `document_id`: `uuid`
- `payment_id`: `uuid`
- `adjustment_type`: `text` check `adjustment_type = ANY (ARRAY['credit_note'::text, 'payment_reversal'::text])`
- `amount`: `numeric` check `amount > 0::numeric`
- `reason`: `text`
- `reference_number`: `text`
- `status`: `text` default `'pending'::text` check `status = ANY (ARRAY['pending'::text, 'applied'::text, 'rejected'::text])`
- `approved_by`: `uuid`
- `approved_at`: `timestamp with time zone`
- `created_by`: `uuid` default `auth.uid()`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `ar_ap_adjustments_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `ar_ap_adjustments_approved_by_fkey`: (`approved_by`) → `auth.users` (`id`)
- `ar_ap_adjustments_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `ar_ap_adjustment_document_org_fk`: (`document_id`, `organization_id`) → `public.ar_ap_documents` (`id`, `organization_id`)
- `ar_ap_adjustment_payment_org_fk`: (`payment_id`, `organization_id`) → `public.ar_ap_payments` (`id`, `organization_id`)

### public.parts_inventory

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `sku`: `text`
- `part_number`: `text`
- `description`: `text`
- `category`: `text`
- `unit_cost`: `numeric` default `0` check `unit_cost >= 0::numeric`
- `on_hand`: `numeric` default `0` check `on_hand >= 0::numeric`
- `reorder_point`: `numeric` default `0` check `reorder_point >= 0::numeric`
- `location`: `text`
- `is_active`: `boolean` default `true`
- `created_by`: `uuid` default `auth.uid()`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
- `branch_id`: `uuid`
Primary key: `id`

Foreign keys:
- `parts_inventory_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `parts_inventory_branch_org_fk`: (`branch_id`, `organization_id`) → `public.organization_branches` (`id`, `organization_id`)
- `parts_inventory_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)

### public.purchase_orders

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `po_number`: `text`
- `vendor_name`: `text`
- `order_date`: `date` default `CURRENT_DATE`
- `expected_date`: `date`
- `status`: `text` default `'draft'::text` check `status = ANY (ARRAY['draft'::text, 'pending_approval'::text, 'approved'::text, 'ordered'::text, 'partially_received'::text, 'received'::text, 'cancelled'::text])`
- `subtotal`: `numeric` default `0` check `subtotal >= 0::numeric`
- `tax_amount`: `numeric` default `0` check `tax_amount >= 0::numeric`
- `notes`: `text`
- `requested_by`: `uuid` default `auth.uid()`
- `approved_by`: `uuid`
- `approved_at`: `timestamp with time zone`
- `created_by`: `uuid` default `auth.uid()`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
- `branch_id`: `uuid`
Primary key: `id`

Foreign keys:
- `purchase_orders_approved_by_fkey`: (`approved_by`) → `auth.users` (`id`)
- `purchase_orders_requested_by_fkey`: (`requested_by`) → `auth.users` (`id`)
- `purchase_orders_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `purchase_orders_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `purchase_orders_branch_org_fk`: (`branch_id`, `organization_id`) → `public.organization_branches` (`id`, `organization_id`)

### public.purchase_order_lines

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `purchase_order_id`: `uuid`
- `inventory_item_id`: `uuid`
- `part_number`: `text`
- `description`: `text`
- `quantity`: `numeric` check `quantity > 0::numeric`
- `received_quantity`: `numeric` default `0` check `received_quantity >= 0::numeric`
- `unit_cost`: `numeric` check `unit_cost >= 0::numeric`
- `created_by`: `uuid` default `auth.uid()`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `purchase_order_lines_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `purchase_order_lines_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `po_line_order_org_fk`: (`purchase_order_id`, `organization_id`) → `public.purchase_orders` (`id`, `organization_id`)
- `po_line_inventory_org_fk`: (`inventory_item_id`, `organization_id`) → `public.parts_inventory` (`id`, `organization_id`)

### public.parts_inventory_movements

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `inventory_item_id`: `uuid`
- `purchase_order_line_id`: `uuid`
- `movement_type`: `text` check `movement_type = ANY (ARRAY['purchase_receipt'::text, 'adjustment'::text, 'usage'::text, 'return'::text])`
- `quantity_delta`: `numeric` check `quantity_delta <> 0::numeric`
- `unit_cost`: `numeric` default `0` check `unit_cost >= 0::numeric`
- `notes`: `text`
- `created_by`: `uuid` default `auth.uid()`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `parts_movement_po_line_org_fk`: (`purchase_order_line_id`, `organization_id`) → `public.purchase_order_lines` (`id`, `organization_id`)
- `parts_inventory_movements_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `parts_inventory_movements_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `parts_movement_inventory_org_fk`: (`inventory_item_id`, `organization_id`) → `public.parts_inventory` (`id`, `organization_id`)

### public.customer_portal_access

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `customer_id`: `uuid`
- `user_id`: `uuid`
- `is_active`: `boolean` default `true`
- `granted_by`: `uuid` default `auth.uid()`
- `granted_at`: `timestamp with time zone` default `now()`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `customer_portal_access_user_id_fkey`: (`user_id`) → `auth.users` (`id`)
- `customer_portal_access_granted_by_fkey`: (`granted_by`) → `auth.users` (`id`)
- `customer_portal_access_customer_org_fk`: (`customer_id`, `organization_id`) → `public.customers` (`id`, `organization_id`)
- `customer_portal_access_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)

### public.customer_portal_actions

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `customer_id`: `uuid`
- `estimate_id`: `uuid`
- `vehicle_id`: `uuid`
- `action_type`: `text` check `action_type = ANY (ARRAY['estimate_approval'::text, 'estimate_question'::text, 'appointment_request'::text, 'general_message'::text])`
- `message`: `text`
- `preferred_at`: `timestamp with time zone`
- `status`: `text` default `'submitted'::text` check `status = ANY (ARRAY['submitted'::text, 'reviewing'::text, 'accepted'::text, 'declined'::text, 'completed'::text, 'cancelled'::text])`
- `business_response`: `text`
- `responded_by`: `uuid`
- `responded_at`: `timestamp with time zone`
- `created_by`: `uuid` default `auth.uid()`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `customer_portal_actions_vehicle_org_fk`: (`vehicle_id`, `organization_id`) → `public.vehicles` (`id`, `organization_id`)
- `customer_portal_actions_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `customer_portal_actions_responded_by_fkey`: (`responded_by`) → `auth.users` (`id`)
- `customer_portal_actions_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `customer_portal_actions_customer_org_fk`: (`customer_id`, `organization_id`) → `public.customers` (`id`, `organization_id`)
- `customer_portal_actions_estimate_org_fk`: (`estimate_id`, `organization_id`) → `public.repair_estimates` (`id`, `organization_id`)

### public.vehicle_ownership_events

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `vehicle_id`: `uuid`
- `event_type`: `text` check `event_type = ANY (ARRAY['acquired'::text, 'ownership_transfer'::text, 'sold'::text, 'title_update'::text, 'trade_in'::text, 'other'::text])`
- `event_date`: `date` default `CURRENT_DATE`
- `owner_name`: `text`
- `counterparty`: `text`
- `odometer`: `integer` check `odometer IS NULL OR odometer >= 0`
- `title_state`: `text`
- `title_status`: `text`
- `source`: `text` default `'manual'::text`
- `notes`: `text`
- `created_by`: `uuid` default `auth.uid()`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `vehicle_ownership_events_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `vehicle_ownership_events_vehicle_id_fkey`: (`vehicle_id`) → `public.vehicles` (`id`)
- `vehicle_ownership_events_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `vehicle_ownership_events_org_vehicle_fk`: (`organization_id`, `vehicle_id`) → `public.vehicles` (`organization_id`, `id`)

### public.vehicle_recall_records

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `vehicle_id`: `uuid`
- `campaign_number`: `text`
- `component`: `text`
- `summary`: `text`
- `consequence`: `text`
- `remedy`: `text`
- `report_date`: `date`
- `status`: `text` default `'open'::text` check `status = ANY (ARRAY['open'::text, 'repaired'::text, 'not_applicable'::text])`
- `source`: `text` default `'NHTSA'::text`
- `source_url`: `text`
- `last_checked_at`: `timestamp with time zone`
- `verified_at`: `timestamp with time zone`
- `notes`: `text`
- `created_by`: `uuid` default `auth.uid()`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `vehicle_recall_records_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `vehicle_recall_records_vehicle_id_fkey`: (`vehicle_id`) → `public.vehicles` (`id`)
- `vehicle_recall_records_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `vehicle_recall_records_org_vehicle_fk`: (`organization_id`, `vehicle_id`) → `public.vehicles` (`organization_id`, `id`)

### public.vehicle_service_reminders

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `vehicle_id`: `uuid`
- `reminder_type`: `text` default `'maintenance'::text`
- `description`: `text` check `length(TRIM(BOTH FROM description)) >= 2 AND length(TRIM(BOTH FROM description)) <= 500`
- `due_date`: `date`
- `due_mileage`: `integer` check `due_mileage IS NULL OR due_mileage >= 0`
- `status`: `text` default `'pending'::text` check `status = ANY (ARRAY['pending'::text, 'completed'::text, 'dismissed'::text])`
- `completed_at`: `timestamp with time zone`
- `completed_by`: `uuid`
- `created_by`: `uuid` default `auth.uid()`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `vehicle_service_reminders_vehicle_id_fkey`: (`vehicle_id`) → `public.vehicles` (`id`)
- `vehicle_service_reminders_org_vehicle_fk`: (`organization_id`, `vehicle_id`) → `public.vehicles` (`organization_id`, `id`)
- `vehicle_service_reminders_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `vehicle_service_reminders_completed_by_fkey`: (`completed_by`) → `auth.users` (`id`)
- `vehicle_service_reminders_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)

### public.vehicle_lifecycle_events

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `vehicle_id`: `uuid`
- `event_type`: `text` check `event_type = ANY (ARRAY['auction_acquired'::text, 'inventory_received'::text, 'recon_started'::text, 'recon_completed'::text, 'retail_listed'::text, 'retail_sold'::text, 'service_opened'::text, 'service_completed'::text, 'rental_started'::text, 'rental_returned'::text, 'wholesale_sold'::text, 'disposed'::text, 'transported'::text, 'status_update'::text, 'tow_requested'::text, 'tow_completed'::text, 'tow_status_update'::text, 'estimate_created'::text, 'estimate_status_update'::text, 'financial_transaction_posted'::text, 'appraisal_created'::text, 'inspection_created'::text, 'inspection_completed'::text])`
- `lifecycle_stage`: `text` check `lifecycle_stage = ANY (ARRAY['acquisition'::text, 'inventory'::text, 'reconditioning'::text, 'retail'::text, 'service'::text, 'rental'::text, 'wholesale'::text, 'disposed'::text])`
- `event_date`: `date` default `CURRENT_DATE`
- `odometer`: `integer` check `odometer IS NULL OR odometer >= 0`
- `counterparty`: `text`
- `amount`: `numeric` check `amount IS NULL OR amount >= 0::numeric`
- `amount_kind`: `text` check `amount_kind IS NULL OR (amount_kind = ANY (ARRAY['acquisition_cost'::text, 'reconditioning_cost'::text, 'sale_proceeds'::text, 'rental_revenue'::text, 'service_revenue'::text, 'operating_expense'::text, 'other_income'::text, 'other_expense'::text]))`
- `currency`: `text` default `'USD'::text` check `currency = 'USD'::text`
- `linked_entity_type`: `text` check `linked_entity_type IS NULL OR (linked_entity_type = ANY (ARRAY['vehicle'::text, 'repair_order'::text, 'rental_contract'::text, 'tow_job'::text, 'maintenance'::text, 'estimate'::text, 'sale'::text, 'purchase_order'::text, 'financial_transaction'::text, 'vehicle_appraisal'::text, 'vehicle_inspection'::text, 'other'::text]))`
- `linked_entity_id`: `uuid`
- `source`: `text` default `'manual'::text`
- `notes`: `text`
- `created_by`: `uuid` default `auth.uid()`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `vehicle_lifecycle_events_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `vehicle_lifecycle_events_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `vehicle_lifecycle_events_vehicle_id_fkey`: (`vehicle_id`) → `public.vehicles` (`id`)
- `vehicle_lifecycle_events_org_vehicle_fk`: (`organization_id`, `vehicle_id`) → `public.vehicles` (`organization_id`, `id`)

### public.vehicle_deal_records

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `vehicle_id`: `uuid`
- `acquisition_method`: `text` default `'auction'::text` check `acquisition_method = ANY (ARRAY['auction'::text, 'dealer'::text, 'private'::text, 'trade_in'::text, 'other'::text])`
- `auction_name`: `text`
- `auction_lot_number`: `text`
- `seller_name`: `text`
- `purchased_at`: `date`
- `purchase_odometer`: `integer` check `purchase_odometer IS NULL OR purchase_odometer >= 0`
- `sale_channel`: `text` check `sale_channel IS NULL OR (sale_channel = ANY (ARRAY['retail'::text, 'wholesale'::text, 'auction'::text, 'private'::text, 'other'::text]))`
- `buyer_name`: `text`
- `sold_at`: `date`
- `sale_odometer`: `integer` check `sale_odometer IS NULL OR sale_odometer >= 0`
- `notes`: `text`
- `created_by`: `uuid` default `auth.uid()`
- `updated_by`: `uuid` default `auth.uid()`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `vehicle_deal_records_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `vehicle_deal_records_updated_by_fkey`: (`updated_by`) → `auth.users` (`id`)
- `vehicle_deal_records_vehicle_org_fk`: (`vehicle_id`, `organization_id`) → `public.vehicles` (`id`, `organization_id`)
- `vehicle_deal_records_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)

### public.vehicle_appraisals

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `vehicle_id`: `uuid`
- `appraisal_date`: `date` default `CURRENT_DATE`
- `valuation_source`: `text` default `'manual'::text` check `valuation_source = ANY (ARRAY['manual'::text, 'market_comparables'::text, 'external_report'::text, 'auction_estimate'::text, 'trade_in_offer'::text])`
- `condition_grade`: `text` default `'unknown'::text` check `condition_grade = ANY (ARRAY['excellent'::text, 'good'::text, 'fair'::text, 'poor'::text, 'unknown'::text])`
- `odometer`: `integer` check `odometer IS NULL OR odometer >= 0`
- `retail_market_value`: `numeric` check `retail_market_value IS NULL OR retail_market_value >= 0::numeric`
- `wholesale_market_value`: `numeric` check `wholesale_market_value IS NULL OR wholesale_market_value >= 0::numeric`
- `trade_in_value`: `numeric` check `trade_in_value IS NULL OR trade_in_value >= 0::numeric`
- `exit_channel`: `text` default `'retail'::text` check `exit_channel = ANY (ARRAY['retail'::text, 'wholesale'::text])`
- `buyer_fee_percent`: `numeric` default `0` check `buyer_fee_percent >= 0::numeric AND buyer_fee_percent <= 100::numeric`
- `buyer_fee_fixed`: `numeric` default `0` check `buyer_fee_fixed >= 0::numeric`
- `transportation_cost`: `numeric` default `0` check `transportation_cost >= 0::numeric`
- `reconditioning_cost`: `numeric` default `0` check `reconditioning_cost >= 0::numeric`
- `title_registration_cost`: `numeric` default `0` check `title_registration_cost >= 0::numeric`
- `other_costs`: `numeric` default `0` check `other_costs >= 0::numeric`
- `contingency_reserve`: `numeric` default `0` check `contingency_reserve >= 0::numeric`
- `target_gross_profit`: `numeric` default `0` check `target_gross_profit >= 0::numeric`
- `estimated_max_bid`: `numeric` check `estimated_max_bid IS NULL OR estimated_max_bid >= 0::numeric`
- `source_notes`: `text`
- `comparables`: `jsonb` default `'[]'::jsonb` check `jsonb_typeof(comparables) = 'array'::text`
- `created_by`: `uuid` default `auth.uid()`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `vehicle_appraisals_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `vehicle_appraisals_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `vehicle_appraisals_vehicle_org_fk`: (`vehicle_id`, `organization_id`) → `public.vehicles` (`id`, `organization_id`)

### public.vehicle_inspections

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `vehicle_id`: `uuid`
- `inspection_type`: `text` default `'intake'::text` check `inspection_type = ANY (ARRAY['intake'::text, 'pre_purchase'::text, 'delivery'::text, 'rental_return'::text, 'service'::text, 'collision'::text, 'other'::text])`
- `inspection_date`: `date` default `CURRENT_DATE`
- `odometer`: `integer` check `odometer IS NULL OR odometer >= 0`
- `overall_condition`: `text` default `'unknown'::text` check `overall_condition = ANY (ARRAY['excellent'::text, 'good'::text, 'fair'::text, 'poor'::text, 'unsafe'::text, 'unknown'::text])`
- `status`: `text` default `'draft'::text` check `status = ANY (ARRAY['draft'::text, 'completed'::text, 'cancelled'::text])`
- `checklist`: `jsonb` default `'{}'::jsonb` check `jsonb_typeof(checklist) = 'object'::text`
- `damage_summary`: `text`
- `notes`: `text`
- `completed_at`: `timestamp with time zone`
- `completed_by`: `uuid`
- `created_by`: `uuid` default `auth.uid()`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `vehicle_inspections_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `vehicle_inspections_vehicle_org_fk`: (`vehicle_id`, `organization_id`) → `public.vehicles` (`id`, `organization_id`)
- `vehicle_inspections_completed_by_fkey`: (`completed_by`) → `auth.users` (`id`)
- `vehicle_inspections_created_by_fkey`: (`created_by`) → `auth.users` (`id`)

### public.vehicle_inspection_photos

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `vehicle_id`: `uuid`
- `inspection_id`: `uuid`
- `storage_path`: `text`
- `photo_category`: `text` default `'other'::text` check `photo_category = ANY (ARRAY['front'::text, 'rear'::text, 'driver_side'::text, 'passenger_side'::text, 'interior'::text, 'odometer'::text, 'damage'::text, 'documents'::text, 'other'::text])`
- `caption`: `text`
- `captured_at`: `timestamp with time zone` default `now()`
- `created_by`: `uuid` default `auth.uid()`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `vehicle_inspection_photos_inspection_fk`: (`inspection_id`, `organization_id`, `vehicle_id`) → `public.vehicle_inspections` (`id`, `organization_id`, `vehicle_id`)
- `vehicle_inspection_photos_created_by_fkey`: (`created_by`) → `auth.users` (`id`)

### public.follow_up_schedules

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `title`: `text` check `length(btrim(title)) >= 1 AND length(btrim(title)) <= 180`
- `description`: `text`
- `department`: `text` default `'general'::text`
- `priority`: `text` default `'normal'::text` check `priority = ANY (ARRAY['low'::text, 'normal'::text, 'high'::text, 'urgent'::text])`
- `assigned_to`: `uuid`
- `frequency`: `text` check `frequency = ANY (ARRAY['weekly'::text, 'monthly'::text, 'quarterly'::text])`
- `next_run_at`: `timestamp with time zone`
- `is_active`: `boolean` default `true`
- `last_generated_at`: `timestamp with time zone`
- `created_by`: `uuid`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `follow_up_schedules_assignee_membership_fk`: (`organization_id`, `assigned_to`) → `public.organization_memberships` (`organization_id`, `user_id`)
- `follow_up_schedules_created_by_fkey`: (`created_by`) → `auth.users` (`id`)
- `follow_up_schedules_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)

### public.user_notifications

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `user_id`: `uuid`
- `notification_type`: `text` check `notification_type = ANY (ARRAY['task_created'::text, 'task_escalation'::text])`
- `title`: `text` check `length(btrim(title)) >= 1 AND length(btrim(title)) <= 180`
- `message`: `text` check `length(btrim(message)) >= 1 AND length(btrim(message)) <= 1000`
- `entity_type`: `text` default `'business_task'::text`
- `entity_id`: `uuid`
- `dedupe_key`: `text`
- `read_at`: `timestamp with time zone`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `user_notifications_user_id_fkey`: (`user_id`) → `auth.users` (`id`)
- `user_notifications_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)

### public.organization_branches

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `name`: `text` check `length(btrim(name)) >= 2 AND length(btrim(name)) <= 120`
- `branch_code`: `text` check `branch_code IS NULL OR length(btrim(branch_code)) >= 1 AND length(btrim(branch_code)) <= 24`
- `phone`: `text`
- `email`: `text`
- `address_line_1`: `text`
- `address_line_2`: `text`
- `city`: `text`
- `region`: `text`
- `postal_code`: `text`
- `country_code`: `text` default `'US'::text` check `length(country_code) = 2`
- `timezone`: `text`
- `is_primary`: `boolean` default `false`
- `is_active`: `boolean` default `true`
- `notes`: `text`
- `created_by`: `uuid`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `organization_branches_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `organization_branches_created_by_fkey`: (`created_by`) → `auth.users` (`id`)

### public.organization_branch_memberships

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `branch_id`: `uuid`
- `user_id`: `uuid`
- `department`: `text` check `department IS NULL OR (department = ANY (ARRAY['general'::text, 'sales'::text, 'service'::text, 'collision'::text, 'finance'::text, 'parts'::text, 'rental'::text, 'towing'::text, 'transportation'::text, 'management'::text]))`
- `assigned_by`: `uuid`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `organization_branch_memberships_assigned_by_fkey`: (`assigned_by`) → `auth.users` (`id`)
- `organization_branch_memberships_branch_fk`: (`branch_id`, `organization_id`) → `public.organization_branches` (`id`, `organization_id`)
- `organization_branch_memberships_member_fk`: (`organization_id`, `user_id`) → `public.organization_memberships` (`organization_id`, `user_id`)

### public.employee_time_entries

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `user_id`: `uuid`
- `branch_id`: `uuid`
- `department`: `text` check `department IS NULL OR (department = ANY (ARRAY['general'::text, 'sales'::text, 'service'::text, 'collision'::text, 'finance'::text, 'parts'::text, 'rental'::text, 'towing'::text, 'transportation'::text, 'management'::text, 'tow'::text, 'transport'::text]))`
- `clocked_in_at`: `timestamp with time zone` default `now()`
- `clocked_out_at`: `timestamp with time zone`
- `created_at`: `timestamp with time zone` default `now()`
- `updated_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `employee_time_entries_member_fk`: (`organization_id`, `user_id`) → `public.organization_memberships` (`organization_id`, `user_id`)
- `employee_time_entries_organization_id_fkey`: (`organization_id`) → `public.organizations` (`id`)
- `employee_time_entries_branch_fk`: (`branch_id`, `organization_id`) → `public.organization_branches` (`id`, `organization_id`)

### public.employee_time_breaks

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `time_entry_id`: `uuid`
- `break_type`: `text` default `'unpaid'::text` check `break_type = ANY (ARRAY['paid'::text, 'unpaid'::text])`
- `started_at`: `timestamp with time zone` default `now()`
- `ended_at`: `timestamp with time zone`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `employee_time_breaks_entry_fk`: (`time_entry_id`, `organization_id`) → `public.employee_time_entries` (`id`, `organization_id`)

### public.employee_time_entry_audit

RLS enabled: true

Columns:
- `id`: `uuid` default `gen_random_uuid()`
- `organization_id`: `uuid`
- `time_entry_id`: `uuid`
- `actor_user_id`: `uuid`
- `action`: `text` check `action = ANY (ARRAY['clock_in'::text, 'clock_out'::text, 'break_start'::text, 'break_end'::text, 'manager_correction'::text])`
- `before_data`: `jsonb`
- `after_data`: `jsonb`
- `reason`: `text`
- `created_at`: `timestamp with time zone` default `now()`
Primary key: `id`

Foreign keys:
- `employee_time_entry_audit_actor_user_id_fkey`: (`actor_user_id`) → `auth.users` (`id`)
- `employee_time_entry_audit_entry_fk`: (`time_entry_id`, `organization_id`) → `public.employee_time_entries` (`id`, `organization_id`)
