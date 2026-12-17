// Service-role adapter; caller must authenticate and authorize workspace owner first.
import type { SupabaseClient } from "https://esm.sh/@supabase/supabase-js@2.57.4";
export function platformReservationStore(db: SupabaseClient, orgId: string, planId: string, interval: string, key: string) {
  const table = "platform_sandbox_checkout_reservations";
  return {
    async reserve() {
      const {data,error} = await db.from(table).upsert({
        organization_id:orgId,plan_id:planId,billing_interval:interval,idempotency_key:key
      },{onConflict:"organization_id",ignoreDuplicates:true}).select("state,stripe_session_id");
      if (error) throw new Error("Reservation unavailable");
      if (data?.length === 1) return {inserted:true,state:data[0].state,sessionId:data[0].stripe_session_id};
      const existing = await db.from(table).select("state,stripe_session_id,plan_id,billing_interval,idempotency_key").eq("organization_id",orgId).single();
      if (existing.error || !existing.data) throw new Error("Reservation unavailable");
      const row = existing.data;
      if (row.plan_id !== planId || row.billing_interval !== interval || row.idempotency_key !== key)
        return {inserted:false,state:"reconciliation_required",sessionId:null};
      return {inserted:false,state:row.state,sessionId:row.stripe_session_id};
    },
    async persist(sessionId: string) {
      if (!/^cs_test_[A-Za-z0-9]+$/.test(sessionId)) return false;
      const {data,error} = await db.from(table).update({state:"session_created",stripe_session_id:sessionId,updated_at:new Date().toISOString()})
        .eq("organization_id",orgId).eq("idempotency_key",key).eq("state","reserved").is("stripe_session_id",null).select("organization_id");
      return !error && data?.length === 1;
    }
  };
}
