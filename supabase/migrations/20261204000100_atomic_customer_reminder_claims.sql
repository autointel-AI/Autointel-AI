-- Atomically claim scheduled overdue reminders so overlapping workers cannot double-send.
create or replace function public.claim_customer_overdue_reminder(
  p_organization_id uuid,
  p_document_id uuid,
  p_reminder_stage text
)
returns uuid
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_doc public.ar_ap_documents%rowtype;
  v_customer public.customers%rowtype;
  v_owner_id uuid;
  v_balance numeric(12,2);
  v_reminder_id uuid;
begin
  if coalesce(current_setting('request.jwt.claim.role', true), '') <> 'service_role' then
    raise exception 'Service role access is required to claim automated reminders.';
  end if;

  if p_reminder_stage not in ('due_today','1_30_days','31_60_days','61_90_days','90_plus') then
    raise exception 'Invalid automated reminder stage.';
  end if;

  -- Serialize claims for the same invoice and stage across concurrent workers.
  perform pg_advisory_xact_lock(hashtextextended(
    p_organization_id::text || ':' || p_document_id::text || ':' || p_reminder_stage, 0
  ));

  select * into v_doc
  from public.ar_ap_documents d
  where d.id = p_document_id
    and d.organization_id = p_organization_id
    and d.direction = 'receivable'
    and d.document_status = 'open'
    and d.due_date <= current_date
  for share;

  if not found or v_doc.customer_id is null then
    return null;
  end if;

  select * into v_customer
  from public.customers c
  where c.id = v_doc.customer_id
    and c.organization_id = p_organization_id
    and c.status = 'active'
    and c.email_notifications_enabled = true
    and c.email is not null
    and btrim(c.email) <> ''
    and c.email_consent_at is not null
    and c.email_consent_source is not null
  for share;

  if not found then
    return null;
  end if;

  select
    coalesce(v_doc.total_amount, 0)
    - coalesce((select sum(p.amount) from public.ar_ap_payments p
                where p.document_id = v_doc.id and p.organization_id = p_organization_id), 0)
    + coalesce((select sum(case when a.adjustment_type = 'credit_note' then -a.amount else a.amount end)
                from public.ar_ap_adjustments a
                where a.document_id = v_doc.id and a.organization_id = p_organization_id
                  and a.status = 'applied'), 0)
  into v_balance;

  if coalesce(v_balance, 0) <= 0 then
    return null;
  end if;

  -- Sent reminders suppress the same stage for seven days. A queued event
  -- suppresses duplicates for 30 minutes; older stuck claims can be retried.
  if exists (
    select 1 from public.ar_ap_reminder_events e
    where e.organization_id = p_organization_id
      and e.document_id = p_document_id
      and e.channel = 'email'
      and e.reminder_stage = p_reminder_stage
      and e.created_at >= now() - interval '7 days'
      and (
        e.status = 'sent'
        or (e.status = 'queued' and e.created_at >= now() - interval '30 minutes')
      )
  ) then
    return null;
  end if;

  select m.user_id into v_owner_id
  from public.organization_memberships m
  where m.organization_id = p_organization_id
    and m.role in ('owner','admin')
  order by case when m.role = 'owner' then 0 else 1 end
  limit 1;

  if v_owner_id is null then
    return null;
  end if;

  insert into public.ar_ap_reminder_events (
    organization_id, document_id, channel, reminder_stage, scheduled_for,
    status, recipient, message_preview, created_by
  ) values (
    p_organization_id, p_document_id, 'email', p_reminder_stage, now(),
    'queued', v_customer.email, 'Automated overdue invoice reminder', v_owner_id
  )
  returning id into v_reminder_id;

  return v_reminder_id;
end;
$$;

revoke all on function public.claim_customer_overdue_reminder(uuid, uuid, text) from public, anon, authenticated;
grant execute on function public.claim_customer_overdue_reminder(uuid, uuid, text) to service_role;
comment on function public.claim_customer_overdue_reminder(uuid, uuid, text) is
  'Atomically claims a customer overdue reminder after rechecking workspace, invoice balance, customer status, and recorded email consent.';
