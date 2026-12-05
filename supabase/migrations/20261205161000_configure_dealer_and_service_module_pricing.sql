update public.subscription_catalog
set monthly_price_cents = 14900,
    annual_price_cents = 151980,
    pricing_status = 'configured',
    updated_at = now()
where product_code = 'dealer_management'
  and product_type = 'platform_module'
  and monthly_price_cents is null
  and annual_price_cents is null
  and pricing_status = 'needs_configuration';

update public.subscription_catalog
set monthly_price_cents = 8900,
    annual_price_cents = 90780,
    pricing_status = 'configured',
    updated_at = now()
where product_code = 'service_management'
  and product_type = 'platform_module'
  and monthly_price_cents is null
  and annual_price_cents is null
  and pricing_status = 'needs_configuration';
