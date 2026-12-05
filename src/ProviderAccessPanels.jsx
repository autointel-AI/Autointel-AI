import React,{useEffect,useState} from "react";
const gold="#d4af37",panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:15,marginBottom:14},field={width:"100%",boxSizing:"border-box",padding:10,background:"#090909",border:"1px solid #65501f",borderRadius:8,color:"#fff"};
const labels={not_connected:"Not connected",requested:"Connection requested",contract_review:"Contract review",approved_for_build:"Approved for integration build",approval_pending:"Provider approval pending",sandbox_testing:"Sandbox testing",connected:"Connected",paused:"Paused",revoked:"Revoked",rejected:"Not approved"};
function ConnectionStatus({supabase,org,provider,canManage}){
 const supplierProvider=["repairlink","partstech","nexpart"].includes(provider);
 const [status,setStatus]=useState("not_connected"),[busy,setBusy]=useState(false),[message,setMessage]=useState("");
 useEffect(()=>{
  let live=true;
  if(!supabase||!org?.id)return;
  const loadStatus=async()=>{
   try{
    if(supplierProvider){
     const {data,error}=await supabase.functions.invoke("supplier-provider-connections",{body:{action:"list",organization_id:org.id}});
     if(error)throw error;
     const row=(data?.connections||[]).find(item=>item.provider_key===provider);
     if(live)setStatus(row?.status||"not_connected");
    }else{
     const {data,error}=await supabase.from("dealer_provider_connections").select("status").eq("organization_id",org.id).eq("provider_key",provider).maybeSingle();
     if(error)throw error;
     if(live)setStatus(data?.status||"not_connected");
    }
   }catch(e){if(live)setMessage(e.message||"Connection status is temporarily unavailable.");}
  };
  loadStatus();
  return()=>{live=false;};
 },[supabase,org?.id,provider,supplierProvider]);
 const request=async()=>{
  if(!supabase||!org?.id||!canManage)return;
  setBusy(true);setMessage("");
  try{
   if(supplierProvider){
    const {data,error}=await supabase.functions.invoke("supplier-provider-connections",{body:{action:"request",organization_id:org.id,provider_key:provider,connection_label:"Primary supplier account"}});
    if(error)throw error;
    if(data?.error)throw new Error(data.error);
    setStatus(data?.connection?.status||"requested");
   }else{
    const {data,error}=await supabase.from("dealer_provider_connections").upsert({organization_id:org.id,provider_key:provider,status:"requested",connection_mode:"partner_api",updated_at:new Date().toISOString()},{onConflict:"organization_id,provider_key"}).select("status").single();
    if(error)throw error;
    setStatus(data.status);
   }
   setMessage("Connection request saved. Provider approval and sandbox verification are still required.");
  }catch(e){setMessage(e.message||"Could not save the connection request.");}
  finally{setBusy(false);}
 };
 const pending=["requested","contract_review","approved_for_build","sandbox_testing","approval_pending"].includes(status);
 return <div style={{marginTop:8}}><span style={{fontSize:11,color:status==="connected"?"#9ed8a5":"#e5c875"}}>● {labels[status]||"Status unavailable"}</span>{canManage&&status!=="connected"&&status!=="revoked"&&<button type="button" disabled={busy||pending} onClick={request} style={{display:"block",marginTop:8,background:"#302710",border:"1px solid #806525",borderRadius:7,color:"#f0d477",padding:"7px 10px",fontSize:11,cursor:"pointer"}}>{busy?"Saving…":pending?"Request in progress":"Request secure connection"}</button>}{message&&<div style={{fontSize:11,color:"#b8e5bd",marginTop:5}}>{message}</div>}</div>;
}
export function RepairLinkAccess({vehicle={},supabase,org,canManage=false}){
 const [part,setPart]=useState(""),[notice,setNotice]=useState("");
 const details=[vehicle.year,vehicle.make,vehicle.model,vehicle.trim].filter(Boolean).join(" ");
 const handoff=["AutoIntel AI collision parts lookup","Vehicle: "+(details||"Not specified"),"VIN: "+(vehicle.vin||"Not provided"),"Part / operation: "+(part||"Not specified")].join("\n");
 const copy=async()=>{try{await navigator.clipboard.writeText(handoff);setNotice("Vehicle and parts details copied for RepairLink.");}catch{setNotice("Clipboard unavailable. Copy the displayed details manually.");}};
 return <section style={panel}><h3 style={{color:gold,margin:"0 0 6px"}}>RepairLink Shop · OEM parts sourcing</h3><p style={{color:"#aaa",fontSize:12,marginTop:0}}>Use the repair VIN and part/operation context to continue parts sourcing with your dealership's RepairLink account.</p><label style={{display:"block",color:gold,fontSize:12}}>Part, component or collision operation<input value={part} onChange={e=>setPart(e.target.value)} placeholder="e.g. front bumper reinforcement" style={{...field,marginTop:5}}/></label><pre style={{whiteSpace:"pre-wrap",background:"#0b0b0b",padding:10,borderRadius:8,color:"#ddd",fontSize:12}}>{handoff}</pre><div style={{display:"flex",gap:8,flexWrap:"wrap"}}><button type="button" onClick={copy} style={{background:gold,color:"#111",border:0,borderRadius:8,padding:"9px 13px",fontWeight:800}}>Copy VIN & parts details</button><a href="https://www.repairlinkshop.com/Account/Login" target="_blank" rel="noopener noreferrer" style={{color:"#f0d477",padding:9}}>Open RepairLink Shop ↗</a></div><ConnectionStatus supabase={supabase} org={org} provider="repairlink" canManage={canManage}/>{notice&&<p style={{color:"#b8e5bd",fontSize:12}}>{notice}</p>}<p style={{color:"#888",fontSize:11,marginBottom:0}}>Direct diagrams, dealer pricing, availability and ordering inside AutoIntel require OEConnection approval. AutoIntel does not collect RepairLink passwords.</p></section>;
}
export function VehicleHistoryAccess({vehicle={},supabase,org,canManage=false}){
 const providers=[["carfax","CARFAX for Dealers","Vehicle history and ownership records","https://www.carfaxonline.com/"],["autocheck","AutoCheck","Vehicle history and score","https://www.autocheck.com/members/gateway.do"],["nmvtis","NMVTIS title reports","Title, brand and salvage history","https://www.autocheck.com/members/gateway.do"]];
 return <section style={panel}><h3 style={{color:gold,margin:"0 0 5px"}}>Vehicle history & title research</h3><p style={{color:"#aaa",fontSize:12,marginTop:0}}>Research this auction or retail vehicle using its selected VIN. Each provider uses the dealership's own authorized account.</p><div style={{background:"#0b0b0b",border:"1px solid #403316",borderRadius:8,padding:10,marginBottom:10}}><span style={{color:"#aaa",fontSize:11}}>SELECTED VIN</span><div style={{color:"#fff",fontWeight:800,marginTop:4}}>{vehicle.vin||"No VIN recorded for this vehicle"}</div></div><div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(190px,1fr))",gap:9}}>{providers.map(([key,name,desc,url])=><article key={key} style={{background:"#0b0b0b",border:"1px solid #493a1b",borderRadius:9,padding:12}}><strong style={{color:gold}}>{name}</strong><p style={{color:"#aaa",fontSize:12,minHeight:32}}>{desc}</p><a href={url} target="_blank" rel="noopener noreferrer" style={{color:"#f0d477",fontSize:12}}>Open provider sign-in ↗</a><ConnectionStatus supabase={supabase} org={org} provider={key} canManage={canManage}/></article>)}</div><p style={{color:"#888",fontSize:11,marginBottom:0}}>Reports will display directly in this acquisition/sales workspace when the dealership's approved data connection is enabled. NMVTIS availability depends on the authorized data provider and subscription.</p></section>;
}