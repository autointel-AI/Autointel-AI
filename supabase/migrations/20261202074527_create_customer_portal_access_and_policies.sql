-- Customer portal identity links and customer-scoped access.
alter table public.repair_estimates add constraint repair_estimates_id_org_unique unique(id,organization_id);
create table public.customer_portal_access (
 id uuid primary key default gen_random_uuid(),
 organization_id uuid not null references public.organizations(id) on delete restrict,
 customer_id uuid not null,
 user_id uuid not null references auth.users(id) on delete cascade,
 is_active boolean not null default true,
 granted_by uuid not null default auth.uid() references auth.users(id),
 granted_at timestamptz not null default now(),
 created_at timestamptz not null default now(),
 constraint customer_portal_access_customer_org_fk foreign key(customer_id,organization_id) references public.customers(id,organization_id) on delete restrict,
 constraint customer_portal_access_one_user_per_customer unique(organization_id,customer_id,user_id)
);
create index customer_portal_access_user_idx on public.customer_portal_access(user_id,is_active);
create index customer_portal_access_customer_idx on public.customer_portal_access(organization_id,customer_id);
alter table public.customer_portal_access enable row level security;
grant select,insert,update on public.customer_portal_access to authenticated;
revoke delete on public.customer_portal_access from authenticated;
create policy customer_portal_access_customer_select on public.customer_portal_access for select to authenticated
using (user_id=(select auth.uid()) or exists(select 1 from public.organization_memberships m where m.organization_id=customer_portal_access.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
create policy customer_portal_access_admin_insert on public.customer_portal_access for insert to authenticated
with check (granted_by=(select auth.uid()) and exists(select 1 from public.organization_memberships m where m.organization_id=customer_portal_access.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
create policy customer_portal_access_admin_update on public.customer_portal_access for update to authenticated
using (exists(select 1 from public.organization_memberships m where m.organization_id=customer_portal_access.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')))
with check (exists(select 1 from public.organization_memberships m where m.organization_id=customer_portal_access.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
create table public.customer_portal_actions (
 id uuid primary key default gen_random_uuid(),
 organization_id uuid not null references public.organizations(id) on delete restrict,
 customer_id uuid not null,
 estimate_id uuid,
 vehicle_id uuid,
 action_type text not null check(action_type in ('estimate_approval','estimate_question','appointment_request','general_message')),
 message text,
 preferred_at timestamptz,
 status text not null default 'submitted' check(status in ('submitted','reviewing','accepted','declined','completed','cancelled')),
 business_response text,
 responded_by uuid references auth.users(id),
 responded_at timestamptz,
 created_by uuid not null default auth.uid() references auth.users(id),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 constraint customer_portal_actions_customer_org_fk foreign key(customer_id,organization_id) references public.customers(id,organization_id) on delete restrict,
 constraint customer_portal_actions_vehicle_org_fk foreign key(vehicle_id,organization_id) references public.vehicles(id,organization_id) on delete restrict,
 constraint customer_portal_actions_estimate_org_fk foreign key(estimate_id,organization_id) references public.repair_estimates(id,organization_id) on delete restrict,
 constraint customer_portal_actions_estimate_type_check check((action_type in ('estimate_approval','estimate_question') and estimate_id is not null) or (action_type in ('appointment_request','general_message')))
);
create index customer_portal_actions_org_status_idx on public.customer_portal_actions(organization_id,status,created_at desc);
create index customer_portal_actions_customer_idx on public.customer_portal_actions(organization_id,customer_id,created_at desc);
alter table public.customer_portal_actions enable row level security;
grant select,insert,update on public.customer_portal_actions to authenticated;
revoke delete on public.customer_portal_actions from authenticated;
create policy customer_portal_actions_customer_select on public.customer_portal_actions for select to authenticated
using (exists(select 1 from public.customer_portal_access a where a.organization_id=customer_portal_actions.organization_id and a.customer_id=customer_portal_actions.customer_id and a.user_id=(select auth.uid()) and a.is_active));
create policy customer_portal_actions_customer_insert on public.customer_portal_actions for insert to authenticated
with check (created_by=(select auth.uid()) and exists(select 1 from public.customer_portal_access a where a.organization_id=customer_portal_actions.organization_id and a.customer_id=customer_portal_actions.customer_id and a.user_id=(select auth.uid()) and a.is_active)
and (estimate_id is null or exists(select 1 from public.repair_estimates e where e.id=customer_portal_actions.estimate_id and e.organization_id=customer_portal_actions.organization_id and e.customer_id=customer_portal_actions.customer_id))
and (vehicle_id is null or exists(select 1 from public.vehicles v where v.id=customer_portal_actions.vehicle_id and v.organization_id=customer_portal_actions.organization_id and v.customer_id=customer_portal_actions.customer_id)));
create policy customer_portal_actions_admin_select on public.customer_portal_actions for select to authenticated
using (exists(select 1 from public.organization_memberships m where m.organization_id=customer_portal_actions.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
create policy customer_portal_actions_admin_update on public.customer_portal_actions for update to authenticated
using (exists(select 1 from public.organization_memberships m where m.organization_id=customer_portal_actions.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')))
with check (exists(select 1 from public.organization_memberships m where m.organization_id=customer_portal_actions.organization_id and m.user_id=(select auth.uid()) and m.role in ('owner','admin')));
create policy customers_portal_self_select on public.customers for select to authenticated
using (exists(select 1 from public.customer_portal_access a where a.organization_id=customers.organization_id and a.customer_id=customers.id and a.user_id=(select auth.uid()) and a.is_active));
create policy vehicles_portal_self_select on public.vehicles for select to authenticated
using (customer_id is not null and exists(select 1 from public.customer_portal_access a where a.organization_id=vehicles.organization_id and a.customer_id=vehicles.customer_id and a.user_id=(select auth.uid()) and a.is_active));
create policy repair_orders_portal_self_select on public.repair_orders for select to authenticated
using (customer_id is not null and exists(select 1 from public.customer_portal_access a where a.organization_id=repair_orders.organization_id and a.customer_id=repair_orders.customer_id and a.user_id=(select auth.uid()) and a.is_active));
create policy repair_estimates_portal_self_select on public.repair_estimates for select to authenticated
using (customer_id is not null and exists(select 1 from public.customer_portal_access a where a.organization_id=repair_estimates.organization_id and a.customer_id=repair_estimates.customer_id and a.user_id=(select auth.uid()) and a.is_active));
create policy rental_contracts_portal_self_select on public.rental_contracts for select to authenticated
using (customer_id is not null and exists(select 1 from public.customer_portal_access a where a.organization_id=rental_contracts.organization_id and a.customer_id=rental_contracts.customer_id and a.user_id=(select auth.uid()) and a.is_active));
create policy ar_ap_documents_portal_self_select on public.ar_ap_documents for select to authenticated
using (direction='receivable' and customer_id is not null and exists(select 1 from public.customer_portal_access a where a.organization_id=ar_ap_documents.organization_id and a.customer_id=ar_ap_documents.customer_id and a.user_id=(select auth.uid()) and a.is_active));
create policy ar_ap_payments_portal_self_select on public.ar_ap_payments for select to authenticated
using (exists(select 1 from public.ar_ap_documents d join public.customer_portal_access a on a.organization_id=d.organization_id and a.customer_id=d.customer_id where d.id=ar_ap_payments.document_id and d.organization_id=ar_ap_payments.organization_id and d.direction='receivable' and a.user_id=(select auth.uid()) and a.is_active));
create policy ar_ap_payment_links_portal_self_select on public.ar_ap_payment_links for select to authenticated
using (status='active' and exists(select 1 from public.ar_ap_documents d join public.customer_portal_access a on a.organization_id=d.organization_id and a.customer_id=d.customer_id where d.id=ar_ap_payment_links.document_id and d.organization_id=ar_ap_payment_links.organization_id and d.direction='receivable' and a.user_id=(select auth.uid()) and a.is_active));
