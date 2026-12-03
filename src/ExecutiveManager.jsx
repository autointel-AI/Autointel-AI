import React,{useCallback,useEffect,useMemo,useState} from "react";

const gold="#d4af37",panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:16,marginBottom:14},btn={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:8,padding:"10px 14px",fontWeight:800,cursor:"pointer"};
const money=n=>"$"+Number(n||0).toLocaleString("en-US",{minimumFractionDigits:2,maximumFractionDigits:2});
const dateLabel=value=>value?new Date(value).toLocaleString():"Date unavailable";
const dayStart=()=>{const d=new Date();d.setHours(0,0,0,0);return d.getTime();};

export default function ExecutiveManager({supabase,org,user,role,data,onNavigate}){
 const [tasks,setTasks]=useState([]),[activity,setActivity]=useState([]),[financialRows,setFinancialRows]=useState([]),[arDocuments,setArDocuments]=useState([]),[arPayments,setArPayments]=useState([]),[arAdjustments,setArAdjustments]=useState([]),[parts,setParts]=useState([]),[loading,setLoading]=useState(true),[error,setError]=useState("");
 const [taskBusy,setTaskBusy]=useState("");
 const allowed=["owner","admin"].includes(role);
 const load=useCallback(async()=>{
  if(!org?.id||!allowed)return;
  setLoading(true);setError("");
  try{
   const fetchAll=async makeQuery=>{
    const rows=[];let offset=0;const pageSize=1000;
    while(true){
     const {data:page,error:pageError}=await makeQuery().range(offset,offset+pageSize-1);
     if(pageError)throw pageError;
     rows.push(...(page||[]));
     if((page||[]).length<pageSize)return rows;
     offset+=pageSize;
    }
   };
   const now=new Date(),monthStart=[now.getFullYear(),String(now.getMonth()+1).padStart(2,"0"),"01"].join("-"),today=[now.getFullYear(),String(now.getMonth()+1).padStart(2,"0"),String(now.getDate()).padStart(2,"0")].join("-");
   const [taskRows,activityResult,financialRows,documentRows,paymentRows,adjustmentRows,partRows]=await Promise.all([
    fetchAll(()=>supabase.from("business_tasks").select("id,title,description,department,priority,status,due_at,assigned_to,created_at").eq("organization_id",org.id).order("created_at",{ascending:false}).order("id",{ascending:true})),
    supabase.from("activity_events").select("id,event_type,source_module,summary,created_at,actor_user_id").eq("organization_id",org.id).order("created_at",{ascending:false}).order("id",{ascending:true}).limit(30),
    fetchAll(()=>supabase.from("financial_transactions").select("id,direction,amount,transaction_date").eq("organization_id",org.id).eq("status","posted").gte("transaction_date",monthStart).lte("transaction_date",today).order("transaction_date",{ascending:false}).order("id",{ascending:true})),
    fetchAll(()=>supabase.from("ar_ap_documents").select("id,direction,total_amount,due_date,document_status").eq("organization_id",org.id).eq("document_status","open").order("id",{ascending:true})),
    fetchAll(()=>supabase.from("ar_ap_payments").select("id,document_id,amount").eq("organization_id",org.id).order("id",{ascending:true})),
    fetchAll(()=>supabase.from("ar_ap_adjustments").select("id,document_id,adjustment_type,amount,status").eq("organization_id",org.id).eq("status","applied").order("id",{ascending:true})),
    fetchAll(()=>supabase.from("parts_inventory").select("id,sku,part_number,description,on_hand,reorder_point,is_active").eq("organization_id",org.id).eq("is_active",true).order("id",{ascending:true}))
   ]);
   if(activityResult.error)throw activityResult.error;
   setTasks(taskRows);setActivity(activityResult.data||[]);setFinancialRows(financialRows);setArDocuments(documentRows);setArPayments(paymentRows);setArAdjustments(adjustmentRows);setParts(partRows);
  }catch(e){setError(e.message||"Could not load the executive briefing.");}
  finally{setLoading(false);}
 },[supabase,org?.id,allowed]);
 useEffect(()=>{load();},[load]);
 const financialSummary=useMemo(()=>{const income=financialRows.filter(r=>r.direction==="income").reduce((s,r)=>s+Number(r.amount),0),expenses=financialRows.filter(r=>r.direction==="expense").reduce((s,r)=>s+Number(r.amount),0);return {income,expenses,net:income-expenses,count:financialRows.length};},[financialRows]);
 const arApSummary=useMemo(()=>{const paid=new Map(),credits=new Map(),reversals=new Map();arPayments.forEach(p=>paid.set(p.document_id,(paid.get(p.document_id)||0)+Number(p.amount)));arAdjustments.forEach(a=>{const target=a.adjustment_type==="credit_note"?credits:a.adjustment_type==="payment_reversal"?reversals:null;if(target)target.set(a.document_id,(target.get(a.document_id)||0)+Number(a.amount));});const now=new Date(),todayKey=[now.getFullYear(),String(now.getMonth()+1).padStart(2,"0"),String(now.getDate()).padStart(2,"0")].join("-");const open=arDocuments.map(d=>({...d,balance:Math.max(0,Number(d.total_amount)-(paid.get(d.id)||0)+(reversals.get(d.id)||0)-(credits.get(d.id)||0))})).filter(d=>d.balance>0.005);const overdue=open.filter(d=>d.due_date&&d.due_date<todayKey);const overdueReceivables=overdue.filter(d=>d.direction==="receivable"),overduePayables=overdue.filter(d=>d.direction==="payable");return {receivable:overdueReceivables.reduce((s,d)=>s+d.balance,0),payable:overduePayables.reduce((s,d)=>s+d.balance,0),receivableCount:overdueReceivables.length,payableCount:overduePayables.length};},[arDocuments,arPayments,arAdjustments]);


 const summary=useMemo(()=>{
  const now=Date.now(),today=dayStart();
  const openTasks=tasks.filter(t=>!["completed","cancelled"].includes(String(t.status||"").toLowerCase()));
  const overdue=openTasks.filter(t=>t.due_at&&new Date(t.due_at).getTime()<now);
  const high=overdue.filter(t=>["urgent","high"].includes(String(t.priority||"").toLowerCase()));
  const todaysActivity=activity.filter(a=>new Date(a.created_at).getTime()>=today);
  const activeRepairs=(data.repairs||[]).filter(r=>!["completed","closed","cancelled","delivered"].includes(String(r.status||"").toLowerCase()));
  const availableInventory=(data.vehicles||[]).filter(v=>["in_stock","available","inventory"].includes(String(v.status||"").toLowerCase()));
  const activeRentals=(data.rentals||[]).filter(r=>["active","open","out"].includes(String(r.status||"").toLowerCase()));
  const overdueRentals=activeRentals.filter(r=>r.due_at&&new Date(r.due_at).getTime()<now&&!r.returned_at);
  const openTows=(data.towJobs||[]).filter(j=>!["completed","cancelled","closed"].includes(String(j.job_status||"").toLowerCase()));
  const unassignedTows=openTows.filter(j=>!j.assigned_driver_id);
  const draftEstimates=(data.estimates||[]).filter(e=>String(e.status||"").toLowerCase()==="draft");
  const lowStockParts=parts.filter(p=>Number(p.on_hand)<=Number(p.reorder_point));
  const agedInventory=(data.vehicles||[]).filter(v=>["in_stock","available","inventory"].includes(String(v.status||"").toLowerCase())&&v.created_at&&(now-new Date(v.created_at).getTime())>=60*86400000);
  const dueSoonRentals=activeRentals.filter(r=>r.due_at&&!r.returned_at&&new Date(r.due_at).getTime()>=now&&new Date(r.due_at).getTime()<=now+24*60*60*1000);
  return {openTasks,overdue,high,todaysActivity,activeRepairs,availableInventory,activeRentals,overdueRentals,openTows,unassignedTows,draftEstimates,lowStockParts,agedInventory,dueSoonRentals};
 },[tasks,activity,data,parts]);
 const briefing=useMemo(()=>{
  const out=[];
  if(summary.high.length)out.push({level:"urgent",title:summary.high.length+" high-priority overdue task"+(summary.high.length===1?"":"s"),detail:"Start with urgent and high-priority items in the task queue.",to:"tasks"});
  if(arApSummary.receivable>0)out.push({level:"high",title:money(arApSummary.receivable)+" in overdue customer invoices",detail:"Follow up on "+arApSummary.receivableCount+" overdue customer invoice(s) and review aging.",to:"accounts"});
  if(arApSummary.payable>0)out.push({level:"normal",title:money(arApSummary.payable)+" across "+arApSummary.payableCount+" overdue vendor bills",detail:"Review supplier due dates and schedule approved payments.",to:"accounts"});
  if(summary.lowStockParts.length)out.push({level:"high",title:summary.lowStockParts.length+" parts at or below reorder point",detail:"Review stock levels and prepare purchase orders before jobs are delayed.",to:"collections"});
  if(summary.agedInventory.length)out.push({level:"normal",title:summary.agedInventory.length+" inventory vehicles held 60+ days",detail:"Review pricing, reconditioning spend, floorplan exposure and exit strategy.",to:"vehicles"});
  if(summary.dueSoonRentals.length)out.push({level:"normal",title:summary.dueSoonRentals.length+" rental returns due in the next 24 hours",detail:"Confirm return appointments, inspections and availability planning.",to:"rentals"});
  if(summary.overdueRentals.length)out.push({level:"urgent",title:summary.overdueRentals.length+" rental return"+(summary.overdueRentals.length===1?" is":"s are")+" past due",detail:"Confirm return status, vehicle location and customer communication.",to:"rentals"});
  if(summary.unassignedTows.length)out.push({level:"high",title:summary.unassignedTows.length+" tow job"+(summary.unassignedTows.length===1?"":"s")+" without a driver",detail:"Review dispatch capacity and assign an appropriate truck and driver.",to:"tow"});
  if(summary.activeRepairs.length)out.push({level:"normal",title:summary.activeRepairs.length+" repair order"+(summary.activeRepairs.length===1?"":"s")+" still open",detail:"Review parts, approvals, production stage and customer update needs.",to:"repairs"});
  if(summary.draftEstimates.length)out.push({level:"normal",title:summary.draftEstimates.length+" draft estimate"+(summary.draftEstimates.length===1?"":"s")+" awaiting review",detail:"Check estimate completeness and whether customer or insurer follow-up is needed.",to:"estimates"});
  if(summary.openTasks.length&&!summary.overdue.length)out.push({level:"normal",title:summary.openTasks.length+" open task"+(summary.openTasks.length===1?"":"s")+" in the queue",detail:"Review assignments and due dates to keep work moving.",to:"tasks"});
  if(!out.length)out.push({level:"good",title:"No priority operational alerts detected",detail:"Keep records current; new signals will appear as activity is recorded.",to:"opportunities"});
  return out;
 },[summary,arApSummary]);
 const makeTask=async(item)=>{
  setTaskBusy(item.to);setError("");
  const {error:e}=await supabase.from("business_tasks").insert({organization_id:org.id,title:"Executive follow-up: "+item.title,description:item.detail,department:"general",priority:item.level==="urgent"?"urgent":item.level==="high"?"high":"normal",status:"open",source:"executive_manager",created_by:user.id,assigned_to:user.id});
  if(e)setError(e.message);else await load();
  setTaskBusy("");
 };
 const departments=[
  {name:"Dealership",count:summary.availableInventory.length,caption:"Inventory vehicles",to:"vehicles"},
  {name:"Service",count:summary.activeRepairs.length,caption:"Open repair orders",to:"repairs"},
  {name:"Collision",count:summary.draftEstimates.length,caption:"Draft estimates",to:"estimates"},
  {name:"Rental & Fleet",count:summary.activeRentals.length,caption:"Active rentals",to:"rentals"},
  {name:"Towing",count:summary.openTows.length,caption:"Open tow jobs",to:"tow"},
  {name:"Business Tasks",count:summary.openTasks.length,caption:"Open tasks",to:"tasks"},
  {name:"Parts & Inventory",count:summary.lowStockParts.length,caption:"At / below reorder point",to:"collections"}
 ];
 if(!allowed)return <div style={panel}><h2 style={{color:gold,marginTop:0}}>Executive Manager</h2><p style={{color:"#aaa"}}>This company-wide briefing is available to organization owners and administrators only.</p></div>;
 return <section style={{color:"#fff"}}>
  <div style={{display:"flex",justifyContent:"space-between",alignItems:"center",gap:12,flexWrap:"wrap"}}>
   <div><h1 style={{color:gold,margin:"0 0 5px"}}>AutoIntel AI Owner Command Center</h1><p style={{color:"#aaa",margin:0}}>Company-wide overview · {new Date().toLocaleDateString()}</p></div>
   <button style={btn} onClick={load} disabled={loading}>{loading?"Refreshing…":"Refresh briefing"}</button>
  </div>
  {error&&<p style={{color:"#ff9999"}}>{error}</p>}
  <div style={{...panel,marginTop:18}}>
   <div style={{fontSize:11,color:"#d8c27a",letterSpacing:1,textTransform:"uppercase"}}>Today's executive briefing</div>
   <h2 style={{margin:"8px 0",fontSize:21}}>Here is what needs management attention</h2>
   <p style={{color:"#aaa",fontSize:13,margin:"0 0 12px"}}>Signals below are calculated from this organization's current records. They are operational indicators, not forecasts or guaranteed outcomes.</p>
   {loading?<p style={{color:"#aaa"}}>Reviewing company records…</p>:briefing.map((item,i)=><div key={i} style={{display:"flex",justifyContent:"space-between",gap:12,alignItems:"center",padding:"12px 0",borderTop:"1px solid #332b1b"}}>
    <div style={{flex:1}}><div style={{fontSize:11,color:item.level==="urgent"?"#ff9b85":item.level==="high"?"#e8c66b":"#aaa",textTransform:"uppercase"}}>{item.level} attention</div><strong>{item.title}</strong><div style={{color:"#aaa",fontSize:13,marginTop:4}}>{item.detail}</div></div>
    <div style={{display:"flex",gap:7,flexWrap:"wrap"}}><button style={{...btn,background:"#262116",color:"#e4c45d",border:"1px solid #65501f"}} onClick={()=>onNavigate(item.to)}>Review</button><button style={{...btn,padding:"9px 10px"}} disabled={taskBusy===item.to} onClick={()=>makeTask(item)}>{taskBusy===item.to?"Saving…":"Make task"}</button></div>
   </div>)}
  </div>
  <h2 style={{color:gold,fontSize:19}}>Department health</h2>
  <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(155px,1fr))",gap:10}}>
   {departments.map(d=><button key={d.name} onClick={()=>onNavigate(d.to)} style={{...panel,textAlign:"left",cursor:"pointer",color:"#fff",margin:0}}>
    <div style={{color:"#aaa",fontSize:12}}>{d.name}</div><strong style={{display:"block",fontSize:28,color:gold,margin:"6px 0"}}>{d.count}</strong><div style={{fontSize:12,color:"#999"}}>{d.caption}</div>
   </button>)}
  </div>
  <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(220px,1fr))",gap:12,marginTop:14}}>
   <div style={panel}><div style={{color:"#aaa",fontSize:12}}>Open tasks</div><strong style={{fontSize:26,color:gold}}>{summary.openTasks.length}</strong><p style={{color:"#aaa",fontSize:12,marginBottom:0}}>{summary.overdue.length} overdue · {summary.high.length} high priority</p></div>
   <div style={panel}><div style={{color:"#aaa",fontSize:12}}>Activity recorded today</div><strong style={{fontSize:26,color:gold}}>{summary.todaysActivity.length}</strong><p style={{color:"#aaa",fontSize:12,marginBottom:0}}>Based on recorded company activity events</p></div>
   <button onClick={()=>onNavigate("finance")} style={{...panel,textAlign:"left",cursor:"pointer",color:"#fff",width:"100%"}}><div style={{color:"#aaa",fontSize:12}}>Month-to-date recorded net cash</div><strong style={{fontSize:25,color:financialSummary.net>=0?"#9ed6a5":"#f0a18f",marginTop:7,display:"block"}}>{money(financialSummary.net)}</strong><p style={{color:"#aaa",fontSize:12,marginBottom:0}}>{money(financialSummary.income)} income · {money(financialSummary.expenses)} expenses · {financialSummary.count} entries. Open Financial Intelligence →</p></button>
   <button onClick={()=>onNavigate("accounts")} style={{...panel,textAlign:"left",cursor:"pointer",color:"#fff",width:"100%"}}><div style={{color:"#aaa",fontSize:12}}>Overdue receivables / payables</div><strong style={{fontSize:20,color:"#f0a18f",marginTop:7,display:"block"}}>{money(arApSummary.receivable)} / {money(arApSummary.payable)}</strong><p style={{color:"#aaa",fontSize:12,marginBottom:0}}>{arApSummary.receivableCount} customer invoices · {arApSummary.payableCount} vendor bills overdue. Review Accounts →</p></button>
  </div>
  <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(190px,1fr))",gap:10,marginTop:12}}><div style={panel}><div style={{color:"#aaa",fontSize:12}}>Parts at / below reorder point</div><strong style={{fontSize:24,color:summary.lowStockParts.length?"#f0a18f":gold}}>{summary.lowStockParts.length}</strong><p style={{color:"#aaa",fontSize:12,marginBottom:0}}>Based on configured minimum stock levels</p></div><div style={panel}><div style={{color:"#aaa",fontSize:12}}>Inventory held 60+ days</div><strong style={{fontSize:24,color:summary.agedInventory.length?"#e8c66b":gold}}>{summary.agedInventory.length}</strong><p style={{color:"#aaa",fontSize:12,marginBottom:0}}>Age calculated from vehicle record creation date</p></div><div style={panel}><div style={{color:"#aaa",fontSize:12}}>Rentals due within 24 hours</div><strong style={{fontSize:24,color:gold}}>{summary.dueSoonRentals.length}</strong><p style={{color:"#aaa",fontSize:12,marginBottom:0}}>Excludes vehicles already returned</p></div></div>
  <h2 style={{color:gold,fontSize:19,marginTop:20}}>Recent company activity</h2>
  <div style={panel}>
   {activity.length?activity.slice(0,12).map(a=><div key={a.id} style={{padding:"10px 0",borderBottom:"1px solid #302819"}}>
    <strong style={{fontSize:13}}>{a.summary||a.event_type||"Business activity"}</strong><div style={{color:"#999",fontSize:11,marginTop:4}}>{a.source_module||"General"} · {dateLabel(a.created_at)}</div>
   </div>):<p style={{color:"#999"}}>No activity events have been recorded yet.</p>}
  </div>
  <p style={{fontSize:11,color:"#777"}}>Next financial milestone: connect sales, vendor bills, expenses, payments, refunds and reconciliation into one auditable ledger. Until then, financial totals are intentionally withheld.</p>
 </section>;
}
