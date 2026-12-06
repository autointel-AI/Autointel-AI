import React,{useCallback,useEffect,useMemo,useState} from "react";
const gold="#d4af37",panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:16,marginBottom:14},input={width:"100%",boxSizing:"border-box",padding:12,background:"#090909",border:"1px solid #65501f",borderRadius:8,color:"#fff"},button={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:8,padding:"10px 14px",fontWeight:800,cursor:"pointer"};
const prompts=["Prepare today's manager briefing","Build my top 10 follow-up priorities","Which repair orders need attention?","Analyze parts needed from open repair and collision estimates","Prepare a branch-by-branch parts purchasing plan","Which parts are below reorder level?","Show overdue customer invoices and vendor bills","What rentals are due soon?","Summarize our collision estimates","Draft a customer follow-up message"];
const openStatus=value=>!["completed","complete","closed","cancelled","canceled","returned","paid","void"].includes(String(value||"").toLowerCase());
const dateLabel=value=>value?new Date(value).toLocaleString(): "No due date";
const money=value=>Number(value||0).toLocaleString(undefined,{style:"currency",currency:"USD"});
export default function AICopilot({org,user,supabase,role,permissions={}}){
 const [question,setQuestion]=useState("Give me a business overview.");
 const [messages,setMessages]=useState([]),[conversations,setConversations]=useState([]),[conversationId,setConversationId]=useState(null);
 const [loading,setLoading]=useState(false),[historyLoading,setHistoryLoading]=useState(true),[error,setError]=useState(""),[usage,setUsage]=useState(null);
 const [workflow,setWorkflow]=useState({tasks:[],documents:[],rentals:[],parts:[],team:[],branches:[],approvals:[],schedules:[],notifications:[]}),[workflowLoading,setWorkflowLoading]=useState(true),[workflowError,setWorkflowError]=useState("");
 const [branchName,setBranchName]=useState(""),[branchCode,setBranchCode]=useState(""),[branchCity,setBranchCity]=useState(""),[branchRegion,setBranchRegion]=useState(""),[branchPhone,setBranchPhone]=useState("");
 const [inviteEmail,setInviteEmail]=useState(""),[inviteRole,setInviteRole]=useState("staff");
 const [taskTitle,setTaskTitle]=useState(""),[taskDescription,setTaskDescription]=useState(""),[taskDepartment,setTaskDepartment]=useState("general"),[taskPriority,setTaskPriority]=useState("normal"),[taskDue,setTaskDue]=useState(""),[taskAssignee,setTaskAssignee]=useState(""),[taskBranch,setTaskBranch]=useState("");
 const [scheduleTitle,setScheduleTitle]=useState(""),[scheduleDescription,setScheduleDescription]=useState(""),[scheduleFrequency,setScheduleFrequency]=useState("weekly"),[scheduleNext,setScheduleNext]=useState(""),[scheduleAssignee,setScheduleAssignee]=useState("");
 const [workflowBusy,setWorkflowBusy]=useState(false),[workflowNotice,setWorkflowNotice]=useState("");
 const canManage=["owner","admin"].includes(role);
 const hasPermission=key=>role==="owner"||(role==="admin"&&!["financials","subscriptions"].includes(key))||permissions[key]===true;
 const loadConversations=useCallback(async()=>{
  if(!org?.id)return;setHistoryLoading(true);
  const {data,error}=await supabase.from("ai_conversations").select("id,subject,created_at,status").eq("organization_id",org.id).order("created_at",{ascending:false}).limit(15);
  if(!error)setConversations(data||[]);else setError(error.message);
  setHistoryLoading(false);
 },[org?.id,supabase,canManage]);
 const loadWorkflow=useCallback(async()=>{
  if(!org?.id)return;setWorkflowLoading(true);setWorkflowError("");
  const specs=[];
  if(hasPermission("tasks"))specs.push(["tasks",supabase.from("business_tasks").select("id,title,description,department,priority,status,due_at,assigned_to,branch_id,completed_at,created_at").eq("organization_id",org.id).order("due_at",{ascending:true}).limit(50)]);
  if(hasPermission("financials"))specs.push(["documents",supabase.from("ar_ap_documents").select("id,direction,document_number,party_name,due_date,total_amount,document_status,description").eq("organization_id",org.id).eq("document_status","open").order("due_date",{ascending:true}).limit(50)]);
  if(hasPermission("rentals"))specs.push(["rentals",supabase.from("rental_contracts").select("id,customer_name,due_at,status,vehicle_id").eq("organization_id",org.id).in("status",["active","overdue","open"]).order("due_at",{ascending:true}).limit(30)]);
  if(hasPermission("parts"))specs.push(["parts",supabase.from("parts_inventory").select("id,sku,part_number,description,on_hand,reorder_point,is_active").eq("organization_id",org.id).eq("is_active",true).order("on_hand",{ascending:true}).limit(50)]);
  if(canManage){
   specs.push(["approvals",supabase.from("ai_action_approvals").select("id,requested_by,action_type,action_payload,status,reviewed_by,reviewed_at,created_at,expires_at").eq("organization_id",org.id).order("created_at",{ascending:false}).limit(40)]);
   specs.push(["schedules",supabase.from("follow_up_schedules").select("id,title,description,department,priority,assigned_to,frequency,next_run_at,is_active,last_generated_at").eq("organization_id",org.id).order("next_run_at",{ascending:true}).limit(40)]);
  }
  specs.push(["notifications",supabase.from("user_notifications").select("id,notification_type,title,message,entity_type,entity_id,read_at,created_at").eq("organization_id",org.id).eq("user_id",user.id).order("created_at",{ascending:false}).limit(30)]);
  if(hasPermission("tasks")||canManage)specs.push(["branches",supabase.from("organization_branches").select("id,name,branch_code,city,region,phone,is_primary,is_active").eq("organization_id",org.id).order("is_primary",{ascending:false}).order("name",{ascending:true})]);
  const results=await Promise.all(specs.map(async([key,query])=>({key,...await query})));
  const next={tasks:[],documents:[],rentals:[],parts:[],team:[],invites:[],branches:[],approvals:[],schedules:[],notifications:[]},issues=[];
  results.forEach(({key,data,error})=>{if(error)issues.push(key+": "+error.message);else next[key]=data||[];});
  if(canManage){const {data:employeeData,error:employeeError}=await supabase.functions.invoke("organization-employees",{body:{action:"list",organization_id:org.id}});if(employeeError||employeeData?.error)issues.push("team: "+(employeeError?.message||employeeData?.error||"Could not load employee directory."));else{next.team=employeeData?.members||[];next.invites=employeeData?.invites||[];}}
  setWorkflow(next);if(issues.length)setWorkflowError("Some workflow panels could not load: "+issues.join(" · "));
  setWorkflowLoading(false);
 },[org?.id,supabase,canManage,user?.id,permissions,role]);
 useEffect(()=>{setMessages([]);setConversationId(null);loadConversations();},[loadConversations]);
 useEffect(()=>{loadWorkflow();},[loadWorkflow]);
 const now=Date.now();
 const priorities=useMemo(()=>{
  const tasks=workflow.tasks.filter(t=>openStatus(t.status)).map(t=>({...t,kind:"task",overdue:!!t.due_at&&new Date(t.due_at).getTime()<now}));
  const documents=workflow.documents.filter(d=>openStatus(d.document_status)&&d.due_date&&new Date(d.due_date+"T23:59:59").getTime()<now).map(d=>({...d,kind:"document",overdue:true}));
  const rentals=workflow.rentals.filter(r=>openStatus(r.status)).map(r=>({...r,kind:"rental",overdue:!!r.due_at&&new Date(r.due_at).getTime()<now}));
  return [...tasks,...documents,...rentals].sort((a,b)=>Number(b.overdue)-Number(a.overdue)||(new Date(a.due_at||a.due_date||"9999-12-31").getTime()-new Date(b.due_at||b.due_date||"9999-12-31").getTime())).slice(0,8);
 },[workflow,now]);
 const openConversation=async id=>{
  setError("");setLoading(true);
  const {data,error}=await supabase.from("ai_messages").select("id,role,content,created_at").eq("organization_id",org.id).eq("conversation_id",id).order("created_at",{ascending:true}).limit(50);
  if(error)setError(error.message);else{setConversationId(id);setMessages(data||[]);}
  setLoading(false);
 };
 const newConversation=()=>{setConversationId(null);setMessages([]);setQuestion("");setError("");setUsage(null);};
 const send=async value=>{
  const text=String(value??question).trim();if(!text||loading)return;
  setError("");setLoading(true);setQuestion("");
  const pendingId="pending-"+Date.now();
  setMessages(items=>[...items,{id:pendingId,role:"user",content:text}]);
  const {data:sessionData,error:sessionError}=await supabase.auth.getSession();
  if(sessionError||!sessionData.session?.access_token){setError("Your login session expired. Please sign in again.");setMessages(items=>items.filter(x=>!String(x.id).startsWith("pending-")));setLoading(false);return;}
  let response,data;
  try{
   const apiResponse=await fetch("/api/autointel-ai-assistant",{
    method:"POST",
    headers:{"Content-Type":"application/json","Authorization":"Bearer "+sessionData.session.access_token},
    body:JSON.stringify({organizationId:org.id,conversationId,question:text})
   });
   data=await apiResponse.json().catch(()=>({error:"AutoIntel AI returned an unreadable response."}));
   response={ok:apiResponse.ok};
  }catch(e){data={error:e.message||"Could not reach the AutoIntel AI service."};response={ok:false};}
  if(!response?.ok||data?.error){
   if(data?.conversationId){setConversationId(data.conversationId);await loadConversations();}
   setError(data?.error||"The AI assistant could not respond.");
   setMessages(items=>items.filter(x=>!String(x.id).startsWith("pending-")));
  }else{
   setConversationId(data.conversationId);setUsage(data.usage||null);
   setMessages(items=>[...items.filter(x=>x.id!==pendingId),{id:"user-"+Date.now(),role:"user",content:text},{id:"reply-"+Date.now(),role:"assistant",content:data.answer}]);
   await loadConversations();
  }
  setLoading(false);
 };
 const draftFor=item=>{
  const description=item.kind==="task"?`Task: ${item.title}. Department: ${item.department||"general"}. Due: ${dateLabel(item.due_at)}. Status: ${item.status}.`:item.kind==="document"?`Document: ${item.document_number||item.id}. Party: ${item.party_name}. Direction: ${item.direction}. Amount: ${money(item.total_amount)}. Due: ${item.due_date}. Description: ${item.description||"Not provided"}.`:`Rental customer: ${item.customer_name}. Return due: ${dateLabel(item.due_at)}. Status: ${item.status}.`;
  send("Prepare a customer or staff follow-up draft for this item. Use only these facts, do not send anything, and include a short subject plus message: "+description);
 };
 const overdueCount=priorities.filter(x=>x.overdue).length;
 const unreadNotifications=workflow.notifications.filter(n=>!n.read_at);
 const markNotificationRead=async(notification)=>taskAction(async()=>{
  const {data,error}=await supabase.from("user_notifications").update({read_at:new Date().toISOString()}).eq("id",notification.id).eq("organization_id",org.id).eq("user_id",user.id).is("read_at",null).select("id").maybeSingle();
  if(error)throw error;if(!data?.id)throw Error("This notification was already marked read or is unavailable.");setWorkflowNotice("Notification marked as read.");
 });
 const escalations=workflow.tasks.filter(t=>openStatus(t.status)&&((t.due_at&&now-new Date(t.due_at).getTime()>24*60*60*1000)||["urgent","high"].includes(String(t.priority).toLowerCase())));
 const unassigned=workflow.tasks.filter(t=>openStatus(t.status)&&!t.assigned_to);
 const taskAction=async fn=>{setWorkflowBusy(true);setWorkflowNotice("");setWorkflowError("");try{await fn();await loadWorkflow();}catch(e){setWorkflowError(e.message||"Workflow action failed.");}finally{setWorkflowBusy(false);}};
 const inviteEmployee=()=>taskAction(async()=>{
  if(!canManage)throw Error("Only workspace owners and admins can invite employees.");
  const email=inviteEmail.trim().toLowerCase();if(!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email))throw Error("Enter a valid employee email address.");
  const {data,error}=await supabase.functions.invoke("organization-employees",{body:{action:"invite",organization_id:org.id,email,role:inviteRole}});
  if(error)throw error;if(data?.error)throw Error(data.error);if(!data?.sent)throw Error("The invitation was not confirmed.");
  setInviteEmail("");setWorkflowNotice("Invitation sent to "+email+". It expires in 7 days.");
 });
 const createBranch=()=>taskAction(async()=>{
  if(!canManage)throw Error("Only workspace owners and admins can add branches.");
  if(branchName.trim().length<2)throw Error("Enter a branch name with at least 2 characters.");
  const {error}=await supabase.from("organization_branches").insert({organization_id:org.id,name:branchName.trim(),branch_code:branchCode.trim()||null,city:branchCity.trim()||null,region:branchRegion.trim()||null,phone:branchPhone.trim()||null,is_primary:!workflow.branches.some(branch=>branch.is_primary),created_by:user.id});
  if(error)throw error;setBranchName("");setBranchCode("");setBranchCity("");setBranchRegion("");setBranchPhone("");setWorkflowNotice("Branch location added. The first branch is marked as primary.");
 });
 const createTask=()=>taskAction(async()=>{
  if(!taskTitle.trim())throw Error("Enter a task title.");
  if(canManage&&taskAssignee&&!workflow.team.some(m=>m.user_id===taskAssignee))throw Error("Choose a current member of this workspace.");
  const assignedTo=canManage?(taskAssignee||null):user.id;
  const {error}=await supabase.from("business_tasks").insert({organization_id:org.id,title:taskTitle.trim(),description:taskDescription.trim()||null,department:taskDepartment,priority:taskPriority,status:"open",due_at:taskDue?new Date(taskDue).toISOString():null,assigned_to:assignedTo,branch_id:taskBranch||null,source:"manual",created_by:user.id});
  if(error)throw error;setTaskTitle("");setTaskDescription("");setTaskDue("");setTaskAssignee("");setTaskBranch("");setWorkflowNotice("Task created in this workspace.");
 });
 const changeTask=async(task,changes)=>taskAction(async()=>{
  if(!canManage&&task.assigned_to!==user.id)throw Error("You can update only tasks assigned to you.");
  const payload={...changes,updated_at:new Date().toISOString()};
  if(changes.status==="completed")payload.completed_at=new Date().toISOString();
  const {error}=await supabase.from("business_tasks").update(payload).eq("id",task.id).eq("organization_id",org.id);
  if(error)throw error;setWorkflowNotice("Task updated.");
 });
 const saveSchedule=()=>taskAction(async()=>{
  if(!canManage)throw Error("Only workspace owners and admins can create recurring schedules.");
  if(!scheduleTitle.trim()||!scheduleNext)throw Error("Enter a schedule title and next run date.");
  if(scheduleAssignee&&!workflow.team.some(m=>m.user_id===scheduleAssignee))throw Error("Choose a current workspace member.");
  const {error}=await supabase.from("follow_up_schedules").insert({organization_id:org.id,title:scheduleTitle.trim(),description:scheduleDescription.trim()||null,department:"general",priority:"normal",assigned_to:scheduleAssignee||null,frequency:scheduleFrequency,next_run_at:new Date(scheduleNext+"T09:00:00").toISOString(),is_active:true,created_by:user.id});
  if(error)throw error;setScheduleTitle("");setScheduleDescription("");setScheduleNext("");setScheduleAssignee("");setWorkflowNotice("Recurring follow-up schedule saved. Generation is manual until a scheduler is configured.");
 });
 const toggleSchedule=schedule=>taskAction(async()=>{const {error}=await supabase.from("follow_up_schedules").update({is_active:!schedule.is_active,updated_at:new Date().toISOString()}).eq("id",schedule.id).eq("organization_id",org.id);if(error)throw error;setWorkflowNotice(schedule.is_active?"Recurring schedule paused.":"Recurring schedule resumed.");});
 const generateSchedule=schedule=>taskAction(async()=>{
  if(!canManage||!schedule.is_active)throw Error("Only admins can generate from an active schedule.");
  if(new Date(schedule.next_run_at).getTime()>Date.now())throw Error("This recurring follow-up is not due yet.");
  const {data,error}=await supabase.rpc("generate_due_follow_up_task",{p_schedule_id:schedule.id});
  if(error)throw error;
  if(!data?.[0]?.task_id)throw Error("The follow-up task was not confirmed.");
  setWorkflowNotice("Follow-up task generated and next run advanced atomically. No message was sent.");
 });
 const reviewApproval=(approval,status)=>taskAction(async()=>{
  if(!canManage)throw Error("Only workspace owners and admins can review AI action requests.");
  if(approval.status!=="pending")throw Error("This request is no longer pending.");
  if(approval.expires_at&&new Date(approval.expires_at).getTime()<=Date.now())throw Error("This approval request has expired.");
  const {data,error}=await supabase.from("ai_action_approvals").update({status,reviewed_by:user.id,reviewed_at:new Date().toISOString()}).eq("id",approval.id).eq("organization_id",org.id).eq("status","pending").select("id").maybeSingle();
  if(error)throw error;if(!data?.id)throw Error("This approval was already reviewed or is no longer available.");setWorkflowNotice("Approval decision recorded. This does not execute the requested action.");
 });
 const lowStock=workflow.parts.filter(p=>Number(p.on_hand)<=Number(p.reorder_point));
 return <div style={{color:"#fff"}}>
  <div style={{display:"flex",justifyContent:"space-between",gap:10,alignItems:"center",flexWrap:"wrap"}}>
   <div><h1 style={{color:gold,marginBottom:3}}>AutoIntel AI Assistant</h1><p style={{color:"#aaa",marginTop:0}}>Your {({dealer:"dealership",body_shop:"body shop",mechanic_shop:"mechanic shop",rental_company:"rental company",fleet:"fleet operation",towing_company:"towing company"})[org?.organization_type]||"automotive business"} copilot · {org?.name}</p></div>
   <button style={button} onClick={newConversation}>+ New chat</button>
  </div>
  <section style={panel}>
   <div style={{display:"flex",justifyContent:"space-between",alignItems:"center",gap:8,flexWrap:"wrap"}}><div><h2 style={{color:gold,fontSize:18,margin:"0 0 4px"}}>Follow-Up & Workflow Center</h2><p style={{color:"#999",fontSize:12,margin:0}}>A live workspace view for assigning tasks, reviewing approvals and managing recurring follow-ups.</p></div><button type="button" style={{...button,background:"#30250d",color:"#e7cb71",border:"1px solid #705820"}} onClick={loadWorkflow} disabled={workflowLoading}>{workflowLoading?"Refreshing…":"↻ Refresh"}</button></div>
   {workflowError&&<p style={{color:"#ffb6a8",fontSize:12}}>{workflowError}</p>}
   <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(125px,1fr))",gap:9,marginTop:14}}>
    {[[ "Open tasks",workflow.tasks.filter(t=>openStatus(t.status)).length ],["Overdue in priority list",overdueCount],["Open finance documents",workflow.documents.length],["Active rentals",workflow.rentals.length],["Parts at/below reorder",lowStock.length]].map(([label,value])=><div key={label} style={{background:"#090909",border:"1px solid #403316",borderRadius:9,padding:11}}><div style={{fontSize:11,color:"#999"}}>{label}</div><strong style={{fontSize:23,color:gold}}>{workflowLoading?"—":value}</strong></div>)}
   </div>
   <h3 style={{color:gold,fontSize:14,margin:"18px 0 8px"}}>Priority follow-ups</h3>
   {workflowLoading?<p style={{color:"#888",fontSize:13}}>Loading workspace tasks and operational items…</p>:priorities.length?priorities.map((item,index)=><div key={item.kind+"-"+item.id} style={{display:"flex",justifyContent:"space-between",alignItems:"center",gap:10,flexWrap:"wrap",borderTop:"1px solid #403316",padding:"10px 0"}}>
    <div style={{minWidth:0,flex:1}}><div style={{display:"flex",gap:7,alignItems:"center",flexWrap:"wrap"}}><strong style={{fontSize:13}}>{item.kind==="task"?item.title:item.kind==="document"?(item.document_number||"Finance document")+" · "+item.party_name:"Rental · "+item.customer_name}</strong>{item.overdue&&<span style={{fontSize:10,color:"#ffaaa0",border:"1px solid #754040",borderRadius:20,padding:"2px 7px"}}>OVERDUE</span>}</div><div style={{fontSize:11,color:"#999",marginTop:3}}>{item.kind==="task"?"Task · "+(item.department||"general")+" · "+item.status:item.kind==="document"?(item.direction||"Finance")+" · "+money(item.total_amount):"Rental · "+item.status} · Due {dateLabel(item.due_at||item.due_date)}</div></div>
    <button type="button" style={{...button,padding:"7px 10px",fontSize:11}} disabled={loading} onClick={()=>draftFor(item)}>Draft follow-up</button>
   </div>):<p style={{color:"#888",fontSize:13}}>No open tasks, overdue open finance documents or active rentals were returned by the available workspace queries.</p>}
   {workflowNotice&&<p style={{color:"#a9d9a9",fontSize:12}}>{workflowNotice}</p>}
   <h3 style={{color:gold,fontSize:14,margin:"18px 0 8px"}}>Notifications <span style={{fontSize:11,color:"#aaa",fontWeight:400}}>({workflowLoading?"…":unreadNotifications.length} unread)</span></h3>
   {workflow.notifications.length?workflow.notifications.map(notification=><div key={notification.id} style={{display:"flex",justifyContent:"space-between",gap:9,alignItems:"flex-start",borderTop:"1px solid #403316",padding:"9px 0",opacity:notification.read_at ? 0.65 : 1}}>
    <div style={{minWidth:0,flex:1}}><strong style={{fontSize:12,color:notification.notification_type==="task_escalation"?"#ffb29f":"#e8d28b"}}>{notification.title}</strong><div style={{fontSize:11,color:"#aaa",marginTop:3}}>{notification.message}</div><div style={{fontSize:10,color:"#777",marginTop:3}}>{dateLabel(notification.created_at)}</div></div>
    {!notification.read_at&&<button type="button" style={{...button,padding:"6px 8px",fontSize:10}} disabled={workflowBusy} onClick={()=>markNotificationRead(notification)}>Mark read</button>}
   </div>):<p style={{fontSize:12,color:"#888"}}>No notifications yet. Daily escalation and recurring-task notices will appear here after the scheduler is enabled.</p>}

   <h3 style={{color:gold,fontSize:14,margin:"18px 0 8px"}}>Task management</h3>
   <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(145px,1fr))",gap:8,marginBottom:10}}>
    <div style={{background:"#090909",padding:10,borderRadius:8,border:"1px solid #403316"}}><strong style={{color:gold,fontSize:20}}>{workflowLoading?"—":unassigned.length}</strong><div style={{fontSize:11,color:"#aaa"}}>Unassigned open tasks</div></div>
    <div style={{background:"#090909",padding:10,borderRadius:8,border:"1px solid #403316"}}><strong style={{color:"#ffb27d",fontSize:20}}>{workflowLoading?"—":escalations.length}</strong><div style={{fontSize:11,color:"#aaa"}}>Escalation candidates</div></div>
   </div>
   <h3 style={{color:gold,fontSize:14,margin:"16px 0 8px"}}>Branch locations</h3>
   <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(210px,1fr))",gap:8,marginBottom:10}}>
    {workflow.branches.map(branch=><div key={branch.id} style={{background:"#090909",border:"1px solid #403316",borderRadius:8,padding:10}}><div style={{display:"flex",justifyContent:"space-between",gap:8}}><strong style={{color:gold,fontSize:12}}>{branch.name}</strong>{branch.is_primary&&<span style={{fontSize:9,color:"#e7cb71"}}>PRIMARY</span>}</div><div style={{fontSize:10,color:"#aaa",marginTop:5}}>{[branch.city,branch.region].filter(Boolean).join(", ")||"Address not added"}{branch.branch_code?" · "+branch.branch_code:""}</div><div style={{fontSize:10,color:"#777",marginTop:3}}>{branch.phone||"No phone listed"} · {branch.is_active?"Active":"Inactive"}</div></div>)}
    {!workflow.branches.length&&!workflowLoading&&<p style={{fontSize:11,color:"#888"}}>No branches have been added to this workspace yet.</p>}
   </div>
   {canManage&&<div style={{background:"#090909",border:"1px solid #403316",borderRadius:9,padding:12,marginBottom:12}}><strong style={{color:gold,fontSize:12}}>Add a branch location</strong><div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(145px,1fr))",gap:8,marginTop:8}}><input style={input} value={branchName} onChange={e=>setBranchName(e.target.value)} placeholder="Branch name"/><input style={input} value={branchCode} onChange={e=>setBranchCode(e.target.value)} placeholder="Branch code (optional)"/><input style={input} value={branchCity} onChange={e=>setBranchCity(e.target.value)} placeholder="City"/><input style={input} value={branchRegion} onChange={e=>setBranchRegion(e.target.value)} placeholder="State / region"/><input style={input} value={branchPhone} onChange={e=>setBranchPhone(e.target.value)} placeholder="Phone (optional)"/></div><button type="button" style={{...button,marginTop:8}} disabled={workflowBusy||branchName.trim().length<2} onClick={createBranch}>Add branch</button></div>}
   {canManage&&<><h3 style={{color:gold,fontSize:14,margin:"16px 0 8px"}}>Employee & team overview</h3>
    <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(145px,1fr))",gap:8,marginBottom:10}}>
     <div style={{background:"#090909",padding:10,borderRadius:8,border:"1px solid #403316"}}><strong style={{color:gold,fontSize:20}}>{workflowLoading?"—":workflow.team.length}</strong><div style={{fontSize:11,color:"#aaa"}}>Active workspace members</div></div>
     <div style={{background:"#090909",padding:10,borderRadius:8,border:"1px solid #403316"}}><strong style={{color:gold,fontSize:20}}>{workflowLoading?"—":workflow.tasks.filter(t=>openStatus(t.status)).length}</strong><div style={{fontSize:11,color:"#aaa"}}>Open tasks in loaded list</div></div>
     <div style={{background:"#090909",padding:10,borderRadius:8,border:"1px solid #403316"}}><strong style={{color:"#ffb27d",fontSize:20}}>{workflowLoading?"—":workflow.tasks.filter(t=>openStatus(t.status)&&t.due_at&&new Date(t.due_at).getTime()<now).length}</strong><div style={{fontSize:11,color:"#aaa"}}>Overdue tasks in loaded list</div></div>
    </div>
    <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(210px,1fr))",gap:8,marginBottom:12}}>
     {workflow.team.map(member=>{const memberTasks=workflow.tasks.filter(t=>t.assigned_to===member.user_id);const openCount=memberTasks.filter(t=>openStatus(t.status)).length;const overdueCount=memberTasks.filter(t=>openStatus(t.status)&&t.due_at&&new Date(t.due_at).getTime()<now).length;const completedCount=memberTasks.filter(t=>["completed","complete"].includes(String(t.status||"").toLowerCase())&&t.completed_at&&new Date(t.completed_at).getTime()>=now-30*24*60*60*1000).length;return <div key={member.user_id} style={{background:"#090909",border:"1px solid #403316",borderRadius:8,padding:10}}>
      <div style={{display:"flex",justifyContent:"space-between",gap:8,alignItems:"center"}}><strong style={{color:gold,fontSize:12,textTransform:"capitalize"}}>{member.email||"Employee"}</strong><span style={{fontSize:10,color:"#777",textTransform:"capitalize"}}>{member.role}</span></div>
      <div style={{display:"grid",gridTemplateColumns:"repeat(3,1fr)",gap:5,marginTop:9}}>
       <div><strong style={{fontSize:17}}>{openCount}</strong><div style={{fontSize:9,color:"#aaa"}}>Open</div></div>
       <div><strong style={{fontSize:17,color:overdueCount?"#ffb27d":"#ddd"}}>{overdueCount}</strong><div style={{fontSize:9,color:"#aaa"}}>Overdue</div></div>
       <div><strong style={{fontSize:17,color:"#b7d9b0"}}>{completedCount}</strong><div style={{fontSize:9,color:"#aaa"}}>Done · 30d</div></div>
      </div>
     </div>;})}
    </div>
    <div style={{background:"#090909",border:"1px solid #403316",borderRadius:9,padding:11,marginBottom:10}}><strong style={{color:gold,fontSize:12}}>Invite an employee</strong><div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(150px,1fr))",gap:8,marginTop:8}}><input style={input} type="email" value={inviteEmail} onChange={e=>setInviteEmail(e.target.value)} placeholder="Employee email"/><select style={input} value={inviteRole} onChange={e=>setInviteRole(e.target.value)}>{(role==="owner"?["staff","technician","dealer","body_shop","fleet","dispatcher","driver","admin"]:["staff","technician","dealer","body_shop","fleet","dispatcher","driver"]).map(x=><option key={x} value={x}>{x}</option>)}</select></div><button type="button" style={{...button,marginTop:8}} disabled={workflowBusy||!inviteEmail.trim()} onClick={inviteEmployee}>Send invitation</button><p style={{fontSize:10,color:"#777",margin:"7px 0 0"}}>Invitations expire after 7 days. Only the company owner can invite another administrator.</p></div>
    <strong style={{color:gold,fontSize:12}}>Employee invitations</strong>
    {workflow.invites.length?workflow.invites.slice(0,8).map(invite=><div key={invite.id} style={{display:"flex",justifyContent:"space-between",gap:8,flexWrap:"wrap",borderTop:"1px solid #403316",padding:"7px 0",fontSize:11}}><span>{invite.email} · {invite.role}</span><span style={{color:invite.status==="pending"?"#e7cb71":"#999"}}>{invite.status} · expires {dateLabel(invite.expires_at)}</span></div>):<p style={{fontSize:11,color:"#888"}}>No employee invitations yet.</p>}
    <p style={{fontSize:10,color:"#777",margin:"0 0 12px"}}>Workload counts are based on the 50 most relevant loaded tasks. Completed counts use the last 30 days where completion timestamps are available.</p>
   </>}
   <div style={{background:"#090909",border:"1px solid #403316",borderRadius:9,padding:12,marginBottom:12}}>
    <strong style={{color:gold,fontSize:13}}>Create a task {canManage?"and assign it":"for yourself"}</strong>
    <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(145px,1fr))",gap:8,marginTop:9}}>
     <input style={input} value={taskTitle} onChange={e=>setTaskTitle(e.target.value)} placeholder="Task title"/>
     <select style={input} value={taskBranch} onChange={e=>setTaskBranch(e.target.value)}><option value="">Workspace-wide / no branch</option>{workflow.branches.filter(b=>b.is_active).map(b=><option key={b.id} value={b.id}>{b.name}{b.is_primary?" (Primary)":""}</option>)}</select>
     <select style={input} value={taskDepartment} onChange={e=>setTaskDepartment(e.target.value)}>{["general","sales","service","collision","finance","parts","rental","towing","transportation"].map(x=><option key={x}>{x}</option>)}</select>
     <select style={input} value={taskPriority} onChange={e=>setTaskPriority(e.target.value)}>{["low","normal","high","urgent"].map(x=><option key={x}>{x}</option>)}</select>
     <input style={input} type="datetime-local" value={taskDue} onChange={e=>setTaskDue(e.target.value)}/>
     {canManage?<select style={input} value={taskAssignee} onChange={e=>setTaskAssignee(e.target.value)}><option value="">Unassigned</option>{workflow.team.map(m=><option key={m.user_id} value={m.user_id}>{m.email||m.role}</option>)}</select>:<div style={{...input,fontSize:12,color:"#aaa"}}>Assigned to you</div>}
    </div>
    <textarea style={{...input,marginTop:8}} rows={2} value={taskDescription} onChange={e=>setTaskDescription(e.target.value)} placeholder="Instructions or context"/>
    <button type="button" style={{...button,marginTop:8}} disabled={workflowBusy||!taskTitle.trim()} onClick={createTask}>Create task</button>
   </div>
   {escalations.length>0&&<div style={{background:"#211411",border:"1px solid #754040",borderRadius:9,padding:11,marginBottom:10}}><strong style={{color:"#ffb29f",fontSize:12}}>Escalation review</strong>{escalations.slice(0,6).map(task=><div key={"escalate-"+task.id} style={{display:"flex",justifyContent:"space-between",gap:8,alignItems:"center",padding:"7px 0",borderTop:"1px solid #54332e"}}><span style={{fontSize:11}}>{task.title} · {task.priority} · {task.due_at?dateLabel(task.due_at):"No due date"}</span>{canManage&&task.priority!=="urgent"&&<button type="button" style={{...button,padding:"5px 7px",fontSize:10}} disabled={workflowBusy} onClick={()=>changeTask(task,{priority:"urgent"})}>Escalate to urgent</button>}</div>)}</div>}
   {workflow.tasks.filter(t=>openStatus(t.status)).slice(0,12).map(task=><div key={task.id} style={{borderTop:"1px solid #403316",padding:"9px 0",display:"flex",justifyContent:"space-between",gap:8,flexWrap:"wrap"}}>
    <div style={{flex:1,minWidth:180}}><strong style={{fontSize:12}}>{task.title}</strong><div style={{fontSize:11,color:"#999"}}>{task.department} · {task.priority} · {task.status} · {workflow.branches.find(b=>b.id===task.branch_id)?.name||"Workspace-wide"} · {task.assigned_to?"Assigned":"Unassigned"} · {task.due_at?dateLabel(task.due_at):"No due date"}</div></div>
    <div style={{display:"flex",gap:6,alignItems:"center",flexWrap:"wrap"}}>{canManage&&<select aria-label="Assign task branch" style={{...input,width:150,padding:6,fontSize:10}} value={task.branch_id||""} disabled={workflowBusy} onChange={e=>changeTask(task,{branch_id:e.target.value||null})}><option value="">Workspace-wide</option>{workflow.branches.filter(b=>b.is_active).map(b=><option key={b.id} value={b.id}>{b.name}</option>)}</select>}{canManage&&<select aria-label="Assign task" style={{...input,width:150,padding:6,fontSize:10}} value={task.assigned_to||""} disabled={workflowBusy} onChange={e=>changeTask(task,{assigned_to:e.target.value||null})}><option value="">Unassigned</option>{workflow.team.map(m=><option key={m.user_id} value={m.user_id}>{m.email||m.role}</option>)}</select>}{task.assigned_to===user.id&&<button type="button" style={{...button,padding:"6px 8px",fontSize:10}} disabled={workflowBusy} onClick={()=>changeTask(task,{status:"in_progress"})}>Start</button>}{(canManage||task.assigned_to===user.id)&&<button type="button" style={{...button,padding:"6px 8px",fontSize:10}} disabled={workflowBusy} onClick={()=>changeTask(task,{status:"completed"})}>Complete</button>}</div>
   </div>)}
   {canManage&&<><h3 style={{color:gold,fontSize:14,margin:"18px 0 8px"}}>Recurring follow-up schedules</h3>
    <div style={{background:"#090909",border:"1px solid #403316",borderRadius:9,padding:12}}>
     <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(145px,1fr))",gap:8}}>
      <input style={input} value={scheduleTitle} onChange={e=>setScheduleTitle(e.target.value)} placeholder="Follow-up title"/>
      <select style={input} value={scheduleFrequency} onChange={e=>setScheduleFrequency(e.target.value)}>{["weekly","monthly","quarterly"].map(x=><option key={x}>{x}</option>)}</select>
      <input style={input} type="date" value={scheduleNext} onChange={e=>setScheduleNext(e.target.value)}/>
      <select style={input} value={scheduleAssignee} onChange={e=>setScheduleAssignee(e.target.value)}><option value="">Unassigned</option>{workflow.team.map(m=><option key={m.user_id} value={m.user_id}>{m.email||m.role}</option>)}</select>
     </div>
     <textarea style={{...input,marginTop:8}} rows={2} value={scheduleDescription} onChange={e=>setScheduleDescription(e.target.value)} placeholder="Recurring task instructions"/>
     <button type="button" style={{...button,marginTop:8}} disabled={workflowBusy||!scheduleTitle.trim()||!scheduleNext} onClick={saveSchedule}>Save recurring schedule</button>
    </div>
    {workflow.schedules.map(schedule=><div key={schedule.id} style={{borderTop:"1px solid #403316",padding:"9px 0",display:"flex",justifyContent:"space-between",gap:8,flexWrap:"wrap"}}><span style={{fontSize:12}}>{schedule.title} · {schedule.frequency} · Next {dateLabel(schedule.next_run_at)} · {schedule.is_active?"Active":"Paused"}</span><div style={{display:"flex",gap:6}}><button type="button" style={{...button,padding:"6px 8px",fontSize:10,background:"#30250d",color:"#e7cb71"}} disabled={workflowBusy} onClick={()=>toggleSchedule(schedule)}>{schedule.is_active?"Pause":"Resume"}</button><button type="button" style={{...button,padding:"6px 8px",fontSize:10}} disabled={workflowBusy||!schedule.is_active||new Date(schedule.next_run_at)>new Date()} onClick={()=>generateSchedule(schedule)}>Generate due task</button></div></div>)}
   </>}
   <h3 style={{color:gold,fontSize:14,margin:"18px 0 8px"}}>Manager approval inbox</h3>
   {workflow.approvals.filter(a=>a.status==="pending").length?workflow.approvals.filter(a=>a.status==="pending").map(approval=><div key={approval.id} style={{background:"#090909",border:"1px solid #403316",borderRadius:8,padding:10,marginBottom:8}}>
    <strong style={{fontSize:12}}>{approval.action_type}</strong><div style={{fontSize:11,color:"#999",margin:"4px 0"}}>Requested {dateLabel(approval.created_at)} · Requester {approval.requested_by.slice(0,8)}</div><pre style={{whiteSpace:"pre-wrap",overflowWrap:"anywhere",fontSize:10,color:"#bbb",maxHeight:100,overflow:"auto"}}>{JSON.stringify(approval.action_payload,null,2)}</pre>
    {canManage?<div style={{display:"flex",gap:7}}><button type="button" style={{...button,padding:"7px 9px",fontSize:10}} disabled={workflowBusy} onClick={()=>reviewApproval(approval,"approved")}>Approve request</button><button type="button" style={{...button,padding:"7px 9px",fontSize:10,background:"#442222",color:"#fff"}} disabled={workflowBusy} onClick={()=>reviewApproval(approval,"rejected")}>Reject</button></div>:<span style={{fontSize:11,color:"#aaa"}}>Waiting for owner/admin review</span>}
   </div>):<p style={{fontSize:12,color:"#888"}}>No pending AI action requests visible to this account.</p>}
   <p style={{fontSize:10,color:"#777"}}>Escalation candidates include tasks overdue by more than 24 hours or marked high/urgent. Once the production scheduler is configured, overdue-task alerts appear in this inbox daily. Approval decisions do not execute actions.</p>
   <h3 style={{color:gold,fontSize:14,margin:"16px 0 8px"}}>Parts reorder watch</h3>
   {workflowLoading?<p style={{color:"#888",fontSize:13}}>Checking inventory…</p>:lowStock.length?lowStock.slice(0,6).map(part=><div key={part.id} style={{display:"flex",justifyContent:"space-between",gap:10,borderTop:"1px solid #403316",padding:"8px 0",fontSize:12}}><span>{part.description} <span style={{color:"#888"}}>({part.sku||part.part_number||"No SKU"})</span></span><strong style={{color:"#f0c66b"}}>{part.on_hand} on hand / reorder at {part.reorder_point}</strong></div>):<p style={{color:"#888",fontSize:12}}>No parts at or below reorder point in the returned inventory records.</p>}
   <p style={{fontSize:10,color:"#777",marginBottom:0}}>Data is limited to the most recent 50 tasks, 50 open finance documents, 30 active rentals and 50 inventory records. Access is controlled by your workspace's Supabase policies. Task and schedule changes are recorded in your workspace; approval decisions do not execute external actions. No messages are sent and no payments are made.</p>
  </section>
  <div style={{display:"grid",gridTemplateColumns:"minmax(0,1fr)",gap:12}}>
   <section style={panel}>
    <div style={{display:"flex",justifyContent:"space-between",alignItems:"center",gap:8,flexWrap:"wrap"}}><strong style={{color:gold}}>Ask AutoIntel</strong><span style={{fontSize:11,color:"#888"}}>{user?.email||"Workspace member"}</span></div>
    {!messages.length&&<div style={{padding:"24px 4px 10px",textAlign:"center"}}><div style={{fontSize:32,marginBottom:8}}>✦</div><h2 style={{fontSize:20,margin:"0 0 8px"}}>How can I help your {({dealer:"dealership",body_shop:"body shop",mechanic_shop:"mechanic shop",rental_company:"rental company",fleet:"fleet operation",towing_company:"towing company"})[org?.organization_type]||"automotive business"}?</h2><p style={{color:"#999",fontSize:13}}>Review authorized workspace data, connect repair and collision estimates to parts inventory, explain supplier quote evidence, identify priorities and prepare approval-ready next steps.</p><div style={{display:"flex",gap:8,justifyContent:"center",flexWrap:"wrap",marginTop:14}}>{prompts.map(p=><button key={p} style={{...button,background:"#30250d",color:"#e7cb71",border:"1px solid #705820",fontSize:12}} onClick={()=>send(p)}>{p}</button>)}</div></div>}
    {messages.map((m,i)=><div key={m.id||i} style={{display:"flex",justifyContent:m.role==="user"?"flex-end":"flex-start",marginTop:14}}><div style={{maxWidth:"92%",padding:13,borderRadius:12,background:m.role==="user"?"#30250d":"#090909",border:m.role==="user"?"1px solid #705820":"1px solid #403316",whiteSpace:"pre-wrap",lineHeight:1.55,overflowWrap:"anywhere"}}><div style={{color:gold,fontSize:11,fontWeight:800,marginBottom:5}}>{m.role==="user"?"YOU":"AUTOINTEL AI"}</div>{m.content}</div></div>)}
    {loading&&<div style={{color:"#d8c27a",padding:12}}>AutoIntel is reviewing your workspace…</div>}
    {error&&<div style={{marginTop:12,padding:12,border:"1px solid #754040",borderRadius:8,color:"#ffaaaa",fontSize:13}}>{error}</div>}
    <form onSubmit={e=>{e.preventDefault();send();}} style={{display:"flex",gap:8,marginTop:16,alignItems:"end"}}>
     <textarea value={question} onChange={e=>setQuestion(e.target.value)} placeholder="Ask about your dealership, service, collision, parts, finance, rentals or towing…" rows={2} style={{...input,resize:"vertical",flex:1}}/>
     <button style={{...button,opacity:loading||!question.trim()?0.55:1}} disabled={loading||!question.trim()}>Send</button>
    </form>
    <p style={{fontSize:11,color:"#777",marginBottom:0}}>AI answers are decision support. Verify important financial, safety, insurance, lending and repair decisions. The assistant cannot execute external actions in this release.</p>
    {usage&&<p style={{fontSize:11,color:"#777"}}>Last response · {usage.inputTokens} input / {usage.outputTokens} output tokens</p>}
   </section>
   <section style={panel}>
    <h3 style={{color:gold,marginTop:0}}>Recent conversations</h3>
    {historyLoading?<p style={{color:"#888"}}>Loading conversations…</p>:conversations.length?conversations.map(c=><button key={c.id} onClick={()=>openConversation(c.id)} style={{display:"block",width:"100%",textAlign:"left",padding:11,marginBottom:7,background:conversationId===c.id?"#30250d":"#090909",border:"1px solid #403316",borderRadius:8,color:"#eee",cursor:"pointer"}}><strong style={{display:"block",fontSize:13}}>{c.subject||"AutoIntel conversation"}</strong><span style={{fontSize:11,color:"#888"}}>{new Date(c.created_at).toLocaleString()}</span></button>):<p style={{color:"#888"}}>Your conversations will appear here.</p>}
   </section>
  </div>
 </div>;
}
