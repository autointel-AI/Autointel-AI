create or replace function private.enforce_parts_inventory_on_hand_change()
returns trigger language plpgsql set search_path=public,private,pg_temp as $$
begin
  if old.on_hand is distinct from new.on_hand
    and coalesce(current_setting('app.stock_movement_operation',true),'') not in ('movement','po_receipt') then
    raise exception 'Stock quantities must be changed through the audited inventory movement workflow';
  end if;
  return new;
end; $$;
revoke all on function private.enforce_parts_inventory_on_hand_change() from public,anon,authenticated;
