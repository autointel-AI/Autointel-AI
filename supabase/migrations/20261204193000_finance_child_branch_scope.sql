-- Inherit branch boundaries for finance child records that point to invoices.
-- These tables have no branch_id of their own, so scope through the parent document.
do $$
declare item record;
begin
  for item in
    select * from (values
      ('ar_ap_adjustments'),
      ('ar_ap_vendor_approvals'),
      ('ar_ap_reminder_events')
    ) as scoped(table_name)
  loop
    if to_regclass('public.' || item.table_name) is not null then
      execute format(
        'drop policy if exists employee_branch_scope_parent_document_%I on public.%I',
        item.table_name, item.table_name
      );
      execute format(
        'create policy %I on public.%I as restrictive for all to authenticated
         using (
           exists (
             select 1
             from public.ar_ap_documents d
             where d.id = %I.document_id
               and d.organization_id = %I.organization_id
               and private.has_org_branch_access(d.organization_id, d.branch_id, null)
           )
         )
         with check (
           exists (
             select 1
             from public.ar_ap_documents d
             where d.id = %I.document_id
               and d.organization_id = %I.organization_id
               and private.has_org_branch_access(d.organization_id, d.branch_id, null)
           )
         )',
        'employee_branch_scope_parent_document_' || item.table_name,
        item.table_name,
        item.table_name, item.table_name,
        item.table_name, item.table_name
      );
    end if;
  end loop;
end $$;

-- Keep these finance child rows behind the same employee module entitlement as invoices.
do $$
declare item record;
begin
  for item in
    select * from (values
      ('ar_ap_reminder_events'),
      ('ar_ap_vendor_approvals'),
      ('ar_ap_adjustments')
    ) as gated(table_name)
  loop
    if to_regclass('public.' || item.table_name) is not null then
      execute format(
        'drop policy if exists member_permission_gate_%I on public.%I',
        item.table_name, item.table_name
      );
      execute format(
        'create policy %I on public.%I as restrictive for all to authenticated
         using (private.has_org_permission(organization_id, %L))
         with check (private.has_org_permission(organization_id, %L))',
        'member_permission_gate_' || item.table_name,
        item.table_name,
        'financials', 'financials'
      );
    end if;
  end loop;
end $$;
