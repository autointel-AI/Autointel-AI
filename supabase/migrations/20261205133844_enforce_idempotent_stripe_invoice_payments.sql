create unique index if not exists ar_ap_payments_stripe_session_unique
  on public.ar_ap_payments(reference_number)
  where payment_method = 'card' and reference_number is not null;
