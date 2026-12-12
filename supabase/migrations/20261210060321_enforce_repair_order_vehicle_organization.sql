alter table public.repair_orders add constraint repair_orders_vehicle_org_fk foreign key (vehicle_id, organization_id) references public.vehicles(id, organization_id) on delete set null (vehicle_id);
alter table public.repair_orders drop constraint repair_orders_vehicle_id_fkey;
