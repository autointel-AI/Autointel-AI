import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.4";

const respond=(body:unknown,status=200)=>new Response(JSON.stringify(body),{status,headers:{"Content-Type":"application/json"}});
const constantTimeEqual=(a:string,b:string)=>{if(a.length!==b.length)return false;let diff=0;for(let i=0;i<a.length;i++)diff|=a.charCodeAt(i)^b.charCodeAt(i);return diff===0;};
const verifySignature=async(raw:string,header:string,secret:string)=>{
 const parts=header.split(",").map(x=>x.trim().split("=")),timestamp=parts.find(x=>x[0]==="t")?.[1],signatures=parts.filter(x=>x[0]==="v1").map(x=>x[1]);
 if(!timestamp||!/^\d+$/.test(timestamp)||Math.abs(Date.now()/1000-Number(timestamp))>300||!signatures.length)return false;
 const key=await crypto.subtle.importKey("raw",new TextEncoder().encode(secret),{name:"HMAC",hash:"SHA-256"},false,["sign"]);
 const digest=await crypto.subtle.sign("HMAC",key,new TextEncoder().encode(timestamp+"."+raw));
 const expected=[...new Uint8Array(digest)].map(x=>x.toString(16).padStart(2,"0")).join("");
 return signatures.some(x=>constantTimeEqual(x.toLowerCase(),expected));
};
const stripeGet=async(path:string,secret:string)=>{const r=await fetch("https://api.stripe.com/v1/"+path,{headers:{Authorization:"Bearer "+secret},signal:AbortSignal.timeout(20000)});const d=await r.json().catch(()=>({}));if(!r.ok)throw new Error(d?.error?.message||"Stripe subscription could not be verified.");return d;};
const mapStatus=(s:string)=>s==="active"?"active":s==="trialing"?"trialing":s==="past_due"||s==="unpaid"?"past_due":s==="canceled"?"cancelled":"suspended";
Deno.serve(async req=>{
 if(req.method!=="POST")return respond({error:"Method not allowed."},405);
 const webhookSecret=Deno.env.get("STRIPE_BILLING_WEBHOOK_SECRET"),stripeSecret=Deno.env.get("STRIPE_SECRET_KEY"),url=Deno.env.get("SUPABASE_URL"),service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")||Deno.env.get("SUPABASE_SECRET_KEY");
 const stripeMode=Deno.env.get("STRIPE_MODE")||"test";
 const stripePrefix=stripeMode==="live"?"sk_live_":"sk_test_";
 if(!["test","live"].includes(stripeMode)||!webhookSecret||!stripeSecret||!stripeSecret.startsWith(stripePrefix)||!url||!service)return respond({error:"Billing webhook is not configured for the selected Stripe mode."},503);
 const raw=await req.text();
 if(!await verifySignature(raw,req.headers.get("stripe-signature")||"",webhookSecret))return respond({error:"Invalid Stripe webhook signature."},400);
 let event:any;try{event=JSON.parse(raw);}catch{return respond({error:"Invalid webhook payload."},400);}
 if(typeof event.id!=="string"||!event.id||typeof event.type!=="string"||!event.type)return respond({error:"Webhook event identity is missing."},400);
 const admin=createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}});
 const {data:prior}=await admin.from("billing_webhook_events").select("id,processed_at,processing_status").eq("stripe_event_id",String(event.id||"")).maybeSingle();
 if(prior?.processed_at)return respond({received:true,already_processed:true});
 if(!prior){
  const {error}=await admin.from("billing_webhook_events").insert({stripe_event_id:String(event.id||""),event_type:String(event.type||"unknown"),processing_status:"received"});
  if(error&&error.code!=="23505")return respond({error:"Could not record webhook event."},500);
 }
 try{
  const obj=event.data?.object||{};
  const persistSubscription=async(sub:any,metadata:any,customerId:string)=>{
   const orgId=String(metadata?.autointel_organization_id||""),itemType=String(metadata?.autointel_item_type||""),itemId=String(metadata?.autointel_item_id||""),interval=String(metadata?.autointel_billing_interval||"");
   if(!orgId||!itemId||!["plan","module"].includes(itemType)||!["monthly","annual"].includes(interval))throw new Error("Subscription metadata is incomplete.");
   const {data:profile,error:profileError}=await admin.from("billing_customer_profiles").select("organization_id").eq("organization_id",orgId).eq("stripe_customer_id",customerId).maybeSingle();
   if(profileError||!profile)throw new Error("Stripe customer is not linked to the subscription workspace.");
   const priceId=sub.items?.data?.[0]?.price?.id;
   if(!priceId)throw new Error("Stripe subscription has no recurring price.");
   const start=sub.current_period_start?new Date(sub.current_period_start*1000).toISOString():new Date().toISOString();
   const renew=sub.current_period_end?new Date(sub.current_period_end*1000).toISOString():null;
   const status=mapStatus(String(sub.status||"incomplete"));
   const common={organization_id:orgId,status,billing_interval:interval,agreed_price_cents:sub.items?.data?.[0]?.price?.unit_amount??null,currency:String(sub.currency||"usd").toUpperCase(),external_subscription_id:String(sub.id),starts_at:start,renews_at:renew,ends_at:status==="cancelled"?(renew||new Date().toISOString()):null,updated_at:new Date().toISOString()};
   if(itemType==="plan"){
    const {data:plan,error}=await admin.from("subscription_plans").select("id,stripe_monthly_price_id,stripe_annual_price_id").eq("id",itemId).eq("is_active",true).maybeSingle();
    if(error||!plan)throw new Error("Subscription plan could not be verified.");
    const configured=interval==="annual"?plan.stripe_annual_price_id:plan.stripe_monthly_price_id;
    if(configured!==priceId)throw new Error("Stripe price does not match the approved platform plan.");
    const {error:upsertError}=await admin.from("organization_plan_subscriptions").upsert({...common,plan_id:plan.id},{onConflict:"organization_id,plan_id"});
    if(upsertError)throw upsertError;
   }else{
    const {data:product,error}=await admin.from("subscription_catalog").select("id,product_type,stripe_monthly_price_id,stripe_annual_price_id").eq("id",itemId).eq("is_active",true).maybeSingle();
    if(error||!product||!["platform_module","service_addon"].includes(product.product_type))throw new Error("AutoIntel module could not be verified.");
    const configured=interval==="annual"?product.stripe_annual_price_id:product.stripe_monthly_price_id;
    if(configured!==priceId)throw new Error("Stripe price does not match the approved AutoIntel module.");
    const {error:upsertError}=await admin.from("organization_subscriptions").upsert({...common,catalog_product_id:product.id},{onConflict:"organization_id,catalog_product_id"});
    if(upsertError)throw upsertError;
   }
  };
  if(event.type==="checkout.session.completed"||event.type==="checkout.session.async_payment_succeeded"){
   const metadata=obj.metadata||{};
   if(obj.mode!=="subscription"||!metadata.autointel_organization_id){
    // This endpoint may receive unrelated Stripe checkout events; only process
    // sessions explicitly created by AutoIntel SaaS billing.
   }else{
    if(!obj.subscription||!obj.customer)throw new Error("AutoIntel subscription checkout is missing its Stripe subscription or customer.");
    const sub=await stripeGet("subscriptions/"+encodeURIComponent(String(obj.subscription)),stripeSecret);
   await persistSubscription(sub,metadata,String(obj.customer));
    const {error:checkoutUpdateError}=await admin.from("billing_checkout_sessions").update({status:"completed",updated_at:new Date().toISOString()}).eq("stripe_checkout_session_id",String(obj.id));
    if(checkoutUpdateError)throw checkoutUpdateError;
   }
  }else if(["customer.subscription.created","customer.subscription.updated","customer.subscription.deleted"].includes(event.type)){
   if(!(obj.metadata||{}).autointel_organization_id){
    // Ignore subscriptions not created by AutoIntel.
   }else{
    if(!obj.customer)throw new Error("AutoIntel subscription event has no Stripe customer.");
    await persistSubscription(obj,obj.metadata||{},String(obj.customer));
   }
  }else if(event.type==="invoice.payment_succeeded"||event.type==="invoice.payment_failed"){
   const parentSub=obj.parent?.subscription_details?.subscription;
   const subId=typeof obj.subscription==="string"?obj.subscription:obj.subscription?.id||(typeof parentSub==="string"?parentSub:parentSub?.id);
   const customerId=typeof obj.customer==="string"?obj.customer:obj.customer?.id;
   if(subId&&customerId){
    const sub=await stripeGet("subscriptions/"+encodeURIComponent(String(subId)),stripeSecret);
    if((sub.metadata||{}).autointel_organization_id)await persistSubscription(sub,sub.metadata||{},String(customerId));
   }
  }else if(event.type==="checkout.session.expired"){
   await admin.from("billing_checkout_sessions").update({status:"expired",updated_at:new Date().toISOString()}).eq("stripe_checkout_session_id",String(obj.id));
  }
  const {error:processedError}=await admin.from("billing_webhook_events").update({processed_at:new Date().toISOString(),processing_status:"processed",error_message:null}).eq("stripe_event_id",String(event.id));
  if(processedError)throw processedError;
  return respond({received:true,processed:true});
 }catch(error){
  const message=error instanceof Error?error.message:"Webhook processing failed.";
  console.error("AutoIntel billing webhook failed",message);
  await admin.from("billing_webhook_events").update({processing_status:"failed",error_message:message.slice(0,500)}).eq("stripe_event_id",String(event.id));
  return respond({error:"Webhook event could not be processed and will need retry."},500);
 }
});
