-- Keep customer-portal-only policies working while requiring module grants
-- for authenticated organization members.
create or replace function private.has_org_permission(p_organization_id uuid,p_permission text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when p_permission is null or p_permission = '' then false
    when not exists (
      select 1 from public.organization_memberships m
      where m.organization_id = p_organization_id and m.user_id = (select auth.uid())
    ) then true
    when private.is_org_owner(p_organization_id) then true
    when private.is_org_admin(p_organization_id)
      then p_permission not in ('financials','subscriptions','manage_roles','delete_records')
    else coalesce((
      select (p.permissions ->> p_permission)::boolean
      from public.organization_member_permissions p
      where p.organization_id = p_organization_id
        and p.user_id = (select auth.uid())
    ), false)
  end;
$$;

do $$
declare item record;
begin
  for item in select * from (values
    ('ar_ap_documents','financials'),
    ('ar_ap_payment_links','financials'),
    ('payment_provider_accounts','financials'),
    ('payment_receipt_deliveries','financials'),
    ('vehicle_appraisals','sales'),
    ('vehicle_deal_records','sales'),
    ('dealer_auction_connections','sales'),
    ('dealer_auction_inventory','sales'),
    ('dealer_vehicle_media','vehicles'),
    ('vehicle_listing_profiles','vehicles'),
    ('vehicle_website_connections','vehicles')
  ) as x(table_name,permission_key)
  loop
    if to_regclass('public.'||item.table_name) is not null then
      execute format('drop policy if exists %I on public.%I','member_permission_gate_'||item.table_name,item.table_name);
      execute format(
        'create policy %I on public.%I as restrictive for all to authenticated using (private.has_org_permission(organization_id,%L)) with check (private.has_org_permission(organization_id,%L))',
        'member_permission_gate_'||item.table_name,item.table_name,item.permission_key,item.permission_key
      );
    end if;
  end loop;
end $$;

-- Tighten the private media buckets too; table-level RLS alone does not protect Storage.
drop policy if exists employee_module_gate_private_media on storage.objects;
create policy employee_module_gate_private_media
on storage.objects as restrictive for all to authenticated
using (
  case
    when bucket_id = 'collision-damage' then exists (
      select 1
      from public.organization_memberships m
      join public.collision_damage_cases c
        on c.organization_id = m.organization_id
       and c.id::text = split_part(storage.objects.name,'/',2)
      where m.organization_id::text = split_part(storage.objects.name,'/',1)
        and m.user_id = (select auth.uid())
        and private.has_org_permission(m.organization_id,'collision')
    )
    when bucket_id = 'dealer-vehicle-media' then exists (
      select 1 from public.organization_memberships m
      where m.organization_id::text = (storage.foldername(storage.objects.name))[1]
        and m.user_id = (select auth.uid())
        and private.has_org_permission(m.organization_id,'vehicles')
    )
    else true
  end
)
with check (
  case
    when bucket_id = 'collision-damage' then exists (
      select 1
      from public.organization_memberships m
      join public.collision_damage_cases c
        on c.organization_id = m.organization_id
       and c.id::text = split_part(storage.objects.name,'/',2)
      where m.organization_id::text = split_part(storage.objects.name,'/',1)
        and m.user_id = (select auth.uid())
        and private.has_org_permission(m.organization_id,'collision')
    )
    when bucket_id = 'dealer-vehicle-media' then exists (
      select 1 from public.organization_memberships m
      where m.organization_id::text = (storage.foldername(storage.objects.name))[1]
        and m.user_id = (select auth.uid())
        and private.has_org_permission(m.organization_id,'vehicles')
    )
    else true
  end
);
