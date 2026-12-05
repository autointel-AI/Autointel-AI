-- Let linked customers see only applied adjustments for their own receivable invoices.
GRANT SELECT ON public.ar_ap_adjustments TO authenticated;
CREATE POLICY ar_ap_adjustments_portal_self_select
ON public.ar_ap_adjustments FOR SELECT TO authenticated
USING (
  status='applied'
  AND EXISTS (
    SELECT 1 FROM public.ar_ap_documents d
    JOIN public.customer_portal_access a
      ON a.organization_id=d.organization_id AND a.customer_id=d.customer_id
    WHERE d.id=ar_ap_adjustments.document_id
      AND d.organization_id=ar_ap_adjustments.organization_id
      AND d.direction='receivable'
      AND a.user_id=(SELECT auth.uid())
      AND a.is_active
  )
);
