import React,{useCallback,useEffect,useMemo,useState} from "react";

const gold="#d4af37";
const panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:16,marginBottom:14};
const input={width:"100%",boxSizing:"border-box",padding:11,background:"#090909",border:"1px solid #65501f",borderRadius:8,color:"#fff"};
const button={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:8,padding:"10px 14px",fontWeight:800,cursor:"pointer"};
const money=n=>"$"+Number(n||0).toLocaleString("en-US",{minimumFractionDigits:2,maximumFractionDigits:2});
const vehicleName=v=>[v.year,v.make,v.model,v.trim].filter(Boolean).join(" ")||"Vehicle";
const dateValue=v=>v?new Date(v).toLocaleString():"Date not recorded";
const event=(kind,title,detail,when,amount,record)=>({kind,title,detail,when:when||record?.created_at||null,amount,record});

export default function VehicleLifecycleCenter({supabase,org,role,onNavigate}){
 const [vehicles,setVehicles]=useState([]);
 const [repairs,setRepairs]=useState([]);
 const [estimates,setEstimates]=useState([]);
 const [rentals,setRentals]=useState([]);
 const [tows,setTows]=useState([]);
 const [selectedId,setSelectedId]=useState("");
 const [search,setSearch]=useState("");
 const [loading,setLoading]=useState(true);
 const [error,setError]=useState("");
 const [refreshKey,setRefreshKey]=useState(0);
 const canSeeFinancials=["owner","admin","manager"].includes(role);

 const load=useCallback(async()=>{
  if(!org?.id)return;
  setLoading(true);setError("");
  try{
   const tables=["vehicles","repair_orders","collision_estimates","rental_contracts","tow_jobs"];
   const results=await Promise.all(tables.map(table=>supabase.from(table).select("*").eq("organization_id",org.id).order("created_at",{ascending:false}).limit(1000)));
   const failed=results.find(x=>x.error);
   if(failed)throw failed.error;
   const [v,r,e,l,t]=results.map(x=>x.data||[]);
   setVehicles(v);setRepairs(r);setEstimates(e);setRentals(l);setTows(t);
   setSelectedId(current=>current&&v.some(x=>x.id===current)?current:(v[0]?.id||""));
  }catch(e){setError(e.message||"Could not load vehicle lifecycle records.");}
  finally{setLoading(false);}
 },[supabase,org?.id,refreshKey]);
 useEffect(()=>{load();},[load]);

 const filtered=useMemo(()=>vehicles.filter(v=>[vehicleName(v),v.vin,v.stock_number,v.status,v.exterior_color].filter(Boolean).join(" ").toLowerCase().includes(search.toLowerCase())),[vehicles,search]);
 const selected=vehicles.find(v=>v.id===selectedId)||filtered[0]||null;
 const history=useMemo(()=>{
  if(!selected)return [];
  const linkedRepairs=repairs.filter(x=>x.vehicle_id===selected.id||(x.vin&&selected.vin&&x.vin===selected.vin)||(x.vehicle_vin&&selected.vin&&x.vehicle_vin===selected.vin));
  const repairIds=new Set(linkedRepairs.map(x=>x.id));
  const rows=[
   ...linkedRepairs.map(x=>event("Repair order","Repair order "+(x.repair_order_number||x.id.slice(0,8)),[x.customer_name,x.complaint,x.status].filter(Boolean).join(" · "),x.created_at,null,x)),
   ...estimates.filter(x=>x.vehicle_id===selected.id||(x.repair_order_id&&repairIds.has(x.repair_order_id))).map(x=>event("Collision estimate","Estimate "+(x.estimate_number||x.id.slice(0,8)),[x.claim_status,x.authorization_status,x.status].filter(Boolean).join(" · "),x.created_at,canSeeFinancials?x.grand_total:null,x)),
   ...rentals.filter(x=>x.vehicle_id===selected.id).map(x=>event("Rental","Rental contract",[x.customer_name,x.status,x.start_at&&("Started "+new Date(x.start_at).toLocaleDateString()),x.due_at&&("Due "+new Date(x.due_at).toLocaleDateString())].filter(Boolean).join(" · "),x.start_at||x.created_at,canSeeFinancials?x.daily_rate:null,x)),
   ...tows.filter(x=>selected.vin&&x.vehicle_vin&&x.vehicle_vin===selected.vin).map(x=>event("Transportation","Tow job "+(x.job_number||x.id.slice(0,8)),[x.pickup_address,x.delivery_address,x.job_status].filter(Boolean).join(" · "),x.created_at,canSeeFinancials?x.quoted_price:null,x))
  ];
  return rows.sort((a,b)=>new Date(b.when||0)-new Date(a.when||0));
 },[selected,repairs,estimates,rentals,tows,canSeeFinancials]);

 const totals=useMemo(()=>({
  repairs:history.filter(x=>x.kind==="Repair order").length,
  estimates:history.filter(x=>x.kind==="Collision estimate").length,
  rentals:history.filter(x=>x.kind==="Rental").length,
  tows:history.filter(x=>x.kind==="Transportation").length
 }),[history]);
 const stat=(label,value)=><div style={{...panel,flex:"1 1 130px",margin:0}}><div style={{fontSize:12,color:"#aaa"}}>{label}</div><strong style={{display:"block",fontSize:26,color:gold,marginTop:7}}>{value}</strong></div>;

 return <section style={{color:"#fff"}}>
  <h1 style={{color:gold,margin:"0 0 5px"}}>AutoIntel Vehicle Lifecycle</h1>
  <p style={{color:"#aaa",marginTop:0}}>One vehicle record across inventory, service, collision, rentals and towing. History is assembled from records already saved in this workspace.</p>
  {error&&<p role="alert" style={{color:"#ff9999"}}>{error}</p>}
  <div style={{display:"flex",gap:10,flexWrap:"wrap",margin:"16px 0"}}>{stat("Vehicles",vehicles.length)}{stat("Repair orders",repairs.length)}{stat("Collision estimates",estimates.length)}{stat("Rental contracts",rentals.length)}{stat("Tow jobs",tows.length)}</div>
  <div style={{display:"grid",gridTemplateColumns:"minmax(240px,0.8fr) minmax(0,1.8fr)",gap:14,alignItems:"start"}}>
   <aside style={panel}>
    <h3 style={{color:gold,marginTop:0}}>Vehicle directory</h3>
    <input style={input} value={search} onChange={e=>setSearch(e.target.value)} placeholder="Search VIN, stock #, make or model"/>
    {loading?<p style={{color:"#aaa"}}>Loading vehicle records…</p>:filtered.length?filtered.map(v=><button key={v.id} onClick={()=>setSelectedId(v.id)} style={{display:"block",width:"100%",textAlign:"left",padding:12,marginTop:8,borderRadius:8,border:selected?.id===v.id?"1px solid #d4af37":"1px solid #403316",background:selected?.id===v.id?"#28200d":"#0c0c0c",color:"#fff",cursor:"pointer"}}><strong>{vehicleName(v)}</strong><div style={{fontSize:12,color:"#aaa",marginTop:4}}>{v.vin||"VIN not recorded"} · {v.stock_number||"No stock #"}</div><div style={{fontSize:12,color:"#d4af37",marginTop:4}}>{v.status||"Status not recorded"}</div></button>):<p style={{color:"#888"}}>No vehicles match this search.</p>}
   </aside>
   <div>
    {selected?<>
     <section style={panel}>
      <div style={{display:"flex",justifyContent:"space-between",gap:10,flexWrap:"wrap",alignItems:"start"}}>
       <div><div style={{fontSize:11,color:gold,letterSpacing:1.3}}>MASTER VEHICLE RECORD</div><h2 style={{margin:"7px 0",fontSize:25}}>{vehicleName(selected)}</h2><div style={{color:"#aaa",fontSize:13}}>VIN: {selected.vin||"Not recorded"} · Stock: {selected.stock_number||"—"}</div></div>
       <span style={{border:"1px solid #65501f",borderRadius:20,padding:"6px 10px",color:"#f0d477",fontSize:12}}>{selected.status||"Status unknown"}</span>
      </div>
      <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(130px,1fr))",gap:10,marginTop:16}}>
       {[["Mileage",selected.mileage==null?"—":Number(selected.mileage).toLocaleString()],["Exterior",selected.exterior_color||"—"],["Interior",selected.interior_color||"—"],["Body",selected.body_style||"—"],["Drivetrain",selected.drivetrain||"—"],["Branch",selected.branch_id?"Assigned":"Workspace-wide"]].map(([k,v])=><div key={k} style={{background:"#0c0c0c",borderRadius:8,padding:10}}><div style={{fontSize:11,color:"#999"}}>{k}</div><strong style={{fontSize:13,display:"block",marginTop:4}}>{v}</strong></div>)}
      </div>
      <div style={{display:"flex",gap:8,flexWrap:"wrap",marginTop:15}}>
       <button style={button} onClick={()=>onNavigate?.("collision")}>Collision & estimates</button>
       <button style={button} onClick={()=>onNavigate?.("rentals")}>Rental history</button>
       <button style={button} onClick={()=>onNavigate?.("parts")}>Parts inventory</button>
       <button style={button} onClick={()=>onNavigate?.("tow")}>Transportation</button>
      </div>
     </section>
     <div style={{display:"flex",gap:10,flexWrap:"wrap",marginBottom:14}}>{stat("Repair orders",totals.repairs)}{stat("Collision estimates",totals.estimates)}{stat("Rentals",totals.rentals)}{stat("Tow jobs",totals.tows)}</div>
     <section style={panel}>
      <div style={{display:"flex",justifyContent:"space-between",gap:8,alignItems:"center",flexWrap:"wrap"}}><h3 style={{color:gold,margin:"0 0 8px"}}>Vehicle history timeline</h3><button onClick={()=>setRefreshKey(x=>x+1)} style={{...button,padding:"7px 10px"}}>Refresh history</button></div>
      {history.length?history.map((item,index)=><div key={item.kind+"-"+item.record.id} style={{display:"grid",gridTemplateColumns:"18px minmax(0,1fr)",gap:10,padding:"13px 0",borderTop:"1px solid #403316"}}>
       <div style={{width:10,height:10,borderRadius:20,background:gold,marginTop:5}}/>
       <div><div style={{display:"flex",justifyContent:"space-between",gap:8,flexWrap:"wrap"}}><strong>{item.title}</strong><span style={{fontSize:11,color:"#aaa"}}>{dateValue(item.when)}</span></div><div style={{fontSize:13,color:"#aaa",marginTop:4}}>{item.detail||"No additional details recorded."}</div>{item.amount!=null&&<div style={{fontSize:13,color:"#e4c45d",marginTop:5}}>{item.kind==="Rental"?"Daily rate: ":item.kind==="Transportation"?"Quoted amount: ":"Recorded estimate: "}{money(item.amount)}</div>}</div>
      </div>):<p style={{color:"#888"}}>No linked service, collision, rental, or towing history has been recorded for this vehicle yet.</p>}
     </section>
    </>:<section style={panel}><h3 style={{color:gold}}>Select a vehicle</h3><p style={{color:"#aaa"}}>Add a vehicle in the Vehicles section to begin its lifecycle record.</p><button style={button} onClick={()=>onNavigate?.("vehicles")}>Open vehicle inventory</button></section>}
    <section style={{...panel,borderColor:"#403316"}}><strong style={{color:gold}}>Data accuracy note</strong><p style={{color:"#aaa",fontSize:12,marginBottom:0}}>This first version links existing AutoIntel records by vehicle ID and VIN. It does not import external history, infer missing events, verify OEM fitment, or calculate vehicle profitability. Those require additional licensed data and dedicated workflows.</p></section>
   </div>
  </div>
 </section>;
}
