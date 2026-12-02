import React,{useCallback,useEffect,useState} from "react";
const gold="#d4af37",panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:16,marginBottom:14},input={width:"100%",boxSizing:"border-box",padding:12,background:"#090909",border:"1px solid #65501f",borderRadius:8,color:"#fff"},button={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:8,padding:"10px 14px",fontWeight:800,cursor:"pointer"};
const prompts=["Prepare today's manager briefing","Build my top 10 follow-up priorities","Which repair orders need attention?","Which parts are below reorder level?","Show overdue customer invoices and vendor bills","What rentals are due soon?","Summarize our collision estimates","Draft a customer follow-up message"];
export default function AICopilot({org,user,supabase}){
 const [question,setQuestion]=useState("Give me a business overview.");
 const [messages,setMessages]=useState([]),[conversations,setConversations]=useState([]),[conversationId,setConversationId]=useState(null);
 const [loading,setLoading]=useState(false),[historyLoading,setHistoryLoading]=useState(true),[error,setError]=useState(""),[usage,setUsage]=useState(null);
 const loadConversations=useCallback(async()=>{
  if(!org?.id)return;setHistoryLoading(true);
  const {data,error}=await supabase.from("ai_conversations").select("id,subject,created_at,status").eq("organization_id",org.id).order("created_at",{ascending:false}).limit(15);
  if(!error)setConversations(data||[]);else setError(error.message);
  setHistoryLoading(false);
 },[org?.id,supabase]);
 useEffect(()=>{setMessages([]);setConversationId(null);loadConversations();},[loadConversations]);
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
  try{response=await fetch("/api/autointel-ai-assistant",{method:"POST",headers:{"Content-Type":"application/json","Authorization":"Bearer "+sessionData.session.access_token},body:JSON.stringify({organizationId:org.id,conversationId,question:text})});data=await response.json();}catch(e){data={error:e.message||"Could not reach AutoIntel AI."};}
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
 return <div style={{color:"#fff"}}>
  <div style={{display:"flex",justifyContent:"space-between",gap:10,alignItems:"center",flexWrap:"wrap"}}>
   <div><h1 style={{color:gold,marginBottom:3}}>AutoIntel AI Assistant</h1><p style={{color:"#aaa",marginTop:0}}>Your dealership's business-aware assistant · {org?.name}</p></div>
   <button style={button} onClick={newConversation}>+ New chat</button>
  </div>
  <div style={{display:"grid",gridTemplateColumns:"minmax(0,1fr)",gap:12}}>
   <section style={panel}>
    <div style={{display:"flex",justifyContent:"space-between",alignItems:"center",gap:8,flexWrap:"wrap"}}><strong style={{color:gold}}>Ask AutoIntel</strong><span style={{fontSize:11,color:"#888"}}>{user?.email||"Workspace member"}</span></div>
    {!messages.length&&<div style={{padding:"24px 4px 10px",textAlign:"center"}}><div style={{fontSize:32,marginBottom:8}}>✦</div><h2 style={{fontSize:20,margin:"0 0 8px"}}>How can I help your dealership?</h2><p style={{color:"#999",fontSize:13}}>Your automotive operations command center. Review authorized workspace data, identify priorities and draft next steps.</p><div style={{display:"flex",gap:8,justifyContent:"center",flexWrap:"wrap",marginTop:14}}>{prompts.map(p=><button key={p} style={{...button,background:"#30250d",color:"#e7cb71",border:"1px solid #705820",fontSize:12}} onClick={()=>send(p)}>{p}</button>)}</div></div>}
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
