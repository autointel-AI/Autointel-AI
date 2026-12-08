import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.4";

const allowedOrigins=new Set(["https://autointel-ai.online","https://www.autointel-ai.online"]);
const previewHost=(h:string)=>h==="autointel-ai-r9ge-3mba0kb9k-auto-29e4.vercel.app"||((h.startsWith("autointel-ai-r9ge-")||h.startsWith("autointel-ai-git-")||h.startsWith("autointel-ai-mgqr-"))&&h.endsWith("-auto-29e4.vercel.app"));
const allowed=(o:string|null)=>{if(!o)return false;try{const u=new URL(o);return u.protocol==="https:"&&(allowedOrigins.has(u.origin)||previewHost(u.hostname.toLowerCase()));}catch{return false;}};
const headers=(o:string|null)=>({"Access-Control-Allow-Origin":allowed(o)?o!:"https://autointel-ai.online","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"POST, OPTIONS","Vary":"Origin","Content-Type":"application/json"});
const respond=(b:unknown,s=200,o:string|null=null)=>new Response(JSON.stringify(b),{status:s,headers:headers(o)});
const stripePost=async(secret:string,values:URLSearchParams)=>{const r=await fetch("https://api.stripe.com/v1/billing_portal/sessions",{method:"POST",headers:{"Authorization":"Bearer "+secret,"Content-Type":"application/x-www-form-urlencoded"},body:values,signal:AbortSignal.timeout(20000)});const d=await r.json().catch(()=>({}));if(!r.ok){console.error("Stripe portal error",r.status,d?.error?.type||"unknown");throw new Error(d?.error?.message||"Billing portal could not be opened.");}return d;};
Deno.serve(async req=>{
 const origin=req.headers.get("origin");
 if(req.method==="OPTIONS")return origin&&!allowed(origin)?respond({error:"Origin not allowed."},403,origin):new Response("ok",{headers:headers(origin)});
 if(req.method!=="POST")return respond({error:"Method not allowed."},405,origin);
 if(origin&&!allowed(origin))return respond({error:"Origin not allowed."},403,origin);
 const auth=req.headers.get("Authorization")||"";
 if(!auth.startsWith("Bearer "))return respond({error:"Sign in to manage billing."},401,origin);
 const url=Deno.env.get("SUPABASE_URL"),service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")||Deno.env.get("SUPABASE_SECRET_KEY"),secret=Deno.env.get("STRIPE_SECRET_KEY");
 if(!url||!service)return respond({error:"Billing service configuration is incomplete."},503,origin);
 const stripeMode=Deno.env.get("STRIPE_MODE")||"test";
 const stripePrefix=stripeMode==="live"?"sk_live_":"sk_test_";
 if(!["test","live"].includes(stripeMode)||!secret||!secret.startsWith(stripePrefix))return respond({error:"The billing portal is not configured for the selected Stripe mode. No payment was taken."},503,origin);
 const admin=createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}});
 try{
  const {data:authData,error:authError}=await admin.auth.getUser(auth.slice(7)),user=authData?.user;
  if(authError||!user)return respond({error:"Your session is invalid or expired."},401,origin);
  const body=await req.json().catch(()=>({})),orgId=String(body.organization_id||"");
  if(!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(orgId))return respond({error:"A valid workspace is required."},400,origin);
  const {data:member,error:memberError}=await admin.from("organization_memberships").select("role").eq("organization_id",orgId).eq("user_id",user.id).maybeSingle();
  if(memberError)throw memberError;
  if(!member||!["owner","admin"].includes(member.role))return respond({error:"Only a workspace owner or admin can manage billing."},403,origin);
  const {data:profile,error:profileError}=await admin.from("billing_customer_profiles").select("stripe_customer_id").eq("organization_id",orgId).maybeSingle();
  if(profileError)throw profileError;
  if(!profile?.stripe_customer_id)return respond({error:"No AutoIntel billing customer exists for this workspace yet."},404,origin);
  const base="https://autointel-ai-r9ge-3mba0kb9k-auto-29e4.vercel.app";
  const result=await stripePost(secret,new URLSearchParams({customer:profile.stripe_customer_id,return_url:base+"/?billing=returned"}));
  if(!result.url)return respond({error:"Stripe did not return a billing portal URL."},502,origin);
  return respond({portal_url:result.url},200,origin);
 }catch(e){console.error("Billing portal request failed",e instanceof Error?e.message:"unknown");return respond({error:e instanceof Error?e.message:"Could not open billing portal."},500,origin);}
});
