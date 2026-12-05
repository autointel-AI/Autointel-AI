import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.4";

const corsHeaders = {
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Origin": "*",
  "Vary": "Origin",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...corsHeaders, "Content-Type": "application/json" } });
const allowedRoles = new Set(["admin", "dealer", "body_shop", "fleet", "technician", "staff", "dispatcher", "driver"]);
const allowedInviteRoles = new Set(["admin","technician","staff","dispatcher","driver"]);
const allowedPermissions = new Set(["dashboard","tasks","vehicles","customers","sales","service","collision","parts","rentals","tow","reports","manage_team","financials"]);
const ownerOnlyPermissions = new Set(["financials","subscriptions","manage_roles","delete_records","manage_team"]);
const defaultPermissionsFor = (role: string, title: string): Record<string, boolean> => {
  if (role === "owner") return {dashboard:true,tasks:true,vehicles:true,customers:true,sales:true,service:true,collision:true,parts:true,rentals:true,tow:true,reports:true,manage_team:true,financials:true,subscriptions:true};
  if (role === "admin" || title === "General Manager") return {dashboard:true,tasks:true,vehicles:true,customers:true,sales:true,service:true,collision:true,parts:true,rentals:true,tow:true,reports:true,manage_team:true};
  if (["Sales Manager","Sales Representative"].includes(title)) return {dashboard:true,tasks:true,vehicles:true,customers:true,sales:true,reports:true};
  if (["Finance Manager","Finance Specialist"].includes(title)) return {dashboard:true,tasks:true,customers:true,sales:true,financials:true,reports:true};
  if (["Service Manager","Service Advisor"].includes(title)) return {dashboard:true,tasks:true,vehicles:true,customers:true,service:true,parts:true,reports:true};
  if (title === "Technician") return {dashboard:true,tasks:true,vehicles:true,service:true};
  if (["Parts Manager","Parts Specialist"].includes(title)) return {dashboard:true,tasks:true,vehicles:true,parts:true,reports:true};
  if (["Collision Manager","Estimator","Collision Technician"].includes(title)) return {dashboard:true,tasks:true,vehicles:true,customers:true,collision:true,parts:true,reports:true};
  if (["Rental Manager","Rental Agent"].includes(title)) return {dashboard:true,tasks:true,vehicles:true,customers:true,rentals:true,reports:true};
  if (["Dispatcher","Tow Operator"].includes(title)) return {dashboard:true,tasks:true,tow:true};
  if (title === "Branch Manager") return {dashboard:true,tasks:true,vehicles:true,customers:true,service:true,collision:true,parts:true,rentals:true,tow:true,reports:true};
  return {dashboard:true,tasks:true};
};
const allowedJobTitles = new Set(["General Manager","Sales Manager","Sales Representative","Finance Manager","Finance Specialist","Service Manager","Service Advisor","Technician","Parts Manager","Parts Specialist","Collision Manager","Estimator","Collision Technician","Rental Manager","Rental Agent","Dispatcher","Tow Operator","Branch Manager","Employee"]);
const emailPattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Method not allowed." }, 405);

  const authorization = req.headers.get("Authorization") || "";
  if (!authorization.startsWith("Bearer ")) return json({ error: "Sign in to manage company employees." }, 401);
  const token = authorization.slice(7);
  const url = Deno.env.get("SUPABASE_URL");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || Deno.env.get("SUPABASE_SECRET_KEY");
  if (!url || !serviceKey) return json({ error: "Employee service configuration is incomplete." }, 503);

  const admin = createClient(url, serviceKey, { auth: { persistSession: false, autoRefreshToken: false } });
  try {
    const { data: authData, error: authError } = await admin.auth.getUser(token);
    if (authError || !authData.user) return json({ error: "Your session is invalid or expired. Please sign in again." }, 401);
    const user = authData.user;
    const body = await req.json().catch(() => ({}));
    const action = String(body.action || "");
    const organizationId = typeof body.organization_id === "string" ? body.organization_id : "";

    if (action === "accept") {
      const metadataInviteId = typeof user.user_metadata?.autointel_invitation_id === "string"
        ? user.user_metadata.autointel_invitation_id : "";
      let inviteQuery = admin.from("organization_employee_invites")
        .select("id,organization_id,email,role,job_title,status,expires_at")
        .eq("email", String(user.email || "").trim().toLowerCase())
        .eq("status", "pending")
        .gt("expires_at", new Date().toISOString())
        .order("created_at", { ascending: false }).limit(1);
      if (metadataInviteId) inviteQuery = admin.from("organization_employee_invites")
        .select("id,organization_id,email,role,job_title,status,expires_at")
        .eq("id", metadataInviteId).eq("email", String(user.email || "").trim().toLowerCase())
        .eq("status", "pending").gt("expires_at", new Date().toISOString()).limit(1);
      const { data: invites, error: inviteError } = await inviteQuery;
      if (inviteError) return json({ error: "Could not verify your company invitation." }, 500);
      const invite = invites?.[0];
      if (!invite) return json({ accepted: false, message: "No pending company invitation was found." });

      const { data: existing, error: membershipError } = await admin.from("organization_memberships")
        .select("id").eq("organization_id", invite.organization_id).eq("user_id", user.id).maybeSingle();
      if (membershipError) return json({ error: "Could not verify your company membership." }, 500);
      if (!existing) {
        const { error: insertError } = await admin.from("organization_memberships").insert({
          organization_id: invite.organization_id, user_id: user.id, role: invite.role, job_title: invite.job_title || "Employee",
        });
        if (insertError) return json({ error: "Your invitation was verified, but membership could not be completed. Contact the workspace owner." }, 500);
      }
      const { data: permissionProfile, error: permissionReadError } = await admin.from("organization_member_permissions")
        .select("user_id").eq("organization_id", invite.organization_id).eq("user_id", user.id).maybeSingle();
      if (permissionReadError) return json({ error: "Membership was added, but employee permissions could not be checked." }, 500);
      if (!permissionProfile) {
        const { error: permissionCreateError } = await admin.from("organization_member_permissions").insert({
          organization_id: invite.organization_id, user_id: user.id,
          permissions: defaultPermissionsFor(invite.role, invite.job_title || "Employee"),
        });
        if (permissionCreateError) return json({ error: "Membership was added, but its default permissions could not be created. Contact the workspace owner." }, 500);
      }
      const { error: updateError } = await admin.from("organization_employee_invites")
        .update({ status: "accepted", accepted_at: new Date().toISOString() }).eq("id", invite.id).eq("status", "pending");
      if (updateError) return json({ error: "Membership was added, but the invitation status could not be updated." }, 500);
      return json({ accepted: true, organization_id: invite.organization_id, role: invite.role });
    }

    if (!organizationId) return json({ error: "A workspace is required." }, 400);
    const { data: membership, error: membershipError } = await admin.from("organization_memberships")
      .select("role").eq("organization_id", organizationId).eq("user_id", user.id).maybeSingle();
    if (membershipError) return json({ error: "Could not verify your workspace access." }, 500);
    if (!membership) return json({ error: "You do not have access to this workspace." }, 403);
    let actorPermissions: Record<string, boolean> = {};
    if (!["owner","admin"].includes(membership.role)) {
      const { data: actorProfile, error: actorProfileError } = await admin.from("organization_member_permissions")
        .select("permissions").eq("organization_id", organizationId).eq("user_id", user.id).maybeSingle();
      if (actorProfileError) return json({ error: "Could not verify your employee permissions." }, 500);
      actorPermissions = actorProfile?.permissions || {};
    }
    const canManageTeam = ["owner","admin"].includes(membership.role) || actorPermissions.manage_team === true;

    if (action === "list") {
      if (!canManageTeam) return json({ error: "Your employee profile does not include team-management access." }, 403);
      const { data: memberships, error: listError } = await admin.from("organization_memberships")
        .select("id,user_id,role,job_title").eq("organization_id", organizationId).order("created_at", { ascending: true });
      if (listError) return json({ error: "Could not load company members." }, 500);
      const { data: permissionRows, error: permissionError } = await admin.from("organization_member_permissions")
        .select("user_id,permissions").eq("organization_id", organizationId);
      if (permissionError) return json({ error: "Could not load employee permission profiles." }, 500);
      const permissionsByUser = new Map((permissionRows || []).map((row: any) => [row.user_id, row.permissions || {}]));
      const userIds = new Set((memberships || []).map((m: any) => m.user_id));
      const userById = new Map<string, any>();
      for (let page = 1; page <= 10; page++) {
        const { data, error } = await admin.auth.admin.listUsers({ page, perPage: 1000 });
        if (error) return json({ error: "Could not load employee contact details." }, 500);
        for (const authUser of data.users) if (userIds.has(authUser.id)) userById.set(authUser.id, authUser);
        if (data.users.length < 1000 || userById.size === userIds.size) break;
      }
      const members = (memberships || []).map((m: any) => ({
        id: m.id, user_id: m.user_id, role: m.role, job_title: m.job_title || "Employee", permissions: permissionsByUser.get(m.user_id) || {}, email: userById.get(m.user_id)?.email || "Email unavailable",
      }));
      let invites: any[] = [];
      if (canManageTeam) {
        const { data, error } = await admin.from("organization_employee_invites")
          .select("id,email,role,job_title,status,expires_at,created_at")
          .eq("organization_id", organizationId).order("created_at", { ascending: false }).limit(100);
        if (error) return json({ error: "Could not load company invitations." }, 500);
        invites = data || [];
      }
      return json({ members, invites });
    }

    if (action === "set_permissions") {
      if (!canManageTeam) return json({ error: "Your employee profile does not include team-management access." }, 403);
      const membershipId = typeof body.membership_id === "string" ? body.membership_id : "";
      const submitted = body.permissions && typeof body.permissions === "object" && !Array.isArray(body.permissions) ? body.permissions : null;
      if (!membershipId || !submitted) return json({ error: "Choose an employee and valid permission settings." }, 400);
      const { data: target, error: targetError } = await admin.from("organization_memberships")
        .select("id,user_id,role").eq("id", membershipId).eq("organization_id", organizationId).maybeSingle();
      if (targetError || !target) return json({ error: "Employee membership was not found." }, 404);
      if (target.role === "owner" || target.user_id === user.id) return json({ error: "You cannot change the owner's permission profile here." }, 403);
      if (target.role === "admin" && membership.role !== "owner") return json({ error: "Only the owner can change a company admin permission profile." }, 403);
      const { data: existingProfile, error: existingProfileError } = await admin.from("organization_member_permissions")
        .select("permissions").eq("organization_id", organizationId).eq("user_id", target.user_id).maybeSingle();
      if (existingProfileError) return json({ error: "Could not load the current employee permission profile." }, 500);
      const clean: Record<string, boolean> = membership.role === "owner" ? {} : { ...(existingProfile?.permissions || {}) };
      for (const [key, value] of Object.entries(submitted)) {
        if (!allowedPermissions.has(key) || typeof value !== "boolean") return json({ error: "The permission profile contains an unsupported setting." }, 400);
        if (membership.role !== "owner" && ownerOnlyPermissions.has(key)) continue;
        clean[key] = value;
      }
      const { error: saveError } = await admin.from("organization_member_permissions").upsert({
        organization_id: organizationId, user_id: target.user_id, permissions: clean,
        updated_by: user.id, updated_at: new Date().toISOString(),
      }, { onConflict: "organization_id,user_id" });
      if (saveError) return json({ error: "Could not save the employee permission profile." }, 500);
      return json({ updated: true, permissions: clean });
    }

    if (action === "change_title") {
      if (!canManageTeam) return json({ error: "Your employee profile does not include team-management access." }, 403);
      const membershipId = typeof body.membership_id === "string" ? body.membership_id : "";
      const jobTitle = typeof body.job_title === "string" ? body.job_title : "";
      if (!membershipId || !allowedJobTitles.has(jobTitle)) return json({ error: "A valid employee and job title are required." }, 400);
      const { data: target, error: targetError } = await admin.from("organization_memberships")
        .select("id,role,user_id").eq("id", membershipId).eq("organization_id", organizationId).maybeSingle();
      if (targetError || !target) return json({ error: "Employee membership was not found." }, 404);
      if (target.role === "owner" || target.user_id === user.id) return json({ error: "The owner's account title cannot be changed here." }, 403);
      if (target.role === "admin" && membership.role !== "owner") return json({ error: "Only the owner can change a company admin profile." }, 403);
      const { error: updateError } = await admin.from("organization_memberships")
        .update({ job_title: jobTitle }).eq("id", membershipId).eq("organization_id", organizationId);
      if (updateError) return json({ error: "Could not update this employee's job title." }, 500);
      return json({ updated: true, job_title: jobTitle });
    }

    if (action === "invite") {
      if (!canManageTeam) return json({ error: "Your employee profile does not include team-management access." }, 403);
      const email = typeof body.email === "string" ? body.email.trim().toLowerCase() : "";
      const role = typeof body.role === "string" ? body.role : "";
      const jobTitle = typeof body.job_title === "string" ? body.job_title : "Employee";
      if (!emailPattern.test(email)) return json({ error: "Enter a valid employee email address." }, 400);
      if (!allowedInviteRoles.has(role)) return json({ error: "Choose a standard employee access level. Business type is set on the company, not on each employee." }, 400);
      if (!allowedJobTitles.has(jobTitle)) return json({ error: "That employee job title is not allowed." }, 400);
      if (role === "admin" && membership.role !== "owner") return json({ error: "Only the workspace owner can invite a company admin." }, 403);
      if (!["owner","admin"].includes(membership.role) && role !== "staff") return json({ error: "Managers can invite employees with standard employee access only." }, 403);
      if (email === String(user.email || "").toLowerCase()) return json({ error: "You are already a member of this workspace." }, 409);

      const { data: pending, error: pendingError } = await admin.from("organization_employee_invites")
        .select("id,status,expires_at").eq("organization_id", organizationId).eq("email", email).maybeSingle();
      if (pendingError) return json({ error: "Could not check existing invitations." }, 500);
      if (pending?.status === "pending" && new Date(pending.expires_at).getTime() > Date.now()) {
        return json({ error: "A pending invitation already exists for this email." }, 409);
      }

      const { data: invite, error: createError } = pending
        ? await admin.from("organization_employee_invites").update({
            role, job_title: jobTitle, status: "pending", invited_by: user.id, auth_invite_id: null,
            expires_at: new Date(Date.now() + 7 * 86400000).toISOString(), accepted_at: null,
          }).eq("id", pending.id).select("id").single()
        : await admin.from("organization_employee_invites").insert({
            organization_id: organizationId, email, role, job_title: jobTitle, invited_by: user.id,
          }).select("id").single();
      if (createError || !invite) return json({ error: "Could not create the employee invitation." }, 500);

      const requestedOrigin = Deno.env.get("APP_ORIGIN") || req.headers.get("origin") || "";
      let appOrigin = "";
      try {
        const parsedOrigin = new URL(requestedOrigin);
        const host = parsedOrigin.hostname.toLowerCase();
        const trustedHost = host === "autointel-ai.online"
          || host === "www.autointel-ai.online"
          || host === "autointel-ai-r9ge.vercel.app"
          || ((host.startsWith("autointel-ai-r9ge-") || host.startsWith("autointel-ai-git-") || host.startsWith("autointelaifreedeploy-"))
            && host.endsWith("-auto-29e4.vercel.app"));
        if (parsedOrigin.protocol === "https:" && trustedHost) appOrigin = parsedOrigin.origin;
      } catch { /* reject malformed redirect origins */ }
      if (!appOrigin) {
        await admin.from("organization_employee_invites").update({ status: "revoked" }).eq("id", invite.id);
        return json({ error: "The employee invitation redirect URL is not configured for this environment." }, 503);
      }
      const { data: sent, error: sendError } = await admin.auth.admin.inviteUserByEmail(email, {
        redirectTo: appOrigin,
        data: { autointel_invitation_id: invite.id },
      });
      if (sendError || !sent.user) {
        await admin.from("organization_employee_invites").update({ status: "revoked" }).eq("id", invite.id);
        const message = sendError?.message || "The invitation email could not be sent.";
        return json({ error: message.includes("already been registered") || message.includes("already exists")
          ? "This email already has an AutoIntel account. Ask the employee to sign in; existing-account invitations need a separate acceptance link."
          : "The invitation email could not be sent. Check the Supabase Auth email configuration." }, 502);
      }
      const { error: linkError } = await admin.from("organization_employee_invites")
        .update({ auth_invite_id: sent.user.id }).eq("id", invite.id);
      if (linkError) return json({ error: "The invitation was sent, but its record could not be finalized. Contact support before resending." }, 500);
      return json({ invited: true, invitation_id: invite.id });
    }

    return json({ error: "Unsupported employee action." }, 400);
  } catch (error) {
    return json({ error: error instanceof Error ? error.message : "Employee service failed." }, 500);
  }
});
