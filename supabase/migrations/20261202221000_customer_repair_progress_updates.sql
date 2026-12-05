-- Customer-visible repair progress updates, published by authorized staff.
CREATE TABLE IF NOT EXISTS public.customer_repair_updates (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL REFERENCES public.organizations(id) ON DELETE CASCADE,
  customer_id uuid NOT NULL,
  repair_order_id uuid NOT NULL,
  stage text NOT NULL CHECK (stage IN (
    'checked_in','diagnosis','estimate_pending','waiting_customer_approval',
    'waiting_insurance_approval','waiting_for_parts','repairs_in_progress',
    'quality_check','ready_for_pickup','completed','on_hold'
  )),
  message text NOT NULL CHECK (length(btrim(message)) BETWEEN 1 AND 1000),
  created_by uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id),
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT customer_repair_updates_customer_org_fk
    FOREIGN KEY (customer_id,organization_id)
    REFERENCES public.customers(id,organization_id) ON DELETE RESTRICT,
  CONSTRAINT customer_repair_updates_order_org_fk
    FOREIGN KEY (repair_order_id,organization_id)
    REFERENCES public.repair_orders(id,organization_id) ON DELETE RESTRICT
);

CREATE INDEX IF NOT EXISTS customer_repair_updates_customer_idx
  ON public.customer_repair_updates(organization_id,customer_id,created_at DESC);
CREATE INDEX IF NOT EXISTS customer_repair_updates_order_idx
  ON public.customer_repair_updates(organization_id,repair_order_id,created_at DESC);

ALTER TABLE public.customer_repair_updates ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.customer_repair_updates FROM PUBLIC, anon, authenticated;
GRANT SELECT,INSERT ON public.customer_repair_updates TO authenticated;

CREATE POLICY customer_repair_updates_staff_select
ON public.customer_repair_updates FOR SELECT TO authenticated
USING (EXISTS (
  SELECT 1 FROM public.organization_memberships m
  WHERE m.organization_id=customer_repair_updates.organization_id
    AND m.user_id=(SELECT auth.uid()) AND m.role IN ('owner','admin')
));

CREATE POLICY customer_repair_updates_staff_insert
ON public.customer_repair_updates FOR INSERT TO authenticated
WITH CHECK (
  created_by=(SELECT auth.uid())
  AND EXISTS (
    SELECT 1 FROM public.organization_memberships m
    WHERE m.organization_id=customer_repair_updates.organization_id
      AND m.user_id=(SELECT auth.uid()) AND m.role IN ('owner','admin')
  )
  AND EXISTS (
    SELECT 1 FROM public.repair_orders r
    WHERE r.id=customer_repair_updates.repair_order_id
      AND r.organization_id=customer_repair_updates.organization_id
      AND r.customer_id=customer_repair_updates.customer_id
  )
);

CREATE POLICY customer_repair_updates_customer_portal_select
ON public.customer_repair_updates FOR SELECT TO authenticated
USING (EXISTS (
  SELECT 1 FROM public.customer_portal_access a
  WHERE a.organization_id=customer_repair_updates.organization_id
    AND a.customer_id=customer_repair_updates.customer_id
    AND a.user_id=(SELECT auth.uid()) AND a.is_active
));

COMMENT ON TABLE public.customer_repair_updates IS
  'Append-only customer-facing repair progress updates. These are displayed in the Customer Portal; email/SMS delivery is not implied.';
