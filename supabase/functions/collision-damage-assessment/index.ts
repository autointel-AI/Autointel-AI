import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.4";

const corsHeaders = {
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Origin": "*",
  "Vary": "Origin",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...corsHeaders, "Content-Type": "application/json" } });

const clampHours = (value: unknown) => {
  const number = Number(value);
  return Number.isFinite(number) ? Math.min(80, Math.max(0, Math.round(number * 10) / 10)) : 0;
};
const cleanText = (value: unknown, max = 500) => String(value ?? "").trim().slice(0, max);

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Method not allowed." }, 405);

  const authorization = req.headers.get("Authorization") || "";
  if (!authorization.startsWith("Bearer ")) return json({ error: "Sign in to assess collision damage." }, 401);
  const token = authorization.slice(7);
  const gatewayKey = Deno.env.get("AI_GATEWAY_API_KEY");
  if (!gatewayKey) return json({ error: "AI damage assessment is prepared but the AI_GATEWAY_API_KEY secret is not configured in this staging project." }, 503);

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY") || Deno.env.get("SUPABASE_PUBLISHABLE_KEY");
  if (!supabaseUrl || !anonKey) return json({ error: "Collision AI service is missing its Supabase configuration." }, 500);

  const db = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: `Bearer ${token}` } },
    auth: { persistSession: false, autoRefreshToken: false },
  });

  try {
    const { data: authData, error: authError } = await db.auth.getUser(token);
    if (authError || !authData.user) return json({ error: "Your session is invalid or expired. Sign in again." }, 401);
    const body = await req.json().catch(() => ({}));
    const organizationId = typeof body.organizationId === "string" ? body.organizationId : "";
    const damageCaseId = typeof body.damageCaseId === "string" ? body.damageCaseId : "";
    if (!organizationId || !damageCaseId) return json({ error: "A workspace and damage case are required." }, 400);

    const { data: membership, error: membershipError } = await db.from("organization_memberships")
      .select("role").eq("organization_id", organizationId).eq("user_id", authData.user.id).maybeSingle();
    if (membershipError || !membership) return json({ error: "You do not have access to this workspace." }, 403);
    let hasCollisionPermission = ["owner","admin"].includes(String(membership.role));
    if (!hasCollisionPermission) {
      const { data: profile, error: profileError } = await db.from("organization_member_permissions")
        .select("permissions").eq("organization_id", organizationId).eq("user_id", authData.user.id).maybeSingle();
      if (profileError) return json({ error: "Could not verify your collision permissions." }, 500);
      hasCollisionPermission = profile?.permissions?.collision === true;
    }
    if (!hasCollisionPermission) return json({ error: "Your employee profile does not include collision assessment access." }, 403);

    const { data: damageCase, error: caseError } = await db.from("collision_damage_cases")
      .select("id,organization_id,customer_name,vin,vehicle_year,vehicle_make,vehicle_model,vehicle_trim,mileage,branch_id")
      .eq("id", damageCaseId).eq("organization_id", organizationId).single();
    if (caseError || !damageCase) return json({ error: "Damage case not found or not accessible." }, 404);
    if (damageCase.branch_id && !["owner","admin"].includes(String(membership.role))) {
      const { data: branchAccess, error: branchError } = await db.from("organization_branch_memberships")
        .select("id,department").eq("organization_id", organizationId)
        .eq("branch_id", damageCase.branch_id).eq("user_id", authData.user.id).maybeSingle();
      if (branchError || !branchAccess || !["general","collision","body_shop"].includes(String(branchAccess.department || "general"))) {
        return json({ error: "This damage case belongs to a branch you are not assigned to." }, 403);
      }
    }

    const { data: photos, error: photoError } = await db.from("collision_damage_photos")
      .select("storage_path,content_type,view_label").eq("damage_case_id", damageCaseId)
      .eq("organization_id", organizationId).order("created_at", { ascending: true }).limit(12);
    if (photoError || !photos?.length) return json({ error: "Upload at least one damage photo before requesting an assessment." }, 400);

    const imageParts: any[] = [];
    let totalImageBytes = 0;
    for (const photo of photos.slice(0, 8)) {
      const { data: imageBlob, error } = await db.storage.from("collision-damage").download(photo.storage_path);
      if (error || !imageBlob) return json({ error: "Could not securely read one of the uploaded damage photos." }, 403);
      totalImageBytes += imageBlob.size;
      if (totalImageBytes > 18 * 1024 * 1024) return json({ error: "These photos are too large for one AI assessment. Upload smaller or fewer photos." }, 413);
      const bytes = new Uint8Array(await imageBlob.arrayBuffer());
      let binary = "";
      for (let offset = 0; offset < bytes.length; offset += 0x8000) {
        binary += String.fromCharCode(...bytes.subarray(offset, Math.min(offset + 0x8000, bytes.length)));
      }
      const base64 = btoa(binary);
      imageParts.push({ type: "text", text: `Photo view: ${cleanText(photo.view_label, 80) || "Unlabeled view"}. Use this orientation when identifying front/rear and driver/passenger-side components.` });
      imageParts.push({
        type: "image_url",
        image_url: { url: `data:${photo.content_type};base64,${base64}`, detail: "high" },
      });
    }

    const vehicle = [damageCase.vehicle_year, damageCase.vehicle_make, damageCase.vehicle_model, damageCase.vehicle_trim].filter(Boolean).join(" ");
    const instructions = `Review these vehicle damage photos for a collision repair shop. Vehicle: ${vehicle || "not supplied"}. VIN: ${damageCase.vin || "not supplied"}. Mileage: ${damageCase.mileage ?? "not supplied"}.
Review up to eight uploaded photos. Each image is preceded by its labeled camera view (front, rear, driver side, passenger side, or damaged area). Use those labels to orient vehicle components consistently; do not guess driver/passenger orientation when it is unclear. Return ONLY a JSON object with this shape:
{
 "summary":"short plain-language visual summary",
 "overall_severity":"minor|moderate|severe|undetermined",
 "confidence":"low|medium|high",
 "safety_notes":["inspection items requiring technician attention"],
 "damage_areas":[
  {
   "panel":"visible panel or component",
   "damage_type":"scratch|dent|crack|broken|misalignment|possible_hidden_damage|other",
   "severity":"minor|moderate|severe|undetermined",
   "repair_action":"suggested inspect/repair/replace operation",
   "body_labor_hours":0,
   "paint_labor_hours":0,
   "mechanical_labor_hours":0,
   "parts_to_check":[{"description":"candidate component name","reason":"why inspect/replace","quantity":1}]
  }
 ]
}
Use conservative labor-hour ranges expressed as single numeric planning values, not a final quote. Return only components visibly damaged or reasonably implicated by the photos. Never infer a precise part number, OEM fitment, supplier price, hidden structural condition, frame measurement, airbag status, ADAS calibration requirement, or insurer approval from photos. If uncertain, state that inspection is required. Do not invent unseen damage. If photos are poor or no damage is visible, return undetermined severity, low confidence, and a request for better photos.`;

    const model = Deno.env.get("AUTOINTEL_DAMAGE_MODEL") || "meta/muse-ember";
    const response = await fetch("https://ai-gateway.vercel.sh/v1/chat/completions", {
      method: "POST",
      headers: { Authorization: `Bearer ${gatewayKey}`, "Content-Type": "application/json", "X-Vercel-AI-App-Name": "AutoIntel AI Collision" },
      body: JSON.stringify({
        model,
        messages: [{ role: "user", content: [{ type: "text", text: instructions }, ...imageParts] }],
        response_format: { type: "json_object" },
        temperature: 0.15,
        max_tokens: 2200,
      }),
      signal: AbortSignal.timeout(60000),
    });
    if (!response.ok) {
      const detail = await response.text().catch(() => "");
      console.error("Collision AI Gateway error", response.status, detail.slice(0, 400));
      return json({ error: response.status === 401 ? "AI Gateway authentication failed. Check the staging AI_GATEWAY_API_KEY secret." : "The AI model could not assess these photos. Try again or enter the estimate manually." }, 502);
    }

    const result = await response.json();
    const raw = result?.choices?.[0]?.message?.content;
    if (typeof raw !== "string" || !raw.trim()) return json({ error: "The AI provider returned an empty damage assessment." }, 502);
    let parsed: any;
    try { parsed = JSON.parse(raw); } catch { return json({ error: "The AI provider returned an unreadable damage assessment. Please retry." }, 502); }

    const assessment = {
      summary: cleanText(parsed.summary, 1800) || "Visual review completed. Technician inspection is required.",
      overall_severity: ["minor","moderate","severe","undetermined"].includes(parsed.overall_severity) ? parsed.overall_severity : "undetermined",
      confidence: ["low","medium","high"].includes(parsed.confidence) ? parsed.confidence : "low",
      safety_notes: Array.isArray(parsed.safety_notes) ? parsed.safety_notes.slice(0, 12).map((x: unknown) => cleanText(x, 300)).filter(Boolean) : [],
      damage_areas: Array.isArray(parsed.damage_areas) ? parsed.damage_areas.slice(0, 20).map((area: any) => ({
        panel: cleanText(area?.panel, 100) || "Area requiring inspection",
        damage_type: cleanText(area?.damage_type, 80) || "other",
        severity: ["minor","moderate","severe","undetermined"].includes(area?.severity) ? area.severity : "undetermined",
        repair_action: cleanText(area?.repair_action, 500) || "Inspect and document before repair",
        body_labor_hours: clampHours(area?.body_labor_hours),
        paint_labor_hours: clampHours(area?.paint_labor_hours),
        mechanical_labor_hours: clampHours(area?.mechanical_labor_hours),
        parts_to_check: Array.isArray(area?.parts_to_check) ? area.parts_to_check.slice(0, 8).map((part: any) => ({
          description: cleanText(typeof part === "string" ? part : part?.description, 160),
          reason: cleanText(part?.reason, 240),
          quantity: Math.min(20, Math.max(1, Math.round(Number(part?.quantity) || 1))),
        })).filter((part: any) => part.description) : [],
      })) : [],
    };
    if (!assessment.damage_areas.length) return json({ error: "No repairable damage areas were returned. Please add clearer photos or continue with a manual inspection." }, 422);

    const { error: updateError } = await db.from("collision_damage_cases").update({
      ai_assessment: assessment, ai_assessment_model: model, status: "analysed", updated_at: new Date().toISOString(),
    }).eq("id", damageCaseId).eq("organization_id", organizationId);
    if (updateError) return json({ error: "Assessment completed but could not be saved to the damage case." }, 500);

    return json({ assessment, model, damageCaseId, photoCount: photos.length });
  } catch (error) {
    console.error("Collision damage assessment failed", error);
    return json({ error: error instanceof Error ? error.message : "Unexpected collision assessment error." }, 500);
  }
});
