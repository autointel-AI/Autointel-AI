import React,{useCallback,useEffect,useMemo,useState} from "react";

const gold="#d4af37";
const panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:16,marginBottom:14};
const input={width:"100%",boxSizing:"border-box",padding:11,background:"#090909",border:"1px solid #65501f",borderRadius:8,color:"#fff"};
const button={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:8,padding:"10px 14px",fontWeight:800,cursor:"pointer"};
const muted={color:"#aaa",fontSize:13};
const money=n=>Number(n||0).toLocaleString("en-US",{style:"currency",currency:"USD"});
const date=v=>v?new Date(v).toLocaleDateString():"—";
const title=v=>[v.year,v.make,v.model,v.trim].filter(Boolean).join(" ")||"Vehicle";

export default function VehicleIntelligence({supabase,org,user,role,initialSearch=""}){
 const [vehicles,setVehicles]=useState([]);
 const [customers,setCustomers]=useState([]);
 const [search,setSearch]=useState(initialSearch);
 const [selectedId,setSelectedId]=useState("");
 const [customerToLink,setCustomerToLink]=useState("");
 const [linkBusy,setLinkBusy]=useState(false);
 const [history,setHistory]=useState({repairs:[],estimates:[],rentals:[],towJobs:[],maintenance:[],reports:[],events:[],transactions:[]});
 const [loading,setLoading]=useState(true);
 const [detailLoading,setDetailLoading]=useState(false);
 const [error,setError]=useState("");
 const [notice,setNotice]=useState("");
 const canSeeFinance=["owner","admin"].includes(role);

 const load=useCallback(async()=>{
  if(!org?.id)return;
  setLoading(true);setError("");
  try{
   const [v,c]=await Promise.all([
    supabase.from("vehicles").select("id,vin,year,make,model,trim,mileage,stock_number,status,exterior_color,interior_color,body_style,drivetrain,engine,transmission,customer_id,created_at").eq("organization_id",org.id).order("updated_at",{ascending:false}),
    supabase.from("customers").select("id,display_name,phone,email").eq("organization_id",org.id)
   ]);
   if(v.error)throw v.error;if(c.error)throw c.error;
   setVehicles(v.data||[]);setCustomers(c.data||[]);
   setSelectedId(old=>(v.data||[]).some(x=>x.id===old)?old:(v.data||[])[0]?.id||"");
  }catch(e){setError(e.message||"Could not load vehicle records.");}
  finally{setLoading(false);}
 },[org?.id,supabase]);
 useEffect(()=>{load();},[load]);
 useEffect(()=>{setSearch(initialSearch||"");},[initialSearch]);

 const selected=vehicles.find(v=>v.id===selectedId)||null;
 const filtered=useMemo(()=>{
  const q=search.trim().toLowerCase();
  if(!q)return vehicles;
  return vehicles.filter(v=>[v.vin,v.year,v.make,v.model,v.trim,v.stock_number,v.status,v.exterior_color,v.interior_color,v.body_style].filter(Boolean).join(" ").toLowerCase().includes(q));
 },[vehicles,search]);

 const loadHistory=useCallback(async vehicle=>{
  if(!vehicle||!org?.id)return;
  setDetailLoading(true);setError("");setNotice("");
  try{
   const requests=[
    ["repairs",supabase.from("repair_orders").select("id,repair_order_number,status,complaint,diagnosis,opened_at,completed_at,created_at").eq("organization_id",org.id).eq("vehicle_id",vehicle.id).order("created_at",{ascending:false})],
    ["estimates",supabase.from("repair_estimates").select("id,estimate_number,status,labor_total,parts_total,materials_total,tax_total,grand_total,created_at").eq("organization_id",org.id).eq("vehicle_id",vehicle.id).order("created_at",{ascending:false})],
    ["rentals",supabase.from("rental_contracts").select("id,status,start_at,due_at,returned_at,daily_rate,total_amount,odometer_out,odometer_in").eq("organization_id",org.id).eq("vehicle_id",vehicle.id).order("created_at",{ascending:false})],
    ["towJobs",supabase.from("tow_jobs").select("id,job_number,job_status,pickup_address,delivery_address,tow_type,created_at").eq("organization_id",org.id).eq("vehicle_vin",vehicle.vin).order("created_at",{ascending:false})],
    ["maintenance",supabase.from("vehicle_maintenance").select("id,service_date,mileage,category,description,vendor,cost,status,next_service_date").eq("organization_id",org.id).eq("vehicle_id",vehicle.id).order("service_date",{ascending:false})],
    ["reports",supabase.from("vehicle_reports").select("id,provider,report_status,provider_reference,created_at").eq("organization_id",org.id).eq("vehicle_id",vehicle.id).order("created_at",{ascending:false})],
    ["events",supabase.from("activity_events").select("id,event_type,source_module,summary,created_at").eq("organization_id",org.id).eq("vehicle_id",vehicle.id).order("created_at",{ascending:false}).limit(50)]
   ];
   if(canSeeFinance)requests.push(["transactions",supabase.from("financial_transactions").select("id,transaction_date,direction,department,category,amount,description,reference_number,status").eq("organization_id",org.id).eq("vehicle_id",vehicle.id).order("transaction_date",{ascending:false})]);
   const results=await Promise.all(requests.map(async([key,query])=>[key,await query]));
   const failed=results.find(([,r])=>r.error);if(failed)throw failed[1].error;
   const next={repairs:[],estimates:[],rentals:[],towJobs:[],maintenance:[],reports:[],events:[],transactions:[]};
   for(const [key,r] of results)next[key]=r.data||[];
   setHistory(next);
  }catch(e){setError(e.message||"Could not load vehicle history.");}
  finally{setDetailLoading(false);}
 },[org?.id,supabase,canSeeFinance]);
 useEffect(()=>{if(selected){loadHistory(selected);setCustomerToLink(selected.customer_id||"");}else setHistory({repairs:[],estimates:[],rentals:[],towJobs:[],maintenance:[],reports:[],events:[],transactions:[]});},[selectedId,selected?.id,loadHistory]);
 const canLinkCustomer=["owner","admin","dealer","body_shop","fleet"].includes(role);
 const saveCustomerLink=async()=>{if(!selected||!canLinkCustomer)return;setLinkBusy(true);setError("");setNotice("");try{const {error}=await supabase.from("vehicles").update({customer_id:customerToLink||null}).eq("id",selected.id).eq("organization_id",org.id);if(error)throw error;setVehicles(old=>old.map(v=>v.id===selected.id?{...v,customer_id:customerToLink||null}:v));setNotice("Vehicle customer link updated.");}catch(e){setError(e.message||"Could not update vehicle customer link.");}finally{setLinkBusy(false);}};

 const customer=selected?.customer_id?customers.find(c=>c.id===selected.customer_id):null;
 const stat=(label,value)=><div style={{...panel,margin:0,flex:"1 1 120px"}}><div style={muted}>{label}</div><strong style={{display:"block",fontSize:25,color:gold,marginTop:6}}>{value}</strong></div>;
 const section=(heading,rows,render)=><section style={panel}><h3 style={{color:gold,margin:"0 0 8px"}}>{heading}</h3>{rows.length?rows.map((row,i)=><div key={row.id||i} style={{padding:"10px 0",borderTop:"1px solid #403316"}}>{render(row)}</div>):<p style={{...muted,marginBottom:0}}>No records linked to this vehicle yet.</p>}</section>;

 return <section style={{color:"#fff"}}>
  <h1 style={{color:gold,margin:"0 0 5px"}}>Vehicle Intelligence</h1>
  <p style={{...muted,marginTop:0}}>A single vehicle record connecting customer ownership, repair history, estimates, rentals, maintenance, reports and recorded activity.</p>
  <div style={{display:"flex",gap:10,flexWrap:"wrap",margin:"16px 0"}}>{stat("Vehicles",vehicles.length)}{stat("With customer",vehicles.filter(v=>v.customer_id).length)}{stat("In stock",vehicles.filter(v=>v.status==="in_stock").length)}{stat("In repair",vehicles.filter(v=>v.status==="in_repair").length)}</div>
  {error&&<p style={{color:"#ff9999"}}>{error}</p>}{notice&&<p style={{color:"#b8e5bd"}}>{notice}</p>}
  <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(270px,1fr))",gap:14,alignItems:"start"}}>
   <section style={panel}>
    <h3 style={{color:gold,marginTop:0}}>Vehicle registry</h3>
    <input style={input} value={search} onChange={e=>setSearch(e.target.value)} placeholder="Search VIN, stock #, make, model, year…"/>
    {loading?<p style={muted}>Loading vehicle registry…</p>:filtered.length?filtered.map(v=><button key={v.id} onClick={()=>setSelectedId(v.id)} style={{display:"block",width:"100%",textAlign:"left",padding:12,marginTop:8,borderRadius:8,border:selectedId===v.id?"1px solid #d4af37":"1px solid #403316",background:selectedId===v.id?"#28200d":"#0c0c0c",color:"#fff",cursor:"pointer"}}><strong>{title(v)}</strong><div style={{...muted,marginTop:4}}>VIN {v.vin} · {v.stock_number||"No stock #"} · {v.status}</div></button>):<p style={muted}>No matching vehicles. Try another VIN, stock number or model.</p>}
   </section>
   <div>
    {selected?<><section style={panel}>
     <div style={{display:"flex",justifyContent:"space-between",gap:8,flexWrap:"wrap"}}><div><h2 style={{color:gold,margin:"0 0 5px"}}>{title(selected)}</h2><div style={muted}>VIN: {selected.vin}</div></div><span style={{color:gold}}>{selected.status}</span></div>
     <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(145px,1fr))",gap:10,marginTop:14}}>
      {[["Stock #",selected.stock_number||"—"],["Mileage",selected.mileage==null?"—":Number(selected.mileage).toLocaleString()],["Exterior",selected.exterior_color||"—"],["Interior",selected.interior_color||"—"],["Body",selected.body_style||"—"],["Drivetrain",selected.drivetrain||"—"],["Engine",selected.engine||"—"],["Transmission",selected.transmission||"—"]].map(([k,v])=><div key={k} style={{background:"#0b0b0b",padding:9,borderRadius:7}}><div style={muted}>{k}</div><strong>{v}</strong></div>)}
     </div>
     <div style={{borderTop:"1px solid #403316",marginTop:14,paddingTop:12}}><strong>Linked customer</strong><div style={muted}>{customer?customer.display_name+" · "+(customer.phone||customer.email||"No contact details"):"No customer linked to this vehicle"}</div>{canLinkCustomer&&<div style={{display:"flex",gap:8,flexWrap:"wrap",marginTop:9}}><select style={{...input,flex:"1 1 190px"}} value={customerToLink} onChange={e=>setCustomerToLink(e.target.value)}><option value="">No linked customer</option>{customers.map(c=><option key={c.id} value={c.id}>{c.display_name}</option>)}</select><button style={button} disabled={linkBusy||customerToLink===(selected.customer_id||"")} onClick={saveCustomerLink}>{linkBusy?"Saving…":"Save link"}</button></div>}</div>
    </section>
    <div style={{display:"flex",gap:10,flexWrap:"wrap",marginBottom:14}}>{stat("Repair orders",history.repairs.length)}{stat("Estimates",history.estimates.length)}{stat("Rentals",history.rentals.length)}{stat("Maintenance",history.maintenance.length)}</div>
    {detailLoading?<p style={muted}>Loading complete vehicle history…</p>:<>
     {section("Repair history",history.repairs,r=><><strong>RO {r.repair_order_number||"—"} · {r.status}</strong><div style={muted}>{r.complaint||r.diagnosis||"No repair notes"} · Opened {date(r.opened_at||r.created_at)}{r.completed_at?" · Completed "+date(r.completed_at):""}</div></>)}
     {section("Estimates",history.estimates,e=><><strong>Estimate {e.estimate_number||"—"} · {money(e.grand_total)}</strong><div style={muted}>{e.status} · {date(e.created_at)}</div></>)}
     {section("Rental history",history.rentals,r=><><strong>{r.status} · {money(r.daily_rate)}/day</strong><div style={muted}>{date(r.start_at)} – {date(r.returned_at||r.due_at)} · Odometer {r.odometer_out??"—"} to {r.odometer_in??"—"}</div></>)}
     {section("Tow & transport activity",history.towJobs,t=><><strong>Job {t.job_number||"—"} · {t.job_status}</strong><div style={muted}>{t.tow_type||"Tow"} · {t.pickup_address||"Pickup not recorded"} → {t.delivery_address||"Delivery not recorded"} · {date(t.created_at)}</div></>)}
     {section("Maintenance & service",history.maintenance,m=><><strong>{m.category||"Service"} · {date(m.service_date)}</strong><div style={muted}>{m.description||"No description"} · {m.mileage??"—"} miles · {m.vendor||"Vendor not recorded"} · {money(m.cost)}</div>{m.next_service_date&&<div style={muted}>Next service: {date(m.next_service_date)}</div>}</>)}
     {section("Vehicle reports",history.reports,r=><><strong>{r.provider||"Vehicle report"} · {r.report_status}</strong><div style={muted}>{r.provider_reference||"No provider reference"} · {date(r.created_at)}</div></>)}
     {canSeeFinance&&section("Recorded vehicle financial activity",history.transactions,t=><><strong>{t.direction==="income"?"+":"−"}{money(t.amount)} · {t.category||t.department}</strong><div style={muted}>{date(t.transaction_date)} · {t.description||"No description"} · {t.status}</div></>)}
     {section("Vehicle activity timeline",history.events,e=><><strong>{e.summary||e.event_type}</strong><div style={muted}>{e.source_module||"AutoIntel"} · {date(e.created_at)}</div></>)}
    </>}
    </>:<section style={panel}><h3 style={{color:gold}}>Select a vehicle</h3><p style={muted}>Choose a vehicle from the registry to open its full AutoIntel history.</p></section>}
   </div>
  </div>
 </section>;
}
