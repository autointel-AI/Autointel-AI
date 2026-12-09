import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.4";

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
      (host.startsWith("autointel-ai-mgqr-") && host.endsWith("-auto-29e4.vercel.app")) ||
      (host.startsWith("autointel-ai-r9ge-") && host.endsWith("-auto-29e4.vercel.app"))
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
const isUuid = (value: unknown): value is string =>
  typeof value === "string" && /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(value);
const isValidVin = (value: unknown): value is string =>
  typeof value === "string" && /^[A-HJ-NPR-Z0-9]{17}$/i.test(value);
const money = (value: unknown) => value == null ? null :
  Number(value).toLocaleString("en-US", { style: "currency", currency: "USD", maximumFractionDigits: 0 });

Deno.serve(async (request: Request) => {
  const origin = request.headers.get("origin");
  if (request.method === "OPTIONS") {
    if (origin && !isAllowedOrigin(origin)) return respond({ error: "Origin not allowed." }, 403, origin);
    return new Response("ok", { headers: headersFor(origin) });
  }
  if (request.method !== "POST") return respond({ error: "Method not allowed." }, 405, origin);
  if (origin && !isAllowedOrigin(origin)) return respond({ error: "Origin not allowed." }, 403, origin);

  const authorization = request.headers.get("Authorization") || "";
  if (!authorization.startsWith("Bearer ")) return respond({ error: "Sign in to import an auction vehicle." }, 401, origin);
  const url = Deno.env.get("SUPABASE_URL");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || Deno.env.get("SUPABASE_SECRET_KEY");
  if (!url || !serviceKey) return respond({ error: "Auction import service is not configured." }, 503, origin);

  const admin = createClient(url, serviceKey, { auth: { persistSession: false, autoRefreshToken: false } });
  try {
    const { data: authData, error: authError } = await admin.auth.getUser(authorization.slice(7));
    const user = authData?.user;
    if (authError || !user) return respond({ error: "Your session is invalid or expired. Please sign in again." }, 401, origin);

    const body = await request.json().catch(() => ({}));
    const organizationId = body.organization_id;
    const listingId = body.listing_id;
    if (!isUuid(organizationId) || !isUuid(listingId)) {
      return respond({ error: "A valid workspace and auction listing are required." }, 400, origin);
    }

    const { data: membership, error: membershipError } = await admin
      .from("organization_memberships")
      .select("role")
      .eq("organization_id", organizationId)
      .eq("user_id", user.id)
      .maybeSingle();
    if (membershipError) return respond({ error: "Could not verify your workspace access." }, 500, origin);
    if (!membership || !["owner", "admin"].includes(membership.role)) {
      return respond({ error: "Only a workspace owner or admin can import purchased auction vehicles." }, 403, origin);
    }

    const { data: listing, error: listingError } = await admin
      .from("dealer_auction_inventory")
      .select("*")
      .eq("id", listingId)
      .eq("organization_id", organizationId)
      .maybeSingle();
    if (listingError) return respond({ error: "Could not load the auction listing." }, 500, origin);
    if (!listing) return respond({ error: "The auction listing was not found in this workspace." }, 404, origin);
    if (listing.imported_vehicle_id) {
      const { data: linkedVehicle, error: linkedError } = await admin
        .from("vehicles").select("id").eq("id", listing.imported_vehicle_id)
        .eq("organization_id", organizationId).maybeSingle();
      if (linkedError) return respond({ error: "Could not verify the existing vehicle link." }, 500, origin);
      if (!linkedVehicle) return respond({ error: "The existing auction vehicle link is invalid. Contact support." }, 409, origin);
      return respond({ vehicle_id: linkedVehicle.id, already_imported: true }, 200, origin);
    }
    // Only import a completed purchase, never an ordinary auction listing or active bid.
    if (listing.purchase_status !== "purchased") {
      return respond({ error: "Only a confirmed purchased auction vehicle can be added to inventory." }, 409, origin);
    }

    // A listing is eligible only while its organization's provider connection is approved
    // and explicitly enabled for search/import. Requests and pending approvals are not live.
    const { data: connection, error: connectionError } = await admin
      .from("dealer_auction_connections")
      .select("status, enabled_for_search")
      .eq("organization_id", organizationId)
      .eq("auction_key", listing.auction_key)
      .maybeSingle();
    if (connectionError) return respond({ error: "Could not verify the auction provider connection." }, 500, origin);
    if (!connection || connection.status !== "connected" || connection.enabled_for_search !== true) {
      return respond({ error: "This auction provider is not connected and enabled for this workspace." }, 409, origin);
    }

    if (!isValidVin(listing.vin)) return respond({ error: "This auction listing does not contain a valid 17-character VIN." }, 422, origin);

    let vehicleId: string | null = null;
    const { data: existing, error: existingError } = await admin
      .from("vehicles").select("id").eq("organization_id", organizationId)
      .ilike("vin", listing.vin.toUpperCase()).maybeSingle();
    if (existingError) return respond({ error: "Could not check existing vehicle inventory." }, 500, origin);
    vehicleId = existing?.id || null;

    if (!vehicleId) {
      const notes = [
        "Purchased through " + String(listing.auction_key || "auction"),
        listing.auction_location ? "Auction location: " + listing.auction_location : null,
        listing.purchase_reference ? "Auction reference: " + listing.purchase_reference : null,
        listing.purchase_price != null ? "Purchase price: " + money(listing.purchase_price) : null,
        listing.auction_fees != null ? "Auction fees: " + money(listing.auction_fees) : null,
        listing.transport_cost != null ? "Transport: " + money(listing.transport_cost) : null,
        listing.title_status ? "Title status: " + listing.title_status : null,
      ].filter(Boolean).join("\n");
      const { data: inserted, error: insertError } = await admin.from("vehicles").insert({
        organization_id: organizationId,
        vin: listing.vin.toUpperCase(),
        year: listing.year,
        make: listing.make,
        model: listing.model,
        trim: listing.trim,
        mileage: listing.mileage,
        status: "in_stock",
        created_by: user.id,
        notes,
      }).select("id").single();
      if (insertError) {
        if (insertError.code !== "23505") {
          console.error("Auction vehicle insert failed", insertError.message);
          return respond({ error: "Could not add this vehicle to AutoIntel inventory." }, 500, origin);
        }
        const { data: racedVehicle, error: raceError } = await admin.from("vehicles")
          .select("id").eq("organization_id", organizationId).eq("vin", listing.vin.toUpperCase()).maybeSingle();
        if (raceError || !racedVehicle) return respond({ error: "A duplicate vehicle was detected but could not be resolved." }, 409, origin);
        vehicleId = racedVehicle.id;
      } else {
        vehicleId = inserted.id;
      }
    }

    const { data: updatedListing, error: updateError } = await admin
      .from("dealer_auction_inventory")
      .update({
        imported_vehicle_id: vehicleId,
        purchase_status: "imported",
        purchased_at: listing.purchased_at || new Date().toISOString(),
        updated_at: new Date().toISOString(),
      })
      .eq("id", listingId)
      .eq("organization_id", organizationId)
      .select("id")
      .maybeSingle();
    if (updateError || !updatedListing) {
      console.error("Auction listing link failed", updateError?.message || "listing not updated");
      return respond({ error: "The vehicle was saved, but its auction listing could not be linked. Refresh and try again." }, 500, origin);
    }
    return respond({ vehicle_id: vehicleId, already_imported: false }, 200, origin);
  } catch (error) {
    console.error("Auction import failed", error instanceof Error ? error.message : "unknown");
    return respond({ error: "Could not import this auction vehicle. Please try again." }, 500, origin);
  }
});
