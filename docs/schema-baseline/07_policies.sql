-- READ-ONLY schema snapshot generated from production catalog.
-- Review roles and grants before applying to staging.

create policy "Organization members can append activity events" on public.activity_events as permissive for insert to authenticated with check (((actor_user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = activity_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Organization members can view activity events" on public.activity_events as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = activity_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Organization admins can review AI actions" on public.ai_action_approvals as permissive for update to authenticated using (private.is_org_admin(organization_id)) with check (private.is_org_admin(organization_id));

create policy "Organization members can request AI actions" on public.ai_action_approvals as permissive for insert to authenticated with check (((requested_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_action_approvals.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Requesters and admins can view AI action approvals" on public.ai_action_approvals as permissive for select to authenticated using (((requested_by = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(organization_id)));

create policy "Organization admins manage AI agent profile" on public.ai_agent_profiles as permissive for insert to authenticated with check (private.is_org_admin(organization_id));

create policy "Organization admins update AI agent profile" on public.ai_agent_profiles as permissive for update to authenticated using (private.is_org_admin(organization_id)) with check (private.is_org_admin(organization_id));

create policy "Organization members can view AI agent profile" on public.ai_agent_profiles as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_agent_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Organization members can create AI conversations" on public.ai_conversations as permissive for insert to authenticated with check ((((created_by IS NULL) OR (created_by = ( SELECT auth.uid() AS uid))) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_conversations.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Organization members can update AI conversations" on public.ai_conversations as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_conversations.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_conversations.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Organization members can view AI conversations" on public.ai_conversations as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_conversations.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Organization members can add AI messages" on public.ai_messages as permissive for insert to authenticated with check (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_messages.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))) AND (EXISTS ( SELECT 1
   FROM ai_conversations c
  WHERE ((c.id = ai_messages.conversation_id) AND (c.organization_id = ai_messages.organization_id))))));

create policy "Organization members can view AI messages" on public.ai_messages as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_messages.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Organization admins can view AI usage" on public.ai_usage_events as permissive for select to authenticated using (private.is_org_admin(organization_id));

create policy "Users can log their own AI usage" on public.ai_usage_events as permissive for insert to authenticated with check (((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_usage_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Users can view their own AI usage" on public.ai_usage_events as permissive for select to authenticated using (((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ai_usage_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy ar_ap_adjustments_owner_admin_insert on public.ar_ap_adjustments as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_adjustments.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy ar_ap_adjustments_owner_admin_select on public.ar_ap_adjustments as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_adjustments.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy ar_ap_adjustments_owner_admin_update on public.ar_ap_adjustments as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_adjustments.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_adjustments.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "AR AP document branch scope insert" on public.ar_ap_documents as restrictive for insert to authenticated with check (((branch_id IS NULL) OR private.is_org_admin(organization_id)));

create policy "AR AP document branch scope select" on public.ar_ap_documents as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (NOT (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_documents.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))) OR (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = ar_ap_documents.organization_id) AND (a.customer_id = ar_ap_documents.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active)))));

create policy "AR AP document branch scope update" on public.ar_ap_documents as restrictive for update to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id)));

create policy "Owners and admins can create AR AP documents" on public.ar_ap_documents as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_documents.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy "Owners and admins can update AR AP documents" on public.ar_ap_documents as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_documents.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_documents.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "Owners and admins can view AR AP documents" on public.ar_ap_documents as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_documents.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy ar_ap_documents_portal_self_select on public.ar_ap_documents as permissive for select to authenticated using (((direction = 'receivable'::text) AND (customer_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = ar_ap_documents.organization_id) AND (a.customer_id = ar_ap_documents.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active)))));

create policy ar_ap_payment_links_owner_admin_insert on public.ar_ap_payment_links as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_payment_links.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy ar_ap_payment_links_owner_admin_select on public.ar_ap_payment_links as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_payment_links.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy ar_ap_payment_links_owner_admin_update on public.ar_ap_payment_links as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_payment_links.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_payment_links.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy ar_ap_payment_links_portal_self_select on public.ar_ap_payment_links as permissive for select to authenticated using (((status = 'active'::text) AND (EXISTS ( SELECT 1
   FROM (ar_ap_documents d
     JOIN customer_portal_access a ON (((a.organization_id = d.organization_id) AND (a.customer_id = d.customer_id))))
  WHERE ((d.id = ar_ap_payment_links.document_id) AND (d.organization_id = ar_ap_payment_links.organization_id) AND (d.direction = 'receivable'::text) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active)))));

create policy "Owners and admins can record AR AP payments" on public.ar_ap_payments as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_payments.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy "Owners and admins can view AR AP payments" on public.ar_ap_payments as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_payments.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy ar_ap_payments_portal_self_select on public.ar_ap_payments as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM (ar_ap_documents d
     JOIN customer_portal_access a ON (((a.organization_id = d.organization_id) AND (a.customer_id = d.customer_id))))
  WHERE ((d.id = ar_ap_payments.document_id) AND (d.organization_id = ar_ap_payments.organization_id) AND (d.direction = 'receivable'::text) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active))));

create policy "AR AP recurring bill branch scope insert" on public.ar_ap_recurring_bills as restrictive for insert to authenticated with check (((branch_id IS NULL) OR private.is_org_admin(organization_id)));

create policy "AR AP recurring bill branch scope select" on public.ar_ap_recurring_bills as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id)));

create policy "AR AP recurring bill branch scope update" on public.ar_ap_recurring_bills as restrictive for update to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id)));

create policy ar_ap_recurring_bills_owner_admin_insert on public.ar_ap_recurring_bills as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_recurring_bills.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy ar_ap_recurring_bills_owner_admin_select on public.ar_ap_recurring_bills as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_recurring_bills.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy ar_ap_recurring_bills_owner_admin_update on public.ar_ap_recurring_bills as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_recurring_bills.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_recurring_bills.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy ar_ap_reminder_events_owner_admin_insert on public.ar_ap_reminder_events as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_reminder_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy ar_ap_reminder_events_owner_admin_select on public.ar_ap_reminder_events as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_reminder_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy ar_ap_reminder_events_owner_admin_update on public.ar_ap_reminder_events as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_reminder_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_reminder_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy ar_ap_vendor_approvals_owner_admin_insert on public.ar_ap_vendor_approvals as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_vendor_approvals.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy ar_ap_vendor_approvals_owner_admin_select on public.ar_ap_vendor_approvals as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_vendor_approvals.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy ar_ap_vendor_approvals_owner_admin_update on public.ar_ap_vendor_approvals as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_vendor_approvals.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = ar_ap_vendor_approvals.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "Org admins can view billing customer profile" on public.billing_customer_profiles as permissive for select to authenticated using (private.is_org_admin(organization_id));

create policy "Org admins can view payment history" on public.billing_payment_records as permissive for select to authenticated using (private.is_org_admin(organization_id));

create policy "Assignees and admins can update business tasks" on public.business_tasks as permissive for update to authenticated using (((assigned_to = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(organization_id))) with check (((assigned_to = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(organization_id)));

create policy "Branch department scope delete" on public.business_tasks as restrictive for delete to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND ((COALESCE(bm.department, 'general'::text) = 'general'::text) OR (bm.department = business_tasks.department) OR ((bm.department = 'towing'::text) AND (business_tasks.department = 'tow'::text)) OR ((bm.department = 'transportation'::text) AND (business_tasks.department = 'transport'::text))))))));

create policy "Branch department scope insert" on public.business_tasks as restrictive for insert to authenticated with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND ((COALESCE(bm.department, 'general'::text) = 'general'::text) OR (bm.department = business_tasks.department) OR ((bm.department = 'towing'::text) AND (business_tasks.department = 'tow'::text)) OR ((bm.department = 'transportation'::text) AND (business_tasks.department = 'transport'::text))))))));

create policy "Branch department scope select" on public.business_tasks as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND ((COALESCE(bm.department, 'general'::text) = 'general'::text) OR (bm.department = business_tasks.department) OR ((bm.department = 'towing'::text) AND (business_tasks.department = 'tow'::text)) OR ((bm.department = 'transportation'::text) AND (business_tasks.department = 'transport'::text))))))));

create policy "Branch department scope update" on public.business_tasks as restrictive for update to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND ((COALESCE(bm.department, 'general'::text) = 'general'::text) OR (bm.department = business_tasks.department) OR ((bm.department = 'towing'::text) AND (business_tasks.department = 'tow'::text)) OR ((bm.department = 'transportation'::text) AND (business_tasks.department = 'transport'::text)))))))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND ((COALESCE(bm.department, 'general'::text) = 'general'::text) OR (bm.department = business_tasks.department) OR ((bm.department = 'towing'::text) AND (business_tasks.department = 'tow'::text)) OR ((bm.department = 'transportation'::text) AND (business_tasks.department = 'transport'::text))))))));

create policy "Branch scope delete" on public.business_tasks as restrictive for delete to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope insert" on public.business_tasks as restrictive for insert to authenticated with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope select" on public.business_tasks as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))) OR (NOT (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = business_tasks.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))));

create policy "Branch scope update" on public.business_tasks as restrictive for update to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = business_tasks.organization_id) AND (bm.branch_id = business_tasks.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Organization members can create business tasks" on public.business_tasks as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = business_tasks.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Organization members can view business tasks" on public.business_tasks as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = business_tasks.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "collision estimates authorized roles can delete" on public.collision_estimates as permissive for delete to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = collision_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "collision estimates authorized roles can insert" on public.collision_estimates as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = collision_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text])))))));

create policy "collision estimates authorized roles can update" on public.collision_estimates as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = collision_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = collision_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text]))))));

create policy "collision estimates members can view" on public.collision_estimates as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = collision_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy module_entitlement_gate_collision_estimates on public.collision_estimates as restrictive for all to authenticated using (private.has_org_module_access(organization_id, ARRAY['collision_suite'::text])) with check (private.has_org_module_access(organization_id, ARRAY['collision_suite'::text]));

create policy customer_portal_access_admin_insert on public.customer_portal_access as permissive for insert to authenticated with check (((granted_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customer_portal_access.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy customer_portal_access_admin_update on public.customer_portal_access as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customer_portal_access.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customer_portal_access.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy customer_portal_access_customer_select on public.customer_portal_access as permissive for select to authenticated using (((user_id = ( SELECT auth.uid() AS uid)) OR (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customer_portal_access.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy customer_portal_actions_admin_select on public.customer_portal_actions as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customer_portal_actions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy customer_portal_actions_admin_update on public.customer_portal_actions as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customer_portal_actions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customer_portal_actions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy customer_portal_actions_customer_insert on public.customer_portal_actions as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = customer_portal_actions.organization_id) AND (a.customer_id = customer_portal_actions.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active))) AND ((estimate_id IS NULL) OR (EXISTS ( SELECT 1
   FROM repair_estimates e
  WHERE ((e.id = customer_portal_actions.estimate_id) AND (e.organization_id = customer_portal_actions.organization_id) AND (e.customer_id = customer_portal_actions.customer_id))))) AND ((vehicle_id IS NULL) OR (EXISTS ( SELECT 1
   FROM vehicles v
  WHERE ((v.id = customer_portal_actions.vehicle_id) AND (v.organization_id = customer_portal_actions.organization_id) AND (v.customer_id = customer_portal_actions.customer_id)))))));

create policy customer_portal_actions_customer_select on public.customer_portal_actions as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = customer_portal_actions.organization_id) AND (a.customer_id = customer_portal_actions.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active))));

create policy "Authorized staff can create customers" on public.customers as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customers.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'staff'::text])))))));

create policy "Authorized staff can update customers" on public.customers as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customers.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'staff'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customers.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'staff'::text]))))));

create policy "Organization members can view customers" on public.customers as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = customers.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy customers_portal_self_select on public.customers as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = customers.organization_id) AND (a.customer_id = customers.id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active))));

create policy "Employees and admins view time breaks" on public.employee_time_breaks as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM employee_time_entries e
  WHERE ((e.id = employee_time_breaks.time_entry_id) AND (e.organization_id = employee_time_breaks.organization_id) AND ((e.user_id = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(e.organization_id))))));

create policy "Employees end own breaks" on public.employee_time_breaks as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM employee_time_entries e
  WHERE ((e.id = employee_time_breaks.time_entry_id) AND (e.organization_id = employee_time_breaks.organization_id) AND (e.user_id = ( SELECT auth.uid() AS uid)) AND (e.clocked_out_at IS NULL))))) with check ((EXISTS ( SELECT 1
   FROM employee_time_entries e
  WHERE ((e.id = employee_time_breaks.time_entry_id) AND (e.organization_id = employee_time_breaks.organization_id) AND (e.user_id = ( SELECT auth.uid() AS uid)) AND (e.clocked_out_at IS NULL)))));

create policy "Employees start own breaks" on public.employee_time_breaks as permissive for insert to authenticated with check ((EXISTS ( SELECT 1
   FROM employee_time_entries e
  WHERE ((e.id = employee_time_breaks.time_entry_id) AND (e.organization_id = employee_time_breaks.organization_id) AND (e.user_id = ( SELECT auth.uid() AS uid)) AND (e.clocked_out_at IS NULL)))));

create policy "Employees and admins update time entries" on public.employee_time_entries as permissive for update to authenticated using ((((user_id = ( SELECT auth.uid() AS uid)) AND (clocked_out_at IS NULL)) OR private.is_org_admin(organization_id))) with check (((user_id = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(organization_id)));

create policy "Employees and admins view time entries" on public.employee_time_entries as permissive for select to authenticated using (((user_id = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(organization_id)));

create policy "Employees clock in for themselves" on public.employee_time_entries as permissive for insert to authenticated with check (((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = employee_time_entries.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))) AND ((branch_id IS NULL) OR ((EXISTS ( SELECT 1
   FROM organization_branches b
  WHERE ((b.id = employee_time_entries.branch_id) AND (b.organization_id = employee_time_entries.organization_id) AND b.is_active))) AND (private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = employee_time_entries.organization_id) AND (bm.branch_id = employee_time_entries.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND ((COALESCE(bm.department, 'general'::text) = 'general'::text) OR (bm.department = employee_time_entries.department) OR ((bm.department = 'towing'::text) AND (employee_time_entries.department = 'tow'::text)) OR ((bm.department = 'transportation'::text) AND (employee_time_entries.department = 'transport'::text)))))))))));

create policy "Employees and admins view time audit" on public.employee_time_entry_audit as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM employee_time_entries e
  WHERE ((e.id = employee_time_entry_audit.time_entry_id) AND (e.organization_id = employee_time_entry_audit.organization_id) AND ((e.user_id = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(e.organization_id))))));

create policy "Branch scope delete" on public.financial_transactions as restrictive for delete to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = financial_transactions.organization_id) AND (bm.branch_id = financial_transactions.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope insert" on public.financial_transactions as restrictive for insert to authenticated with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = financial_transactions.organization_id) AND (bm.branch_id = financial_transactions.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope select" on public.financial_transactions as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = financial_transactions.organization_id) AND (bm.branch_id = financial_transactions.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))) OR (NOT (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = financial_transactions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))));

create policy "Branch scope update" on public.financial_transactions as restrictive for update to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = financial_transactions.organization_id) AND (bm.branch_id = financial_transactions.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = financial_transactions.organization_id) AND (bm.branch_id = financial_transactions.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Owners and admins can create organization financial transaction" on public.financial_transactions as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = financial_transactions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy "Owners and admins can view organization financial transactions" on public.financial_transactions as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = financial_transactions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "Owners and admins can void organization financial transactions" on public.financial_transactions as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = financial_transactions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = financial_transactions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "Workspace admins manage follow-up schedules" on public.follow_up_schedules as permissive for all to authenticated using (private.is_org_admin(organization_id)) with check (private.is_org_admin(organization_id));

create policy "Workspace members can view follow-up schedules" on public.follow_up_schedules as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = follow_up_schedules.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Network providers are visible to members or verified listings" on public.network_provider_profiles as permissive for select to authenticated using (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = network_provider_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))) OR ((is_listed = true) AND (verification_status = 'verified'::text))));

create policy "Organization owners and admins register network providers" on public.network_provider_profiles as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (verification_status = 'pending'::text) AND (is_listed = false) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = network_provider_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy "Organization owners and admins update their network provider pr" on public.network_provider_profiles as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = network_provider_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = network_provider_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "Admins create branch assignments" on public.organization_branch_memberships as permissive for insert to authenticated with check ((private.is_org_admin(organization_id) AND ((assigned_by IS NULL) OR (assigned_by = ( SELECT auth.uid() AS uid)))));

create policy "Admins delete branch assignments" on public.organization_branch_memberships as permissive for delete to authenticated using (private.is_org_admin(organization_id));

create policy "Admins update branch assignments" on public.organization_branch_memberships as permissive for update to authenticated using (private.is_org_admin(organization_id)) with check ((private.is_org_admin(organization_id) AND ((assigned_by IS NULL) OR (assigned_by = ( SELECT auth.uid() AS uid)))));

create policy "Members view own branch assignments" on public.organization_branch_memberships as permissive for select to authenticated using (((user_id = ( SELECT auth.uid() AS uid)) OR private.is_org_admin(organization_id)));

create policy "Workspace admins create organization branches" on public.organization_branches as permissive for insert to authenticated with check ((private.is_org_admin(organization_id) AND ((created_by IS NULL) OR (created_by = ( SELECT auth.uid() AS uid)))));

create policy "Workspace admins update organization branches" on public.organization_branches as permissive for update to authenticated using (private.is_org_admin(organization_id)) with check ((private.is_org_admin(organization_id) AND ((created_by IS NULL) OR (created_by = ( SELECT auth.uid() AS uid)))));

create policy "Workspace members view organization branches" on public.organization_branches as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organization_branches.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Workspace owners delete organization branches" on public.organization_branches as permissive for delete to authenticated using (private.is_org_owner(organization_id));

create policy "Org admins view employee invites" on public.organization_employee_invites as permissive for select to authenticated using (private.is_org_admin(organization_id));

create policy "Org admins update team roles" on public.organization_memberships as permissive for update to authenticated using ((private.is_org_admin(organization_id) AND (role <> 'owner'::text))) with check ((private.is_org_admin(organization_id) AND (role <> 'owner'::text) AND ((role <> 'admin'::text) OR private.is_org_owner(organization_id))));

create policy "Org admins view organization team" on public.organization_memberships as permissive for select to authenticated using (private.is_org_admin(organization_id));

create policy "Org owners remove team members" on public.organization_memberships as permissive for delete to authenticated using ((private.is_org_owner(organization_id) AND (user_id <> ( SELECT auth.uid() AS uid)) AND (role <> 'owner'::text)));

create policy "organization creator can add themselves as owner" on public.organization_memberships as permissive for insert to authenticated with check (((user_id = ( SELECT auth.uid() AS uid)) AND (role = 'owner'::text) AND private.is_org_creator_for_membership(organization_id)));

create policy "users can view their own memberships" on public.organization_memberships as permissive for select to authenticated using ((user_id = ( SELECT auth.uid() AS uid)));

create policy "Members view organization plan subscriptions" on public.organization_plan_subscriptions as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organization_plan_subscriptions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Platform admins manage plan subscriptions" on public.organization_plan_subscriptions as permissive for all to authenticated using (private.is_platform_admin()) with check (private.is_platform_admin());

create policy "Members view own subscription requests" on public.organization_subscription_requests as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organization_subscription_requests.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Owners and admins create subscription requests" on public.organization_subscription_requests as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organization_subscription_requests.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy "Platform admins manage subscription requests" on public.organization_subscription_requests as permissive for all to authenticated using (private.is_platform_admin()) with check (private.is_platform_admin());

create policy "Platform admins manage module subscriptions" on public.organization_subscriptions as permissive for all to authenticated using (private.is_platform_admin()) with check (private.is_platform_admin());

create policy "organization members view subscriptions" on public.organization_subscriptions as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organization_subscriptions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "organization owners manage subscriptions" on public.organization_subscriptions as permissive for all to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organization_subscriptions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organization_subscriptions.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "authenticated users can create organizations for themselves" on public.organizations as permissive for insert to authenticated with check ((created_by = ( SELECT auth.uid() AS uid)));

create policy "organization members can view their organizations" on public.organizations as permissive for select to authenticated using (((created_by = ( SELECT auth.uid() AS uid)) OR (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organizations.id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "organization owners can update their organizations" on public.organizations as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organizations.id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = organizations.id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "Parts department branch scope" on public.parts_inventory as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = parts_inventory.organization_id) AND (bm.branch_id = parts_inventory.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'parts'::text])))))));

create policy parts_inventory_owner_admin_insert on public.parts_inventory as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = parts_inventory.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy parts_inventory_owner_admin_select on public.parts_inventory as permissive for select to authenticated using (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = parts_inventory.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))) OR ((branch_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = parts_inventory.organization_id) AND (bm.branch_id = parts_inventory.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'parts'::text]))))))));

create policy parts_inventory_owner_admin_update on public.parts_inventory as permissive for update to authenticated using (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = parts_inventory.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))) OR ((branch_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = parts_inventory.organization_id) AND (bm.branch_id = parts_inventory.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (bm.department = 'parts'::text))))))) with check (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = parts_inventory.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))) OR ((branch_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = parts_inventory.organization_id) AND (bm.branch_id = parts_inventory.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (bm.department = 'parts'::text)))))));

create policy parts_inventory_movements_owner_admin_insert on public.parts_inventory_movements as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = parts_inventory_movements.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))) OR (EXISTS ( SELECT 1
   FROM (organization_branch_memberships bm
     JOIN parts_inventory i ON (((i.id = parts_inventory_movements.inventory_item_id) AND (i.organization_id = parts_inventory_movements.organization_id))))
  WHERE ((bm.organization_id = parts_inventory_movements.organization_id) AND (bm.branch_id = i.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (bm.department = 'parts'::text)))))));

create policy parts_inventory_movements_owner_admin_select on public.parts_inventory_movements as permissive for select to authenticated using (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = parts_inventory_movements.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))) OR (EXISTS ( SELECT 1
   FROM (organization_branch_memberships bm
     JOIN parts_inventory i ON (((i.id = parts_inventory_movements.inventory_item_id) AND (i.organization_id = parts_inventory_movements.organization_id))))
  WHERE ((bm.organization_id = parts_inventory_movements.organization_id) AND (bm.branch_id = i.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (bm.department = 'parts'::text))))));

create policy "Platform admins view own admin profile" on public.platform_admins as permissive for select to authenticated using ((user_id = ( SELECT auth.uid() AS uid)));

create policy purchase_order_lines_owner_admin_insert on public.purchase_order_lines as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_order_lines.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy purchase_order_lines_owner_admin_select on public.purchase_order_lines as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_order_lines.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy purchase_order_lines_owner_admin_update on public.purchase_order_lines as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_order_lines.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_order_lines.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy purchase_orders_owner_admin_insert on public.purchase_orders as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy purchase_orders_owner_admin_select on public.purchase_orders as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy purchase_orders_owner_admin_update on public.purchase_orders as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = purchase_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "Branch scope delete" on public.rental_contracts as restrictive for delete to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope insert" on public.rental_contracts as restrictive for insert to authenticated with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope select" on public.rental_contracts as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))) OR (NOT (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = rental_contracts.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))));

create policy "Branch scope update" on public.rental_contracts as restrictive for update to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Rental department scope insert" on public.rental_contracts as restrictive for insert to authenticated with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'rental'::text])))))));

create policy "Rental department scope select" on public.rental_contracts as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'rental'::text])))))));

create policy "Rental department scope update" on public.rental_contracts as restrictive for update to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'rental'::text]))))))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = rental_contracts.organization_id) AND (bm.branch_id = rental_contracts.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'rental'::text])))))));

create policy "fleet roles can create rental contracts" on public.rental_contracts as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = rental_contracts.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'fleet'::text])))))));

create policy "fleet roles can update rental contracts" on public.rental_contracts as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = rental_contracts.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'fleet'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = rental_contracts.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'fleet'::text]))))));

create policy "fleet roles can view rental contracts" on public.rental_contracts as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = rental_contracts.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'fleet'::text]))))));

create policy module_entitlement_gate_rental_contracts on public.rental_contracts as restrictive for all to authenticated using (private.has_org_module_access(organization_id, ARRAY['rental_fleet'::text, 'loaner_management'::text])) with check (private.has_org_module_access(organization_id, ARRAY['rental_fleet'::text, 'loaner_management'::text]));

create policy "owners and admins can delete rental contracts" on public.rental_contracts as permissive for delete to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = rental_contracts.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy rental_contracts_portal_self_select on public.rental_contracts as permissive for select to authenticated using (((customer_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = rental_contracts.organization_id) AND (a.customer_id = rental_contracts.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active)))));

create policy "body shop roles can create estimates" on public.repair_estimates as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text])))))));

create policy "body shop roles can update estimates" on public.repair_estimates as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text]))))));

create policy "members can view estimates" on public.repair_estimates as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_estimates.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy module_entitlement_gate_repair_estimates on public.repair_estimates as restrictive for all to authenticated using (private.has_org_module_access(organization_id, ARRAY['service_management'::text, 'mechanical_suite'::text, 'collision_suite'::text])) with check (private.has_org_module_access(organization_id, ARRAY['service_management'::text, 'mechanical_suite'::text, 'collision_suite'::text]));

create policy repair_estimates_portal_self_select on public.repair_estimates as permissive for select to authenticated using (((customer_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = repair_estimates.organization_id) AND (a.customer_id = repair_estimates.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active)))));

create policy "Branch scope delete" on public.repair_orders as restrictive for delete to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope insert" on public.repair_orders as restrictive for insert to authenticated with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope select" on public.repair_orders as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))) OR (NOT (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))));

create policy "Branch scope update" on public.repair_orders as restrictive for update to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Repair department scope insert" on public.repair_orders as restrictive for insert to authenticated with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'service'::text, 'collision'::text])))))));

create policy "Repair department scope select" on public.repair_orders as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'service'::text, 'collision'::text, 'parts'::text])))))));

create policy "Repair department scope update" on public.repair_orders as restrictive for update to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'service'::text, 'collision'::text]))))))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = repair_orders.organization_id) AND (bm.branch_id = repair_orders.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'service'::text, 'collision'::text])))))));

create policy "body shop roles can create repair orders" on public.repair_orders as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text])))))));

create policy "body shop roles can update repair orders" on public.repair_orders as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'body_shop'::text, 'technician'::text]))))));

create policy "members can view repair orders" on public.repair_orders as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = repair_orders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy module_entitlement_gate_repair_orders on public.repair_orders as restrictive for all to authenticated using (private.has_org_module_access(organization_id, ARRAY['service_management'::text, 'mechanical_suite'::text])) with check (private.has_org_module_access(organization_id, ARRAY['service_management'::text, 'mechanical_suite'::text]));

create policy repair_orders_portal_self_select on public.repair_orders as permissive for select to authenticated using (((customer_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = repair_orders.organization_id) AND (a.customer_id = repair_orders.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active)))));

create policy "Platform admins manage catalog" on public.subscription_catalog as permissive for all to authenticated using (private.is_platform_admin()) with check (private.is_platform_admin());

create policy "subscription catalog visible to authenticated" on public.subscription_catalog as permissive for select to authenticated using (true);

create policy "Authenticated users can view active subscription plans" on public.subscription_plans as permissive for select to authenticated using ((is_active = true));

create policy "Platform admins manage plans" on public.subscription_plans as permissive for all to authenticated using (private.is_platform_admin()) with check (private.is_platform_admin());

create policy "members can manage own tow company profile" on public.tow_company_profiles as permissive for all to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_company_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_company_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "members can view tow company profiles" on public.tow_company_profiles as permissive for select to authenticated using (((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_company_profiles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))) OR ((is_network_listed = true) AND (verification_status = 'verified'::text))));

create policy module_entitlement_gate_tow_company_profiles on public.tow_company_profiles as restrictive for all to authenticated using (private.has_org_module_access(organization_id, ARRAY['tow_center'::text, 'tow_network'::text])) with check (private.has_org_module_access(organization_id, ARRAY['tow_center'::text]));

create policy "members can manage own tow drivers" on public.tow_drivers as permissive for all to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_drivers.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_drivers.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy module_entitlement_gate_tow_drivers on public.tow_drivers as restrictive for all to authenticated using (private.has_org_module_access(organization_id, ARRAY['tow_center'::text])) with check (private.has_org_module_access(organization_id, ARRAY['tow_center'::text]));

create policy "Branch scope delete" on public.tow_jobs as restrictive for delete to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = tow_jobs.organization_id) AND (bm.branch_id = tow_jobs.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope insert" on public.tow_jobs as restrictive for insert to authenticated with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = tow_jobs.organization_id) AND (bm.branch_id = tow_jobs.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope select" on public.tow_jobs as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = tow_jobs.organization_id) AND (bm.branch_id = tow_jobs.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))) OR (NOT (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_jobs.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))));

create policy "Branch scope update" on public.tow_jobs as restrictive for update to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = tow_jobs.organization_id) AND (bm.branch_id = tow_jobs.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = tow_jobs.organization_id) AND (bm.branch_id = tow_jobs.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Tow department scope" on public.tow_jobs as restrictive for all to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = tow_jobs.organization_id) AND (bm.branch_id = tow_jobs.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'towing'::text, 'transportation'::text]))))))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = tow_jobs.organization_id) AND (bm.branch_id = tow_jobs.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)) AND (COALESCE(bm.department, 'general'::text) = ANY (ARRAY['general'::text, 'towing'::text, 'transportation'::text])))))));

create policy "members can manage own tow jobs" on public.tow_jobs as permissive for all to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_jobs.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_jobs.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy module_entitlement_gate_tow_jobs on public.tow_jobs as restrictive for all to authenticated using (private.has_org_module_access(organization_id, ARRAY['tow_center'::text])) with check (private.has_org_module_access(organization_id, ARRAY['tow_center'::text]));

create policy "members can manage own tow trucks" on public.tow_trucks as permissive for all to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_trucks.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = tow_trucks.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy module_entitlement_gate_tow_trucks on public.tow_trucks as restrictive for all to authenticated using (private.has_org_module_access(organization_id, ARRAY['tow_center'::text])) with check (private.has_org_module_access(organization_id, ARRAY['tow_center'::text]));

create policy "Users mark their own workspace notifications read" on public.user_notifications as permissive for update to authenticated using (((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = user_notifications.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))) with check (((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = user_notifications.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Users view their own workspace notifications" on public.user_notifications as permissive for select to authenticated using (((user_id = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = user_notifications.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Organization members view vehicle appraisals" on public.vehicle_appraisals as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_appraisals.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Owners and admins create vehicle appraisals" on public.vehicle_appraisals as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_appraisals.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy "Organization members view vehicle deal records" on public.vehicle_deal_records as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_deal_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Owners and admins create vehicle deal records" on public.vehicle_deal_records as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (updated_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_deal_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy "Owners and admins update vehicle deal records" on public.vehicle_deal_records as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_deal_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))) with check (((updated_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_deal_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text])))))));

create policy "Organization members add inspection photos" on public.vehicle_inspection_photos as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM (organization_memberships m
     JOIN vehicle_inspections i ON ((i.organization_id = m.organization_id)))
  WHERE ((m.organization_id = vehicle_inspection_photos.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (i.id = vehicle_inspection_photos.inspection_id) AND (i.vehicle_id = vehicle_inspection_photos.vehicle_id) AND (i.status = 'draft'::text))))));

create policy "Organization members view inspection photos" on public.vehicle_inspection_photos as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_inspection_photos.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Organization members create vehicle inspections" on public.vehicle_inspections as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_inspections.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Organization members update vehicle inspections" on public.vehicle_inspections as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_inspections.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_inspections.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Organization members view vehicle inspections" on public.vehicle_inspections as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_inspections.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Organization members add vehicle lifecycle events" on public.vehicle_lifecycle_events as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_lifecycle_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Organization members view vehicle lifecycle" on public.vehicle_lifecycle_events as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_lifecycle_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Owners and admins delete vehicle lifecycle events" on public.vehicle_lifecycle_events as permissive for delete to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_lifecycle_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "owners and admins can delete maintenance" on public.vehicle_maintenance as permissive for delete to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_maintenance.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "vehicle service roles can create maintenance" on public.vehicle_maintenance as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_maintenance.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'fleet'::text, 'body_shop'::text, 'technician'::text])))))));

create policy "vehicle service roles can update maintenance" on public.vehicle_maintenance as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_maintenance.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'fleet'::text, 'body_shop'::text, 'technician'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_maintenance.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'fleet'::text, 'body_shop'::text, 'technician'::text]))))));

create policy "vehicle service roles can view maintenance" on public.vehicle_maintenance as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_maintenance.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Authorized vehicle staff add ownership events" on public.vehicle_ownership_events as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_ownership_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text])))))));

create policy "Authorized vehicle staff update ownership events" on public.vehicle_ownership_events as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_ownership_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_ownership_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text]))))));

create policy "Organization members view vehicle ownership history" on public.vehicle_ownership_events as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_ownership_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Owners and admins delete ownership events" on public.vehicle_ownership_events as permissive for delete to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_ownership_events.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "Authorized vehicle staff add recall records" on public.vehicle_recall_records as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_recall_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text])))))));

create policy "Authorized vehicle staff update recall records" on public.vehicle_recall_records as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_recall_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_recall_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text]))))));

create policy "Organization members view vehicle recalls" on public.vehicle_recall_records as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_recall_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Owners and admins delete recall records" on public.vehicle_recall_records as permissive for delete to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_recall_records.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "Owners and admins delete vehicle report imports" on public.vehicle_reports as permissive for delete to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_reports.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "Owners and admins update vehicle report imports" on public.vehicle_reports as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_reports.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_reports.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text]))))));

create policy "members can request vehicle reports" on public.vehicle_reports as permissive for insert to authenticated with check (((requested_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_reports.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "members can view vehicle reports" on public.vehicle_reports as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_reports.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Authorized vehicle staff add reminders" on public.vehicle_service_reminders as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_service_reminders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text])))))));

create policy "Authorized vehicle staff update reminders" on public.vehicle_service_reminders as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_service_reminders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_service_reminders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text, 'technician'::text]))))));

create policy "Organization members view vehicle reminders" on public.vehicle_service_reminders as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_service_reminders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy "Owners and admins delete reminders" on public.vehicle_service_reminders as permissive for delete to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicle_service_reminders.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "Branch scope delete" on public.vehicles as restrictive for delete to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = vehicles.organization_id) AND (bm.branch_id = vehicles.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope insert" on public.vehicles as restrictive for insert to authenticated with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = vehicles.organization_id) AND (bm.branch_id = vehicles.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "Branch scope select" on public.vehicles as restrictive for select to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = vehicles.organization_id) AND (bm.branch_id = vehicles.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))) OR (NOT (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))))));

create policy "Branch scope update" on public.vehicles as restrictive for update to authenticated using (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = vehicles.organization_id) AND (bm.branch_id = vehicles.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid))))))) with check (((branch_id IS NULL) OR private.is_org_admin(organization_id) OR (EXISTS ( SELECT 1
   FROM organization_branch_memberships bm
  WHERE ((bm.organization_id = vehicles.organization_id) AND (bm.branch_id = vehicles.branch_id) AND (bm.user_id = ( SELECT auth.uid() AS uid)))))));

create policy "authorized organization roles can add vehicles" on public.vehicles as permissive for insert to authenticated with check (((created_by = ( SELECT auth.uid() AS uid)) AND (EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text])))))));

create policy "authorized organization roles can delete vehicles" on public.vehicles as permissive for delete to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text]))))));

create policy "authorized organization roles can update vehicles" on public.vehicles as permissive for update to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text])))))) with check ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid)) AND (m.role = ANY (ARRAY['owner'::text, 'admin'::text, 'dealer'::text, 'body_shop'::text, 'fleet'::text]))))));

create policy "members can view organization vehicles" on public.vehicles as permissive for select to authenticated using ((EXISTS ( SELECT 1
   FROM organization_memberships m
  WHERE ((m.organization_id = vehicles.organization_id) AND (m.user_id = ( SELECT auth.uid() AS uid))))));

create policy vehicles_portal_self_select on public.vehicles as permissive for select to authenticated using (((customer_id IS NOT NULL) AND (EXISTS ( SELECT 1
   FROM customer_portal_access a
  WHERE ((a.organization_id = vehicles.organization_id) AND (a.customer_id = vehicles.customer_id) AND (a.user_id = ( SELECT auth.uid() AS uid)) AND a.is_active)))));
