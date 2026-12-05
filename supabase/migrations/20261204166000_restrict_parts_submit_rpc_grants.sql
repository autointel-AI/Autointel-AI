revoke all on function public.submit_parts_purchase_order(uuid) from public;
revoke all on function public.submit_parts_purchase_order(uuid) from anon;
grant execute on function public.submit_parts_purchase_order(uuid) to authenticated;
