revoke all on function public.submit_parts_purchase_order(uuid) from public;
revoke all on function public.submit_parts_purchase_order(uuid) from anon;
revoke all on function public.submit_parts_purchase_order(uuid) from authenticated;
drop function if exists public.submit_parts_purchase_order(uuid);
