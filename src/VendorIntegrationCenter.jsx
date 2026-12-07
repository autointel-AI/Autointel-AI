import React,{useCallback,useEffect,useMemo,useState} from "react";

const gold="#d4af37";
const panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:16};
const statusText={not_connected:"Not connected",requested:"Request submitted",approval_pending:"Vendor approval required",sandbox_testing:"Sandbox testing",connected:"Connected",paused:"Paused",rejected:"Not approved"};
const catalog=[
 {key:"carfax",name:"CARFAX for Dealers",types:["dealer"],category:"Vehicle history",method:"Vendor account + approved dealer integration",url:"https://www.carfaxonline.com/"},
 {key:"autocheck",name:"AutoCheck",types:["dealer"],category:"Vehicle history",method:"Vendor account + approved integration",url:"https://www.autocheck.com/members/gateway.do"},
 {key:"nmvtis",name:"NMVTIS report provider",types:["dealer","body_shop"],category:"Title & brand history",method:"Authorized NMVTIS data provider"},
 {key:"blackbook",name:"Black Book",types:["dealer"],category:"Valuation",method:"Licensed data/API access"},
 {key:"kbb",name:"Kelley Blue Book",types:["dealer"],category:"Valuation",method:"Licensed data/API access"},
 {key:"vauto",name:"vAuto",types:["dealer"],category:"Inventory & pricing",method:"Approved partner access"},
 {key:"ccc_one",name:"CCC ONE",types:["body_shop"],category:"Estimating & claims",method:"Approved partner/API access"},
 {key:"mitchell",name:"Mitchell",types:["body_shop","mechanic_shop"],category:"Estimating & repair information",method:"Licensed partner access"},
 {key:"repairlink",name:"RepairLink Shop",types:["dealer","body_shop","mechanic_shop"],category:"Parts sourcing",method:"OEConnection approval + account"},
 {key:"partstech",name:"PartsTech",types:["dealer","body_shop","mechanic_shop"],category:"Parts sourcing",method:"Partner approval + sandbox"},
 {key:"nexpart",name:"Nexpart",types:["dealer","body_shop","mechanic_shop"],category:"Parts sourcing",method:"Partner approval + sandbox"},
 {key:"stripe",name:"Stripe",types:["dealer","body_shop","mechanic_shop","rental_company","fleet","towing_company"],category:"Payments",method:"Customer-owned Stripe account / Connect authorization"},
 {key:"resend",name:"Resend",types:["dealer","body_shop","mechanic_shop","rental_company","fleet","towing_company"],category:"Email delivery",method:"Customer-owned account or AutoIntel-managed delivery plan"},
 {key:"super_dispatch",name:"Super Dispatch",types:["dealer","towing_company"],category:"Transport & dispatch",method:"Partner API approval"},
 {key:"central_dispatch",name:"Central Dispatch",types:["dealer","towing_company"],category:"Transport & dispatch",method:"Partner API approval"},
 {key:"fleet_telematics",name:"Fleet / telematics provider",types:["rental_company","fleet","towing_company"],category:"Fleet operations",method:"Provider-specific authorization"}
];
export default function VendorIntegrationCenter({supabase,org,user,role="staff",permissions={}}){
 const [records,setRecords]=useState([]),[loading,setLoading]=useState(true),[busy,setBusy]=useState(""),[notice,setNotice]=useState(""),[error,setError]=useState("");
 const canManage=["owner","admin"].includes(role)||permissions?.manage_integrations===true;
 const orgType=org?.organization_type||"dealer";
 const providers=useMemo(()=>catalog.filter(p=>p.types.includes(orgType)),[orgType]);
 const load=useCallback(async()=>{
  if(!supabase||!org?.id)return;
  setLoading(true);setError("");
  const {data,error}=await supabase.from("dealer_provider_connections").select("provider_key,status,connection_mode,updated_at").eq("organization_id",org.id);
  if(error){setError("We couldn't load vendor connection statuses. "+error.message);setRecords([]);}
  else setRecords(data||[]);
  setLoading(false);
 },[supabase,org?.id]);
 useEffect(()=>{load();},[load]);
 const request=async provider=>{
  if(!canManage||!supabase||!org?.id)return;
  setBusy(provider.key);setNotice("");setError("");
  try{
   const {error}=await supabase.from("dealer_provider_connections").upsert({organization_id:org.id,provider_key:provider.key,status:"requested",connection_mode:"partner_api",updated_at:new Date().toISOString()},{onConflict:"organization_id,provider_key"});
   if(error)throw error;
   setNotice(provider.name+" connection request saved. This is not yet an active or verified vendor connection.");
   await load();
  }catch(e){setError(e?.message||"Could not submit this connection request.");}
  finally{setBusy("");}
 };
 const recordFor=key=>records.find(r=>r.provider_key===key);
 return <section>
  <h1 style={{color:gold,margin:"0 0 8px"}}>Vendor Integration Center</h1>
  <p style={{color:"#aaa",lineHeight:1.5}}>Connect this company's own licensed vendor accounts. Each connection is scoped to <strong style={{color:"#eee"}}>{org?.name||"this organization"}</strong>. AutoIntel never asks customers to share vendor website passwords.</p>
  <div style={{...panel,marginBottom:14}}>
   <strong style={{color:"#fff"}}>How account access works</strong>
   <ol style={{color:"#bbb",paddingLeft:20,lineHeight:1.7,marginBottom:0}}>
    <li>Choose a vendor and review its account and licensing requirements.</li>
    <li>Use the vendor's official sign-in or request an approved API connection.</li>
    <li>AutoIntel verifies a connection only after the provider authorization and a successful technical test.</li>
   </ol>
  </div>
  {notice&&<p role="status" style={{color:"#a8d8ad"}}>{notice}</p>}
  {error&&<p role="alert" style={{color:"#ff9999"}}>{error}</p>}
  {loading?<p style={{color:"#aaa"}}>Loading your vendor connections…</p>:<div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(260px,1fr))",gap:12}}>
   {providers.map(p=>{
    const rec=recordFor(p.key),status=rec?.status||"not_connected",connected=status==="connected";
    return <article key={p.key} style={{...panel,display:"flex",flexDirection:"column",gap:8}}>
     <div style={{display:"flex",justifyContent:"space-between",gap:8,alignItems:"flex-start"}}><strong style={{color:gold}}>{p.name}</strong><span style={{fontSize:11,color:connected?"#9ed8a5":"#e5c875",textAlign:"right"}}>{statusText[status]||"Status unavailable"}</span></div>
     <div style={{color:"#aaa",fontSize:12}}>{p.category}</div>
     <div style={{color:"#ddd",fontSize:12}}>Connection requirements: {p.method}</div>
     {p.url&&<a href={p.url} target="_blank" rel="noopener noreferrer" style={{color:"#f0d477",fontSize:12}}>Open official vendor sign-in ↗</a>}
     {rec?.updated_at&&<div style={{color:"#777",fontSize:11}}>Last status update: {new Date(rec.updated_at).toLocaleString()}</div>}
     {canManage&&status!=="connected"&&<button type="button" disabled={!!busy||["requested","approval_pending","sandbox_testing"].includes(status)} onClick={()=>request(p)} style={{marginTop:"auto",background:"#302710",border:"1px solid #806525",borderRadius:7,color:"#f0d477",padding:"9px 11px",fontWeight:700,cursor:"pointer"}}>{busy===p.key?"Submitting…":["requested","approval_pending","sandbox_testing"].includes(status)?"Request in progress":"Request secure connection"}</button>}
     {!canManage&&<div style={{color:"#888",fontSize:11,marginTop:"auto"}}>Ask your company owner or admin to manage vendor connections.</div>}
    </article>;
   })}
  </div>}
  <div style={{...panel,marginTop:14}}>
   <strong style={{color:"#fff"}}>Important licensing note</strong>
   <p style={{color:"#aaa",fontSize:12,lineHeight:1.6,marginBottom:0}}>A vendor website login or personal subscription does not automatically grant API access, multi-location use, or permission to display vendor data inside AutoIntel. Vendor approval and licensing are required. A request saved here is only an onboarding request—not proof of approval or a live connection.</p>
  </div>
  {canManage&&<button type="button" onClick={load} style={{marginTop:12,background:"transparent",border:"1px solid #65501f",borderRadius:8,color:"#f0d477",padding:"9px 12px"}}>Refresh connection statuses</button>}
 </section>;
}
