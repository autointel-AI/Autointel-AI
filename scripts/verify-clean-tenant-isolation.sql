-- Synthetic fixtures only; run exclusively on disposable CI database.
BEGIN;
-- Synthetic plan required by the first-workspace trial trigger.
INSERT INTO public.subscription_plans(plan_code,plan_name,trial_days,is_active)
VALUES ('business','QA Business',30,true)
ON CONFLICT (plan_code) DO NOTHING;
-- Do not overwrite restored catalog values: assert the real plan is usable.
DO $plan$
BEGIN
 IF NOT EXISTS (SELECT 1 FROM public.subscription_plans WHERE plan_code='business' AND trial_days=30 AND is_active) THEN
  RAISE EXCEPTION 'business plan missing active 30 day trial';
 END IF;
END $plan$;
INSERT INTO auth.users(id,email) VALUES
 ('10000000-0000-4000-8000-000000000001','owner-a@example.invalid'),
 ('10000000-0000-4000-8000-000000000002','owner-b@example.invalid');
INSERT INTO public.organizations(id,name,organization_type,created_by) VALUES
 ('20000000-0000-4000-8000-000000000001','QA Dealer A','dealer','10000000-0000-4000-8000-000000000001'),
 ('20000000-0000-4000-8000-000000000002','QA Dealer B','dealer','10000000-0000-4000-8000-000000000002');
INSERT INTO public.organization_memberships(organization_id,user_id,role,job_title) VALUES
 ('20000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000001','owner','Owner'),
 ('20000000-0000-4000-8000-000000000002','10000000-0000-4000-8000-000000000002','owner','Owner') ON CONFLICT (organization_id,user_id) DO NOTHING;
INSERT INTO public.customers(organization_id,display_name) VALUES
 ('20000000-0000-4000-8000-000000000001','QA Customer A'),
 ('20000000-0000-4000-8000-000000000002','QA Customer B');
DO $trial$
BEGIN
 IF (SELECT count(*) FROM public.organization_trial_claims WHERE ends_at-started_at=interval '30 days') <> 2 THEN RAISE EXCEPTION '30 day trial not established'; END IF;
END $trial$;
INSERT INTO auth.users(id,email) VALUES ('10000000-0000-4000-8000-000000000003','founder@example.invalid');
INSERT INTO public.organizations(id,name,organization_type,created_by,is_founding_owner) VALUES
 ('20000000-0000-4000-8000-000000000003','QA Founding Owner','finance_company','10000000-0000-4000-8000-000000000003',true);
INSERT INTO public.organization_memberships(organization_id,user_id,role,job_title) VALUES
 ('20000000-0000-4000-8000-000000000003','10000000-0000-4000-8000-000000000003','owner','Owner') ON CONFLICT (organization_id,user_id) DO NOTHING;
DO $founder$
BEGIN
 IF EXISTS (SELECT 1 FROM public.organization_trial_claims WHERE user_id='10000000-0000-4000-8000-000000000003') THEN RAISE EXCEPTION 'founder trial exemption failed'; END IF;
END $founder$;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000001',true);
SELECT set_config('request.jwt.claims','{"sub":"10000000-0000-4000-8000-000000000001","role":"authenticated"}',true);
DO $test$
BEGIN
 BEGIN
  UPDATE public.organizations SET is_founding_owner=true WHERE id='20000000-0000-4000-8000-000000000001';
  IF FOUND THEN RAISE EXCEPTION 'founder privilege escalation succeeded'; END IF;
 EXCEPTION WHEN insufficient_privilege THEN NULL;
 END;
 IF (SELECT count(*) FROM public.organizations) <> 1 THEN RAISE EXCEPTION 'organization isolation failed'; END IF;
 IF (SELECT count(*) FROM public.customers) <> 1 THEN RAISE EXCEPTION 'customer isolation failed'; END IF;
 IF EXISTS (SELECT 1 FROM public.customers WHERE organization_id='20000000-0000-4000-8000-000000000002') THEN RAISE EXCEPTION 'cross tenant disclosure'; END IF;
 BEGIN
  INSERT INTO public.customers(organization_id,display_name,created_by) VALUES ('20000000-0000-4000-8000-000000000002','Forbidden','10000000-0000-4000-8000-000000000001');
  RAISE EXCEPTION 'cross tenant insert succeeded';
 EXCEPTION WHEN insufficient_privilege THEN NULL;
 END;
END $test$;
RESET ROLE;
INSERT INTO auth.users(id,email) VALUES ('10000000-0000-4000-8000-000000000004','portal@example.invalid');
INSERT INTO public.customer_portal_access(organization_id,customer_id,user_id,granted_by)
SELECT organization_id,id,'10000000-0000-4000-8000-000000000004','10000000-0000-4000-8000-000000000001'
FROM public.customers WHERE display_name='QA Customer A';
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000004',true);
SELECT set_config('request.jwt.claims','{"sub":"10000000-0000-4000-8000-000000000004","role":"authenticated"}',true);
DO $portal$
BEGIN
 IF (SELECT count(*) FROM public.customers) <> 1 OR NOT EXISTS (SELECT 1 FROM public.customers WHERE display_name='QA Customer A') THEN RAISE EXCEPTION 'portal customer isolation failed'; END IF;
 IF EXISTS (SELECT 1 FROM public.organizations) THEN RAISE EXCEPTION 'portal exposed organization records'; END IF;
 UPDATE public.customers SET display_name='Unauthorized' WHERE display_name='QA Customer A';
 IF FOUND THEN RAISE EXCEPTION 'portal customer write allowed'; END IF;
END $portal$;
RESET ROLE;
UPDATE public.customer_portal_access SET is_active=false WHERE user_id='10000000-0000-4000-8000-000000000004';
SET LOCAL ROLE authenticated;
DO $revoked$
BEGIN
 IF EXISTS (SELECT 1 FROM public.customers) THEN RAISE EXCEPTION 'revoked portal access still active'; END IF;
END $revoked$;
RESET ROLE;
INSERT INTO auth.users(id,email) VALUES ('10000000-0000-4000-8000-000000000005','employee@example.invalid');
INSERT INTO public.organization_memberships(organization_id,user_id,role,job_title) VALUES
 ('20000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000005','staff','Employee');
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000005',true);
SELECT set_config('request.jwt.claims','{"sub":"10000000-0000-4000-8000-000000000005","role":"authenticated"}',true);
DO $employee$
BEGIN
 IF private.has_org_permission('20000000-0000-4000-8000-000000000001','financials') THEN RAISE EXCEPTION 'employee financial permission granted by default'; END IF;
 IF private.has_org_permission('20000000-0000-4000-8000-000000000001','customers') THEN RAISE EXCEPTION 'employee customer permission granted by default'; END IF;
 IF (SELECT count(*) FROM public.organizations) <> 1 THEN RAISE EXCEPTION 'employee workspace isolation failed'; END IF;
 IF EXISTS (SELECT 1 FROM public.customers WHERE organization_id='20000000-0000-4000-8000-000000000002') THEN RAISE EXCEPTION 'employee cross tenant disclosure'; END IF;
 BEGIN
 UPDATE public.organization_memberships SET role='owner' WHERE user_id='10000000-0000-4000-8000-000000000005';
 IF FOUND THEN RAISE EXCEPTION 'employee self promotion succeeded'; END IF;
 EXCEPTION WHEN insufficient_privilege THEN NULL;
 END;
END $employee$;
RESET ROLE;
INSERT INTO public.organization_member_permissions(organization_id,user_id,permissions)
VALUES ('20000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000005','{"customers":true,"financials":false}'::jsonb)
ON CONFLICT (organization_id,user_id) DO UPDATE SET permissions=excluded.permissions;
SET LOCAL ROLE authenticated;
DO $assigned$
BEGIN
 IF NOT private.has_org_permission('20000000-0000-4000-8000-000000000001','customers') THEN RAISE EXCEPTION 'assigned employee permission missing'; END IF;
 IF private.has_org_permission('20000000-0000-4000-8000-000000000001','financials') THEN RAISE EXCEPTION 'employee financial permission unexpectedly granted'; END IF;
 IF private.has_org_permission('20000000-0000-4000-8000-000000000002','customers') THEN RAISE EXCEPTION 'assigned permission crossed tenant'; END IF;
END $assigned$;
RESET ROLE;
-- Storage metadata RLS rehearsal only; no object bytes or production API calls.
INSERT INTO storage.buckets(id,name,public) VALUES ('vehicle-inspection-media','vehicle-inspection-media',false) ON CONFLICT (id) DO NOTHING;
INSERT INTO public.vehicles(id,organization_id,vin,created_by) VALUES
 ('30000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','1HGCM82633A004352','10000000-0000-4000-8000-000000000001');
INSERT INTO public.vehicle_inspections(id,organization_id,vehicle_id,status) VALUES
 ('40000000-0000-4000-8000-000000000001','20000000-0000-4000-8000-000000000001','30000000-0000-4000-8000-000000000001','draft');
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000001',true);
SELECT set_config('request.jwt.claims','{"sub":"10000000-0000-4000-8000-000000000001","role":"authenticated"}',true);
INSERT INTO storage.objects(bucket_id,name) VALUES ('vehicle-inspection-media','20000000-0000-4000-8000-000000000001/30000000-0000-4000-8000-000000000001/40000000-0000-4000-8000-000000000001/qa.jpg');
DO $media$
BEGIN
 IF NOT EXISTS (SELECT 1 FROM storage.objects WHERE bucket_id='vehicle-inspection-media' AND name LIKE '%/qa.jpg') THEN RAISE EXCEPTION 'own inspection media not readable'; END IF;
 BEGIN
  INSERT INTO storage.objects(bucket_id,name) VALUES ('vehicle-inspection-media','invalid/path/qa.jpg');
  RAISE EXCEPTION 'malformed media path accepted';
 EXCEPTION WHEN insufficient_privilege THEN NULL;
 END;
END $media$;
SELECT set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000002',true);
SELECT set_config('request.jwt.claims','{"sub":"10000000-0000-4000-8000-000000000002","role":"authenticated"}',true);
DO $media$
BEGIN
 IF EXISTS (SELECT 1 FROM storage.objects WHERE bucket_id='vehicle-inspection-media' AND name LIKE '%/qa.jpg') THEN RAISE EXCEPTION 'cross-tenant media disclosure'; END IF;
 BEGIN
  INSERT INTO storage.objects(bucket_id,name) VALUES ('vehicle-inspection-media','20000000-0000-4000-8000-000000000001/30000000-0000-4000-8000-000000000001/40000000-0000-4000-8000-000000000001/forbidden.jpg');
  RAISE EXCEPTION 'cross-tenant media insert accepted';
 EXCEPTION WHEN insufficient_privilege THEN NULL;
 END;
END $media$;
RESET ROLE;
-- Verify entitlement behavior without charging or creating real subscriptions.
UPDATE public.organizations SET subscription_enforcement_enabled=true WHERE id='20000000-0000-4000-8000-000000000003';
UPDATE public.organization_plan_subscriptions SET status='suspended' WHERE organization_id='20000000-0000-4000-8000-000000000001';
DO $entitlements$
BEGIN
 IF NOT private.has_org_module_access('20000000-0000-4000-8000-000000000003',ARRAY['qa_unsubscribed_module']) THEN RAISE EXCEPTION 'founding owner module exemption missing'; END IF;
 IF private.has_org_module_access('20000000-0000-4000-8000-000000000001',ARRAY['qa_unsubscribed_module']) THEN RAISE EXCEPTION 'suspended organization module access allowed'; END IF;
 IF private.has_org_module_access('20000000-0000-4000-8000-000000000099',ARRAY['qa_unsubscribed_module']) THEN RAISE EXCEPTION 'unknown organization module access allowed'; END IF;
END $entitlements$;
ROLLBACK;
