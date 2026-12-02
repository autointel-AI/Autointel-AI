import React,{useCallback,useEffect,useMemo,useState} from "react";
const gold="#d4af37",panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:15,marginBottom:12},input={width:"100%",padding:10,background:"#090909",border:"1px solid #65501f",borderRadius:8,color:"#fff",boxSizing:"border-box"};
const money=n=>"$"+Number(n||0).toLocaleString("en-US",{minimumFractionDigits:2,maximumFractionDigits:2});
const openStatus=s=>!["completed","complete","closed","cancelled","canceled"].includes(String(s||"").toLowerCase());
export default function BranchPerformanceCenter({supabase,org,user,role}){
 const [branches,setBranches]=useState([]),[assignments,setAssignments]=useState([]),[vehicles,setVehicles]=useState([]),[repairs,setRepairs]=useState([]),[rentals,setRentals]=useState([]),[towJobs,setTowJobs]=useState([]),[tasks,setTasks]=useState([]),[parts,setParts]=useState([]),[transactions,setTransactions]=useState([]),[documents,setDocuments]=useState([]),[payments,setPayments]=useState([]),[adjustments,setAdjustments]=useState([]);
 const [branchFilter,setBranchFilter]=useState("all"),[loading,setLoading]=useState(true),[error,setError]=useState("");
 const manager=["owner","admin"].includes(role);
 const load=useCallback(async()=>{
  if(!org?.id||!user?.id)return;setLoading(true);setError("");
  try{
   const [b,a,v,r,rc,tj,tk,p,ft,docsResult,paymentsResult,adjustmentsResult]=await Promise.all([
    supabase.from("organization_branches").select("id,name,city,region,is_active,is_primary").eq("organization_id",org.id).order("name"),
    supabase.from("organization_branch_memberships").select("branch_id,department").eq("organization_id",org.id).eq("user_id",user.id),
    supabase.from("vehicles").select("id,branch_id,status").eq("organization_id",org.id).limit(1000),
    supabase.from("repair_orders").select("id,branch_id,status,created_at,completed_at").eq("organization_id",org.id).limit(1000),
    supabase.from("rental_contracts").select("id,branch_id,status,due_at,total_amount").eq("organization_id",org.id).limit(1000),
    supabase.from("tow_jobs").select("id,branch_id,job_status,created_at").eq("organization_id",org.id).limit(1000),
    supabase.from("business_tasks").select("id,branch_id,status,department,due_at,completed_at").eq("organization_id",org.id).limit(1000),
    supabase.from("parts_inventory").select("id,branch_id,on_hand,reorder_point,is_active").eq("organization_id",org.id).limit(1000),
    supabase.from("financial_transactions").select("id,branch_id,direction,amount,status,transaction_date").eq("organization_id",org.id).eq("status","posted").limit(1500),
    supabase.from("ar_ap_documents").select("id,branch_id,direction,document_status,total_amount").eq("organization_id",org.id).limit(1000),
    supabase.from("ar_ap_payments").select("document_id,amount").eq("organization_id",org.id).limit(2000),
    supabase.from("ar_ap_adjustments").select("document_id,adjustment_type,amount,status").eq("organization_id",org.id).eq("status","applied").limit(1000)
   ]);
   for(const x of [b,a,v,r,rc,tj,tk,p])if(x.error)throw x.error;
   if(manager&&(ft.error||docsResult.error||paymentsResult.error||adjustmentsResult.error))throw ft.error||docsResult.error||paymentsResult.error||adjustmentsResult.error;
   setBranches(b.data||[]);setAssignments(a.data||[]);setVehicles(v.data||[]);setRepairs(r.data||[]);setRentals(rc.data||[]);setTowJobs(tj.data||[]);setTasks(tk.data||[]);setParts(p.data||[]);setTransactions(ft.data||[]);setDocuments(docsResult.data||[]);setPayments(paymentsResult.data||[]);setAdjustments(adjustmentsResult.data||[]);
  }catch(e){setError(e.message||"Could not load branch performance data.");}
  finally{setLoading(false);}
 },[supabase,org?.id,user?.id,manager]);
 useEffect(()=>{load();},[load]);
 const accessibleBranches=branches.filter(b=>b.is_active&&(manager||assignments.some(a=>a.branch_id===b.id)));
 const selected=branchFilter==="all"?null:branchFilter;
 const within=(x)=>selected==="all"||selected===null?true:(x.branch_id||"")===selected;
 const scoped={vehicles:vehicles.filter(within),repairs:repairs.filter(within),rentals:rentals.filter(within),towJobs:towJobs.filter(within),tasks:tasks.filter(within),parts:parts.filter(within),transactions:transactions.filter(within),documents:documents.filter(within)};
 const now=Date.now();
 const paidFor=id=>payments.filter(p=>p.document_id===id).reduce((s,p)=>s+Number(p.amount||0),0);
 const balanceFor=id=>{const applied=adjustments.filter(a=>a.document_id===id&&a.status==="applied").reduce((s,a)=>s+(a.adjustment_type==="credit_note"?-Number(a.amount):Number(a.amount)),0);return Math.max(0,Number(scoped.documents.find(d=>d.id===id)?.total_amount||0)-paidFor(id)+applied);};
 const arOutstanding=scoped.documents.filter(d=>d.direction==="receivable"&&d.document_status==="open").reduce((s,d)=>s+balanceFor(d.id),0);
 const apOutstanding=scoped.documents.filter(d=>d.direction==="payable"&&d.document_status==="open").reduce((s,d)=>s+balanceFor(d.id),0);
 const summary={
  vehicles:scoped.vehicles.length,
  repairs:scoped.repairs.filter(x=>openStatus(x.status)).length,
  rentals:scoped.rentals.filter(x=>["active","overdue","open"].includes(String(x.status||"").toLowerCase())).length,
  towing:scoped.towJobs.filter(x=>openStatus(x.job_status)).length,
  tasks:scoped.tasks.filter(x=>openStatus(x.status)).length,
  overdue:scoped.tasks.filter(x=>openStatus(x.status)&&x.due_at&&new Date(x.due_at).getTime()<now).length,
  lowStock:scoped.parts.filter(x=>x.is_active&&Number(x.on_hand)<=Number(x.reorder_point)).length,
  arOutstanding,apOutstanding,
  income:scoped.transactions.filter(x=>x.direction==="income").reduce((s,x)=>s+Number(x.amount||0),0),
  expenses:scoped.transactions.filter(x=>x.direction==="expense").reduce((s,x)=>s+Number(x.amount||0),0)
 };
 summary.net=summary.income-summary.expenses;
 const branchStats=accessibleBranches.map(b=>{
  const match=x=>x.branch_id===b.id;
  const income=transactions.filter(x=>match(x)&&x.direction==="income").reduce((s,x)=>s+Number(x.amount||0),0);
  const expenses=transactions.filter(x=>match(x)&&x.direction==="expense").reduce((s,x)=>s+Number(x.amount||0),0);
  const docs=documents.filter(x=>match(x)&&x.document_status==="open");const ar=docs.filter(x=>x.direction==="receivable").reduce((s,x)=>s+balanceFor(x.id),0);const ap=docs.filter(x=>x.direction==="payable").reduce((s,x)=>s+balanceFor(x.id),0);
  return {branch:b,vehicles:vehicles.filter(match).length,repairs:repairs.filter(x=>match(x)&&openStatus(x.status)).length,rentals:rentals.filter(x=>match(x)&&["active","overdue","open"].includes(String(x.status||"").toLowerCase())).length,towing:towJobs.filter(x=>match(x)&&openStatus(x.job_status)).length,tasks:tasks.filter(x=>match(x)&&openStatus(x.status)).length,overdue:tasks.filter(x=>match(x)&&openStatus(x.status)&&x.due_at&&new Date(x.due_at).getTime()<now).length,lowStock:parts.filter(x=>match(x)&&x.is_active&&Number(x.on_hand)<=Number(x.reorder_point)).length,income,expenses,arOutstanding:ar,apOutstanding:ap,net:income-expenses};
 });
 const cards=[["Vehicles",summary.vehicles],["Open repairs",summary.repairs],["Active rentals",summary.rentals],["Open tow jobs",summary.towing],["Open tasks",summary.tasks],["Overdue tasks",summary.overdue],["Low-stock parts",summary.lowStock]];
 return <section style={{color:"#fff"}}><div style={{display:"flex",justifyContent:"space-between",alignItems:"center",gap:10,flexWrap:"wrap"}}><div><h1 style={{color:gold,margin:"0 0 5px"}}>Branch Performance</h1><p style={{color:"#aaa",margin:0}}>Operational visibility across your assigned locations.</p></div><button type="button" onClick={load} disabled={loading} style={{background:"#242016",color:"#e4c45d",border:"1px solid #65501f",borderRadius:8,padding:"9px 12px"}}>Refresh</button></div>
 {error&&<p style={{color:"#ff9999"}}>{error}</p>}
 <div style={{margin:"14px 0"}}><label style={{color:gold,fontSize:12}}>Branch filter<select style={input} value={branchFilter} onChange={e=>setBranchFilter(e.target.value)}><option value="all">All accessible branches</option><option value="">Workspace-wide / unassigned</option>{accessibleBranches.map(b=><option key={b.id} value={b.id}>{b.name}</option>)}</select></label></div>
 {loading?<p style={{color:"#aaa"}}>Loading branch data…</p>:<>
  <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(135px,1fr))",gap:8}}>{cards.map(([name,value])=><div key={name} style={panel}><div style={{fontSize:11,color:"#aaa"}}>{name}</div><strong style={{fontSize:24,color:name==="Overdue tasks"&&value?"#ffb27d":gold}}>{value}</strong></div>)}</div>
  {manager&&<div style={panel}><h3 style={{color:gold,marginTop:0}}>Financial snapshot · posted transactions</h3><div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(150px,1fr))",gap:10}}><div><div style={{fontSize:11,color:"#aaa"}}>Income</div><strong style={{fontSize:20,color:"#9ed6a5"}}>{money(summary.income)}</strong></div><div><div style={{fontSize:11,color:"#aaa"}}>Expenses</div><strong style={{fontSize:20,color:"#f0a18f"}}>{money(summary.expenses)}</strong></div><div><div style={{fontSize:11,color:"#aaa"}}>Net</div><strong style={{fontSize:20,color:summary.net>=0?"#9ed6a5":"#f0a18f"}}>{money(summary.net)}</strong></div><div><div style={{fontSize:11,color:"#aaa"}}>AR outstanding</div><strong style={{fontSize:20}}>{money(summary.arOutstanding)}</strong></div><div><div style={{fontSize:11,color:"#aaa"}}>AP outstanding</div><strong style={{fontSize:20}}>{money(summary.apOutstanding)}</strong></div></div><p style={{fontSize:10,color:"#777",marginBottom:0}}>Totals reflect posted transactions returned by the current branch filter.</p></div>}
  {manager&&<div style={panel}><h3 style={{color:gold,marginTop:0}}>Branch comparison</h3><div style={{overflowX:"auto"}}><table style={{width:"100%",borderCollapse:"collapse",minWidth:1050}}><thead><tr>{["Branch","Vehicles","Open repairs","Rentals","Tow jobs","Open tasks","Overdue","Low stock","AR due","AP due","Net"].map(x=><th key={x} style={{textAlign:"left",padding:8,borderBottom:"1px solid #57451d",fontSize:11,color:gold}}>{x}</th>)}</tr></thead><tbody>{branchStats.map(s=><tr key={s.branch.id}>{[s.branch.name,s.vehicles,s.repairs,s.rentals,s.towing,s.tasks,s.overdue,s.lowStock,money(s.arOutstanding),money(s.apOutstanding),money(s.net)].map((v,i)=><td key={i} style={{padding:8,borderBottom:"1px solid #292319",fontSize:12}}>{v}</td>)}</tr>)}{!branchStats.length&&<tr><td colSpan="11" style={{padding:12,color:"#aaa"}}>No active branches yet. Add a branch in Employee Management.</td></tr>}</tbody></table></div></div>}
  <p style={{fontSize:10,color:"#777"}}>Operational counts are based on up to 1,000 visible records per module; financial transactions are limited to the latest 1,500 posted records, payments to 2,000 and applied adjustments to 1,000. AR/AP exposure reflects posted payments and applied credit notes/reversals. Workspace-wide records are included only in the “All accessible branches” view.</p>
 </>}
 </section>;
}
