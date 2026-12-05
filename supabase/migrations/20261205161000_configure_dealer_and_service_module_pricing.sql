-- The dealer workspace base tier is the Starter plan; the service-management
-- add-on is catalogued as mechanical_suite. Keep the catalog codes authoritative.
UPDATE public.subscription_plans
SET monthly_price_cents = 14900,
    annual_price_cents = 151980,
    pricing_status = 'configured',
    updated_at = now()
WHERE plan_code = 'starter';

UPDATE public.subscription_catalog
SET monthly_price_cents = 8900,
    annual_price_cents = 90780,
    pricing_status = 'configured',
    updated_at = now()
WHERE product_code = 'mechanical_suite'
  AND product_type = 'service_addon';
