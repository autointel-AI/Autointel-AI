-- Preserve customer-portal read access while keeping non-member organization access fail-closed.
-- Portal exceptions are limited to active, customer-matched access rows. Existing
-- permissive policies continue to govern which operations each role can perform.

drop policy if exists member_permission_gate_customers on public.customers;
create policy member_permission_gate_customers
on public.customers as restrictive
for all to authenticated
using (
  private.has_org_permission(organization_id, 'customers'::text)
  or exists (
    select 1 from public.customer_portal_access a
    where a.organization_id = customers.organization_id
      and a.customer_id = customers.id
      and a.user_id = (select auth.uid())
      and a.is_active
  )
)
with check (
  private.has_org_permission(organization_id, 'customers'::text)
  or exists (
    select 1 from public.customer_portal_access a
    where a.organization_id = customers.organization_id
      and a.customer_id = customers.id
      and a.user_id = (select auth.uid())
      and a.is_active
  )
);

drop policy if exists member_permission_gate_ar_ap_documents on public.ar_ap_documents;
create policy member_permission_gate_ar_ap_documents
on public.ar_ap_documents as restrictive
for all to authenticated
using (
  private.has_org_permission(organization_id, 'financials'::text)
  or (
    direction = 'receivable'::text
    and customer_id is not null
    and exists (
      select 1 from public.customer_portal_access a
      where a.organization_id = ar_ap_documents.organization_id
        and a.customer_id = ar_ap_documents.customer_id
        and a.user_id = (select auth.uid())
        and a.is_active
    )
  )
)
with check (
  private.has_org_permission(organization_id, 'financials'::text)
  or (
    direction = 'receivable'::text
    and customer_id is not null
    and exists (
      select 1 from public.customer_portal_access a
      where a.organization_id = ar_ap_documents.organization_id
        and a.customer_id = ar_ap_documents.customer_id
        and a.user_id = (select auth.uid())
        and a.is_active
    )
  )
);

drop policy if exists employee_branch_scope_gate_ar_ap_documents on public.ar_ap_documents;
create policy employee_branch_scope_gate_ar_ap_documents
on public.ar_ap_documents as restrictive
for all to authenticated
using (
  private.has_org_branch_access(organization_id, branch_id, 'finance'::text)
  or (
    direction = 'receivable'::text
    and customer_id is not null
    and exists (
      select 1 from public.customer_portal_access a
      where a.organization_id = ar_ap_documents.organization_id
        and a.customer_id = ar_ap_documents.customer_id
        and a.user_id = (select auth.uid())
        and a.is_active
    )
  )
)
with check (
  private.has_org_branch_access(organization_id, branch_id, 'finance'::text)
  or (
    direction = 'receivable'::text
    and customer_id is not null
    and exists (
      select 1 from public.customer_portal_access a
      where a.organization_id = ar_ap_documents.organization_id
        and a.customer_id = ar_ap_documents.customer_id
        and a.user_id = (select auth.uid())
        and a.is_active
    )
  )
);

drop policy if exists member_permission_gate_ar_ap_adjustments on public.ar_ap_adjustments;
create policy member_permission_gate_ar_ap_adjustments
on public.ar_ap_adjustments as restrictive
for all to authenticated
using (
  private.has_org_permission(organization_id, 'financials'::text)
  or exists (
    select 1 from public.ar_ap_documents d
    join public.customer_portal_access a
      on a.organization_id = d.organization_id and a.customer_id = d.customer_id
    where d.id = ar_ap_adjustments.document_id
      and d.organization_id = ar_ap_adjustments.organization_id
      and d.direction = 'receivable'::text
      and a.user_id = (select auth.uid()) and a.is_active
  )
)
with check (
  private.has_org_permission(organization_id, 'financials'::text)
  or exists (
    select 1 from public.ar_ap_documents d
    join public.customer_portal_access a
      on a.organization_id = d.organization_id and a.customer_id = d.customer_id
    where d.id = ar_ap_adjustments.document_id
      and d.organization_id = ar_ap_adjustments.organization_id
      and d.direction = 'receivable'::text
      and a.user_id = (select auth.uid()) and a.is_active
  )
);

drop policy if exists employee_branch_scope_parent_document_ar_ap_adjustments on public.ar_ap_adjustments;
create policy employee_branch_scope_parent_document_ar_ap_adjustments
on public.ar_ap_adjustments as restrictive
for all to authenticated
using (
  exists (
    select 1 from public.ar_ap_documents d
    where d.id = ar_ap_adjustments.document_id
      and d.organization_id = ar_ap_adjustments.organization_id
      and private.has_org_branch_access(d.organization_id, d.branch_id, null::text)
  )
  or exists (
    select 1 from public.ar_ap_documents d
    join public.customer_portal_access a
      on a.organization_id = d.organization_id and a.customer_id = d.customer_id
    where d.id = ar_ap_adjustments.document_id
      and d.organization_id = ar_ap_adjustments.organization_id
      and d.direction = 'receivable'::text
      and a.user_id = (select auth.uid()) and a.is_active
  )
)
with check (
  exists (
    select 1 from public.ar_ap_documents d
    where d.id = ar_ap_adjustments.document_id
      and d.organization_id = ar_ap_adjustments.organization_id
      and private.has_org_branch_access(d.organization_id, d.branch_id, null::text)
  )
  or exists (
    select 1 from public.ar_ap_documents d
    join public.customer_portal_access a
      on a.organization_id = d.organization_id and a.customer_id = d.customer_id
    where d.id = ar_ap_adjustments.document_id
      and d.organization_id = ar_ap_adjustments.organization_id
      and d.direction = 'receivable'::text
      and a.user_id = (select auth.uid()) and a.is_active
  )
);

drop policy if exists member_permission_gate_ar_ap_payment_links on public.ar_ap_payment_links;
create policy member_permission_gate_ar_ap_payment_links
on public.ar_ap_payment_links as restrictive
for all to authenticated
using (
  private.has_org_permission(organization_id, 'financials'::text)
  or exists (
    select 1 from public.ar_ap_documents d
    join public.customer_portal_access a
      on a.organization_id = d.organization_id and a.customer_id = d.customer_id
    where d.id = ar_ap_payment_links.document_id
      and d.organization_id = ar_ap_payment_links.organization_id
      and d.direction = 'receivable'::text
      and a.user_id = (select auth.uid()) and a.is_active
  )
)
with check (
  private.has_org_permission(organization_id, 'financials'::text)
  or exists (
    select 1 from public.ar_ap_documents d
    join public.customer_portal_access a
      on a.organization_id = d.organization_id and a.customer_id = d.customer_id
    where d.id = ar_ap_payment_links.document_id
      and d.organization_id = ar_ap_ap_payment_links.organization_id
      and d.direction = 'receivable'::text
      and a.user_id = (select auth.uid()) and a.is_active
  )
);

drop policy if exists employee_branch_scope_gate_ar_ap_payment_links on public.ar_ap_payment_links;
create policy employee_branch_scope_gate_ar_ap_payment_links
on public.ar_ap_payment_links as restrictive
for all to authenticated
using (
  exists (
    select 1 from public.ar_ap_documents d
    where d.id = ar_ap_payment_links.document_id
      and d.organization_id = ar_ap_payment_links.organization_id
      and private.has_org_branch_access(d.organization_id, d.branch_id, 'finance'::text)
  )
  or exists (
    select 1 from public.ar_ap_documents d
    join public.customer_portal_access a
      on a.organization_id = d.organization_id and a.customer_id = d.customer_id
    where d.id = ar_ap_payment_links.document_id
      and d.organization_id = ar_ap_payment_links.organization_id
      and d.direction = 'receivable'::text
      and a.user_id = (select auth.uid()) and a.is_active
  )
)
with check (
  exists (
    select 1 from public.ar_ap_documents d
    where d.id = ar_ap_payment_links.document_id
      and d.organization_id = ar_ap_payment_links.organization_id
      and private.has_org_branch_access(d.organization_id, d.branch_id, 'finance'::text)
  )
  or exists (
    select 1 from public.ar_ap_documents d
    join public.customer_portal_access a
      on a.organization_id = d.organization_id and a.customer_id = d.customer_id
    where d.id = ar_ap_payment_links.document_id
      and d.organization_id = ar_ap_payment_links.organization_id
      and d.direction = 'receivable'::text
      and a.user_id = (select auth.uid()) and a.is_active
  )
);

drop policy if exists member_permission_gate_ar_ap_payments on public.ar_ap_payments;
create policy member_permission_gate_ar_ap_payments
on public.ar_ap_payments as restrictive
for all to authenticated
using (
  private.has_org_permission(organization_id, 'financials'::text)
  or exists (
    select 1 from public.ar_ap_documents d
    join public.customer_portal_access a
      on a.organization_id = d.organization_id and a.customer_id = d.customer_id
    where d.id = ar_ap_payments.document_id
      and d.organization_id = ar_ap_payments.organization_id
      and d.direction = 'receivable'::text
      and a.user_id = (select auth.uid()) and a.is_active
  )
)
with check (
  private.has_org_permission(organization_id, 'financials'::text)
  or exists (
    select 1 from public.ar_ap_documents d
    join public.customer_portal_access a
      on a.organization_id = d.organization_id and a.customer_id = d.customer_id
    where d.id = ar_ap_payments.document_id
      and d.organization_id = ar_ap_payments.organization_id
      and d.direction = 'receivable'::text
      and a.user_id = (select auth.uid()) and a.is_active
  )
);

drop policy if exists employee_branch_scope_gate_ar_ap_payments on public.ar_ap_payments;
create policy employee_branch_scope_gate_ar_ap_payments
on public.ar_ap_payments as restrictive
for all to authenticated
using (
  exists (
    select 1 from public.ar_ap_documents d
    where d.id = ar_ap_payments.document_id
      and d.organization_id = ar_ap_payments.organization_id
      and private.has_org_branch_access(d.organization_id, d.branch_id, 'finance'::text)
  )
  or exists (
    select 1 from public.ar_ap_documents d
    join public.customer_portal_access a
      on a.organization_id = d.organization_id and a.customer_id = d.customer_id
    where d.id = ar_ap_payments.document_id
      and d.organization_id = ar_ap_payments.organization_id
      and d.direction = 'receivable'::text
      and a.user_id = (select auth.uid()) and a.is_active
  )
)
with check (
  exists (
    select 1 from public.ar_ap_documents d
    where d.id = ar_ap_payments.document_id
      and d.organization_id = ar_ap_payments.organization_id
      and private.has_org_branch_access(d.organization_id, d.branch_id, 'finance'::text)
  )
  or exists (
    select 1 from public.ar_ap_documents d
    join public.customer_portal_access a
      on a.organization_id = d.organization_id and a.customer_id = d.customer_id
    where d.id = ar_ap_payments.document_id
      and d.organization_id = ar_ap_payments.organization_id
      and d.direction = 'receivable'::text
      and a.user_id = (select auth.uid()) and a.is_active
  )
);
