-- Reject non-finite monetary/quantity values and standardize employee departments.
alter table public.organization_branch_memberships
  add constraint organization_branch_memberships_department_check
  check (department is null or department in ('general','sales','service','collision','finance','parts','rental','towing','transportation','management'));
alter table public.employee_time_entries
  add constraint employee_time_entries_department_check
  check (department is null or department in ('general','sales','service','collision','finance','parts','rental','towing','transportation','management','tow','transport'));

alter table public.parts_inventory
  add constraint parts_inventory_finite_values_check
  check (unit_cost::text not in ('NaN','Infinity','-Infinity')
    and on_hand::text not in ('NaN','Infinity','-Infinity')
    and reorder_point::text not in ('NaN','Infinity','-Infinity'));
alter table public.parts_inventory_movements
  add constraint parts_inventory_movements_finite_values_check
  check (quantity_delta::text not in ('NaN','Infinity','-Infinity')
    and unit_cost::text not in ('NaN','Infinity','-Infinity'));
alter table public.purchase_orders
  add constraint purchase_orders_finite_totals_check
  check (subtotal::text not in ('NaN','Infinity','-Infinity')
    and tax_amount::text not in ('NaN','Infinity','-Infinity'));
alter table public.purchase_order_lines
  add constraint purchase_order_lines_finite_values_check
  check (quantity::text not in ('NaN','Infinity','-Infinity')
    and received_quantity::text not in ('NaN','Infinity','-Infinity')
    and unit_cost::text not in ('NaN','Infinity','-Infinity'));
