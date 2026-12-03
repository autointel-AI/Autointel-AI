-- Track supplier-provider onboarding without storing credentials or implying a live connection.
create table public.supplier_provider_requests (
 id uuid primary key default gen_random_uuid(),
 organization_id uuid not null references public.organizations(id) on delete restrict,
 provider_key text not null check(provider_key in ('partstech','nexpart','other')),
 provider_name text not null,
 status text not null default 'requested' check(status in ('requested','contract_review','approved_for_build','sandbox_testing','connected','paused','rejected')),
 contact_name text,
 contact_email text,
 notes text,
 requested_by uuid not null default auth.uid() references auth.users(id),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create index supplier_provider_requests_org_idx on public.supplier_provider_requests(organization_id,created_at desc);
alter table public.supplier_provider_requests enable row level security;
revoke all on public.supplier_provider_requests from public,anon,authenticated;
grant select,insert,update on public.supplier_provider_requests to authenticated;
create policy supplier_provider_requests_admin_select on public.supplier_provider_requests
 for select to authenticated using (exists(
  select 1 from public.organization_memberships m
  where m.organization_id=supplier_provider_requests.organization_id
   and m.user_id=(select auth.uid()) and m.role in ('owner','admin')
 ));
create policy supplier_provider_requests_admin_insert on public.supplier_provider_requests
 for insert to authenticated with check (
  requested_by=(select auth.uid()) and exists(
   select 1 from public.organization_memberships m
   where m.organization_id=supplier_provider_requests.organization_id
    and m.user_id=(select auth.uid()) and m.role in ('owner','admin')
  )
 );
create policy supplier_provider_requests_admin_update on public.supplier_provider_requests
 for update to authenticated using (exists(
  select 1 from public.organization_memberships m
  where m.organization_id=supplier_provider_requests.organization_id
   and m.user_id=(select auth.uid()) and m.role in ('owner','admin')
 )) with check (exists(
  select 1 from public.organization_memberships m
  where m.organization_id=supplier_provider_requests.organization_id
   and m.user_id=(select auth.uid()) and m.role in ('owner','admin')
 ));
