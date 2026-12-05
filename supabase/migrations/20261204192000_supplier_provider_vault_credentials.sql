-- Server-only supplier credential lifecycle backed by Supabase Vault.
-- Staged in Git only; not applied to the connected project.

create or replace function public.supplier_provider_store_credential(
  p_organization_id uuid,
  p_connection_id uuid,
  p_actor_user_id uuid,
  p_credential_payload text,
  p_expires_at timestamptz default null,
  p_rotate boolean default false
)
returns integer
language plpgsql
security definer
set search_path = pg_catalog, public, vault
as $$
declare
  v_connection public.supplier_provider_connections%rowtype;
  v_secret_id uuid;
  v_next_version integer;
begin
  if p_credential_payload is null
     or length(btrim(p_credential_payload)) < 2
     or length(p_credential_payload) > 16384
     or jsonb_typeof(p_credential_payload::jsonb) <> 'object' then
    raise exception 'Credential payload must be a JSON object within the supported size limit';
  end if;
  if p_expires_at is not null and p_expires_at <= now() then
    raise exception 'Credential expiration must be in the future';
  end if;
  select * into v_connection
    from public.supplier_provider_connections
   where id = p_connection_id and organization_id = p_organization_id
   for update;
  if not found then raise exception 'Supplier connection was not found'; end if;
  if v_connection.status <> 'sandbox_testing' then
    raise exception 'Credentials may only be provisioned during approved sandbox testing';
  end if;
  if p_rotate and v_connection.credential_secret_id is null then
    raise exception 'No existing Vault credential is available to rotate';
  end if;
  if not p_rotate and v_connection.credential_secret_id is not null then
    raise exception 'Credentials already exist; use the rotation action';
  end if;
  if p_rotate then
    v_secret_id := v_connection.credential_secret_id;
    perform vault.update_secret(v_secret_id, p_credential_payload);
  else
    v_secret_id := vault.create_secret(
      p_credential_payload,
      'autointel_supplier_' || replace(p_connection_id::text, '-', ''),
      'AutoIntel supplier credentials for connection ' || p_connection_id::text
    );
  end if;
  v_next_version := coalesce(v_connection.credential_version, 0) + 1;
  update public.supplier_provider_connections
     set credential_secret_id = v_secret_id,
         credential_version = v_next_version,
         expires_at = p_expires_at,
         last_verified_at = null,
         updated_at = now()
   where id = p_connection_id and organization_id = p_organization_id;
  insert into public.supplier_provider_connection_events (
    organization_id, connection_id, actor_user_id, event_type,
    previous_status, new_status, event_note
  ) values (
    p_organization_id, p_connection_id, p_actor_user_id,
    case when p_rotate then 'credential_rotated' else 'credential_provisioned' end,
    'sandbox_testing', 'sandbox_testing',
    'Credential material stored in Vault; sandbox verification pending'
  );
  return v_next_version;
end;
$$;

alter table public.supplier_provider_connection_events
  drop constraint if exists supplier_provider_connection_events_event_type_check;
alter table public.supplier_provider_connection_events
  add constraint supplier_provider_connection_events_event_type_check
  check (event_type in ('requested','contract_review_started','approved_for_build','sandbox_started','connected','verification_failed','credential_provisioned','paused','revoked','credential_rotated'));

revoke all on function public.supplier_provider_store_credential(uuid, uuid, uuid, text, timestamptz, boolean) from public, anon, authenticated;
grant execute on function public.supplier_provider_store_credential(uuid, uuid, uuid, text, timestamptz, boolean) to service_role;
