import React,{useCallback,useEffect,useMemo,useState} from "react";

const gold="#d4af37",panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:16,marginBottom:14},button={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:8,padding:"9px 13px",fontWeight:800,cursor:"pointer"};
const days=(date,now)=>Math.floor((now-new Date(date).getTime())/86400000);
const validDate=value=>value&&Number.isFinite(new Date(value).getTime());
const money=value=>"$"+Number(value||0).toLocaleString("en-US",{minimumFractionDigits:2,maximumFractionDigits:2});

export default function OpportunityEngine({supabase,org,user,data,onNavigate}){
 const [tasks,setTasks]=useState([]),[loading,setLoading]=useState(true),[saving,setSaving]=useState(""),[error,setError]=useState(""),[notice,setNotice]=useState("");
 const loadTasks=useCallback(async()=>{
  if(!org?.id)return;setLoading(true);
  const {data:rows,error}=await supabase.from("business_tasks").select("id,title,status,due_at,source,created_at").eq("organization_id",org.id).order("created_at",{ascending:false}).limit(200);
  if(error)setError(error.message);else setTasks(rows||[]);setLoading(false);
 },[supabase,org?.id]);
 useEffect(()=>{loadTasks();},[loadTasks]);
 const opportunities=useMemo(()=>{
  const now=Date.now(),out=[];
  const add=(key,title,description,department,priority,records,destination,proof)=>out.push({key,title,description,department,priority,records,destination,proof});
  const agedVehicles=(data.vehicles||[]).filter(v=>["in_stock","available","inventory"].includes(String(v.status||"").toLowerCase())&&validDate(v.created_at)&&days(v.created_at,now)>=30);
  if(agedVehicles.length)add("aged-inventory",`Review ${agedVehicles.length} aging inventory vehicle${agedVehicles.length===1?"":"s"}`, "These vehicles have been in the system for at least 30 days. Review market pricing, condition, carrying cost and merchandising before deciding whether to adjust or wholesale.", "sales","high",agedVehicles.length,"vehicles",agedVehicles.map(v=>[v.year,v.make,v.model].filter(Boolean).join(" ")||v.vin||"Vehicle").join(", "));
  const staleRO=(data.repairs||[]).filter(r=>!["completed","closed","cancelled","delivered"].includes(String(r.status||"").toLowerCase())&&validDate(r.opened_at||r.created_at)&&days(r.opened_at||r.created_at,now)>=7);
  if(staleRO.length)add("stale-repair-orders",`Follow up on ${staleRO.length} open repair order${staleRO.length===1?"":"s"}`,"These repair orders have been open for at least seven days. Check parts, approvals, technician status and the next customer update.","service","high",staleRO.length,"repairs",staleRO.map(r=>r.repair_order_number||r.customer_name||"Repair order").join(", "));
  const draftEstimates=(data.estimates||[]).filter(e=>String(e.status||"").toLowerCase()==="draft"&&validDate(e.created_at)&&days(e.created_at,now)>=3);
  if(draftEstimates.length)add("draft-estimates",`Review ${draftEstimates.length} draft estimate${draftEstimates.length===1?"":"s"}`,"Draft estimates older than three days may need review, completion or a customer follow-up. Confirm status before contacting anyone.","collision","normal",draftEstimates.length,"estimates",draftEstimates.map(e=>e.estimate_number||"Unnumbered estimate").join(", "));
  const overdueRentals=(data.rentals||[]).filter(r=>String(r.status||"").toLowerCase()==="active"&&validDate(r.due_at)&&new Date(r.due_at).getTime()<now&&!r.returned_at);
  if(overdueRentals.length)add("overdue-rentals",`Check ${overdueRentals.length} overdue rental return${overdueRentals.length===1?"":"s"}`,"Active rental contracts have passed their due time without a recorded return. Confirm the vehicle's status and follow your rental agreement and contact policy.","rental","urgent",overdueRentals.length,"rentals",overdueRentals.map(r=>r.customer_name||"Rental customer").join(", "));
  const unassignedTows=(data.towJobs||[]).filter(j=>!j.assigned_driver_id&&!["completed","cancelled","closed"].includes(String(j.job_status||"").toLowerCase()));
  if(unassignedTows.length)add("unassigned-tows",`Assign ${unassignedTows.length} unassigned tow job${unassignedTows.length===1?"":"s"}`,"Open tow jobs without a driver assignment may need dispatch review. Confirm availability, equipment and pickup timing before assigning.","tow","high",unassignedTows.length,"tow",unassignedTows.map(j=>j.job_number||j.customer_name||"Tow job").join(", "));
  const overdueTasks=(tasks||[]).filter(t=>t.due_at&&new Date(t.due_at).getTime()<now&&!["completed","cancelled"].includes(String(t.status||"").toLowerCase()));
  if(overdueTasks.length)add("overdue-tasks",`Resolve ${overdueTasks.length} overdue business task${overdueTasks.length===1?"":"s"}`,"These tasks are past their due date and are not marked completed or cancelled. Reassign, reschedule or complete them.","general","high",overdueTasks.length,"tasks",overdueTasks.map(t=>t.title).join(", "));
  return out;
 },[data,tasks]);
 const createTask=async item=>{
  setSaving(item.key);setError("");setNotice("");
  const {error}=await supabase.from("business_tasks").insert({organization_id:org.id,title:item.title,description:item.description+"\nRecords to review: "+item.proof,department:item.department,priority:item.priority,status:"open",source:"opportunity_engine",created_by:user.id,assigned_to:user.id});
  if(error)setError(error.message);else{setNotice("Follow-up task created in Business Task Center.");await loadTasks();}
  setSaving("");
 };
 const open=key=>onNavigate(key);
 const openTasks=tasks.filter(t=>!["completed","cancelled"].includes(String(t.status||"").toLowerCase())).length;
 return <section style={{color:"#fff"}}>
  <h1 style={{color:gold,margin:"0 0 6px"}}>AutoIntel Opportunity Engine</h1>
  <p style={{color:"#aaa",marginTop:0}}>Operational signals from your own records. Every recommendation shows what triggered it; no estimated profit or savings are invented.</p>
  {error&&<p style={{color:"#ff9999"}}>{error}</p>}{notice&&<p style={{color:"#b8e5bd"}}>{notice}</p>}
  <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(145px,1fr))",gap:10,margin:"18px 0"}}>
   <div style={panel}><div style={{color:"#aaa",fontSize:12}}>Opportunities</div><strong style={{fontSize:28,color:gold}}>{opportunities.length}</strong></div>
   <div style={panel}><div style={{color:"#aaa",fontSize:12}}>Records flagged</div><strong style={{fontSize:28,color:gold}}>{opportunities.reduce((n,x)=>n+x.records,0)}</strong></div>
   <div style={panel}><div style={{color:"#aaa",fontSize:12}}>Open tasks</div><strong style={{fontSize:28,color:gold}}>{openTasks}</strong></div>
  </div>
  <div style={{...panel,display:"flex",justifyContent:"space-between",gap:10,alignItems:"center",flexWrap:"wrap"}}>
   <div><strong style={{color:gold}}>How recommendations work</strong><div style={{color:"#aaa",fontSize:13,marginTop:4}}>Rules-based signals using organization-scoped records. AI explanations and forecasting can be layered on after data quality and model access are verified.</div></div>
   <button style={button} onClick={()=>open("tasks")}>Open Task Center</button>
  </div>
  {loading?<p style={{color:"#aaa"}}>Checking business records…</p>:opportunities.length?opportunities.map(item=><article key={item.key} style={panel}>
   <div style={{display:"flex",justifyContent:"space-between",gap:10,alignItems:"flex-start",flexWrap:"wrap"}}>
    <div style={{flex:1,minWidth:220}}><div style={{fontSize:11,color:"#d8c27a",textTransform:"uppercase",letterSpacing:1}}>{item.department} · {item.priority} priority</div><h3 style={{margin:"7px 0",color:"#fff"}}>{item.title}</h3><p style={{color:"#bbb",margin:"0 0 9px",lineHeight:1.5}}>{item.description}</p><div style={{color:"#999",fontSize:12}}>Evidence: {item.proof}</div></div>
    <div style={{display:"flex",gap:8,flexWrap:"wrap"}}><button style={button} onClick={()=>open(item.destination)}>Review records</button><button style={{...button,background:"#242016",color:"#e4c45d",border:"1px solid #65501f"}} disabled={saving===item.key} onClick={()=>createTask(item)}>{saving===item.key?"Creating…":"Create follow-up task"}</button></div>
   </div>
  </article>):<div style={panel}><h3 style={{color:gold,marginTop:0}}>No active opportunities detected</h3><p style={{color:"#aaa"}}>There are no records matching the current alert rules. As your team adds inventory, repairs, estimates, rentals, tow jobs and tasks, this page will surface operational follow-ups.</p></div>}
  <p style={{fontSize:11,color:"#777"}}>Thresholds in this first release: inventory 30+ days, repair orders 7+ days, draft estimates 3+ days, active rentals past due, unassigned open tow jobs, and overdue tasks. Review each record before taking action.</p>
 </section>;
}
