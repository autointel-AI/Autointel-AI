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
 const [ownershipForm,setOwnershipForm]=useState({event_type:"acquired",event_date:new Date().toISOString().slice(0,10),owner_name:"",counterparty:"",odometer:"",title_state:"",title_status:"",notes:""});
 const [reminderForm,setReminderForm]=useState({reminder_type:"maintenance",description:"",due_date:"",due_mileage:""});
 const [reportForm,setReportForm]=useState({provider:"carfax",report_type:"history",provider_reference:"",provider_order_id:"",report_notes:""});
 const [saving,setSaving]=useState("");
 const [recallBusy,setRecallBusy]=useState(false);
 const [history,setHistory]=useState({repairs:[],estimates:[],rentals:[],towJobs:[],maintenance:[],reports:[],ownership:[],recalls:[],reminders:[],events:[],transactions:[]});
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
    ["reports",supabase.from("vehicle_reports").select("id,provider,report_status,provider_reference,report_type,provider_order_id,report_notes,imported_at,created_at").eq("organization_id",org.id).eq("vehicle_id",vehicle.id).order("created_at",{ascending:false})],
    ["ownership",supabase.from("vehicle_ownership_events").select("id,event_type,event_date,owner_name,counterparty,odometer,title_state,title_status,source,notes").eq("organization_id",org.id).eq("vehicle_id",vehicle.id).order("event_date",{ascending:false})],
    ["recalls",supabase.from("vehicle_recall_records").select("id,campaign_number,component,summary,consequence,remedy,report_date,status,source,last_checked_at,notes").eq("organization_id",org.id).eq("vehicle_id",vehicle.id).order("report_date",{ascending:false})],
    ["reminders",supabase.from("vehicle_service_reminders").select("id,reminder_type,description,due_date,due_mileage,status,completed_at").eq("organization_id",org.id).eq("vehicle_id",vehicle.id).order("created_at",{ascending:false})],
    ["events",supabase.from("activity_events").select("id,event_type,source_module,summary,created_at").eq("organization_id",org.id).eq("vehicle_id",vehicle.id).order("created_at",{ascending:false}).limit(50)]
   ];
   if(canSeeFinance)requests.push(["transactions",supabase.from("financial_transactions").select("id,transaction_date,direction,department,category,amount,description,reference_number,status").eq("organization_id",org.id).eq("vehicle_id",vehicle.id).order("transaction_date",{ascending:false})]);
   const results=await Promise.all(requests.map(async([key,query])=>[key,await query]));
   const failed=results.find(([,r])=>r.error);if(failed)throw failed[1].error;
   const next={repairs:[],estimates:[],rentals:[],towJobs:[],maintenance:[],reports:[],ownership:[],recalls:[],reminders:[],events:[],transactions:[]};
   for(const [key,r] of results)next[key]=r.data||[];
   setHistory(next);
  }catch(e){setError(e.message||"Could not load vehicle history.");}
  finally{setDetailLoading(false);}
 },[org?.id,supabase,canSeeFinance]);
 useEffect(()=>{if(selected){loadHistory(selected);setCustomerToLink(selected.customer_id||"");}else setHistory({repairs:[],estimates:[],rentals:[],towJobs:[],maintenance:[],reports:[],ownership:[],recalls:[],reminders:[],events:[],transactions:[]});},[selectedId,selected?.id,loadHistory]);
 const canLinkCustomer=["owner","admin","dealer","body_shop","fleet"].includes(role);
 const saveCustomerLink=async()=>{if(!selected||!canLinkCustomer)return;setLinkBusy(true);setError("");setNotice("");try{const {error}=await supabase.from("vehicles").update({customer_id:customerToLink||null}).eq("id",selected.id).eq("organization_id",org.id);if(error)throw error;setVehicles(old=>old.map(v=>v.id===selected.id?{...v,customer_id:customerToLink||null}:v));setNotice("Vehicle customer link updated.");}catch(e){setError(e.message||"Could not update vehicle customer link.");}finally{setLinkBusy(false);}};


 const canEditVehicle=["owner","admin","dealer","body_shop","fleet","technician"].includes(role);
 const addOwnership=async e=>{e.preventDefault();if(!selected||!canEditVehicle)return;setSaving("ownership");setError("");setNotice("");try{const payload={organization_id:org.id,vehicle_id:selected.id,...ownershipForm,odometer:ownershipForm.odometer===""?null:Number(ownershipForm.odometer),created_by:user.id};const {error}=await supabase.from("vehicle_ownership_events").insert(payload);if(error)throw error;setOwnershipForm({event_type:"ownership_transfer",event_date:new Date().toISOString().slice(0,10),owner_name:"",counterparty:"",odometer:"",title_state:"",title_status:"",notes:""});setNotice("Ownership/title event saved.");await loadHistory(selected);}catch(e){setError(e.message||"Could not save ownership history.");}finally{setSaving("");}};
 const addReminder=async e=>{e.preventDefault();if(!selected||!canEditVehicle)return;setSaving("reminder");setError("");setNotice("");try{const payload={organization_id:org.id,vehicle_id:selected.id,...reminderForm,due_mileage:reminderForm.due_mileage===""?null:Number(reminderForm.due_mileage),created_by:user.id};const {error}=await supabase.from("vehicle_service_reminders").insert(payload);if(error)throw error;setReminderForm({reminder_type:"maintenance",description:"",due_date:"",due_mileage:""});setNotice("Service reminder saved.");await loadHistory(selected);}catch(e){setError(e.message||"Could not save service reminder.");}finally{setSaving("");}};
 const addReport=async e=>{e.preventDefault();if(!selected)return;setSaving("report");setError("");setNotice("");try{const {error}=await supabase.from("vehicle_reports").insert({organization_id:org.id,vehicle_id:selected.id,vin:selected.vin,provider:reportForm.provider,report_status:"available",provider_reference:reportForm.provider_reference||null,report_type:reportForm.report_type,provider_order_id:reportForm.provider_order_id||null,report_notes:reportForm.report_notes||null,imported_at:new Date().toISOString(),requested_by:user.id});if(error)throw error;setReportForm({provider:"carfax",report_type:"history",provider_reference:"",provider_order_id:"",report_notes:""});setNotice("Vehicle report record saved. This records the report reference; it does not fetch a paid report.");await loadHistory(selected);}catch(e){setError(e.message||"Could not save report record.");}finally{setSaving("");}};
 const checkNhtsaRecalls=async()=>{if(!selected?.year||!selected?.make||!selected?.model)return;setRecallBusy(true);setError("");setNotice("");try{const url="https://api.nhtsa.gov/recalls/recallsByVehicle?make="+encodeURIComponent(selected.make)+"&model="+encodeURIComponent(selected.model)+"&modelYear="+encodeURIComponent(selected.year);const response=await fetch(url);if(!response.ok)throw new Error("NHTSA recall lookup is temporarily unavailable.");const body=await response.json();const found=body.results||[];const existing=history.recalls;const mapped=found.map(r=>({organization_id:org.id,vehicle_id:selected.id,campaign_number:String(r.NHTSACampaignNumber||r.NHTSAActionNumber||"").trim(),component:r.Component||null,summary:r.Summary||null,consequence:r.Consequence||null,remedy:r.Remedy||null,report_date:r.ReportReceivedDate||null,source:"NHTSA",source_url:"https://www.nhtsa.gov/recalls",last_checked_at:new Date().toISOString(),created_by:user.id})).filter(r=>r.campaign_number);const existingNumbers=new Set(existing.map(r=>r.campaign_number));const fresh=mapped.filter(r=>!existingNumbers.has(r.campaign_number));if(fresh.length){const {error}=await supabase.from("vehicle_recall_records").insert(fresh);if(error)throw error;}for(const old of existing){const {error}=await supabase.from("vehicle_recall_records").update({last_checked_at:new Date().toISOString()}).eq("id",old.id).eq("organization_id",org.id);if(error)throw error;}setNotice(found.length+" NHTSA campaign(s) returned for this year/make/model; "+fresh.length+" new campaign(s) saved. Confirm VIN applicability with NHTSA or an authorized dealer.");await loadHistory(selected);}catch(e){setError(e.message||"Recall lookup failed.");}finally{setRecallBusy(false);}};
 const updateRecall=async (recall,status)=>{try{const {error}=await supabase.from("vehicle_recall_records").update({status,verified_at:new Date().toISOString()}).eq("id",recall.id).eq("organization_id",org.id);if(error)throw error;setNotice("Recall status updated.");await loadHistory(selected);}catch(e){setError(e.message||"Could not update recall status.");}};
 const completeReminder=async reminder=>{try{const {error}=await supabase.from("vehicle_service_reminders").update({status:"completed",completed_at:new Date().toISOString(),completed_by:user.id}).eq("id",reminder.id).eq("organization_id",org.id);if(error)throw error;setNotice("Reminder marked complete.");await loadHistory(selected);}catch(e){setError(e.message||"Could not complete reminder.");}};
 const postedTransactions=history.transactions.filter(t=>t.status==="posted");
 const recordedIncome=postedTransactions.filter(t=>t.direction==="income").reduce((n,t)=>n+Number(t.amount||0),0);
 const recordedExpenses=postedTransactions.filter(t=>t.direction==="expense").reduce((n,t)=>n+Number(t.amount||0),0);
 const recordedMargin=recordedIncome-recordedExpenses;
 const reminderState=r=>{const today=new Date().toISOString().slice(0,10);if(r.due_date&&r.due_date<today)return "Overdue";if(r.due_mileage!=null&&selected?.mileage!=null&&Number(r.due_mileage)<=Number(selected.mileage))return "Mileage overdue";if(r.due_date&&r.due_date<=new Date(Date.now()+30*86400000).toISOString().slice(0,10))return "Due soon";if(r.due_mileage!=null&&selected?.mileage!=null&&Number(r.due_mileage)<=Number(selected.mileage)+500)return "Due soon";return "Upcoming";};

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
     
     {section("Ownership & title history",history.ownership,r=><><strong>{r.event_type.replaceAll("_"," ")} · {date(r.event_date)}</strong><div style={muted}>Owner: {r.owner_name||"Not recorded"} · Other party: {r.counterparty||"—"} · Odometer: {r.odometer??"—"} · Title: {[r.title_status,r.title_state].filter(Boolean).join(" / ")||"—"}</div>{r.notes&&<div style={muted}>{r.notes}</div>}</>)}
     {canEditVehicle&&<section style={panel}><h3 style={{color:gold,marginTop:0}}>Add ownership / title event</h3><form onSubmit={addOwnership} style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(150px,1fr))",gap:9}}><select style={input} value={ownershipForm.event_type} onChange={e=>setOwnershipForm(v=>({...v,event_type:e.target.value}))}><option value="acquired">Acquired</option><option value="ownership_transfer">Ownership transfer</option><option value="sold">Sold</option><option value="trade_in">Trade-in</option><option value="title_update">Title update</option><option value="other">Other</option></select><input style={input} type="date" value={ownershipForm.event_date} onChange={e=>setOwnershipForm(v=>({...v,event_date:e.target.value}))} required/><input style={input} placeholder="Owner name" value={ownershipForm.owner_name} onChange={e=>setOwnershipForm(v=>({...v,owner_name:e.target.value}))}/><input style={input} placeholder="Other party / seller" value={ownershipForm.counterparty} onChange={e=>setOwnershipForm(v=>({...v,counterparty:e.target.value}))}/><input style={input} type="number" min="0" placeholder="Odometer" value={ownershipForm.odometer} onChange={e=>setOwnershipForm(v=>({...v,odometer:e.target.value}))}/><input style={input} placeholder="Title state" value={ownershipForm.title_state} onChange={e=>setOwnershipForm(v=>({...v,title_state:e.target.value}))}/><input style={input} placeholder="Title status (clean, rebuilt…)" value={ownershipForm.title_status} onChange={e=>setOwnershipForm(v=>({...v,title_status:e.target.value}))}/><input style={{...input,gridColumn:"1 / -1"}} placeholder="Notes / source" value={ownershipForm.notes} onChange={e=>setOwnershipForm(v=>({...v,notes:e.target.value}))}/><button style={button} disabled={saving==="ownership"}>{saving==="ownership"?"Saving…":"Save ownership event"}</button></form></section>}
     <section style={panel}><div style={{display:"flex",justifyContent:"space-between",gap:8,flexWrap:"wrap",alignItems:"center"}}><h3 style={{color:gold,margin:0}}>Safety recalls</h3><button style={button} disabled={recallBusy} onClick={checkNhtsaRecalls}>{recallBusy?"Checking NHTSA…":"Check NHTSA recalls"}</button></div><p style={muted}>NHTSA lookup is based on year, make and model. It is not a VIN-level confirmation; verify campaign applicability using the VIN with NHTSA or an authorized dealer.</p>{history.recalls.length?history.recalls.map(r=><div key={r.id} style={{borderTop:"1px solid #403316",padding:"10px 0"}}><strong>{r.campaign_number} · {r.component||"Recall"}</strong><div style={muted}>{r.status} · {date(r.report_date)} · Last checked {date(r.last_checked_at)}</div><p>{r.summary}</p>{r.consequence&&<p style={muted}>Consequence: {r.consequence}</p>}{r.remedy&&<p style={muted}>Remedy: {r.remedy}</p>}{canEditVehicle&&<div style={{display:"flex",gap:8,flexWrap:"wrap"}}><button style={button} onClick={()=>updateRecall(r,"repaired")}>Mark repaired</button><button style={{...button,background:"#333",color:"#fff"}} onClick={()=>updateRecall(r,"not_applicable")}>Not applicable</button><button style={{...button,background:"#333",color:"#fff"}} onClick={()=>updateRecall(r,"open")}>Reopen</button></div>}</div>):<p style={muted}>No saved recall campaigns for this vehicle yet.</p>}</section>
     <section style={panel}><h3 style={{color:gold,marginTop:0}}>Service reminders</h3>{history.reminders.length?history.reminders.map(r=><div key={r.id} style={{borderTop:"1px solid #403316",padding:"10px 0"}}><strong>{r.description}</strong><div style={muted}>{r.reminder_type} · {r.status} · {r.due_date?"Due "+date(r.due_date):""} {r.due_mileage!=null?"· "+Number(r.due_mileage).toLocaleString()+" miles":""} · {r.status==="pending"?reminderState(r):""}</div>{r.status==="pending"&&canEditVehicle&&<button style={button} onClick={()=>completeReminder(r)}>Mark complete</button>}</div>):<p style={muted}>No service reminders yet.</p>}{canEditVehicle&&<form onSubmit={addReminder} style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(150px,1fr))",gap:9,marginTop:12}}><select style={input} value={reminderForm.reminder_type} onChange={e=>setReminderForm(v=>({...v,reminder_type:e.target.value}))}><option value="maintenance">Maintenance</option><option value="oil_change">Oil change</option><option value="tire_rotation">Tire rotation</option><option value="registration">Registration</option><option value="inspection">Inspection</option><option value="warranty">Warranty</option><option value="other">Other</option></select><input style={input} placeholder="Reminder description" value={reminderForm.description} onChange={e=>setReminderForm(v=>({...v,description:e.target.value}))} required/><input style={input} type="date" value={reminderForm.due_date} onChange={e=>setReminderForm(v=>({...v,due_date:e.target.value}))}/><input style={input} type="number" min="0" placeholder="Due mileage" value={reminderForm.due_mileage} onChange={e=>setReminderForm(v=>({...v,due_mileage:e.target.value}))}/><button style={button} disabled={saving==="reminder"||(!reminderForm.due_date&&!reminderForm.due_mileage)}>{saving==="reminder"?"Saving…":"Add reminder"}</button></form>}</section>
     <section style={panel}><h3 style={{color:gold,marginTop:0}}>Vehicle history reports</h3><p style={muted}>Track CARFAX, AutoCheck, NHTSA and other report references. Direct paid-report ordering/import requires an approved vendor account and API agreement.</p>{history.reports.map(r=><div key={r.id} style={{borderTop:"1px solid #403316",padding:"9px 0"}}><strong>{r.provider.toUpperCase()} · {r.report_type} · {r.report_status}</strong><div style={muted}>Reference: {r.provider_reference||"—"} · Order: {r.provider_order_id||"—"} · Added {date(r.imported_at||r.created_at)}</div>{r.report_notes&&<div style={muted}>{r.report_notes}</div>}</div>)}<form onSubmit={addReport} style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(150px,1fr))",gap:9,marginTop:12}}><select style={input} value={reportForm.provider} onChange={e=>setReportForm(v=>({...v,provider:e.target.value}))}><option value="carfax">CARFAX</option><option value="autocheck">AutoCheck</option><option value="nhtsa">NHTSA</option><option value="other">Other</option></select><select style={input} value={reportForm.report_type} onChange={e=>setReportForm(v=>({...v,report_type:e.target.value}))}><option value="history">Vehicle history</option><option value="recall">Recall</option><option value="title">Title</option><option value="inspection">Inspection</option><option value="other">Other</option></select><input style={input} placeholder="Report reference" value={reportForm.provider_reference} onChange={e=>setReportForm(v=>({...v,provider_reference:e.target.value}))}/><input style={input} placeholder="Order ID" value={reportForm.provider_order_id} onChange={e=>setReportForm(v=>({...v,provider_order_id:e.target.value}))}/><input style={{...input,gridColumn:"1 / -1"}} placeholder="Notes / import details" value={reportForm.report_notes} onChange={e=>setReportForm(v=>({...v,report_notes:e.target.value}))}/><button style={button} disabled={saving==="report"}>{saving==="report"?"Saving…":"Save report reference"}</button></form></section>
     {canSeeFinance&&<section style={panel}><h3 style={{color:gold,marginTop:0}}>Recorded vehicle financial summary</h3><p style={muted}>Based only on posted transactions explicitly linked to this vehicle. This is not full vehicle profit unless acquisition, reconditioning, operating costs and all revenue have been entered.</p><div style={{display:"flex",gap:10,flexWrap:"wrap"}}><div style={{...panel,margin:0,flex:1}}><div style={muted}>Recorded income</div><strong style={{color:gold}}>{money(recordedIncome)}</strong></div><div style={{...panel,margin:0,flex:1}}><div style={muted}>Recorded expenses</div><strong style={{color:gold}}>{money(recordedExpenses)}</strong></div><div style={{...panel,margin:0,flex:1}}><div style={muted}>Recorded margin</div><strong style={{color:recordedMargin>=0?"#9dd6a5":"#ff9999"}}>{money(recordedMargin)}</strong></div></div></section>}

     {canSeeFinance&&section("Recorded vehicle financial activity",history.transactions,t=><><strong>{t.direction==="income"?"+":"−"}{money(t.amount)} · {t.category||t.department}</strong><div style={muted}>{date(t.transaction_date)} · {t.description||"No description"} · {t.status}</div></>)}
     {section("Vehicle activity timeline",history.events,e=><><strong>{e.summary||e.event_type}</strong><div style={muted}>{e.source_module||"AutoIntel"} · {date(e.created_at)}</div></>)}
    </>}
    </>:<section style={panel}><h3 style={{color:gold}}>Select a vehicle</h3><p style={muted}>Choose a vehicle from the registry to open its full AutoIntel history.</p></section>}
   </div>
  </div>
 </section>;
}
