-- Founding owners receive every first-party AutoIntel module without a paid subscription.
-- Keep this rule in the database permission helper as well as the frontend gate.
create or replace function private.has_org_module_access(
  p_organization_id uuid,
  p_product_codes text[]
)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  enforcement_enabled boolean;
  founding_owner boolean;
begin
  select o.subscription_enforcement_enabled, o.is_founding_owner
    into enforcement_enabled, founding_owner
  from public.organizations o
  where o.id = p_organization_id;

  if not found then
    return false;
  end if;

  if coalesce(founding_owner, false) then
    return true;
  end if;

  if not enforcement_enabled then
    return true;
  end if;

  if not exists (
    select 1
    from public.organization_plan_subscriptions ps
    where ps.organization_id = p_organization_id
      and ps.status in ('active', 'trialing')
      and (ps.starts_at is null or ps.starts_at <= now())
      and (ps.ends_at is null or ps.ends_at > now())
  ) then
    return false;
  end if;

  return exists (
    select 1
    from public.organization_subscriptions os
    join public.subscription_catalog sc on sc.id = os.catalog_product_id
    where os.organization_id = p_organization_id
      and os.status in ('active', 'trialing')
      and sc.product_code = any(p_product_codes)
      and (os.starts_at is null or os.starts_at <= now())
      and (os.ends_at is null or os.ends_at > now())
  );
end;
$$;
