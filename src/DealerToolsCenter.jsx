import React,{useState} from "react";

const gold="#d4af37",panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:16,marginBottom:14};
const field={width:"100%",boxSizing:"border-box",padding:12,background:"#090909",border:"1px solid #65501f",borderRadius:8,color:"#fff"};
const btn={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:8,padding:"11px 16px",fontWeight:800,cursor:"pointer"};
const providers=[
 {id:"repairlink",name:"RepairLink Shop",kind:"OEM parts & diagrams",url:"https://www.repairlinkshop.com/Account/Login",note:"Requires OEConnection approval for live catalog, pricing and order data."},
 {id:"carfax",name:"CARFAX for Dealers",kind:"Vehicle history",url:"https://www.carfaxonline.com/",note:"Requires an approved CARFAX dealer/data-partner connection."},
 {id:"autocheck",name:"AutoCheck",kind:"Vehicle history & score",url:"https://www.autocheck.com/members/gateway.do",note:"Requires an authorized Experian integration and dealer subscription."},
 {id:"nmvtis",name:"NMVTIS title records",kind:"Title, brand & salvage history",url:"https://www.autocheck.com/members/gateway.do",note:"Available through the appropriate authorized NMVTIS data provider; AutoCheck Members may offer NMVTIS reports."}
];
export default function DealerToolsCenter({supabase,org,user}){
 const [vin,setVin]=useState(""),[busy,setBusy]=useState(false),[vehicle,setVehicle]=useState(null),[recalls,setRecalls]=useState([]),[localReports,setLocalReports]=useState([]),[localVehicle,setLocalVehicle]=useState(null),[error,setError]=useState(""),[searched,setSearched]=useState(false);
 const searchVin=async e=>{
  e.preventDefault();const clean=vin.trim().toUpperCase();setError("");setSearched(false);setVehicle(null);setRecalls([]);setLocalReports([]);setLocalVehicle(null);
  if(!/^[A-HJ-NPR-Z0-9]{17}$/.test(clean)){setError("Enter a valid 17-character VIN. Letters I, O and Q are not used.");return;}
  setBusy(true);
  try{
   const response=await fetch("https://vpic.nhtsa.dot.gov/api/vehicles/DecodeVinValues/"+encodeURIComponent(clean)+"?format=json");
   if(!response.ok)throw new Error("VIN decoding service is temporarily unavailable.");
   const payload=await response.json(),v=payload?.Results?.[0];
   if(!v||(!v.Make&&!v.Model))throw new Error("No vehicle details were returned for this VIN.");
   const decoded={vin:clean,year:v.ModelYear||"",make:v.Make||"",model:v.Model||"",trim:v.Trim||"",body:v.BodyClass||"",engine:[v.DisplacementL&&v.DisplacementL+"L",v.EngineModel].filter(Boolean).join(" "),drive:v.DriveType||"",transmission:v.TransmissionStyle||""};
   setVehicle(decoded);
   const jobs=[];
   if(org?.id&&supabase){
    jobs.push((async()=>{const r=await supabase.from("vehicles").select("id,vin,year,make,model,trim,mileage,status,stock_number").eq("organization_id",org.id).eq("vin",clean).maybeSingle();if(r.error)throw r.error;setLocalVehicle(r.data||null);if(r.data){const h=await supabase.from("vehicle_reports").select("id,provider,report_status,report_type,provider_reference,provider_order_id,report_notes,imported_at,created_at").eq("organization_id",org.id).eq("vehicle_id",r.data.id).order("created_at",{ascending:false});if(h.error)throw h.error;setLocalReports(h.data||[]);}})());
   }
   if(decoded.year&&decoded.make&&decoded.model){
    jobs.push((async()=>{const u="https://api.nhtsa.gov/recalls/recallsByVehicle?make="+encodeURIComponent(decoded.make)+"&model="+encodeURIComponent(decoded.model)+"&modelYear="+encodeURIComponent(decoded.year);const rr=await fetch(u);if(!rr.ok)throw new Error("NHTSA recall lookup unavailable.");const data=await rr.json();setRecalls(data.results||[]);})());
   }
   await Promise.all(jobs);setSearched(true);
  }catch(err){setError(err.message||"VIN search could not be completed.");}
  finally{setBusy(false);}
 };
 const tile=(label,value)=><div style={{background:"#0c0c0c",border:"1px solid #403316",borderRadius:8,padding:11}}><div style={{fontSize:11,color:"#aaa",textTransform:"uppercase"}}>{label}</div><strong style={{display:"block",color:"#fff",marginTop:5}}>{value||"—"}</strong></div>;
 return <section style={{color:"#fff"}}>
  <header style={{...panel,background:"linear-gradient(120deg,#211a0a,#151515 65%)"}}>
   <div style={{color:gold,fontSize:12,fontWeight:800,letterSpacing:1.5}}>DEALER VIN RESEARCH</div>
   <h1 style={{fontSize:27,margin:"8px 0"}}>One VIN. One Research Page.</h1>
   <p style={{color:"#bbb",lineHeight:1.6,margin:0}}>Search once to open a consolidated vehicle workspace. AutoIntel vehicle records and public recall data appear here; licensed provider reports appear in the same page as each connection is authorized.</p>
   <form onSubmit={searchVin} style={{display:"flex",gap:9,flexWrap:"wrap",marginTop:16}}>
    <input aria-label="Vehicle identification number" value={vin} onChange={e=>setVin(e.target.value.toUpperCase())} maxLength={17} placeholder="Enter 17-character VIN" style={{...field,flex:"1 1 260px",fontSize:16,letterSpacing:1}}/>
    <button disabled={busy} style={{...btn,opacity:busy?.65:1}}>{busy?"Searching…":"Search all sources"}</button>
   </form>
   {error&&<p role="alert" style={{color:"#ff9999",marginBottom:0}}>{error}</p>}
  </header>
  {searched&&vehicle&&<>
   <section style={panel}>
    <div style={{display:"flex",justifyContent:"space-between",gap:10,flexWrap:"wrap",alignItems:"center"}}><div><div style={{fontSize:11,color:"#aaa"}}>VEHICLE IDENTIFIED · NHTSA vPIC</div><h2 style={{color:gold,margin:"5px 0"}}>{[vehicle.year,vehicle.make,vehicle.model,vehicle.trim].filter(Boolean).join(" ")}</h2><div style={{color:"#aaa",fontSize:12}}>VIN: {vehicle.vin}</div></div><span style={{fontSize:11,color:"#b8e5bd",border:"1px solid #35583a",borderRadius:20,padding:"6px 9px"}}>VIN decoded</span></div>
    <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(130px,1fr))",gap:8,marginTop:14}}>{tile("Engine",vehicle.engine)}{tile("Body",vehicle.body)}{tile("Drivetrain",vehicle.drive)}{tile("Transmission",vehicle.transmission)}</div>
   </section>
   <section style={panel}>
    <h2 style={{color:gold,fontSize:19,margin:"0 0 10px"}}>AutoIntel dealership records</h2>
    {localVehicle?<><div style={{display:"flex",gap:8,flexWrap:"wrap"}}>{tile("Stock #",localVehicle.stock_number)}{tile("Mileage",localVehicle.mileage==null?"—":Number(localVehicle.mileage).toLocaleString())}{tile("Inventory status",localVehicle.status)}</div><h3 style={{fontSize:14,marginTop:14}}>Previously saved provider reports</h3>{localReports.length?localReports.map(r=><div key={r.id} style={{borderTop:"1px solid #403316",padding:"9px 0",fontSize:13}}><strong>{r.provider} · {r.report_type}</strong><div style={{color:"#aaa"}}>{r.report_status} · {r.provider_reference||r.provider_order_id||"No report reference"} · {r.imported_at?new Date(r.imported_at).toLocaleDateString():""}</div>{r.report_notes&&<div style={{color:"#aaa"}}>{r.report_notes}</div>}</div>):<p style={{color:"#aaa",fontSize:13}}>No provider reports have been saved for this VIN in this dealership yet.</p>}</>:<p style={{color:"#aaa",fontSize:13}}>This VIN is not yet linked to a vehicle record in this dealership's AutoIntel workspace.</p>}
   </section>
   <section style={panel}>
    <h2 style={{color:gold,fontSize:19,margin:"0 0 10px"}}>Safety recalls · NHTSA</h2>
    {recalls.length?recalls.map((r,i)=><div key={r.NHTSACampaignNumber||i} style={{borderTop:"1px solid #403316",padding:"10px 0"}}><strong>{r.Component||"Recall"} · {r.NHTSACampaignNumber||"Campaign number unavailable"}</strong><p style={{color:"#ccc",fontSize:13,margin:"5px 0"}}>{r.Summary||"No summary provided."}</p><p style={{color:"#aaa",fontSize:12,margin:0}}>{r.Remedy||""}</p></div>):<p style={{color:"#aaa",fontSize:13}}>No campaigns were returned for this year/make/model query. This is not VIN-level recall clearance; verify applicability with NHTSA or the manufacturer.</p>}
   </section>
   <section>
    <h2 style={{color:gold,fontSize:19,margin:"0 0 10px"}}>Connected provider reports</h2>
    <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(235px,1fr))",gap:10}}>
     {providers.map(p=><article key={p.id} style={{...panel,margin:0}}>
      <div style={{fontSize:10,color:"#aaa",textTransform:"uppercase",letterSpacing:1}}>{p.kind}</div><h3 style={{color:gold,fontSize:17,margin:"7px 0"}}>{p.name}</h3>
      <div style={{fontSize:11,color:"#e5c66a",fontWeight:700}}>Direct connection not yet authorized</div>
      <p style={{fontSize:12,color:"#aaa",lineHeight:1.5}}>{p.note}</p>
      <a href={p.url} target="_blank" rel="noopener noreferrer" style={{color:"#f0d477",fontSize:12,fontWeight:700}}>Open provider sign-in ↗</a>
     </article>)}
    </div>
   </section>
   <p style={{color:"#888",fontSize:11}}>Provider reports are not being represented as retrieved until an approved integration returns them. AutoIntel must use each provider's authorized API/partner connection, dealership entitlements and employee permissions.</p>
  </>}
  {!searched&&!error&&<section style={{...panel,textAlign:"center",padding:26}}><div style={{fontSize:32,color:gold}}>⌕</div><h2 style={{color:"#fff",margin:"8px 0"}}>Your vehicle research starts here</h2><p style={{color:"#aaa",margin:0}}>Enter a VIN to see decoded vehicle details, dealership records, recall information and the status of each connected provider.</p></section>}
 </section>;
}
