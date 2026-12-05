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
      host === "autointel-ai-r9ge.vercel.app" ||
      ((host.startsWith("autointel-ai-r9ge-") || host.startsWith("autointel-ai-git-")) && host.endsWith("-auto-29e4.vercel.app"))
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

const uuidPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
const providers = new Set(["repairlink", "partstech", "nexpart"]);
const publicColumns = "id,organization_id,branch_id,provider_key,connection_label,status,external_account_ref,credential_version,granted_scopes,last_verified_at,expires_at,created_at,updated_at";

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

    let body: unknown;
    try {
      body = await request.json();
    } catch {
      return respond({ error: "Request body must contain valid JSON" }, 400, origin);
    }
    if (!body || typeof body !== "object" || Array.isArray(body)) {
      return respond({ error: "A valid request body is required" }, 400, origin);
    }
    const payload = body as Record<string, unknown>;
    const action = String(payload.action || "");
    const organizationId = String(payload.organization_id || "");
    if (!uuidPattern.test(organizationId)) return respond({ error: "A valid organization is required" }, 400, origin);
    if (!["list", "request", "transition", "provision_credential", "rotate_credential"].includes(action)) return respond({ error: "Unsupported action" }, 400, origin);

    const allowedKeys = action === "list"
      ? new Set(["action", "organization_id", "branch_id"])
      : action === "request"
      ? new Set(["action", "organization_id", "branch_id", "provider_key", "connection_label"])
      : action === "transition"
      ? new Set(["action", "organization_id", "connection_id", "target_status", "event_note"])
      : new Set(["action", "organization_id", "connection_id", "credential_payload", "expires_at"]);
    if (Object.keys(payload).some((key) => !allowedKeys.has(key))) {
      return respond({ error: "Unsupported fields. Credentials and activation fields are never accepted here." }, 400, origin);
    }

    if (action === "provision_credential" || action === "rotate_credential") {
      const platformAdmins = (Deno.env.get("SUPPLIER_PLATFORM_ADMIN_USER_IDS") || "")
        .split(",").map((value) => value.trim()).filter(Boolean);
      if (!platformAdmins.includes(user.id)) {
        return respond({ error: "AutoIntel platform administrator access is required" }, 403, origin);
      }
      const connectionId = String(payload.connection_id || "");
      if (!uuidPattern.test(connectionId)) return respond({ error: "A valid connection is required" }, 400, origin);
      if (!payload.credential_payload || typeof payload.credential_payload !== "object" || Array.isArray(payload.credential_payload)) {
        return respond({ error: "Credential payload must be a JSON object" }, 400, origin);
      }
      const credentialPayload = JSON.stringify(payload.credential_payload);
      if (credentialPayload.length < 2 || credentialPayload.length > 16384) {
        return respond({ error: "Credential payload must not exceed 16 KB" }, 400, origin);
      }
      if (Object.values(payload.credential_payload).some((value) =>
        typeof value !== "string" || value.length === 0 || value.length > 8192
      )) {
        return respond({ error: "Credential fields must be non-empty strings within the supported size limit" }, 400, origin);
      }
      let expiresAt: string | null = null;
      if (payload.expires_at !== undefined && payload.expires_at !== null && payload.expires_at !== "") {
        if (typeof payload.expires_at !== "string" || !Number.isFinite(Date.parse(payload.expires_at)) || Date.parse(payload.expires_at) <= Date.now()) {
          return respond({ error: "Credential expiration must be a valid future timestamp" }, 400, origin);
        }
        expiresAt = new Date(payload.expires_at).toISOString();
      }
      const { data: existing, error: readError } = await admin
        .from("supplier_provider_connections")
        .select("id,status,credential_version,credential_secret_id")
        .eq("id", connectionId)
        .eq("organization_id", organizationId)
        .maybeSingle();
      if (readError) throw readError;
      if (!existing) return respond({ error: "Supplier connection was not found" }, 404, origin);
      if (existing.status !== "sandbox_testing") {
        return respond({ error: "Credentials can only be provisioned during approved sandbox testing" }, 409, origin);
      }
      if (action === "rotate_credential" && !existing.credential_secret_id) {
        return respond({ error: "No existing Vault credential is available to rotate" }, 409, origin);
      }
      if (action === "provision_credential" && existing.credential_secret_id) {
        return respond({ error: "Credentials already exist; use the rotation action" }, 409, origin);
      }
      const { data: credentialVersion, error: vaultError } = await admin.rpc("supplier_provider_store_credential", {
        p_organization_id: organizationId,
        p_connection_id: connectionId,
        p_actor_user_id: user.id,
        p_credential_payload: credentialPayload,
        p_expires_at: expiresAt,
        p_rotate: action === "rotate_credential",
      });
      if (vaultError) throw vaultError;
      return respond({
        credential_version: credentialVersion,
        status: "sandbox_testing",
        verification: "pending",
        message: "Credential material was stored securely. Sandbox verification is still required.",
      }, 200, origin);
    }

    if (action === "transition") {
      const platformAdmins = (Deno.env.get("SUPPLIER_PLATFORM_ADMIN_USER_IDS") || "")
        .split(",").map((value) => value.trim()).filter(Boolean);
      if (!platformAdmins.includes(user.id)) {
        return respond({ error: "AutoIntel platform administrator access is required" }, 403, origin);
      }
      const connectionId = String(payload.connection_id || "");
      const targetStatus = String(payload.target_status || "");
      const eventNote = typeof payload.event_note === "string" ? payload.event_note.trim() : "";
      if (!uuidPattern.test(connectionId)) return respond({ error: "A valid connection is required" }, 400, origin);
      if (eventNote.length > 500) return respond({ error: "Event note is too long" }, 400, origin);

      const { data: existing, error: readError } = await admin
        .from("supplier_provider_connections")
        .select(publicColumns)
        .eq("id", connectionId)
        .eq("organization_id", organizationId)
        .maybeSingle();
      if (readError) throw readError;
      if (!existing) return respond({ error: "Supplier connection was not found" }, 404, origin);

      const transitions: Record<string, { event: string; from: string[] }> = {
        contract_review: { event: "contract_review_started", from: ["requested", "paused"] },
        approved_for_build: { event: "approved_for_build", from: ["contract_review"] },
        sandbox_testing: { event: "sandbox_started", from: ["approved_for_build"] },
        paused: { event: "paused", from: ["requested", "contract_review", "approved_for_build", "sandbox_testing", "connected"] },
        revoked: { event: "revoked", from: ["requested", "contract_review", "approved_for_build", "sandbox_testing", "connected", "paused"] },
      };
      const transition = transitions[targetStatus];
      if (!transition || !transition.from.includes(existing.status)) {
        return respond({ error: "This supplier connection status transition is not allowed" }, 409, origin);
      }

      const { data: updated, error: updateError } = await admin
        .from("supplier_provider_connections")
        .update({ status: targetStatus, updated_by: user.id, updated_at: new Date().toISOString() })
        .eq("id", connectionId)
        .eq("organization_id", organizationId)
        .eq("status", existing.status)
        .select(publicColumns)
        .maybeSingle();
      if (updateError) throw updateError;
      if (!updated) return respond({ error: "Supplier connection changed; refresh and retry" }, 409, origin);

      const { error: eventError } = await admin.from("supplier_provider_connection_events").insert({
        organization_id: organizationId,
        connection_id: connectionId,
        actor_user_id: user.id,
        event_type: transition.event,
        previous_status: existing.status,
        new_status: targetStatus,
        event_note: eventNote || null,
      });
      if (eventError) {
        await admin.from("supplier_provider_connections").update({
          status: existing.status, updated_by: user.id, updated_at: new Date().toISOString(),
        }).eq("id", connectionId).eq("organization_id", organizationId).eq("status", targetStatus);
        throw eventError;
      }
      return respond({ connection: updated }, 200, origin);
    }

    const { data: membership, error: membershipError } = await admin
      .from("organization_memberships")
      .select("role")
      .eq("organization_id", organizationId)
      .eq("user_id", user.id)
      .maybeSingle();
    if (membershipError) throw membershipError;
    if (!membership || !["owner", "admin"].includes(membership.role)) {
      return respond({ error: "Organization owner or admin access is required" }, 403, origin);
    }

    const branchId = payload.branch_id ? String(payload.branch_id) : null;
    if (branchId && !uuidPattern.test(branchId)) return respond({ error: "A valid branch is required" }, 400, origin);
    if (branchId) {
      const { data: branch, error: branchError } = await admin
        .from("organization_branches")
        .select("id")
        .eq("id", branchId)
        .eq("organization_id", organizationId)
        .maybeSingle();
      if (branchError) throw branchError;
      if (!branch) return respond({ error: "Branch does not belong to this organization" }, 403, origin);
    }

    if (action === "list") {
      let query = admin.from("supplier_provider_connections")
        .select(publicColumns)
        .eq("organization_id", organizationId)
        .order("created_at", { ascending: false })
        .limit(100);
      if (branchId) query = query.or(`branch_id.is.null,branch_id.eq.${branchId}`);
      const { data, error } = await query;
      if (error) throw error;
      return respond({ connections: data || [] }, 200, origin);
    }

    const providerKey = String(payload.provider_key || "");
    const connectionLabel = typeof payload.connection_label === "string" ? payload.connection_label.trim() : "";
    if (!providers.has(providerKey)) return respond({ error: "Unsupported supplier provider" }, 400, origin);
    if (connectionLabel.length < 2 || connectionLabel.length > 120) {
      return respond({ error: "Connection label must be between 2 and 120 characters" }, 400, origin);
    }

    const { data: connection, error: insertError } = await admin
      .from("supplier_provider_connections")
      .insert({
        organization_id: organizationId,
        branch_id: branchId,
        provider_key: providerKey,
        connection_label: connectionLabel,
        status: "requested",
        created_by: user.id,
        updated_by: user.id,
      })
      .select(publicColumns)
      .single();
    if (insertError) {
      if (insertError.code === "23505") return respond({ error: "A connection with this provider and label already exists in this scope" }, 409, origin);
      throw insertError;
    }

    const { error: eventError } = await admin.from("supplier_provider_connection_events").insert({
      organization_id: organizationId,
      connection_id: connection.id,
      actor_user_id: user.id,
      event_type: "requested",
      new_status: "requested",
      event_note: "Connection request submitted by an organization administrator",
    });
    if (eventError) {
      await admin.from("supplier_provider_connections").delete().eq("id", connection.id).eq("organization_id", organizationId);
      throw eventError;
    }

    return respond({ connection }, 201, origin);
  } catch (error) {
    console.error("supplier-provider-connections request failed", error instanceof Error ? error.message : "unknown error");
    return respond({ error: "Unable to manage supplier provider connections" }, 500, origin);
  }
});
