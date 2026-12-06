import React, { useCallback, useEffect, useMemo, useState } from "react";

const gold="#d4af37";
const panel={background:"#151515",border:"1px solid #57451d",borderRadius:14,padding:18};
const button={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:8,padding:"10px 14px",fontWeight:800,cursor:"pointer"};
const muted={color:"#aaa",fontSize:13};
const money=c=>c==null?"Contact us":new Intl.NumberFormat("en-US",{style:"currency",currency:"USD",maximumFractionDigits:0}).format(c/100);
const annualFromMonthly=c=>c==null?null:Math.round(c*12*.85);

export default function SubscriptionCenter({supabase,org,user,isFoundingOwner=false}){
 const [plans,setPlans]=useState([]);
 const [catalog,setCatalog]=useState([]);
 const [requests,setRequests]=useState([]);
 const [subscriptions,setSubscriptions]=useState([]);
 const [planSubscriptions,setPlanSubscriptions]=useState([]);
 const [interval,setInterval]=useState("monthly");
 const [busy,setBusy]=useState(false);
 const [error,setError]=useState("");
 const [notice,setNotice]=useState("");
 const [canManage,setCanManage]=useState(false);
 const [loaded,setLoaded]=useState(false);

 const load=useCallback(async()=>{
  if(!org?.id||!user?.id)return;
  setBusy(true);setError("");
  try{
   const [p,c,r,s,m,ps]=await Promise.all([
    supabase.from("subscription_plans").select("*").eq("is_active",true).order("monthly_price_cents",{ascending:true,nullsFirst:false}),
    supabase.from("subscription_catalog").select("*").eq("is_active",true).order("product_name"),
    supabase.from("organization_subscription_requests").select("*").eq("organization_id",org.id).order("created_at",{ascending:false}).limit(30),
    supabase.from("organization_subscriptions").select("id,catalog_product_id,status,billing_interval,agreed_price_cents,renews_at,ends_at").eq("organization_id",org.id),
    supabase.from("organization_memberships").select("role").eq("organization_id",org.id).eq("user_id",user.id).maybeSingle(),
    supabase.from("organization_plan_subscriptions").select("id,status,billing_interval,agreed_price_cents,renews_at,ends_at,subscription_plans(plan_code,plan_name)").eq("organization_id",org.id)
   ]);
   for(const x of [p,c,r,s,m,ps])if(x.error)throw x.error;
   setPlans(p.data||[]);setCatalog(c.data||[]);setRequests(r.data||[]);setSubscriptions(s.data||[]);setPlanSubscriptions(ps.data||[]);
   setCanManage(["owner","admin"].includes(m.data?.role||""));
  }catch(e){setError(e.message||"Could not load subscription information.");}
  finally{setBusy(false);setLoaded(true);}
 },[supabase,org?.id,user?.id]);

 useEffect(()=>{load();},[load]);

 const pendingKeys=useMemo(()=>new Set(requests.filter(x=>x.status==="pending").map(x=>x.plan_id||x.catalog_product_id)),[requests]);
 const productById=useMemo(()=>Object.fromEntries(catalog.map(x=>[x.id,x])),[catalog]);
 const planById=useMemo(()=>Object.fromEntries(plans.map(x=>[x.id,x])),[plans]);
 const isCurrentSubscription=x=>["active","trialing","past_due"].includes(x.status)&&(!x.ends_at||new Date(x.ends_at).getTime()>Date.now());
 const activeByProduct=useMemo(()=>Object.fromEntries(subscriptions.filter(isCurrentSubscription).map(x=>[x.catalog_product_id,x])),[subscriptions]);
 const activePlans=useMemo(()=>planSubscriptions.filter(isCurrentSubscription),[planSubscriptions]);
 const hasExpiredTrial=useMemo(()=>planSubscriptions.some(x=>x.status==="trialing"&&x.ends_at&&new Date(x.ends_at).getTime()<=Date.now()),[planSubscriptions]);

 const startCheckout=async(item,kind="module")=>{
  if(!canManage||!item)return;
  const itemCode=kind==="plan"?item.plan_code:item.product_code;
  if(!itemCode)return;
  setBusy(true);setError("");setNotice("");
  try{
   const {data:{session}}=await supabase.auth.getSession();
   if(!session?.access_token)throw new Error("Please sign in again before checkout.");
   const payload={organization_id:org.id,billing_interval:interval,...(kind==="plan"?{plan_code:itemCode}:{product_code:itemCode})};
   const {data,error:e}=await supabase.functions.invoke("billing-checkout",{
    body:payload,
    headers:{Authorization:"Bearer "+session.access_token}
   });
   if(e)throw e;
   if(!data?.checkout_url)throw new Error(data?.error||"Checkout link was not returned.");
   window.location.assign(data.checkout_url);
  }catch(e){setError(e.message||"Could not start secure checkout.");}
  finally{setBusy(false);}
 };
 const openBillingPortal=async()=>{
  if(!canManage)return;
  setBusy(true);setError("");
  try{
   const {data:{session}}=await supabase.auth.getSession();
   if(!session?.access_token)throw new Error("Please sign in again.");
   const {data,error:e}=await supabase.functions.invoke("billing-portal",{
    body:{organization_id:org.id},
    headers:{Authorization:"Bearer "+session.access_token}
   });
   if(e)throw e;
   if(!data?.portal_url)throw new Error(data?.error||"Billing portal is not available yet.");
   window.location.assign(data.portal_url);
  }catch(e){setError(e.message||"Could not open billing portal.");}
  finally{setBusy(false);}
 };
 const request=async({type,plan,product})=>{
  if(isFoundingOwner&&type!=="integration"){setError("Prestige Automotive receives all AutoIntel platform modules without AutoIntel subscription fees. Third-party integrations are handled separately.");return;}
  if(!canManage){setError("Only an organization owner or admin can request subscription changes.");return;}
  setBusy(true);setError("");setNotice("");
  try{
   const price=plan?(interval==="annual"?(plan.annual_price_cents??annualFromMonthly(plan.monthly_price_cents)):plan.monthly_price_cents)
    :(product?(interval==="annual"?(product.annual_price_cents??annualFromMonthly(product.monthly_price_cents)):product.monthly_price_cents):null);
   const payload={organization_id:org.id,request_type:type,plan_id:plan?.id||null,catalog_product_id:product?.id||null,billing_interval:interval,requested_price_cents:price,created_by:user.id,status:"pending"};
   const {error:e}=await supabase.from("organization_subscription_requests").insert(payload);
   if(e)throw e;
   setNotice("Your request was submitted. It is pending review; no payment has been taken and no module access has changed.");
   await load();
  }catch(e){setError(e.message||"Could not submit the request.");}
  finally{setBusy(false);}
 };

 const sectionTitle={fontSize:24,color:gold,margin:"0 0 8px"};
 const chip={display:"inline-block",border:"1px solid #65501f",borderRadius:20,padding:"5px 9px",fontSize:11,color:"#e5ce80"};
 const moduleGroups=[
  {title:"Automotive business modules",types:["platform_module","service_addon"]},
  {title:"Third-party software integrations",types:["software_integration"]}
 ];
 const visibleModuleGroups=isFoundingOwner?moduleGroups.filter(group=>group.types.includes("software_integration")):moduleGroups;

 return <div style={{display:"grid",gap:18}}>
  <div>
   <h1 style={sectionTitle}>Subscription Center</h1>
   <p style={muted}>{isFoundingOwner?"Prestige Automotive has permanent founding-owner access to all AutoIntel platform modules with no AutoIntel subscription fees. Third-party software, vehicle-history reports, payment processing and other external providers may charge separately.":"Review platform plans and modules, start secure checkout where a Stripe price is configured, and track your workspace trial. Items without an approved price remain request-only. Third-party integrations require separate vendor approval."}</p>
  </div>
  {error&&<div role="alert" style={{...panel,borderColor:"#8d3535",color:"#ffaaaa"}}>{error}</div>}
  {notice&&<div role="status" style={{...panel,borderColor:"#426b46",color:"#b8e5bd"}}>{notice}</div>}
  {!isFoundingOwner&&hasExpiredTrial&&<div role="status" style={{...panel,borderColor:"#8d3535",color:"#ffaaaa"}}>Your 30-day trial has ended. Premium modules are unavailable in the app until a subscription is activated. No automatic charge was made.</div>}
  {isFoundingOwner&&<section style={{...panel,borderColor:"#8a702c"}}><h2 style={{color:gold,fontSize:19,marginTop:0}}>Prestige Automotive founding-owner access</h2><p style={{color:"#eee",marginBottom:6}}>All AutoIntel platform modules are included permanently at no AutoIntel subscription cost.</p><p style={muted}>This exemption does not cover third-party provider charges, including Carfax, AutoCheck, payment processing, licensed data, or external software services.</p></section>}
  {!isFoundingOwner&&<div style={{...panel,display:"flex",alignItems:"center",justifyContent:"space-between",gap:12,flexWrap:"wrap"}}>
   <div><strong style={{color:"#fff"}}>Billing preference</strong><div style={muted}>Annual billing includes a 15% discount on configured prices.</div></div>
   <div style={{display:"flex",gap:6}}>
    {["monthly","annual"].map(v=><button key={v} onClick={()=>setInterval(v)} style={{...button,background:interval===v?"linear-gradient(135deg,#f0d477,#b58b24)":"#222",color:interval===v?"#111":"#ddd",border:interval===v?0:"1px solid #57451d"}}>{v==="monthly"?"Monthly":"Annual · save 15%"}</button>)}
   </div>
  </div>}
  {!isFoundingOwner&&<section style={panel}>
   <div style={{display:"flex",alignItems:"center",justifyContent:"space-between",gap:10,flexWrap:"wrap"}}>
    <h2 style={{color:gold,fontSize:19,margin:"0"}}>Current company subscriptions</h2>
    {canManage&&(activePlans.some(x=>["active","past_due"].includes(x.status)&&Number(x.agreed_price_cents)>0)||subscriptions.some(x=>["active","past_due"].includes(x.status)&&Number(x.agreed_price_cents)>0))&&<button type="button" onClick={openBillingPortal} disabled={busy} style={{...button,background:"#222",color:"#e5ce80",border:"1px solid #57451d"}}>{busy?"Opening…":"Manage billing"}</button>}
   </div>
   {!activePlans.length&&!subscriptions.some(x=>["active","trialing"].includes(x.status))?<p style={muted}>No active plan or add-on has been activated yet. Requests do not start billing or grant access.</p>:<div style={{display:"grid",gap:8}}>{activePlans.map(x=><div key={x.id} style={{display:"flex",justifyContent:"space-between",gap:10,flexWrap:"wrap",borderBottom:"1px solid #403316",padding:"8px 0"}}><strong>{x.subscription_plans?.plan_name||"Platform plan"}</strong><span style={muted}>{x.status === "trialing" && x.ends_at ? "Trial ends " + new Date(x.ends_at).toLocaleDateString() : x.status} · {x.billing_interval} · {money(x.agreed_price_cents)}</span></div>)}{subscriptions.filter(x=>["active","trialing"].includes(x.status)).map(x=><div key={x.id} style={{display:"flex",justifyContent:"space-between",gap:10,flexWrap:"wrap",borderBottom:"1px solid #403316",padding:"8px 0"}}><strong>{productById[x.catalog_product_id]?.product_name||"Module / integration"}</strong><span style={muted}>{x.status} · {x.billing_interval} · {money(x.agreed_price_cents)}</span></div>)}</div>}
  </section>}
  {!isFoundingOwner&&<section>
   <h2 style={{color:gold,fontSize:19}}>Platform plans</h2>
   <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(220px,1fr))",gap:12}}>
    {plans.filter(plan=>plan.plan_code!=="autointel_30_day_trial").map(plan=>{
     const price=interval==="annual"?(plan.annual_price_cents??annualFromMonthly(plan.monthly_price_cents)):plan.monthly_price_cents;
     const alreadyPending=pendingKeys.has(plan.id);
     const current=activePlans.find(x=>x.subscription_plans?.plan_code===plan.plan_code);
     return <div key={plan.id} style={{...panel,display:"flex",flexDirection:"column",gap:10}}>
      <div><strong style={{fontSize:19}}>{plan.plan_name}</strong><p style={muted}>{plan.description}</p></div>
      <div style={{fontSize:27,fontWeight:800,color:gold}}>{plan.pricing_status==="quote_required"?"Custom":money(price)}<span style={{fontSize:12,color:"#aaa",fontWeight:400}}>{price==null?"":interval==="annual"?" / year":" / month"}</span></div>
      <div style={muted}>{plan.trial_days}-day free trial for eligible new workspaces · no automatic charge · third-party integrations require separate vendor access</div>
      <div style={{display:"flex",flexWrap:"wrap",gap:6}}>{(plan.included_modules||[]).map(x=><span key={x} style={chip}>{x.replaceAll("_"," ")}</span>)}</div>
      <button disabled={busy||alreadyPending||!!current||!canManage} onClick={()=>interval==="annual"?plan.stripe_annual_price_id?startCheckout(plan,"plan"):request({type:"plan",plan}):plan.stripe_monthly_price_id?startCheckout(plan,"plan"):request({type:"plan",plan})} style={{...button,marginTop:"auto",opacity:(busy||alreadyPending||!!current||!canManage)?0.55:1}}>{current?"Current plan: "+current.status:alreadyPending?"Request pending":!canManage?"Owner/admin only":(interval==="annual"?plan.stripe_annual_price_id:plan.stripe_monthly_price_id)?"Continue to secure checkout":"Request this plan"}</button>
     </div>;
    })}
   </div>
  </section>}
  {visibleModuleGroups.map(group=><section key={group.title}>
   <h2 style={{color:gold,fontSize:19}}>{group.title}</h2>
   <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(230px,1fr))",gap:12}}>
    {catalog.filter(p=>group.types.includes(p.product_type)).map(product=>{
     const price=interval==="annual"?(product.annual_price_cents??annualFromMonthly(product.monthly_price_cents)):product.monthly_price_cents;
     const pending=pendingKeys.has(product.id);
     const active=activeByProduct[product.id];
     const isQuote=product.pricing_status==="quote_required"||price==null;
     return <div key={product.id} style={{...panel,display:"flex",flexDirection:"column",gap:9}}>
      <div><strong>{product.product_name}</strong><p style={muted}>{product.description||"Optional AutoIntel AI module or integration."}</p></div>
      <div style={{fontSize:23,fontWeight:800,color:gold}}>{isQuote?"Quote required":money(price)}<span style={{fontSize:12,color:"#aaa",fontWeight:400}}>{isQuote?"":interval==="annual"?" / year":" / month"}</span></div>
      {product.requires_vendor_account&&<span style={chip}>Requires vendor account</span>}
      {active&&<span style={chip}>Current status: {active.status}</span>}
      <button disabled={busy||pending||!!active||!canManage} onClick={()=>!isQuote&&(interval==="annual"?product.stripe_annual_price_id:product.stripe_monthly_price_id)?startCheckout(product,"module"):request({type:product.product_type==="software_integration"?"integration":"module",product})} style={{...button,marginTop:"auto",opacity:(busy||pending||!!active||!canManage)?0.55:1}}>{active?"Already subscribed":pending?"Request pending":!canManage?"Owner/admin only":!isQuote&&(interval==="annual"?product.stripe_annual_price_id:product.stripe_monthly_price_id)?"Continue to secure checkout":(isQuote?"Request a quote":"Request activation")}</button>
     </div>;
    })}
   </div>
  </section>)}
  <section style={panel}>
   <div style={{display:"flex",alignItems:"center",justifyContent:"space-between",gap:10,flexWrap:"wrap"}}>
    <div><h2 style={{color:gold,fontSize:19,margin:"0 0 5px"}}>Company subscription requests</h2><p style={muted}>Requests are not active subscriptions. They require review and billing activation.</p></div>
    <button onClick={load} disabled={busy} style={{...button,background:"#222",color:"#e5ce80",border:"1px solid #57451d"}}>{busy?"Refreshing…":"Refresh"}</button>
   </div>
   {!requests.length?<p style={muted}>No subscription requests yet.</p>:<div style={{overflowX:"auto"}}><table style={{width:"100%",borderCollapse:"collapse",minWidth:500}}><thead><tr>{["Requested item","Type","Billing","Price","Status","Date"].map(x=><th key={x} style={{textAlign:"left",padding:9,borderBottom:"1px solid #57451d",color:gold}}>{x}</th>)}</tr></thead><tbody>{requests.map(row=>{
    const item=row.plan_id?planById[row.plan_id]?.plan_name:productById[row.catalog_product_id]?.product_name;
    return <tr key={row.id}><td style={{padding:9,borderBottom:"1px solid #302817"}}>{item||"Subscription item"}</td><td style={{padding:9,borderBottom:"1px solid #302817"}}>{row.request_type}</td><td style={{padding:9,borderBottom:"1px solid #302817"}}>{row.billing_interval}</td><td style={{padding:9,borderBottom:"1px solid #302817"}}>{money(row.requested_price_cents)}</td><td style={{padding:9,borderBottom:"1px solid #302817"}}>{row.status}</td><td style={{padding:9,borderBottom:"1px solid #302817"}}>{new Date(row.created_at).toLocaleDateString()}</td></tr>;
   })}</tbody></table></div>}
  </section>
  {!loaded&&<p style={muted}>Loading subscription options…</p>}
  {!canManage&&loaded&&<p style={muted}>You can view plans and module pricing. Only company owners and admins can submit subscription requests.</p>}
 </div>;
}
