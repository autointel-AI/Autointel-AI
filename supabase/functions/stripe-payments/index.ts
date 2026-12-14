import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.4";

const allowedOrigins = new Set(["https://autointel-ai.online","https://www.autointel-ai.online"]);
const isAllowedOrigin = (origin: string | null) => {
  if (!origin) return false;
  try {
    const parsed = new URL(origin);
    const host = parsed.hostname.toLowerCase();
    return parsed.protocol === "https:" && (
      allowedOrigins.has(parsed.origin) ||
      (host.startsWith("autointel-ai-mgqr-") && host.endsWith("-auto-29e4.vercel.app")) ||
      (host === "autointel-ai-r9ge.vercel.app" ||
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
const respond = (body: unknown, status=200, origin: string | null=null) =>
  new Response(JSON.stringify(body), {status,headers:headersFor(origin)});
const uuid = (value: unknown) => typeof value==="string" && /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(value);
const form = (values: Record<string,string>) => {
  const data=new URLSearchParams();
  for(const [key,value] of Object.entries(values)) data.set(key,value);
  return data;
};

const stripeRequest = async (path:string, secret:string, account?:string, body?:URLSearchParams) => {
  const response=await fetch("https://api.stripe.com/v1/"+path,{
    method:body?"POST":"GET",
    headers:{
      "Authorization":"Bearer "+secret,
      ...(account?{"Stripe-Account":account}:{}),
      ...(body?{"Content-Type":"application/x-www-form-urlencoded"}:{}),
    },
    body,
    signal:AbortSignal.timeout(25000),
  });
  const data=await response.json().catch(()=>({}));
  if(!response.ok) {
    console.error("Stripe API request failed",response.status,data?.error?.type||"unknown");
    throw new Error(data?.error?.message||"The payment processor could not complete the request.");
  }
  return data;
};

const verifyStripeSignature = async (rawBody:string, signature:string, secret:string) => {
  const parts=signature.split(",").map(x=>x.split("="));
  const timestamp=parts.find(x=>x[0]==="t")?.[1];
  const signatures=parts.filter(x=>x[0]==="v1").map(x=>x[1]);
  // Reject malformed timestamps before arithmetic: NaN would bypass the age comparison.
  if(!timestamp||!/^\d{1,12}$/.test(timestamp)||!signatures.length) return false;
  const seconds=Number(timestamp);
  if(!Number.isSafeInteger(seconds)||seconds<=0||Math.abs(Date.now()/1000-seconds)>300) return false;
  const key=await crypto.subtle.importKey("raw",new TextEncoder().encode(secret),{name:"HMAC",hash:"SHA-256"},false,["sign"]);
  const digest=await crypto.subtle.sign("HMAC",key,new TextEncoder().encode(timestamp+"."+rawBody));
  const expected=[...new Uint8Array(digest)].map(x=>x.toString(16).padStart(2,"0")).join("");
  return signatures.some(candidate=>candidate.length===expected.length && candidate.toLowerCase()===expected);
};

Deno.serve(async request=>{
  const origin=request.headers.get("origin");
  if(request.method==="OPTIONS") return new Response("ok",{headers:headersFor(origin)});
  if(request.method!=="POST") return respond({error:"Method not allowed"},405,origin);
  try {
    if(origin && !isAllowedOrigin(origin)) return respond({error:"Origin not allowed"},403,origin);
    const supabaseUrl=Deno.env.get("SUPABASE_URL");
    const serviceKey=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    const stripeSecret=Deno.env.get("STRIPE_SECRET_KEY");
    if(!supabaseUrl||!serviceKey||!stripeSecret) return respond({error:"Payment service configuration is incomplete."},503,origin);
    // Default to test credentials. Live processing requires an explicit server-side opt-in.
    const paymentMode=Deno.env.get("AUTOINTEL_STRIPE_MODE")||"test";
    if(!["test","live"].includes(paymentMode)||!stripeSecret.startsWith(paymentMode==="live"?"sk_live_":"sk_test_"))
      return respond({error:"Payment credentials do not match the configured payment mode."},503,origin);

    const admin=createClient(supabaseUrl,serviceKey,{auth:{persistSession:false,autoRefreshToken:false}});
    const webhookSecret=Deno.env.get("STRIPE_CONNECT_WEBHOOK_SECRET");

    const authorization=request.headers.get("authorization")||"";
    const token=authorization.replace(/^Bearer\s+/i,"");
    const isWebhook=request.headers.has("stripe-signature");
    if(isWebhook) {
      if(!webhookSecret) return respond({error:"Payment webhook is not configured."},503,origin);
      const raw=await request.text();
      if(!await verifyStripeSignature(raw,request.headers.get("stripe-signature")||"",webhookSecret))
        return respond({error:"Invalid webhook signature."},400,origin);
      const event=JSON.parse(raw);
      if(event.livemode!==(paymentMode==="live")) return respond({error:"Webhook payment mode mismatch."},400,origin);
      if(event.type==="account.updated") {
        const account=event.data?.object;
        const accountId=event.account;
        if(typeof accountId!=="string"||account?.id!==accountId) return respond({error:"Connected account metadata is incomplete."},400);
        const {error:accountUpdateError}=await admin.from("payment_provider_accounts").update({
          charges_enabled:Boolean(account.charges_enabled),payouts_enabled:Boolean(account.payouts_enabled),
          details_submitted:Boolean(account.details_submitted),
          onboarding_completed_at:account.details_submitted?new Date().toISOString():null,
          requirements_due:account.requirements?.currently_due||[],
          last_synced_at:new Date().toISOString(),updated_at:new Date().toISOString(),
        }).eq("provider","stripe").eq("provider_account_id",accountId);
        if(accountUpdateError) return respond({error:"Could not synchronize the connected account."},500);
        return respond({received:true,account_updated:true});
      }
      if(!["checkout.session.completed","checkout.session.async_payment_succeeded"].includes(event.type))
        return respond({received:true,ignored:true});
      const session=event.data?.object;
      if(session?.payment_status!=="paid") return respond({received:true,ignored:true});
      const accountId=event.account;
      const linkId=session?.metadata?.autointel_payment_link_id;
      const organizationId=session?.metadata?.autointel_organization_id;
      if(!accountId||!uuid(linkId)||!uuid(organizationId)) return respond({error:"Payment metadata is incomplete."},400);
      const {data:account,error:accountError}=await admin.from("payment_provider_accounts").select("provider_account_id,organization_id").eq("organization_id",organizationId).maybeSingle();
      if(accountError||!account||account.provider_account_id!==accountId) return respond({error:"Connected payment account could not be verified."},400);
      const {data:link,error:linkError}=await admin.from("ar_ap_payment_links").select("*").eq("id",linkId).eq("organization_id",organizationId).maybeSingle();
      if(linkError||!link||link.provider!=="stripe") return respond({error:"Payment link could not be verified."},404);
      if(typeof session.id!=="string"||!session.id.startsWith(paymentMode==="live"?"cs_live_":"cs_test_")||link.provider_reference!==session.id)
        return respond({error:"Checkout session does not match the recorded payment link."},409);
      if(link.status==="paid") return respond({received:true,already_processed:true});
      if(session.amount_total!==Math.round(Number(link.amount)*100)||session.currency!=="usd")
        return respond({error:"Paid amount does not match the invoice payment link."},409);
      const {data:doc,error:docError}=await admin.from("ar_ap_documents").select("id,total_amount,document_status,customer_id,document_number").eq("id",link.document_id).eq("organization_id",organizationId).maybeSingle();
      if(docError||!doc||doc.document_status!=="open") return respond({error:"Invoice is unavailable for payment posting."},409);
      const reference="stripe:"+session.id;
      const {data:existing,error:existingError}=await admin.from("ar_ap_payments").select("id,amount").eq("reference_number",reference).eq("organization_id",organizationId).eq("document_id",doc.id).eq("payment_method","card").maybeSingle();
      if(existingError) return respond({error:"Could not check payment idempotency."},500);
      if(existing&&Math.round(Number(existing.amount)*100)!==Number(session.amount_total)) return respond({error:"Recorded payment amount does not match Stripe."},409);
      let paymentId=existing?.id||null;
      if(!paymentId) {
        const [{data:paymentRows,error:paymentError},{data:adjustmentRows,error:adjustmentError}]=await Promise.all([
          admin.from("ar_ap_payments").select("amount").eq("document_id",doc.id),
          admin.from("ar_ap_adjustments").select("amount,adjustment_type").eq("document_id",doc.id).eq("status","applied"),
        ]);
        if(paymentError||adjustmentError) return respond({error:"Could not reconcile the invoice balance."},500);
        const paid=(paymentRows||[]).reduce((sum,row)=>sum+Number(row.amount),0);
        const adjustments=(adjustmentRows||[]).reduce((sum,row)=>sum+(row.adjustment_type==="credit_note"?-Number(row.amount):Number(row.amount)),0);
        const remaining=Math.max(0,Number(doc.total_amount)-paid+adjustments);
        if(Number(link.amount)>remaining+0.001) return respond({error:"Invoice balance changed after checkout was created. Payment needs manual reconciliation."},409);
        const {data:inserted,error:insertError}=await admin.from("ar_ap_payments").insert({
          organization_id:organizationId,document_id:doc.id,payment_date:new Date().toISOString().slice(0,10),
          amount:Number(session.amount_total)/100,payment_method:"card",reference_number:reference,
          notes:"Stripe Checkout payment "+session.id,created_by:link.created_by,
        }).select("id").single();
        if(insertError||!inserted) {
          // A concurrent request may already have posted this exact session.
          const {data:posted,error:postedError}=await admin.from("ar_ap_payments").select("id,amount").eq("reference_number",reference).eq("organization_id",organizationId).eq("document_id",doc.id).eq("payment_method","card").maybeSingle();
          if(postedError||!posted||Math.round(Number(posted.amount)*100)!==Number(session.amount_total)) {
            console.error("Payment ledger insert failed",insertError?.message);
            return respond({error:"Payment received by Stripe but ledger posting needs reconciliation."},500);
          }
          paymentId=posted.id;
        } else {
          paymentId=inserted.id;
        }
      }
      // Send a receipt only when the customer explicitly opted in to transactional billing email.
      if(paymentMode==="live"&&paymentId&&doc.customer_id) {
        const {data:customer}=await admin.from("customers").select("display_name,email,email_notifications_enabled,status").eq("id",doc.customer_id).eq("organization_id",organizationId).maybeSingle();
        if(customer?.status==="active"&&customer.email&&customer.email_notifications_enabled) {
          const {data:delivery,error:deliveryError}=await admin.from("payment_receipt_deliveries").select("*").eq("payment_id",paymentId).eq("organization_id",organizationId).eq("recipient_email",customer.email).maybeSingle();
          if(!deliveryError&&(!delivery||delivery.status==="failed"||delivery.status==="queued")) {
            let receipt=delivery;
            if(!receipt) {
              const {data:created}=await admin.from("payment_receipt_deliveries").insert({
                organization_id:organizationId,payment_id:paymentId,customer_id:doc.customer_id,
                recipient_email:customer.email,status:"queued",
              }).select("*").single();
              receipt=created;
            }
            // Do not send without a durable delivery record or retry beyond the provider deduplication window.
            const deliveryId=receipt?.id;
            if(deliveryId&&Date.now()-Date.parse(receipt.created_at)<23*60*60*1000) {
            try {
              const resendKey=Deno.env.get("RESEND_API_KEY");
              if(!resendKey) throw new Error("RESEND_API_KEY is not configured.");
              const from=Deno.env.get("RESEND_FROM_EMAIL")||"AutoIntel Receipts <receipts@autointel-ai.online>";
              const html=`<div style="font-family:Arial,sans-serif;color:#222;max-width:620px;margin:auto"><h2 style="color:#9b771d">Payment receipt</h2><p>Hello ${String(customer.display_name||"").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]||c))},</p><p>We received your payment of <strong>${(Number(session.amount_total)/100).toFixed(2)}</strong> for invoice <strong>${String(doc.document_number||doc.id.slice(0,8)).replace(/[&<>"']/g,"")}</strong>.</p><p>Payment reference: ${String(session.id).replace(/[&<>"']/g,"")}</p><p>Thank you for your business.</p><p style="color:#777;font-size:12px">This is a transactional payment receipt from AutoIntel.</p></div>`;
              const emailResponse=await fetch("https://api.resend.com/emails",{method:"POST",headers:{"Authorization":"Bearer "+resendKey,"Content-Type":"application/json","Idempotency-Key":"payment-receipt/"+deliveryId},body:JSON.stringify({from,to:[customer.email],subject:"Payment receipt · "+(doc.document_number||"AutoIntel invoice"),html}),signal:AbortSignal.timeout(20000)});
              const emailData=await emailResponse.json().catch(()=>({}));
              if(!emailResponse.ok) throw new Error(emailData?.message||"Receipt email delivery failed.");
              if(deliveryId) await admin.from("payment_receipt_deliveries").update({status:"sent",provider_reference:emailData.id||null,sent_at:new Date().toISOString(),error_message:null}).eq("id",deliveryId);
            } catch(receiptError) {
              console.error("Receipt email delivery failed",receiptError instanceof Error?receiptError.message:"unknown");
              if(deliveryId) await admin.from("payment_receipt_deliveries").update({status:"failed",error_message:String(receiptError instanceof Error?receiptError.message:"Email delivery failed").slice(0,500)}).eq("id",deliveryId);
            }
            }
          }
        }
      }
      const {error:updateError}=await admin.from("ar_ap_payment_links").update({
        status:"paid",provider_reference:session.id,checkout_url:session.url||link.checkout_url,
      }).eq("id",linkId).eq("organization_id",organizationId);
      if(updateError) return respond({error:"Payment was recorded but payment-link status needs reconciliation."},500);
      return respond({received:true,posted:true});
    }

    if(!token) return respond({error:"Authentication required."},401);
    const {data:userData,error:authError}=await admin.auth.getUser(token);
    const user=userData?.user;
    if(authError||!user) return respond({error:"Invalid or expired session."},401);
    const body=await request.json().catch(()=>({}));
    const action=String(body?.action||"");
    const organizationId=String(body?.organization_id||"");
    if(!uuid(organizationId)) return respond({error:"A valid organization is required."},400);
    const {data:membership,error:membershipError}=await admin.from("organization_memberships").select("role").eq("organization_id",organizationId).eq("user_id",user.id).maybeSingle();
    if(membershipError) throw membershipError;
    if(!membership) return respond({error:"Workspace membership required."},403);
    const isOwnerAdmin=["owner","admin"].includes(membership.role);
    let hasFinancialPermission=membership.role==="owner";
    if(membership.role!=="owner"){
      const {data:permissionProfile,error:permissionError}=await admin.from("organization_member_permissions").select("permissions").eq("organization_id",organizationId).eq("user_id",user.id).maybeSingle();
      if(permissionError) throw permissionError;
      hasFinancialPermission=permissionProfile?.permissions?.financials===true;
    }
    const appBase=(Deno.env.get("APP_BASE_URL")||"https://autointel-ai.online").replace(/\/+$/, "");

    if(action==="connect") {
      if(!isOwnerAdmin) return respond({error:"Only a workspace owner or admin can connect the payment provider."},403,origin);
      let {data:account,error:accountError}=await admin.from("payment_provider_accounts").select("*").eq("organization_id",organizationId).maybeSingle();
      if(accountError) throw accountError;
      if(!account) {
        const accountFields:Record<string,string>={
          type:"express",country:"US",
          "capabilities[card_payments][requested]":"true",
          "capabilities[transfers][requested]":"true",
          "metadata[autointel_organization_id]":organizationId,
        };
        if(user.email) accountFields.email=user.email;
        const created=await stripeRequest("accounts",stripeSecret,undefined,form(accountFields));
        const {data:saved,error:saveError}=await admin.from("payment_provider_accounts").insert({
          organization_id:organizationId,provider:"stripe",provider_account_id:created.id,
        }).select("*").single();
        if(saveError) throw saveError;
        account=saved;
      }
      const status=await stripeRequest("accounts/"+account.provider_account_id,stripeSecret);
      await admin.from("payment_provider_accounts").update({
        details_submitted:!!status.details_submitted,charges_enabled:!!status.charges_enabled,
        payouts_enabled:!!status.payouts_enabled,
        onboarding_completed_at:status.details_submitted?new Date().toISOString():null,
        updated_at:new Date().toISOString(),
      }).eq("organization_id",organizationId);
      if(status.charges_enabled&&status.details_submitted) return respond({connected:true,charges_enabled:true,payouts_enabled:!!status.payouts_enabled});
      const link=await stripeRequest("account_links",stripeSecret,undefined,form({
        account:account.provider_account_id,type:"account_onboarding",
        refresh_url:appBase+"/?stripe_onboarding=refresh",
        return_url:appBase+"/?stripe_onboarding=complete",
      }));
      return respond({connected:false,onboarding_url:link.url});
    }

    if(action==="checkout") {
      if(!hasFinancialPermission) return respond({error:"Your employee profile does not include financial and payment access."},403,origin);
      const documentId=String(body?.document_id||"");
      if(!uuid(documentId)) return respond({error:"Choose a valid invoice."},400,origin);
      const {data:account,error:accountError}=await admin.from("payment_provider_accounts").select("*").eq("organization_id",organizationId).maybeSingle();
      if(accountError) throw accountError;
      if(!account?.charges_enabled||!account.details_submitted) return respond({error:"Connect and finish Stripe onboarding before creating checkout links."},409,origin);
      const {data:doc,error:docError}=await admin.from("ar_ap_documents").select("*").eq("id",documentId).eq("organization_id",organizationId).eq("direction","receivable").eq("document_status","open").maybeSingle();
      if(docError||!doc) return respond({error:"Open customer invoice not found."},404,origin);
      if(doc.branch_id && !isOwnerAdmin) {
        const {data:branchAccess,error:branchError}=await admin.from("organization_branch_memberships")
          .select("id,department").eq("organization_id",organizationId).eq("branch_id",doc.branch_id).eq("user_id",user.id).maybeSingle();
        if(branchError||!branchAccess||!["general","finance","management"].includes(String(branchAccess.department||"general"))) {
          return respond({error:"This invoice belongs to a branch you are not assigned to."},403,origin);
        }
      }
      const [{data:paymentRows,error:paymentError},{data:adjustmentRows,error:adjustmentError}]=await Promise.all([
        admin.from("ar_ap_payments").select("amount").eq("document_id",documentId),
        admin.from("ar_ap_adjustments").select("amount,adjustment_type").eq("document_id",documentId).eq("status","applied"),
      ]);
      if(paymentError||adjustmentError) throw new Error("Could not calculate the current invoice balance.");
      const paid=(paymentRows||[]).reduce((sum,row)=>sum+Number(row.amount),0);
      const adjustments=(adjustmentRows||[]).reduce((sum,row)=>sum+(row.adjustment_type==="credit_note"?-Number(row.amount):Number(row.amount)),0);
      const amount=Math.round((Number(doc.total_amount)-paid+adjustments)*100)/100;
      if(amount<=0) return respond({error:"This invoice has no remaining balance."},409,origin);
      const {data:existing,error:existingError}=await admin.from("ar_ap_payment_links").select("*").eq("organization_id",organizationId).eq("document_id",documentId).eq("provider","stripe").eq("status","active").gt("expires_at",new Date().toISOString()).order("created_at",{ascending:false}).limit(1).maybeSingle();
      if(existingError) throw existingError;
      if(existing?.checkout_url) {
        if(Math.round(Number(existing.amount)*100)!==Math.round(amount*100))
          return respond({error:"An existing checkout has a different balance. Reconcile or expire it before creating another payment link."},409,origin);
        return respond({checkout_url:existing.checkout_url,payment_link_id:existing.id,reused:true});
      }
      const {data:link,error:linkError}=await admin.from("ar_ap_payment_links").insert({
        organization_id:organizationId,document_id:documentId,provider:"stripe",status:"draft",
        amount,currency:"USD",created_by:user.id,
      }).select("*").single();
      if(linkError) throw linkError;
      const values:Record<string,string>={
        mode:"payment",success_url:appBase+"/?payment=success",cancel_url:appBase+"/?payment=cancelled",
        "line_items[0][quantity]":"1","line_items[0][price_data][currency]":"usd",
        "line_items[0][price_data][unit_amount]":String(Math.round(amount*100)),
        "line_items[0][price_data][product_data][name]":"AutoIntel invoice "+(doc.document_number||doc.id.slice(0,8)),
        "metadata[autointel_payment_link_id]":link.id,"metadata[autointel_organization_id]":organizationId,
        "payment_intent_data[metadata][autointel_payment_link_id]":link.id,
        "payment_intent_data[metadata][autointel_organization_id]":organizationId,
      };
      const session=await stripeRequest("checkout/sessions",stripeSecret,account.provider_account_id,form(values));
      const expiresAt=session.expires_at?new Date(session.expires_at*1000).toISOString():null;
      const {error:updateError}=await admin.from("ar_ap_payment_links").update({
        provider_reference:session.id,checkout_url:session.url,status:"active",expires_at:expiresAt,
      }).eq("id",link.id).eq("organization_id",organizationId);
      if(updateError) throw updateError;
      return respond({checkout_url:session.url,payment_link_id:link.id,reused:false});
    }
    return respond({error:"Unsupported payment action."},400,origin);
  } catch(error) {
    console.error("Stripe payments request failed",error instanceof Error?error.message:"unknown error");
    return respond({error:error instanceof Error?error.message:"Payment service could not complete the request."},500,origin);
  }
});
