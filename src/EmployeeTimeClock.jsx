import React,{useCallback,useEffect,useMemo,useState} from "react";
const gold="#d4af37",panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:16,marginBottom:14},input={width:"100%",boxSizing:"border-box",padding:11,background:"#090909",border:"1px solid #65501f",borderRadius:8,color:"#fff"},button={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:8,padding:"10px 14px",fontWeight:800,cursor:"pointer"},label={display:"grid",gap:6,color:gold,fontSize:12};
const localDateTime=v=>{const d=new Date(v);return new Date(d.getTime()-d.getTimezoneOffset()*60000).toISOString().slice(0,16);};
const durationLabel=n=>Math.floor(n/60)+"h "+(n%60)+"m";
const departments=["general","sales","service","collision","finance","parts","rental","towing","transportation","management"];
export default function EmployeeTimeClock({supabase,org,user,role}){
 const [branches,setBranches]=useState([]),[assignments,setAssignments]=useState([]),[entries,setEntries]=useState([]),[breaks,setBreaks]=useState([]);
 const [branchId,setBranchId]=useState(""),[department,setDepartment]=useState("general"),[breakType,setBreakType]=useState("unpaid");
 const [loading,setLoading]=useState(true),[busy,setBusy]=useState(false),[error,setError]=useState(""),[notice,setNotice]=useState("");
 const load=useCallback(async()=>{
  if(!org?.id||!user?.id)return;setLoading(true);setError("");
  try{
   const [b,a,t,k]=await Promise.all([
    supabase.from("organization_branches").select("id,name,is_active").eq("organization_id",org.id).order("name"),
    supabase.from("organization_branch_memberships").select("branch_id,department").eq("organization_id",org.id).eq("user_id",user.id),
    supabase.from("employee_time_entries").select("id,branch_id,department,clocked_in_at,clocked_out_at").eq("organization_id",org.id).eq("user_id",user.id).order("clocked_in_at",{ascending:false}).limit(30),
    supabase.from("employee_time_breaks").select("id,time_entry_id,break_type,started_at,ended_at").eq("organization_id",org.id).order("started_at",{ascending:false}).limit(100)
   ]);
   for(const r of [b,a,t,k])if(r.error)throw r.error;
   setBranches(b.data||[]);setAssignments(a.data||[]);setEntries(t.data||[]);setBreaks(k.data||[]);
  }catch(e){setError(e.message||"Could not load your time clock.");}
  finally{setLoading(false);}
 },[supabase,org?.id,user?.id]);
 useEffect(()=>{load();},[load]);
 const active=entries.find(x=>!x.clocked_out_at);
 const activeBreak=active?breaks.find(x=>x.time_entry_id===active.id&&!x.ended_at):null;
 const assignedBranches=branches.filter(b=>b.is_active&&(role==="owner"||role==="admin"||assignments.some(a=>a.branch_id===b.id)));
 const selectedAssignment=assignments.find(a=>a.branch_id===branchId);
 const effectiveDepartment=selectedAssignment&&selectedAssignment.department!=="general"?selectedAssignment.department:department;
 const summary=entry=>{const end=entry.clocked_out_at?new Date(entry.clocked_out_at).getTime():Date.now();const elapsed=Math.max(0,Math.round((end-new Date(entry.clocked_in_at).getTime())/60000));const list=breaks.filter(b=>b.time_entry_id===entry.id);const mins=type=>list.filter(b=>b.break_type===type).reduce((s,b)=>s+Math.max(0,Math.round(((b.ended_at?new Date(b.ended_at).getTime():end)-new Date(b.started_at).getTime())/60000)),0);const unpaid=mins("unpaid");return durationLabel(Math.max(0,elapsed-unpaid))+" worked · "+durationLabel(unpaid)+" unpaid break · "+durationLabel(mins("paid"))+" paid break";};
 const clockIn=async()=>{setBusy(true);setError("");setNotice("");try{const {error:e}=await supabase.rpc("employee_clock_in",{p_organization_id:org.id,p_branch_id:branchId||null,p_department:effectiveDepartment});if(e)throw e;setNotice("Clock-in recorded.");await load();}catch(e){setError(e.message||"Could not clock in.");}finally{setBusy(false);}};
 const startBreak=async()=>{if(!active)return;setBusy(true);setError("");try{const {error:e}=await supabase.rpc("employee_start_break",{p_time_entry_id:active.id,p_break_type:breakType});if(e)throw e;setNotice("Break started.");await load();}catch(e){setError(e.message||"Could not start break.");}finally{setBusy(false);}};
 const endBreak=async()=>{if(!active)return;setBusy(true);setError("");try{const {error:e}=await supabase.rpc("employee_end_break",{p_time_entry_id:active.id});if(e)throw e;setNotice("Break ended.");await load();}catch(e){setError(e.message||"Could not end break.");}finally{setBusy(false);}};
 const clockOut=async()=>{if(!active)return;setBusy(true);setError("");try{const {error:e}=await supabase.rpc("employee_clock_out",{p_time_entry_id:active.id});if(e)throw e;setNotice("Clock-out recorded. Any open break was closed automatically.");await load();}catch(e){setError(e.message||"Could not clock out.");}finally{setBusy(false);}};
 const history=useMemo(()=>entries.filter(x=>x.clocked_out_at),[entries]);
 return <section style={{color:"#fff",maxWidth:900}}><h1 style={{color:gold,margin:"0 0 5px"}}>My Time Clock</h1><p style={{color:"#aaa",marginTop:0}}>Record your shift and breaks. Your timestamps are server-recorded; managers can correct a record only with an audit reason.</p>
 {error&&<p style={{color:"#ff9999"}}>{error}</p>}{notice&&<p style={{color:"#b8e5bd"}}>{notice}</p>}
 <div style={panel}><h3 style={{color:gold,marginTop:0}}>Current shift</h3>{loading?<p style={{color:"#aaa"}}>Loading your time records…</p>:active?<><strong style={{color:"#b8e5bd"}}>Clocked in</strong><p style={{color:"#aaa"}}>Since {new Date(active.clocked_in_at).toLocaleString()} · {branches.find(b=>b.id===active.branch_id)?.name||"Workspace-wide"} · {active.department||"General"}</p><p style={{color:"#ddd"}}>{summary(active)}</p>{activeBreak?<><p style={{color:"#e7cb71"}}>{titleBreak(activeBreak.break_type)} break in progress since {new Date(activeBreak.started_at).toLocaleTimeString()}.</p><button type="button" style={button} disabled={busy} onClick={endBreak}>End break</button></>:<div style={{display:"flex",gap:8,flexWrap:"wrap",alignItems:"end"}}><label style={{...label,maxWidth:170}}>Break type<select style={input} value={breakType} onChange={e=>setBreakType(e.target.value)}><option value="unpaid">Unpaid</option><option value="paid">Paid</option></select></label><button type="button" style={button} disabled={busy} onClick={startBreak}>Start break</button></div>}<button type="button" style={{...button,background:"#3a1717",color:"#ffd0d0",marginTop:12}} disabled={busy} onClick={clockOut}>Clock out</button></>:<><p style={{color:"#aaa"}}>You are not currently clocked in.</p><div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(180px,1fr))",gap:10,marginBottom:12}}><label style={label}>Branch<select style={input} value={branchId} onChange={e=>{setBranchId(e.target.value);const a=assignments.find(x=>x.branch_id===e.target.value);if(a&&a.department!=="general")setDepartment(a.department);}}><option value="">Workspace-wide / unassigned</option>{assignedBranches.map(b=><option key={b.id} value={b.id}>{b.name}</option>)}</select></label><label style={label}>Department<select style={input} disabled={!!(selectedAssignment&&selectedAssignment.department!=="general")} value={effectiveDepartment} onChange={e=>setDepartment(e.target.value)}>{departments.map(d=><option key={d}>{d}</option>)}</select></label></div><button type="button" style={button} disabled={busy} onClick={clockIn}>Clock in</button></>}</div>
 <h2 style={{color:gold,fontSize:18}}>Recent shifts</h2><div style={panel}>{history.slice(0,15).map(entry=><div key={entry.id} style={{borderTop:"1px solid #403316",padding:"9px 0"}}><strong>{new Date(entry.clocked_in_at).toLocaleDateString()}</strong><div style={{fontSize:12,color:"#aaa",marginTop:3}}>{new Date(entry.clocked_in_at).toLocaleTimeString()} – {new Date(entry.clocked_out_at).toLocaleTimeString()} · {branches.find(b=>b.id===entry.branch_id)?.name||"Workspace-wide"} · {entry.department||"General"}</div><div style={{fontSize:12,color:"#ddd",marginTop:3}}>{summary(entry)}</div></div>)}{!history.length&&<p style={{color:"#aaa"}}>Your completed shifts will appear here.</p>}</div>
 </section>;
}
function titleBreak(v){return v==="paid"?"Paid":"Unpaid";}
