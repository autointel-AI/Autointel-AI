import React,{useEffect,useState} from "react";
const gold="#d4af37",panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:16,marginBottom:14},input={width:"100%",boxSizing:"border-box",padding:11,background:"#090909",border:"1px solid #65501f",borderRadius:8,color:"#fff"},button={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:8,padding:"10px 14px",fontWeight:800,cursor:"pointer"},label={display:"grid",gap:6,color:gold,fontSize:12};
const defaults={enabled_channels_text:"web",supported_languages_text:"en",allowed_modules_text:"dealer_management, service_management, finance_management, parts_inventory, loaner_management, collision_suite, mechanical_suite, rental_fleet, transportation, tow_center",allowed_actions_text:"read_records, summarize, draft_message, create_followup_task",require_approval_for_text:"send_external_message, change_price, issue_refund, approve_financing, submit_insurance_claim, dispatch_tow, book_paid_service",agent_name:"AutoIntel AI Assistant",business_name:"",greeting:"Thank you for contacting us. How can I help you today?",enabled:true,enabled_channels:["web"],supported_languages:["en"],voice_style:"professional_friendly",business_hours:{},allowed_modules:["dealer_management","service_management","finance_management","parts_inventory","loaner_management","collision_suite","mechanical_suite","rental_fleet","transportation","tow_center"],allowed_actions:["read_records","summarize","draft_message","create_followup_task"],require_approval_for:["send_external_message","change_price","issue_refund","approve_financing","submit_insurance_claim","dispatch_tow","book_paid_service"],handoff_phone:"",system_instructions:""};
const csv=x=>(x||[]).join(", ");
const arr=x=>x.split(",").map(v=>v.trim()).filter(Boolean);
export default function AIStudio({supabase,org,user,role}){
 const [profile,setProfile]=useState(defaults),[approvals,setApprovals]=useState([]),[usage,setUsage]=useState([]),[loading,setLoading]=useState(true),[saving,setSaving]=useState(false),[error,setError]=useState(""),[notice,setNotice]=useState("");
 const canManage=["owner","admin"].includes(role);
 const load=async()=>{
  setLoading(true);setError("");
  const [p,a,u]=await Promise.all([
   supabase.from("ai_agent_profiles").select("*").eq("organization_id",org.id).maybeSingle(),
   supabase.from("ai_action_approvals").select("*").eq("organization_id",org.id).order("created_at",{ascending:false}).limit(50),
   supabase.from("ai_usage_events").select("id,user_id,model,input_tokens,output_tokens,total_tokens,request_status,created_at").eq("organization_id",org.id).order("created_at",{ascending:false}).limit(100)
  ]);
  if(p.error||a.error||u.error)setError((p.error||a.error||u.error).message);
  if(p.data)setProfile({...defaults,...p.data,enabled_channels_text:csv(p.data.enabled_channels),supported_languages_text:csv(p.data.supported_languages),allowed_modules_text:csv(p.data.allowed_modules),allowed_actions_text:csv(p.data.allowed_actions),require_approval_for_text:csv(p.data.require_approval_for)});
  setApprovals(a.data||[]);setUsage(u.data||[]);
  setLoading(false);
 };
 useEffect(()=>{load();},[org?.id]);
 const set=(key,value)=>setProfile(p=>({...p,[key]:value}));
 const save=async e=>{
  e.preventDefault();if(!canManage)return;setSaving(true);setError("");setNotice("");
  const payload={...profile,organization_id:org.id,created_by:profile.created_by||user.id,updated_at:new Date().toISOString(),enabled_channels:arr(profile.enabled_channels_text||""),supported_languages:arr(profile.supported_languages_text||""),allowed_modules:arr(profile.allowed_modules_text||""),allowed_actions:arr(profile.allowed_actions_text||""),require_approval_for:arr(profile.require_approval_for_text||"")};
  delete payload.id;delete payload.created_at;delete payload.enabled_channels_text;delete payload.supported_languages_text;delete payload.allowed_modules_text;delete payload.allowed_actions_text;delete payload.require_approval_for_text;
  const {error}=await supabase.from("ai_agent_profiles").upsert(payload,{onConflict:"organization_id"});
  if(error)setError(error.message);else setNotice("AI agent settings saved. Chat uses the Vercel AI endpoint after the latest app deployment; voice, phone, SMS and email require separate channel integrations.");
  setSaving(false);await load();
 };
 const review=async(item,status)=>{
  if(!canManage)return;setSaving(true);setError("");setNotice("");
  const {error}=await supabase.from("ai_action_approvals").update({status,reviewed_by:user.id,reviewed_at:new Date().toISOString()}).eq("id",item.id).eq("organization_id",org.id);
  if(error)setError(error.message);else setNotice("Approval request marked "+status+". This records the decision; it does not execute the requested action.");
  setSaving(false);await load();
 };
 const textField=(title,key,type="text")=><label style={label}>{title}<input style={input} type={type} value={profile[key]||""} onChange={e=>set(key,e.target.value)}/></label>;
 if(loading)return <p style={{color:"#aaa"}}>Loading AI Studio…</p>;
 return <section style={{color:"#fff"}}>
  <h1 style={{color:gold,marginBottom:4}}>AutoIntel AI Studio</h1>
  <p style={{color:"#aaa",marginTop:0}}>Configure the dealership's AI representative, channels, language, permissions and human approval rules.</p>
  {error&&<p style={{color:"#ff8888"}}>{error}</p>}{notice&&<p style={{color:"#b8e5bd"}}>{notice}</p>}
  <form onSubmit={save} style={panel}>
   <h3 style={{color:gold,marginTop:0}}>AI representative identity</h3>
   {textField("Assistant name","agent_name")}{textField("Business name","business_name")}
   <label style={label}>Opening greeting<textarea style={{...input,minHeight:72}} value={profile.greeting||""} onChange={e=>set("greeting",e.target.value)}/></label>
   <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(190px,1fr))",gap:12,marginTop:12}}>
    <label style={label}>Voice style<select style={input} value={profile.voice_style} onChange={e=>set("voice_style",e.target.value)}><option value="professional_friendly">Professional & friendly</option><option value="warm">Warm & welcoming</option><option value="confident">Confident & concise</option><option value="formal">Formal</option></select></label>
    {textField("Human handoff phone","handoff_phone","tel")}
   </div>
   <label style={{display:"flex",gap:8,alignItems:"center",color:"#ddd",marginTop:14}}><input type="checkbox" checked={!!profile.enabled} onChange={e=>set("enabled",e.target.checked)}/> Enable this agent profile</label>
   <h3 style={{color:gold}}>Channels and languages</h3>
   {textField("Enabled channels (comma-separated)","enabled_channels_text")}
   {textField("Supported languages (e.g. en, es, ar)","supported_languages_text")}
   <p style={{color:"#888",fontSize:12}}>Separate voice, phone, SMS and email providers must be connected before those channels can receive or send messages.</p>
   <h3 style={{color:gold}}>Business permissions</h3>
   {textField("Allowed modules (comma-separated codes)","allowed_modules_text")}
   {textField("Allowed AI actions (comma-separated codes)","allowed_actions_text")}
   {textField("Actions requiring human approval (comma-separated codes)","require_approval_for_text")}
   <label style={label}>Additional business instructions<textarea style={{...input,minHeight:100}} value={profile.system_instructions||""} onChange={e=>set("system_instructions",e.target.value)} placeholder="Describe business policies, service areas, tone and escalation rules. Do not enter passwords or API keys."/></label>
   {canManage?<button style={{...button,marginTop:14}} disabled={saving}>{saving?"Saving…":"Save AI settings"}</button>:<p style={{color:"#aaa"}}>Only organization owners and admins can change AI settings.</p>}
  </form>
  <section style={panel}>
   <h3 style={{color:gold,marginTop:0}}>AI usage and cost control</h3>
   <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(130px,1fr))",gap:10}}>
    {[["Requests logged",usage.length],["Tokens used",usage.reduce((n,x)=>n+Number(x.total_tokens||0),0).toLocaleString()],["Failed requests",usage.filter(x=>x.request_status==="failed").length]].map(([name,value])=><div key={name} style={{background:"#090909",border:"1px solid #403316",borderRadius:8,padding:12}}><div style={{color:"#999",fontSize:12}}>{name}</div><strong style={{color:gold,fontSize:22}}>{value}</strong></div>)}
   </div>
   <p style={{color:"#888",fontSize:12}}>Last 100 recorded requests. Token totals are not dollar costs; provider pricing depends on the selected model and input/output mix.</p>
   {usage.slice(0,8).map(item=><div key={item.id} style={{display:"flex",justifyContent:"space-between",gap:8,flexWrap:"wrap",borderTop:"1px solid #403316",padding:"8px 0",fontSize:12}}><span>{item.model} · {item.request_status}</span><span style={{color:"#999"}}>{Number(item.total_tokens||0).toLocaleString()} tokens · {new Date(item.created_at).toLocaleString()}</span></div>)}
  </section>
  <section style={panel}>
   <h3 style={{color:gold,marginTop:0}}>Human approval queue</h3>
   <p style={{color:"#888",fontSize:12}}>AI requests for sensitive actions appear here. Approving records permission only; a separate secure executor must carry out the action.</p>
   {approvals.length?approvals.map(item=><div key={item.id} style={{borderTop:"1px solid #403316",padding:"12px 0"}}>
    <div style={{display:"flex",justifyContent:"space-between",gap:8,flexWrap:"wrap"}}><strong>{item.action_type}</strong><span style={{color:"#aaa",fontSize:12}}>{item.status} · {new Date(item.created_at).toLocaleString()}</span></div>
    <pre style={{whiteSpace:"pre-wrap",overflowWrap:"anywhere",background:"#090909",padding:10,borderRadius:8,color:"#bbb",fontSize:12}}>{JSON.stringify(item.action_payload,null,2)}</pre>
    {canManage&&item.status==="pending"&&<div style={{display:"flex",gap:8}}><button type="button" style={button} disabled={saving} onClick={()=>review(item,"approved")}>Approve</button><button type="button" style={{...button,background:"#302020",color:"#ffb0b0"}} disabled={saving} onClick={()=>review(item,"rejected")}>Reject</button></div>}
   </div>):<p style={{color:"#888"}}>No approval requests yet.</p>}
  </section>
 </section>;
}
