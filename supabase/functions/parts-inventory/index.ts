import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const allowedOrigins = new Set([
  "https://autointel-ai.online",
  "https://www.autointel-ai.online",
]);
const isAllowedOrigin = (origin: string | null) => {
  if (!origin) return false;
  try {
    const parsed = new URL(origin);
    const host = parsed.hostname.toLowerCase();
    return parsed.protocol === "https:" && (
      allowedOrigins.has(parsed.origin) ||
      (host === "autointel-ai-r9ge.vercel.app" ||
      (host.startsWith("autointel-ai-mgqr-") && host.endsWith("-auto-29e4.vercel.app")) ||
      (host.startsWith("autointel-ai-r9ge-") && host.endsWith("-auto-29e4.vercel.app")))
    );
  } catch {
    return false;
  }
};
const headersFor = (origin: string | null) => ({
  "Access-Control-Allow-Origin": isAllowedOrigin(origin) ? origin! : "https://autointel-ai.online",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Vary": "Origin",
  "Content-Type": "application/json",
});
const respond = (body: unknown, status = 200, origin: string | null = null) =>
  new Response(JSON.stringify(body), { status, headers: headersFor(origin) });

Deno.serve(async (request) => {
  const origin = request.headers.get("origin");
  if (request.method === "OPTIONS") return new Response("ok", { headers: headersFor(origin) });
  if (request.method !== "POST") return respond({ error: "Method not allowed" }, 405, origin);

  try {
    if (origin && !isAllowedOrigin(origin)) return respond({ error: "Origin not allowed" }, 403, origin);
    const authorization = request.headers.get("authorization") || "";
    const token = authorization.replace(/^Bearer\s+/i, "");
    if (!token) return respond({ error: "Authentication required" }, 401, origin);

    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if (!supabaseUrl || !serviceKey) return respond({ error: "Server configuration is incomplete" }, 500, origin);

    const admin = createClient(supabaseUrl, serviceKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: userData, error: authError } = await admin.auth.getUser(token);
    const user = userData?.user;
    if (authError || !user) return respond({ error: "Invalid or expired session" }, 401, origin);

    const body = await request.json();
    const action = String(body?.action || "");
    const organizationId = String(body?.organization_id || "");
    if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(organizationId)) {
      return respond({ error: "A valid organization is required" }, 400, origin);
    }
    if (!["manager_inventory", "manager_movements", "submit_purchase_order"].includes(action)) {
      return respond({ error: "Unsupported action" }, 400, origin);
    }

    const { data: membership, error: membershipError } = await admin
      .from("organization_memberships")
      .select("role")
      .eq("organization_id", organizationId)
      .eq("user_id", user.id)
      .maybeSingle();
    if (membershipError) throw membershipError;
    if (!membership) return respond({ error: "Workspace membership required" }, 403, origin);
    const canManageAll = ["owner", "admin"].includes(membership.role);
    let allowedBranchIds: string[] = [];
    if (!canManageAll) {
      const { data: permissionProfile, error: permissionError } = await admin.from("organization_member_permissions")
        .select("permissions").eq("organization_id", organizationId).eq("user_id", user.id).maybeSingle();
      if (permissionError) throw permissionError;
      if (permissionProfile?.permissions?.parts !== true) {
        return respond({ error: "Your employee profile does not include parts inventory access" }, 403, origin);
      }
      const { data: assignments, error: assignmentError } = await admin.from("organization_branch_memberships")
        .select("branch_id,department").eq("organization_id", organizationId).eq("user_id", user.id);
      if (assignmentError) throw assignmentError;
      allowedBranchIds = (assignments || [])
        .filter((item: any) => ["general","parts"].includes(String(item.department || "general")))
        .map((item: any) => item.branch_id);
    }

    const { data: branchRows, error: branchRowsError } = await admin.from("organization_branches")
      .select("id").eq("organization_id", organizationId).limit(1);
    if (branchRowsError) throw branchRowsError;
    const hasBranches = (branchRows || []).length > 0;
    if (action === "submit_purchase_order") {
      const purchaseOrderId = String(body?.purchase_order_id || "");
      if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(purchaseOrderId)) {
        return respond({ error: "A valid purchase request is required" }, 400, origin);
      }
      const { data: purchaseOrder, error: purchaseOrderError } = await admin.from("purchase_orders")
        .select("id,branch_id,status,requested_by").eq("id", purchaseOrderId)
        .eq("organization_id", organizationId).maybeSingle();
      if (purchaseOrderError) throw purchaseOrderError;
      if (!purchaseOrder) return respond({ error: "Purchase request not found" }, 404, origin);
      if (!canManageAll) {
        if (purchaseOrder.requested_by !== user.id) return respond({ error: "You can submit only purchase requests you created." }, 403, origin);
        const branchAllowed = purchaseOrder.branch_id
          ? allowedBranchIds.includes(purchaseOrder.branch_id)
          : !hasBranches;
        if (!branchAllowed) return respond({ error: "This purchase request is outside your assigned parts branches." }, 403, origin);
      }
      if (purchaseOrder.status !== "draft") return respond({ error: "Only a draft purchase request can be submitted." }, 409, origin);
      const { error: updateError } = await admin.from("purchase_orders")
        .update({ status: "pending_approval", updated_at: new Date().toISOString() })
        .eq("id", purchaseOrderId).eq("organization_id", organizationId).eq("status", "draft");
      if (updateError) throw updateError;
      return respond({ ok: true, status: "pending_approval" }, 200, origin);
    }
    const { data: inventory, error: inventoryError } = await admin.from("parts_inventory")
      .select("*").eq("organization_id", organizationId)
      .order("description", { ascending: true }).limit(500);
    if (inventoryError) throw inventoryError;
    const visibleInventory = canManageAll ? (inventory || []) : (inventory || []).filter((item: any) =>
      item.branch_id ? allowedBranchIds.includes(item.branch_id) : !hasBranches
    );

    if (action === "manager_inventory") {
      return respond({ items: visibleInventory }, 200, origin);
    }

    const visibleItemIds = visibleInventory.map((item: any) => item.id);
    if (!visibleItemIds.length) return respond({ movements: [] }, 200, origin);
    const { data, error } = await admin.from("parts_inventory_movements")
      .select("*").eq("organization_id", organizationId).in("inventory_item_id", visibleItemIds)
      .order("created_at", { ascending: false }).limit(100);
    if (error) throw error;
    return respond({ movements: data || [] }, 200, origin);
  } catch (error) {
    console.error("parts-inventory request failed", error instanceof Error ? error.message : "unknown error");
    return respond({ error: "Unable to load manager inventory data" }, 500, origin);
  }
});
