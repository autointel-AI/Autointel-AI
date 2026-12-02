-- Supabase default privileges may grant function execution directly to anon.
-- Restrict stock receipt execution to authenticated users only.
revoke all on function public.receive_purchase_order_stock(uuid, numeric) from public, anon;
grant execute on function public.receive_purchase_order_stock(uuid, numeric) to authenticated;
