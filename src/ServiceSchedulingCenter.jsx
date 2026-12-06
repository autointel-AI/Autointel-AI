import React,{useCallback,useEffect,useMemo,useState} from "react";

const gold="#d4af37",panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:16,marginBottom:14},field={width:"100%",boxSizing:"border-box",padding:10,background:"#090909",border:"1px solid #65501f",borderRadius:8,color:"#fff"},btn={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:8,padding:"10px 14px",fontWeight:800,cursor:"pointer"},muted={color:"#aaa",fontSize:13};
const localDate=()=>{const d=new Date();return [d.getFullYear(),String(d.getMonth()+1).padStart(2,"0"),String(d.getDate()).padStart(2,"0")].join("-");};
const localInput=value=>{if(!value)return "";const d=new Date(value);return new Date(d.getTime()-d.getTimezoneOffset()*60000).toISOString().slice(0,16);};
const toIso=value=>value?new Date(value).toISOString():null;
const labelName=m=>m?.email||m?.user_id||"Team member";
const statuses=["scheduled","confirmed","checked_in","in_progress","completed","cancelled","no_show"];
const nextActions={scheduled:["confirmed","checked_in","cancelled","no_show"],confirmed:["scheduled","checked_in","cancelled","no_show"],checked_in:["in_progress","cancelled"],in_progress:["completed","cancelled"]};
const vehicleName=v=>[v?.year,v?.make,v?.model].filter(Boolean).join(" ")||"Vehicle not selected";
export default function ServiceSchedulingCenter({supabase,org,user,role,data,onNavigate}){
 const [branches,setBranches]=useState([]),[assignments,setAssignments]=useState([]),[members,setMembers]=useState([]),[vehicles,setVehicles]=useState([]),[repairOrders,setRepairOrders]=useState([]),[appointments,setAppointments]=useState([]);
 const [selectedBranch,setSelectedBranch]=useState(""),[selectedDate,setSelectedDate]=useState(localDate()),[form,setForm]=useState(null),[busy,setBusy]=useState(false),[loading,setLoading]=useState(true),[error,setError]=useState(""),[notice,setNotice]=useState("");
 const isAdmin=["owner","admin"].includes(role);
 const load=useCallback(async()=>{
  if(!org?.id){setLoading(false);return;}
  setLoading(true);setError("");
  try{
   const [b,a,m,v,r,p]=await Promise.all([
    supabase.from("organization_branches").select("id,name,is_active,is_primary,timezone").eq("organization_id",org.id).eq("is_active",true).order("name"),
    supabase.from("organization_branch_memberships").select("id,branch_id,user_id,department,is_branch_manager").eq("organization_id",org.id),
    supabase.functions.invoke("organization-employees",{body:{action:"list",organization_id:org.id}}),
    supabase.from("vehicles").select("id,branch_id,year,make,model,vin,stock_number").eq("organization_id",org.id).order("updated_at",{ascending:false}).limit(1000),
    supabase.from("repair_orders").select("id,branch_id,vehicle_id,repair_order_number,customer_name,customer_phone,status").eq("organization_id",org.id).order("created_at",{ascending:false}).limit(1000),
    supabase.from("service_appointments").select("*").eq("organization_id",org.id).order("starts_at",{ascending:true}).limit(1000)
   ]);
   for(const x of [b,a,v,r,p])if(x.error)throw x.error;
   if(m.error)throw m.error;if(m.data?.error)throw new Error(m.data.error);
   setBranches(b.data||[]);setAssignments(a.data||[]);setMembers(m.data?.members||[]);setVehicles(v.data||[]);setRepairOrders(r.data||[]);setAppointments(p.data||[]);
   setSelectedBranch(old=>old&&((b.data||[]).some(x=>x.id===old))?old:((b.data||[]).find(x=>x.is_primary)?.id||(b.data||[])[0]?.id||""));
  }catch(e){setError(e.message||"Could not load service scheduling records.");}
  finally{setLoading(false);}
 },[supabase,org?.id]);
 useEffect(()=>{load();},[load]);
 const accessibleBranches=useMemo(()=>isAdmin?branches:branches.filter(b=>assignments.some(a=>a.branch_id===b.id&&a.user_id===user?.id&&(a.is_branch_manager||["general","service","collision","management"].includes(a.department||"general")))),[branches,assignments,isAdmin,user?.id]);
 const branchAssignments=useMemo(()=>assignments.filter(a=>a.branch_id===selectedBranch&&(a.is_branch_manager||["general","service","collision","management"].includes(a.department||"general"))),[assignments,selectedBranch]);
 const memberById=useMemo(()=>new Map(members.map(m=>[m.user_id,m])),[members]);
 const branchVehicles=useMemo(()=>vehicles.filter(v=>!v.branch_id||v.branch_id===selectedBranch),[vehicles,selectedBranch]);
 const branchOrders=useMemo(()=>repairOrders.filter(r=>r.branch_id===selectedBranch),[repairOrders,selectedBranch]);
 const branchAppointments=useMemo(()=>appointments.filter(a=>a.branch_id===selectedBranch&&a.starts_at.slice(0,10)===selectedDate),[appointments,selectedBranch,selectedDate]);
 const staffOptions=useMemo(()=>branchAssignments.map(a=>({id:a.user_id,label:labelName(memberById.get(a.user_id)),department:a.department||"general"})),[branchAssignments,memberById]);
 const emptyForm=()=>({id:"",customer_name:"",customer_phone:"",customer_email:"",vehicle_id:"",repair_order_id:"",appointment_type:"maintenance",starts_at:selectedDate+"T09:00",ends_at:selectedDate+"T10:00",promised_at:"",service_bay:"",assigned_technician_id:"",assigned_advisor_id:"",customer_concern:"",internal_notes:""});
 const openNew=()=>{setError("");setNotice("");setForm(emptyForm());};
 const openEdit=a=>{setError("");setNotice("");setForm({id:a.id,customer_name:a.customer_name||"",customer_phone:a.customer_phone||"",customer_email:a.customer_email||"",vehicle_id:a.vehicle_id||"",repair_order_id:a.repair_order_id||"",appointment_type:a.appointment_type,starts_at:localInput(a.starts_at),ends_at:localInput(a.ends_at),promised_at:localInput(a.promised_at),service_bay:a.service_bay||"",assigned_technician_id:a.assigned_technician_id||"",assigned_advisor_id:a.assigned_advisor_id||"",customer_concern:a.customer_concern||"",internal_notes:a.internal_notes||""});};
 const updateForm=(key,value)=>setForm(s=>({...s,[key]:value}));
 const save=async e=>{
  e.preventDefault();if(!selectedBranch||!form)return;
  setBusy(true);setError("");setNotice("");
  try{
   if(new Date(form.ends_at)<=new Date(form.starts_at))throw new Error("End time must be after start time.");
   const vehicle=branchVehicles.find(v=>v.id===form.vehicle_id);
   const order=branchOrders.find(r=>r.id===form.repair_order_id);
   if(form.vehicle_id&&!vehicle)throw new Error("Choose a vehicle assigned to this branch or a workspace-wide vehicle.");
   if(form.repair_order_id&&!order)throw new Error("Choose a repair order from this branch.");
   const payload={branch_id:selectedBranch,vehicle_id:form.vehicle_id||null,customer_id:null,repair_order_id:form.repair_order_id||null,customer_name:form.customer_name.trim(),customer_phone:form.customer_phone.trim()||null,customer_email:form.customer_email.trim()||null,appointment_type:form.appointment_type,starts_at:toIso(form.starts_at),ends_at:toIso(form.ends_at),promised_at:toIso(form.promised_at),service_bay:form.service_bay.trim()||null,assigned_technician_id:form.assigned_technician_id||null,assigned_advisor_id:form.assigned_advisor_id||null,customer_concern:form.customer_concern.trim()||null,internal_notes:form.internal_notes.trim()||null};
   if(form.id){const {error}=await supabase.from("service_appointments").update(payload).eq("id",form.id).eq("organization_id",org.id).select("id").single();if(error)throw error;setNotice("Appointment updated. Scheduling conflicts are checked by the database.");}
   else{const {error}=await supabase.from("service_appointments").insert({...payload,organization_id:org.id,created_by:user.id}).select("id").single();if(error)throw error;setNotice("Appointment created. Scheduling conflicts are checked by the database.");}
   setForm(null);await load();
  }catch(e){setError(e.message||"Could not save appointment.");}
  finally{setBusy(false);}
 };
 const changeStatus=async(a,status)=>{
  if(!nextActions[a.status]?.includes(status))return;
  setBusy(true);setError("");setNotice("");
  try{const {error}=await supabase.from("service_appointments").update({status}).eq("id",a.id).eq("organization_id",org.id);if(error)throw error;setNotice("Appointment status updated.");await load();}
  catch(e){setError(e.message||"Could not update appointment.");}
  finally{setBusy(false);}
 };
 const displayTime=value=>new Date(value).toLocaleTimeString([],{hour:"numeric",minute:"2-digit"});
 const branch=branches.find(b=>b.id===selectedBranch);
 const todayAppointments=branchAppointments.filter(a=>!["cancelled","no_show"].includes(a.status));
 const countBy=status=>todayAppointments.filter(a=>a.status===status).length;
 if(!org?.id)return <section style={panel}><h2 style={{color:gold}}>Choose a workspace</h2></section>;
 return <div style={{color:"#fff"}}>
  <div style={{display:"flex",justifyContent:"space-between",gap:12,alignItems:"center",flexWrap:"wrap"}}><div><h1 style={{color:gold,margin:"0 0 5px"}}>Service Scheduling & Dispatch</h1><p style={muted}>Appointments, technician assignments, service bays and repair-order handoff.</p></div><div style={{display:"flex",gap:8,flexWrap:"wrap"}}><button style={btn} onClick={load} disabled={busy}>Refresh</button><button style={btn} onClick={()=>onNavigate?.("inspections")}>Digital Inspections</button></div></div>
  {error&&<p style={{color:"#ff9999"}}>{error}</p>}{notice&&<p style={{color:"#b8e5bd"}}>{notice}</p>}
  {loading?<section style={panel}>Loading service schedule…</section>:accessibleBranches.length===0?<section style={panel}><h3 style={{color:gold}}>No service branch access</h3><p style={muted}>Ask an owner or administrator to assign you to an active branch with Service, General, Collision or branch-manager access.</p></section>:<>
   <section style={{...panel,display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(180px,1fr))",gap:12,alignItems:"end"}}>
    <label style={muted}>Branch<select style={field} value={selectedBranch} onChange={e=>setSelectedBranch(e.target.value)}>{accessibleBranches.map(b=><option key={b.id} value={b.id}>{b.name}</option>)}</select></label>
    <label style={muted}>Schedule date<input style={field} type="date" value={selectedDate} onChange={e=>setSelectedDate(e.target.value)}/></label>
    <button style={btn} onClick={openNew}>+ New appointment</button>
   </section>
   <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(130px,1fr))",gap:10,marginBottom:14}}>
    {[["Appointments",todayAppointments.length],["Confirmed",countBy("confirmed")],["Checked in",countBy("checked_in")],["In progress",countBy("in_progress")]].map(([t,v])=><div key={t} style={{...panel,margin:0}}><div style={muted}>{t}</div><strong style={{fontSize:26,color:gold}}>{v}</strong></div>)}
   </div>
   {form&&<form onSubmit={save} style={panel}>
    <div style={{display:"flex",justifyContent:"space-between",gap:10,alignItems:"center"}}><h2 style={{color:gold,margin:0}}>{form.id?"Reschedule / Edit Appointment":"Create Service Appointment"}</h2><button type="button" style={{...btn,background:"#333",color:"#fff"}} onClick={()=>setForm(null)}>Close</button></div>
    <p style={muted}>Branch: {branch?.name||"—"}. All times are entered in your device's local timezone and saved consistently.</p>
    <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(180px,1fr))",gap:10,marginTop:12}}>
     <label style={muted}>Customer name<input style={field} required maxLength={160} value={form.customer_name} onChange={e=>updateForm("customer_name",e.target.value)}/></label>
     <label style={muted}>Phone<input style={field} value={form.customer_phone} onChange={e=>updateForm("customer_phone",e.target.value)}/></label>
     <label style={muted}>Email<input style={field} type="email" value={form.customer_email} onChange={e=>updateForm("customer_email",e.target.value)}/></label>
     <label style={muted}>Appointment type<select style={field} value={form.appointment_type} onChange={e=>updateForm("appointment_type",e.target.value)}>{["maintenance","diagnostic","repair","collision","inspection","tires","other"].map(x=><option key={x} value={x}>{x.replace("_"," ")}</option>)}</select></label>
     <label style={muted}>Vehicle<select style={field} value={form.vehicle_id} onChange={e=>updateForm("vehicle_id",e.target.value)}><option value="">No vehicle linked</option>{branchVehicles.map(v=><option key={v.id} value={v.id}>{[v.year,v.make,v.model].filter(Boolean).join(" ")} · {v.vin||v.stock_number||"Vehicle"}</option>)}</select></label>
     <label style={muted}>Repair order<select style={field} value={form.repair_order_id} onChange={e=>{const id=e.target.value;updateForm("repair_order_id",id);const ro=branchOrders.find(x=>x.id===id);if(ro){setForm(s=>({...s,repair_order_id:id,vehicle_id:ro.vehicle_id||s.vehicle_id,customer_name:ro.customer_name||s.customer_name,customer_phone:ro.customer_phone||s.customer_phone}));}}}><option value="">Not linked yet</option>{branchOrders.map(r=><option key={r.id} value={r.id}>{r.repair_order_number||"Repair order"} · {r.customer_name||"Customer"} · {r.status}</option>)}</select></label>
     <label style={muted}>Start time<input style={field} required type="datetime-local" value={form.starts_at} onChange={e=>updateForm("starts_at",e.target.value)}/></label>
     <label style={muted}>End time<input style={field} required type="datetime-local" value={form.ends_at} onChange={e=>updateForm("ends_at",e.target.value)}/></label>
     <label style={muted}>Promised completion<input style={field} type="datetime-local" value={form.promised_at} onChange={e=>updateForm("promised_at",e.target.value)}/></label>
     <label style={muted}>Service bay<input style={field} maxLength={80} placeholder="e.g. Bay 2" value={form.service_bay} onChange={e=>updateForm("service_bay",e.target.value)}/></label>
     <label style={muted}>Technician<select style={field} value={form.assigned_technician_id} onChange={e=>updateForm("assigned_technician_id",e.target.value)}><option value="">Unassigned</option>{staffOptions.map(x=><option key={x.id} value={x.id}>{x.label} · {x.department}</option>)}</select></label>
     <label style={muted}>Service advisor<select style={field} value={form.assigned_advisor_id} onChange={e=>updateForm("assigned_advisor_id",e.target.value)}><option value="">Unassigned</option>{staffOptions.map(x=><option key={x.id} value={x.id}>{x.label} · {x.department}</option>)}</select></label>
    </div>
    <label style={{...muted,display:"block",marginTop:10}}>Customer concern<textarea style={{...field,minHeight:65}} value={form.customer_concern} onChange={e=>updateForm("customer_concern",e.target.value)} placeholder="What does the customer need checked or repaired?"/></label>
    <label style={{...muted,display:"block",marginTop:10}}>Internal notes<textarea style={{...field,minHeight:65}} value={form.internal_notes} onChange={e=>updateForm("internal_notes",e.target.value)}/></label>
    <button style={{...btn,marginTop:12}} disabled={busy}>{busy?"Saving…":form.id?"Save appointment":"Create appointment"}</button>
   </form>}
   <section style={panel}><div style={{display:"flex",justifyContent:"space-between",gap:10,flexWrap:"wrap",alignItems:"center"}}><h2 style={{color:gold,margin:"0 0 8px"}}>{selectedDate} · {branch?.name||"Branch"} schedule</h2><span style={muted}>{branchAppointments.length} total records</span></div>
    {branchAppointments.length===0?<p style={muted}>No appointments scheduled for this day.</p>:<div style={{display:"grid",gap:10}}>{branchAppointments.map(a=>{const vehicle=vehicles.find(v=>v.id===a.vehicle_id);const tech=memberById.get(a.assigned_technician_id);const advisor=memberById.get(a.assigned_advisor_id);return <article key={a.id} style={{background:"#0c0c0c",border:"1px solid #403316",borderRadius:10,padding:13}}>
      <div style={{display:"flex",justifyContent:"space-between",gap:10,flexWrap:"wrap"}}><div><strong style={{color:"#f0d477"}}>{displayTime(a.starts_at)}–{displayTime(a.ends_at)} · {a.customer_name}</strong><div style={muted}>{a.appointment_type.replace("_"," ")} · {vehicleName(vehicle)} · {a.service_bay||"No bay assigned"}</div></div><span style={{color:a.status==="in_progress"?"#8dd5a1":a.status==="cancelled"?"#ff9999":"#e4c45d",fontSize:12,fontWeight:700}}>{a.status.replace("_"," ").toUpperCase()}</span></div>
      <div style={{...muted,marginTop:6}}>Technician: {labelName(tech)} · Advisor: {labelName(advisor)}{a.promised_at?" · Promised: "+new Date(a.promised_at).toLocaleString():""}</div>
      {a.customer_concern&&<p style={{margin:"8px 0 0",fontSize:13,color:"#ddd"}}>{a.customer_concern}</p>}
      <div style={{display:"flex",gap:7,flexWrap:"wrap",marginTop:10}}>{!["completed","cancelled","no_show"].includes(a.status)&&<button style={btn} disabled={busy} onClick={()=>openEdit(a)}>Edit / Reschedule</button>}{(nextActions[a.status]||[]).map(s=><button key={s} style={{...btn,background:s==="cancelled"?"#4a2020":"#2c2717",color:s==="cancelled"?"#ffd0d0":"#f0d477",border:"1px solid #57451d"}} disabled={busy} onClick={()=>changeStatus(a,s)}>{({confirmed:"Confirm",checked_in:"Check in",in_progress:"Start work",completed:"Complete",cancelled:"Cancel",no_show:"No-show",scheduled:"Reopen"})[s]}</button>)}</div>
     </article>;})}</div>}
   </section>
   <p style={muted}>Technician and bay conflicts are enforced in the database, not just in the screen. Appointment changes are recorded in an append-only event history. Customer messages are not sent automatically.</p>
  </>}
 </div>;
}
