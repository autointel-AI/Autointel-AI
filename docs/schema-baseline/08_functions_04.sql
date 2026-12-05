-- READ-ONLY function definitions from production catalog.
-- Includes public/private function source. Review ownership, ACLs, and dependencies before applying.

-- public.employee_manager_correct_time(p_time_entry_id uuid, p_clocked_in_at timestamp with time zone, p_clocked_out_at timestamp with time zone, p_reason text)
CREATE OR REPLACE FUNCTION public.employee_manager_correct_time(p_time_entry_id uuid, p_clocked_in_at timestamp with time zone, p_clocked_out_at timestamp with time zone, p_reason text)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
declare v_user uuid := auth.uid(); v_org uuid;
begin
  if v_user is null or length(btrim(coalesce(p_reason,''))) < 8 then raise exception 'A correction reason of at least 8 characters is required'; end if;
  select organization_id into v_org from public.employee_time_entries where id=p_time_entry_id for update;
  if v_org is null then raise exception 'Time entry not found'; end if;
  if not exists(select 1 from public.organization_memberships m where m.organization_id=v_org and m.user_id=v_user and m.role in ('owner','admin')) then
    raise exception 'Only workspace owners and admins can correct time entries';
  end if;
  if p_clocked_in_at is null or (p_clocked_out_at is not null and p_clocked_out_at<=p_clocked_in_at) then raise exception 'Invalid corrected time range'; end if;
  perform set_config('app.time_operation','manager_correction',true);
  perform set_config('app.time_correction_reason',btrim(p_reason),true);
  update public.employee_time_entries set clocked_in_at=p_clocked_in_at,clocked_out_at=p_clocked_out_at where id=p_time_entry_id;
end; $function$;


-- public.employee_start_break(p_time_entry_id uuid, p_break_type text)
CREATE OR REPLACE FUNCTION public.employee_start_break(p_time_entry_id uuid, p_break_type text DEFAULT 'unpaid'::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
declare v_user uuid := auth.uid(); v_org uuid; v_break uuid;
begin
  select organization_id into v_org from public.employee_time_entries
    where id=p_time_entry_id and user_id=v_user and clocked_out_at is null for update;
  if v_org is null then raise exception 'No active shift found'; end if;
  if p_break_type not in ('paid','unpaid') then raise exception 'Invalid break type'; end if;
  insert into public.employee_time_breaks(organization_id,time_entry_id,break_type)
    values(v_org,p_time_entry_id,p_break_type) returning id into v_break;
  return v_break;
end; $function$;


-- public.generate_due_follow_up_task(p_schedule_id uuid)
CREATE OR REPLACE FUNCTION public.generate_due_follow_up_task(p_schedule_id uuid)
 RETURNS TABLE(task_id uuid, next_run_at timestamp with time zone)
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_schedule public.follow_up_schedules%rowtype;
  v_next_run_at timestamptz;
  v_task_id uuid;
begin
  select * into v_schedule
  from public.follow_up_schedules
  where id = p_schedule_id
  for update;

  if not found then
    raise exception 'Follow-up schedule not found.';
  end if;
  if not private.is_org_admin(v_schedule.organization_id) then
    raise exception 'Workspace admin access is required.';
  end if;
  if not v_schedule.is_active then
    raise exception 'This follow-up schedule is inactive.';
  end if;
  if v_schedule.next_run_at > now() then
    raise exception 'This follow-up schedule is not due yet.';
  end if;

  insert into public.business_tasks (
    organization_id, title, description, department, priority, status,
    due_at, assigned_to, source, created_by
  ) values (
    v_schedule.organization_id, v_schedule.title, v_schedule.description,
    v_schedule.department, v_schedule.priority, 'open', now(),
    v_schedule.assigned_to, 'workflow', auth.uid()
  ) returning id into v_task_id;

  v_next_run_at := case v_schedule.frequency
    when 'weekly' then v_schedule.next_run_at + interval '7 days'
    when 'monthly' then v_schedule.next_run_at + interval '1 month'
    when 'quarterly' then v_schedule.next_run_at + interval '3 months'
    else null
  end;

  if v_next_run_at is null then
    raise exception 'Unsupported follow-up frequency.';
  end if;

  update public.follow_up_schedules
  set next_run_at = v_next_run_at,
      last_generated_at = now(),
      updated_at = now()
  where id = v_schedule.id;

  return query select v_task_id, v_next_run_at;
end;
$function$;


-- public.guard_collections_client_transitions()
CREATE OR REPLACE FUNCTION public.guard_collections_client_transitions()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
begin
 if tg_table_name='ar_ap_vendor_approvals' then
   if new.status in ('approved','paid') then
     if auth.uid() is not null and new.approved_by is distinct from auth.uid() then
       raise exception 'Approver must match the signed-in user';
     end if;
     if auth.uid() is not null and new.requested_by=auth.uid() and new.status='approved' then
       raise exception 'A requester cannot approve their own vendor payment';
     end if;
   end if;
   if tg_op='INSERT' and new.status<>'pending' then
     raise exception 'Vendor approvals must be created as pending';
   end if;
 elsif tg_table_name='ar_ap_reminder_events' then
   if new.status in ('sent','failed') and auth.uid() is not null then
     raise exception 'Reminder delivery status is server-managed';
   end if;
 elsif tg_table_name='ar_ap_payment_links' then
   if new.status in ('active','paid','failed') and auth.uid() is not null then
     raise exception 'Payment-link activation and payment status are server-managed';
   end if;
 elsif tg_table_name='ar_ap_adjustments' then
   if new.status='applied' and auth.uid() is not null then
     raise exception 'Adjustment posting requires the server-side ledger workflow';
   end if;
   if tg_op='INSERT' and new.status<>'pending' then
     raise exception 'Adjustments must be created as pending';
   end if;
 end if;
 return new;
end;
$function$;


-- public.guard_financial_transaction_update()
CREATE OR REPLACE FUNCTION public.guard_financial_transaction_update()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'public'
AS $function$
begin
  if old.status <> 'posted' or new.status <> 'void' then
    raise exception 'Posted financial transactions can only be voided once';
  end if;
  if (to_jsonb(new) - 'status' - 'updated_at') is distinct from (to_jsonb(old) - 'status' - 'updated_at') then
    raise exception 'Financial transaction details are immutable; void and create a corrected entry';
  end if;
  new.updated_at := now();
  return new;
end;
$function$;


-- public.post_ar_ap_payment_to_ledger()
CREATE OR REPLACE FUNCTION public.post_ar_ap_payment_to_ledger()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'public'
AS $function$
declare
 d public.ar_ap_documents%rowtype;
 paid numeric(12,2);
begin
 select * into d from public.ar_ap_documents
 where id=new.document_id and organization_id=new.organization_id
 for update;
 if not found then raise exception 'Document not found in this organization'; end if;
 if d.document_status <> 'open' then raise exception 'Only open documents can receive payments'; end if;
 select coalesce(sum(p.amount),0) into paid from public.ar_ap_payments p
 where p.document_id=d.id;
 if paid > d.total_amount then raise exception 'Payment exceeds the document balance'; end if;
 insert into public.financial_transactions(
   organization_id,transaction_date,direction,department,category,amount,currency,
   description,reference_number,counterparty,payment_method,vehicle_id,repair_order_id,
   rental_contract_id,tow_job_id,notes,created_by,status
 ) values (
   new.organization_id,new.payment_date,
   case when d.direction='receivable' then 'income' else 'expense' end,
   d.department,
   case when d.direction='receivable' then 'Customer invoice payment' else 'Vendor bill payment' end,
   new.amount,'USD',
   case when d.direction='receivable' then 'Payment received: ' else 'Vendor bill payment: ' end||coalesce(d.document_number,d.id::text)||' — '||d.description,
   coalesce(new.reference_number,'PAY-'||left(new.id::text,8)),
   d.party_name,new.payment_method,d.vehicle_id,d.repair_order_id,d.rental_contract_id,d.tow_job_id,
   new.notes,new.created_by,'posted'
 );
 return new;
end;
$function$;


-- public.prevent_ar_ap_payment_mutation()
CREATE OR REPLACE FUNCTION public.prevent_ar_ap_payment_mutation()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'public'
AS $function$
begin raise exception 'Recorded payments are immutable; payment reversal and correction tools are not available yet'; end;
$function$;


-- public.receive_purchase_order_line(p_purchase_order_line_id uuid, p_quantity_received numeric, p_notes text)
CREATE OR REPLACE FUNCTION public.receive_purchase_order_line(p_purchase_order_line_id uuid, p_quantity_received numeric, p_notes text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SET search_path TO 'public', 'private', 'pg_temp'
AS $function$
declare v_user uuid:=auth.uid(); v_org uuid; v_po uuid; v_item uuid; v_status text;
  v_order_qty numeric; v_received numeric; v_on_hand numeric; v_movement uuid;
begin
  if v_user is null then raise exception 'Authentication required'; end if;
  if p_quantity_received is null or p_quantity_received<=0 then raise exception 'Received quantity must be greater than zero'; end if;
  select l.organization_id,l.purchase_order_id,l.inventory_item_id,l.quantity,l.received_quantity,o.status
    into v_org,v_po,v_item,v_order_qty,v_received,v_status
    from public.purchase_order_lines l join public.purchase_orders o
      on o.id=l.purchase_order_id and o.organization_id=l.organization_id
    where l.id=p_purchase_order_line_id for update of l,o;
  if v_org is null then raise exception 'Purchase order line not found'; end if;
  if not exists(select 1 from public.organization_memberships m where m.organization_id=v_org and m.user_id=v_user and m.role in ('owner','admin')) then
    raise exception 'Only workspace owners and admins can receive purchase orders';
  end if;
  if v_status not in ('ordered','partially_received') then raise exception 'Purchase order must be approved and marked ordered before receiving'; end if;
  if v_item is null then raise exception 'Link this PO line to an inventory item before receiving stock'; end if;
  if p_quantity_received>v_order_qty-v_received then raise exception 'Received quantity exceeds the outstanding order quantity'; end if;
  select on_hand into v_on_hand from public.parts_inventory where id=v_item and organization_id=v_org and is_active for update;
  if v_on_hand is null then raise exception 'Linked inventory item is missing or inactive'; end if;
  perform set_config('app.parts_receipt_notes',coalesce(nullif(btrim(p_notes),''),'Received against purchase order'),true);
  update public.purchase_order_lines set received_quantity=received_quantity+p_quantity_received where id=p_purchase_order_line_id;
  select id into v_movement from public.parts_inventory_movements
    where purchase_order_line_id=p_purchase_order_line_id and organization_id=v_org
    order by created_at desc limit 1;
  update public.purchase_orders o set status=case
    when not exists(select 1 from public.purchase_order_lines l where l.purchase_order_id=v_po and l.organization_id=v_org and l.received_quantity<l.quantity) then 'received'
    else 'partially_received' end,
    updated_at=now()
  where o.id=v_po and o.organization_id=v_org;
  return v_movement;
end; $function$;

