import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.4";

const allowedOrigins = new Set(["https://autointel-ai.online","https://www.autointel-ai.online"]);
const allowedPreviewHost = (host:string) => host === "autointel-ai-r9ge-3mba0kb9k-auto-29e4.vercel.app" ||
  ((host.startsWith("autointel-ai-r9ge-") || host.startsWith("autointel-ai-git-") || host.startsWith("autointel-ai-mgqr-")) && host.endsWith("-auto-29e4.vercel.app"));
const isAllowedOrigin = (origin:string|null) => {
  if(!origin) return false;
  try { const u=new URL(origin); return u.protocol==="https:" && (allowedOrigins.has(u.origin)||allowedPreviewHost(u.hostname.toLowerCase())); } catch { return false; }
};
const headersFor=(origin:string|null)=>({"Access-Control-Allow-Origin":isAllowedOrigin(origin)?origin!:"https://autointel-ai.online","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"POST, OPTIONS","Vary":"Origin","Content-Type":"application/json"});
const respond=(body:unknown,status=200,origin:string|null=null)=>new Response(JSON.stringify(body),{status,headers:headersFor(origin)});
const uuid=(v:unknown)=>typeof v==="string"&&/^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(v);
const stripeRequest=async(path:string,secret:string,body?:URLSearchParams,idempotencyKey?:string)=>{
 const response=await fetch("https://api.stripe.com/v1/"+path,{method:body?"POST":"GET",headers:{"Authorization":"Bearer "+secret,...(body?{"Content-Type":"application/x-www-form-urlencoded"}:{}),...(idempotencyKey?{"Idempotency-Key":idempotencyKey}:{})},body,signal:AbortSignal.timeout(20000)});
 const data=await response.json().catch(()=>({}));
 if(!response.ok){console.error("Stripe API error",response.status,data?.error?.type||"unknown");throw new Error(data?.error?.message||"Stripe could not complete the billing request.");}
 return data;
};
Deno.serve(async request=>{
 const origin=request.headers.get("origin");
 if(request.method==="OPTIONS") return origin&&!isAllowedOrigin(origin)?respond({error:"Origin not allowed."},403,origin):new Response("ok",{headers:headersFor(origin)});
 if(request.method!=="POST") return respond({error:"Method not allowed."},405,origin);
 if(origin&&!isAllowedOrigin(origin)) return respond({error:"Origin not allowed."},403,origin);
 const authorization=request.headers.get("Authorization")||"";
 if(!authorization.startsWith("Bearer ")) return respond({error:"Sign in to manage subscriptions."},401,origin);
 const url=Deno.env.get("SUPABASE_URL"),serviceKey=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")||Deno.env.get("SUPABASE_SECRET_KEY");
 const stripeSecret=Deno.env.get("STRIPE_SECRET_KEY");
 if(!url||!serviceKey) return respond({error:"Billing service configuration is incomplete."},503,origin);
 // Default to test mode. Production must explicitly set STRIPE_MODE=live and use a matching live key.
 const stripeMode=Deno.env.get("STRIPE_MODE")||"test";
 const stripePrefix=stripeMode==="live"?"sk_live_":"sk_test_";
 if(!["test","live"].includes(stripeMode)||!stripeSecret||!stripeSecret.startsWith(stripePrefix)) return respond({error:"Secure subscription checkout is not configured for the selected Stripe mode. No payment was taken."},503,origin);
 const admin=createClient(url,serviceKey,{auth:{persistSession:false,autoRefreshToken:false}});
 try{
  const token=authorization.slice(7),{data:authData,error:authError}=await admin.auth.getUser(token);
  const user=authData?.user;
  if(authError||!user) return respond({error:"Your session is invalid or expired. Please sign in again."},401,origin);
  const body=await request.json().catch(()=>({}));
  const organizationId=String(body.organization_id||"");
  const interval=String(body.billing_interval||"monthly");
  const planCode=typeof body.plan_code==="string"?body.plan_code:"";
  const productCode=typeof body.product_code==="string"?body.product_code:"";
  if(!uuid(organizationId)||!["monthly","annual"].includes(interval)||(Boolean(planCode)===Boolean(productCode))) return respond({error:"Choose one valid plan or module and billing interval."},400,origin);
  const {data:membership,error:membershipError}=await admin.from("organization_memberships").select("role").eq("organization_id",organizationId).eq("user_id",user.id).maybeSingle();
  if(membershipError) throw membershipError;
  if(!membership||!["owner","admin"].includes(membership.role)) return respond({error:"Only a workspace owner or admin can start subscription checkout."},403,origin);
  const {data:org,error:orgError}=await admin.from("organizations").select("id,name,is_founding_owner").eq("id",organizationId).maybeSingle();
  if(orgError||!org) return respond({error:"Workspace could not be verified."},404,origin);
  let itemType:"plan"|"module",itemId:string,priceId:string|null,amount:number|null,itemName:string;
  if(planCode){
   const {data:plan,error}=await admin.from("subscription_plans").select("id,plan_code,plan_name,monthly_price_cents,annual_price_cents,pricing_status,stripe_monthly_price_id,stripe_annual_price_id,is_active").eq("plan_code",planCode).eq("is_active",true).maybeSingle();
   if(error) throw error;
   if(!plan) return respond({error:"The selected platform plan is not available."},404,origin);
   if(org.is_founding_owner) return respond({error:"Prestige Automotive has permanent no-fee access to AutoIntel platform plans and modules."},409,origin);
   if(plan.pricing_status==="quote_required") return respond({error:"This platform plan requires a custom quote and cannot be purchased online."},409,origin);
   const {data:activeRows,error:activeError}=await admin.from("organization_plan_subscriptions").select("id,ends_at").eq("organization_id",organizationId).eq("plan_id",plan.id).in("status",["active","trialing","past_due"]);
   if(activeError)throw activeError;
   if((activeRows||[]).some(row=>!row.ends_at||new Date(row.ends_at).getTime()>Date.now()))return respond({error:"This workspace already has an active subscription to that plan."},409,origin);
   itemType="plan";itemId=plan.id;itemName=plan.plan_name;
   priceId=interval==="annual"?plan.stripe_annual_price_id:plan.stripe_monthly_price_id;
   amount=interval==="annual"?(plan.annual_price_cents??(plan.monthly_price_cents==null?null:Math.round(plan.monthly_price_cents*12*0.85))):plan.monthly_price_cents;
  }else{
   const {data:product,error}=await admin.from("subscription_catalog").select("id,product_code,product_name,product_type,monthly_price_cents,annual_price_cents,pricing_status,requires_vendor_account,stripe_monthly_price_id,stripe_annual_price_id,is_active").eq("product_code",productCode).eq("is_active",true).maybeSingle();
   if(error) throw error;
   if(!product) return respond({error:"The selected module is not available."},404,origin);
   if(product.product_type==="software_integration"||product.pricing_status==="quote_required"||product.requires_vendor_account) return respond({error:"This third-party integration requires vendor approval and a separate quote. It cannot be purchased through AutoIntel checkout."},409,origin);
   if(!["platform_module","service_addon"].includes(product.product_type)) return respond({error:"This catalog item is not eligible for online checkout."},409,origin);
   if(org.is_founding_owner) return respond({error:"Prestige Automotive has permanent no-fee access to first-party AutoIntel modules. Third-party charges are handled separately."},409,origin);
   const {data:activeRows,error:activeError}=await admin.from("organization_subscriptions").select("id,ends_at").eq("organization_id",organizationId).eq("catalog_product_id",product.id).in("status",["active","trialing"]);
   if(activeError)throw activeError;
   if((activeRows||[]).some(row=>!row.ends_at||new Date(row.ends_at).getTime()>Date.now()))return respond({error:"This workspace already has an active subscription to that module."},409,origin);
   itemType="module";itemId=product.id;itemName=product.product_name;
   priceId=interval==="annual"?product.stripe_annual_price_id:product.stripe_monthly_price_id;
   amount=interval==="annual"?(product.annual_price_cents??(product.monthly_price_cents==null?null:Math.round(product.monthly_price_cents*12*0.85))):product.monthly_price_cents;
  }
  if(!priceId||!Number.isInteger(amount)||Number(amount)<=0) return respond({error:"This plan or module is not connected to an approved Stripe test price yet. No payment was taken."},503,origin);
  const price=await stripeRequest("prices/"+encodeURIComponent(priceId),stripeSecret);
  const expectedInterval=interval==="annual"?"year":"month";
  if(!price.active||price.currency!=="usd"||price.unit_amount!==amount||price.recurring?.interval!==expectedInterval) return respond({error:"The configured Stripe test price does not match AutoIntel's approved price. Checkout is blocked."},409,origin);
  let {data:customer,error:customerError}=await admin.from("billing_customer_profiles").select("stripe_customer_id,billing_email").eq("organization_id",organizationId).maybeSingle();
  if(customerError) throw customerError;
  let customerId=customer?.stripe_customer_id||"";
  if(!customerId){
   const customerBody=new URLSearchParams({name:org.name, "metadata[autointel_organization_id]":organizationId});
   if(user.email)customerBody.set("email",user.email);
   const created=await stripeRequest("customers",stripeSecret,customerBody,"autointel-customer-"+organizationId);
   customerId=String(created.id||"");
   if(!customerId) throw new Error("Stripe did not return a customer record.");
   const {error:saveCustomerError}=await admin.from("billing_customer_profiles").upsert({organization_id:organizationId,stripe_customer_id:customerId,billing_email:user.email||null,updated_at:new Date().toISOString()},{onConflict:"organization_id"});
   if(saveCustomerError) throw saveCustomerError;
  }
  const checkoutQuery=itemType==="plan"
   ?admin.from("billing_checkout_sessions").select("checkout_url,stripe_checkout_session_id").eq("organization_id",organizationId).eq("item_type","plan").eq("plan_id",itemId).eq("status","open").gt("expires_at",new Date().toISOString()).order("created_at",{ascending:false}).limit(1).maybeSingle()
   :admin.from("billing_checkout_sessions").select("checkout_url,stripe_checkout_session_id").eq("organization_id",organizationId).eq("item_type","module").eq("catalog_product_id",itemId).eq("status","open").gt("expires_at",new Date().toISOString()).order("created_at",{ascending:false}).limit(1).maybeSingle();
  const {data:openCheckout,error:openCheckoutError}=await checkoutQuery;
  if(openCheckoutError)throw openCheckoutError;
  if(openCheckout?.checkout_url)return respond({checkout_url:openCheckout.checkout_url,session_id:openCheckout.stripe_checkout_session_id,item_name:itemName,reused:true},200,origin);
  const previewBase="https://autointel-ai-r9ge-3mba0kb9k-auto-29e4.vercel.app";
  const configuredBase=(Deno.env.get("APP_BASE_URL")||previewBase).replace(/\/+$/,"");
  const parsedBase=new URL(configuredBase);
  if(parsedBase.protocol!=="https:"||!allowedPreviewHost(parsedBase.hostname)) return respond({error:"Billing return URL is not an approved AutoIntel host."},503,origin);
  const metadata:Record<string,string>={autointel_organization_id:organizationId,autointel_item_type:itemType,autointel_item_id:itemId,autointel_billing_interval:interval,autointel_user_id:user.id};
  const values=new URLSearchParams({mode:"subscription",customer:customerId,success_url:configuredBase+"/?billing=success&session_id={CHECKOUT_SESSION_ID}",cancel_url:configuredBase+"/?billing=cancelled",allow_promotion_codes:"true","line_items[0][price]":priceId,"line_items[0][quantity]":"1",client_reference_id:organizationId});
  for(const [key,value] of Object.entries(metadata)){values.set("metadata["+key+"]",value);values.set("subscription_data[metadata]["+key+"]",value);}
  const session=await stripeRequest("checkout/sessions",stripeSecret,values,"autointel-checkout-"+organizationId+"-"+itemType+"-"+itemId+"-"+interval+"-"+Math.floor(Date.now()/60000));
  if(!session.url||!session.id) throw new Error("Stripe did not return a secure checkout URL.");
  const {error:logError}=await admin.from("billing_checkout_sessions").insert({organization_id:organizationId,item_type:itemType,plan_id:itemType==="plan"?itemId:null,catalog_product_id:itemType==="module"?itemId:null,billing_interval:interval,stripe_checkout_session_id:session.id,stripe_customer_id:customerId,checkout_url:session.url,status:"open",expires_at:session.expires_at?new Date(session.expires_at*1000).toISOString():null,created_by:user.id});
  if(logError) console.error("Checkout audit record could not be saved",logError.message);
  return respond({checkout_url:session.url,session_id:session.id,item_name:itemName},200,origin);
 }catch(error){
  console.error("Subscription checkout failed",error instanceof Error?error.message:"unknown");
  return respond({error:error instanceof Error?error.message:"Could not start secure subscription checkout."},500,origin);
 }
});
