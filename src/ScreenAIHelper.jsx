import React,{useState} from "react";

const gold="#d4af37";
const panel={background:"#111",border:"1px solid #6b5420",borderRadius:14,boxShadow:"0 18px 50px #000b",color:"#fff"};
const button={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:8,padding:"9px 12px",fontWeight:800,cursor:"pointer"};
const prompts=[
 ["Explain this screen","Explain what this screen does, what each important area means, and how I should use it. Keep it simple and specific."],
 ["What should I do next?","Based on the current screen and my authorized company data, recommend the three most useful next steps. Explain why. Do not change any records."],
 ["Check for problems","Help me identify common mistakes, missing information, risks, or items I should verify on this screen. Do not change any records."]
];

export default function ScreenAIHelper({org,user,supabase,section,sectionLabel,role,form,dataSummary={}}){
 const [open,setOpen]=useState(false);
 const [question,setQuestion]=useState("");
 const [messages,setMessages]=useState([]);
 const [conversationId,setConversationId]=useState(null);
 const [busy,setBusy]=useState(false);
 const [error,setError]=useState("");
 const [notice,setNotice]=useState("");
 const ask=async value=>{
  const prompt=String(value??question).trim();
  if(!prompt||busy||!org?.id)return;
  setBusy(true);setError("");setNotice("");setQuestion("");
  setMessages(items=>[...items,{role:"user",content:prompt}]);
  try{
   const {data:sessionData,error:sessionError}=await supabase.auth.getSession();
   if(sessionError||!sessionData.session?.access_token)throw new Error("Your login session expired. Please sign in again.");
   const screenContext=[
    "The user is currently viewing the "+sectionLabel+" workspace screen (section key: "+section+").",
    "Company workspace: "+org.name+".",
    "User role: "+role+".",
    form?"An entry form is currently open: "+form+".":"No entry form is currently open.",
    "Visible workspace summary: "+JSON.stringify(dataSummary)+".",
    "Answer in plain language and focus on this screen. Respect the user's existing organization role and permissions. Do not claim to see data that is not provided or available to your authorized tools.",
    "You may explain, analyze, recommend, and draft. Do not execute or claim to execute payments, refunds, deletion, permission changes, external messages, purchases, or other consequential actions. Ask the user to use the relevant approved workflow and obtain required confirmation."
   ].join("\n");
   const response=await fetch("/api/autointel-ai-assistant",{
    method:"POST",
    headers:{"Content-Type":"application/json","Authorization":"Bearer "+sessionData.session.access_token},
    body:JSON.stringify({organizationId:org.id,conversationId,question:screenContext+"\n\nUser request: "+prompt})
   });
   const result=await response.json().catch(()=>({error:"AutoIntel AI returned an unreadable response."}));
   if(!response.ok||result?.error)throw new Error(result?.error||"The AI assistant could not respond.");
   setConversationId(result.conversationId||null);
   setMessages(items=>[...items,{role:"assistant",content:result.answer||"I couldn't prepare an answer. Please try again."}]);
  }catch(e){setMessages(items=>items.slice(0,-1));setError(e.message||"Could not reach AutoIntel AI.");}
  finally{setBusy(false);}
 };
 return <div style={{position:"fixed",right:18,bottom:18,zIndex:1000,fontFamily:"Arial,sans-serif"}}>
  {open&&<section aria-label="Screen-aware AutoIntel AI assistant" style={{...panel,width:"min(390px,calc(100vw - 28px))",height:"min(570px,calc(100dvh - 105px))",display:"flex",flexDirection:"column",overflow:"hidden",marginBottom:10}}>
   <header style={{padding:"13px 15px",background:"#090909",borderBottom:"1px solid #4d3d1b",display:"flex",justifyContent:"space-between",alignItems:"center",gap:8}}>
    <div><strong style={{color:gold}}>AutoIntel AI Assist</strong><div style={{fontSize:11,color:"#999",marginTop:3}}>{sectionLabel} · {org.name}</div></div>
    <button type="button" aria-label="Close AI assistant" onClick={()=>setOpen(false)} style={{background:"transparent",border:"1px solid #51421f",color:"#ddd",borderRadius:7,padding:"6px 9px",cursor:"pointer"}}>✕</button>
   </header>
   <div aria-live="polite" style={{padding:13,overflowY:"auto",flex:1}}>
    {!messages.length&&<><p style={{fontSize:13,color:"#ccc",lineHeight:1.5,marginTop:0}}>Ask about the screen you’re using. I can explain, check, recommend, and prepare drafts using the context available to your account.</p><div style={{display:"grid",gap:8}}>{prompts.map(([label,prompt])=><button key={label} type="button" onClick={()=>ask(prompt)} disabled={busy} style={{textAlign:"left",background:"#19160f",border:"1px solid #57451f",color:"#e8d28b",borderRadius:8,padding:10,cursor:"pointer"}}>{label} →</button>)}</div></>}
    {messages.map((message,index)=><div key={index} style={{margin:"10px 0",padding:11,borderRadius:10,background:message.role==="assistant"?"#1a1a1a":"#29210f",border:"1px solid "+(message.role==="assistant"?"#3c3526":"#66501e"),whiteSpace:"pre-wrap",fontSize:13,lineHeight:1.5}}><div style={{fontSize:10,color:message.role==="assistant"?gold:"#d9c27b",fontWeight:800,marginBottom:5}}>{message.role==="assistant"?"AUTOINTEL AI":"YOU"}</div>{message.content}</div>)}
    {busy&&<p style={{color:gold,fontSize:12}}>Reviewing this screen…</p>}
    {error&&<p role="alert" style={{color:"#ff9b8d",fontSize:12}}>{error}</p>}
    {notice&&<p style={{color:"#b8e5bd",fontSize:12}}>{notice}</p>}
   </div>
   <form onSubmit={e=>{e.preventDefault();ask();}} style={{padding:11,borderTop:"1px solid #3c321c",display:"flex",gap:7,background:"#0b0b0b"}}>
    <input aria-label="Ask AutoIntel AI about this screen" value={question} onChange={e=>setQuestion(e.target.value)} placeholder="Ask about this screen…" style={{minWidth:0,flex:1,background:"#151515",border:"1px solid #59471e",borderRadius:8,padding:"10px 11px",color:"#fff"}}/>
    <button type="submit" disabled={busy||!question.trim()} style={{...button,opacity:(busy||!question.trim())?0.45:1}}>Ask</button>
   </form>
   <div style={{padding:"0 12px 10px",background:"#0b0b0b",fontSize:10,color:"#777"}}>Suggestions and drafts only. Protected actions still require your approval.</div>
  </section>}
  <button type="button" onClick={()=>setOpen(value=>!value)} aria-expanded={open} aria-label="Open AutoIntel AI Assist" style={{...button,borderRadius:999,padding:"13px 17px",boxShadow:"0 8px 28px #000b",display:"flex",alignItems:"center",gap:8,fontSize:13}}><span aria-hidden="true">✦</span> AI Assist</button>
 </div>;
}
