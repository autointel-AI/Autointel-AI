-- Capture a typed-name customer acknowledgment for estimate authorization requests.
ALTER TABLE public.customer_portal_actions
  ADD COLUMN IF NOT EXISTS signature_name text,
  ADD COLUMN IF NOT EXISTS signature_consent boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS signature_captured_at timestamptz,
  ADD COLUMN IF NOT EXISTS signature_method text;

CREATE OR REPLACE FUNCTION private.guard_customer_portal_action_insert()
RETURNS trigger
LANGUAGE plpgsql
SET search_path=public,private
AS $$
BEGIN
  IF TG_OP='INSERT' AND auth.uid() IS NOT NULL THEN
    IF NEW.status <> 'submitted'
       OR NEW.responded_by IS NOT NULL
       OR NEW.responded_at IS NOT NULL
       OR NEW.business_response IS NOT NULL THEN
      RAISE EXCEPTION 'Customer portal requests must be submitted for business review';
    END IF;
    IF NEW.action_type='estimate_approval' THEN
      IF nullif(btrim(NEW.signature_name),'') IS NULL OR NEW.signature_consent IS NOT TRUE THEN
        RAISE EXCEPTION 'A typed customer name and explicit consent are required for estimate authorization';
      END IF;
      NEW.signature_name := btrim(NEW.signature_name);
      NEW.signature_captured_at := now();
      NEW.signature_method := 'typed_name_acknowledgment';
    END IF;
  ELSIF TG_OP='UPDATE' THEN
    IF NEW.signature_name IS DISTINCT FROM OLD.signature_name
       OR NEW.signature_consent IS DISTINCT FROM OLD.signature_consent
       OR NEW.signature_captured_at IS DISTINCT FROM OLD.signature_captured_at
       OR NEW.signature_method IS DISTINCT FROM OLD.signature_method THEN
      RAISE EXCEPTION 'Customer authorization evidence is immutable';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_guard_customer_portal_action_insert ON public.customer_portal_actions;
CREATE TRIGGER trg_guard_customer_portal_action_insert
BEFORE INSERT OR UPDATE ON public.customer_portal_actions
FOR EACH ROW EXECUTE FUNCTION private.guard_customer_portal_action_insert();

CREATE OR REPLACE VIEW public.customer_portal_requests
WITH (security_barrier=true, security_invoker=true) AS
SELECT r.id,r.organization_id,r.customer_id,r.estimate_id,r.vehicle_id,
       r.action_type,r.message,r.preferred_at,r.status,r.business_response,
       r.created_at,r.signature_name,r.signature_captured_at,r.signature_method
FROM public.customer_portal_actions r
JOIN public.customer_portal_access a
  ON a.organization_id=r.organization_id AND a.customer_id=r.customer_id
WHERE a.user_id=(SELECT auth.uid()) AND a.is_active;

COMMENT ON COLUMN public.customer_portal_actions.signature_name IS
  'Typed name supplied by the authenticated customer for an estimate authorization request.';
COMMENT ON COLUMN public.customer_portal_actions.signature_captured_at IS
  'Server-generated timestamp when typed-name acknowledgment was submitted.';
COMMENT ON COLUMN public.customer_portal_actions.signature_method IS
  'Acknowledgment method metadata; this workflow is not represented as a certified e-signature service.';
