alter table public.payment_provider_accounts
  add column if not exists provider_account_id text;
update public.payment_provider_accounts
set provider_account_id = stripe_account_id
where provider_account_id is null and stripe_account_id is not null;
create unique index if not exists payment_provider_accounts_provider_account_id_unique
  on public.payment_provider_accounts(provider_account_id)
  where provider_account_id is not null;

create or replace function public.record_customer_email_consent(
  p_organization_id uuid,
  p_customer_id uuid,
  p_enabled boolean,
  p_source text,
  p_notes text,
  p_actor_user_id uuid
) returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_source not in ('customer_verbal_permission','customer_written_permission') then
    raise exception 'A valid customer permission source is required.';
  end if;
  if not exists (
    select 1 from public.organization_memberships m
    where m.organization_id = p_organization_id
      and m.user_id = p_actor_user_id
      and m.role in ('owner','admin')
  ) then
    raise exception 'Only a workspace owner or admin can change customer billing-email consent.';
  end if;
  if not exists (
    select 1 from public.customers c
    where c.id = p_customer_id
      and c.organization_id = p_organization_id
      and (not p_enabled or (c.status = 'active' and c.email is not null and length(trim(c.email)) > 0))
  ) then
    raise exception 'An active customer with an email address is required.';
  end if;
  update public.customers
  set email_notifications_enabled = p_enabled,
      email_consent_at = pg_catalog.now(),
      email_consent_source = p_source,
      updated_at = pg_catalog.now()
  where id = p_customer_id and organization_id = p_organization_id;
  insert into public.customer_email_consent_events(
    organization_id,customer_id,changed_by,enabled,source,notes
  ) values (
    p_organization_id,p_customer_id,p_actor_user_id,p_enabled,p_source,left(coalesce(p_notes,''),500)
  );
end;
$$;
revoke all on function public.record_customer_email_consent(uuid,uuid,boolean,text,text,uuid) from public, anon, authenticated;
grant execute on function public.record_customer_email_consent(uuid,uuid,boolean,text,text,uuid) to service_role;
