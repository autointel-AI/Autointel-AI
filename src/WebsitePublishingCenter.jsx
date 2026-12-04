import React,{useCallback,useEffect,useMemo,useState} from "react";
const gold="#d4af37",panel={background:"#111",border:"1px solid #57451d",borderRadius:10,padding:13,marginTop:12},muted={color:"#aaa",fontSize:12},input={width:"100%",boxSizing:"border-box",padding:10,background:"#090909",border:"1px solid #65501f",borderRadius:7,color:"#fff"},btn={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:7,padding:"9px 12px",fontWeight:800,cursor:"pointer"};
const hash=async value=>Array.from(new Uint8Array(await crypto.subtle.digest("SHA-256",new TextEncoder().encode(value)))).map(x=>x.toString(16).padStart(2,"0")).join("");
const makeToken=()=>{const bytes=new Uint8Array(32);crypto.getRandomValues(bytes);return Array.from(bytes,x=>x.toString(16).padStart(2,"0")).join("");};
export default function WebsitePublishingCenter({supabase,org,vehicle,canManage=false}){
 const [profile,setProfile]=useState({asking_price:"",listing_description:"",published_to_website:false});
 const [connection,setConnection]=useState(null),[busy,setBusy]=useState(false),[message,setMessage]=useState(""),[newFeedUrl,setNewFeedUrl]=useState("");
 const endpoint=useMemo(()=>supabase?.supabaseUrl?supabase.supabaseUrl+"/functions/v1/vehicle-website-feed": "",[supabase]);
 const load=useCallback(async()=>{
  if(!org?.id||!vehicle?.id)return;
  const [p,c]=await Promise.all([
   supabase.from("vehicle_listing_profiles").select("asking_price,listing_description,published_to_website").eq("organization_id",org.id).eq("vehicle_id",vehicle.id).maybeSingle(),
   supabase.from("vehicle_website_connections").select("id,connection_name,status,created_at,last_accessed_at").eq("organization_id",org.id).order("created_at",{ascending:false}).limit(1).maybeSingle()
  ]);
  if(p.error){setMessage(p.error.message);return;}if(c.error){setMessage(c.error.message);return;}
  setProfile({asking_price:p.data?.asking_price??"",listing_description:p.data?.listing_description||"",published_to_website:!!p.data?.published_to_website});setConnection(c.data||null);
 },[supabase,org?.id,vehicle?.id]);
 useEffect(()=>{load();},[load]);
 const save=async e=>{e.preventDefault();if(!canManage)return;setBusy(true);setMessage("");
  try{const payload={organization_id:org.id,vehicle_id:vehicle.id,asking_price:profile.asking_price===""?null:Number(profile.asking_price),listing_description:profile.listing_description,published_to_website:profile.published_to_website,approved_by:profile.published_to_website?(await supabase.auth.getUser()).data.user?.id:null,approved_at:profile.published_to_website?new Date().toISOString():null,updated_by:(await supabase.auth.getUser()).data.user?.id,updated_at:new Date().toISOString()};
   const {error}=await supabase.from("vehicle_listing_profiles").upsert(payload,{onConflict:"organization_id,vehicle_id"});if(error)throw error;setMessage("Listing details saved to inventory.");await load();
  }catch(e){setMessage(e.message||"Could not save listing.");}finally{setBusy(false);}
 };
 const connect=async()=>{if(!canManage||!endpoint)return;setBusy(true);setMessage("");setNewFeedUrl("");
  try{const token=makeToken(),digest=await hash(token),user=(await supabase.auth.getUser()).data.user;
   const {data,error}=await supabase.from("vehicle_website_connections").insert({organization_id:org.id,connection_name:"Dealer website inventory feed",feed_token_hash:digest,created_by:user?.id}).select("id,connection_name,status,created_at,last_accessed_at").single();
   if(error)throw error;setConnection(data);setNewFeedUrl(endpoint+"?token="+token);setMessage("Website feed created. Copy the private URL now; AutoIntel stores only its hash.");
  }catch(e){setMessage(e.message||"Could not create website feed.");}finally{setBusy(false);}
 };
 const rotate=async()=>{if(!canManage||!connection)return;setBusy(true);setMessage("");setNewFeedUrl("");
  try{const token=makeToken(),digest=await hash(token),{error}=await supabase.from("vehicle_website_connections").update({feed_token_hash:digest,updated_at:new Date().toISOString()}).eq("id",connection.id).eq("organization_id",org.id);if(error)throw error;setNewFeedUrl(endpoint+"?token="+token);setMessage("Feed URL rotated. The previous URL is now invalid.");}catch(e){setMessage(e.message||"Could not rotate feed URL.");}finally{setBusy(false);}
 };
 const setStatus=async status=>{setBusy(true);const {error}=await supabase.from("vehicle_website_connections").update({status,updated_at:new Date().toISOString()}).eq("id",connection.id).eq("organization_id",org.id);setBusy(false);if(error)setMessage(error.message);else{setConnection(x=>({...x,status}));setMessage("Website feed "+status+".");}};
 if(!vehicle?.id)return null;
 return <section style={panel}>
  <div style={{display:"flex",justifyContent:"space-between",gap:10,flexWrap:"wrap",alignItems:"center"}}><div><h3 style={{color:gold,margin:"0 0 4px"}}>Website listing & inventory sync</h3><p style={muted}>Manage this vehicle's website listing directly from dealership inventory</p></div><span style={{fontSize:11,color:connection?.status==="active"?"#a9d9ae":"#e5c875"}}>{connection?.status||"Not connected"}</span></div>
  <form onSubmit={save}><div style={{display:"grid",gridTemplateColumns:"minmax(130px,0.6fr) minmax(180px,1.4fr)",gap:9,marginTop:10}}>
   <label style={muted}>Website asking price ($)<input type="number" min="0" step="0.01" style={input} value={profile.asking_price} onChange={e=>setProfile(p=>({...p,asking_price:e.target.value}))}/></label>
   <label style={muted}>Public vehicle description<textarea rows={3} style={{...input,resize:"vertical"}} value={profile.listing_description} onChange={e=>setProfile(p=>({...p,listing_description:e.target.value}))}/></label>
  </div>
  <label style={{display:"flex",gap:8,alignItems:"center",color:"#ddd",fontSize:12,marginTop:10}}><input type="checkbox" checked={profile.published_to_website} onChange={e=>setProfile(p=>({...p,published_to_website:e.target.checked}))}/> Approve this vehicle for website publishing</label>
  <p style={muted}>Only approved photos from this vehicle's gallery are included. Sold, wholesale, and disposed vehicles are excluded from the public feed.</p>
  {canManage&&<button disabled={busy} style={{...btn,marginTop:8}}>{busy?"Saving…":"Save inventory listing"}</button>}
  </form>
  <div style={{borderTop:"1px solid #403316",marginTop:13,paddingTop:12}}><strong style={{color:gold,fontSize:13}}>Connect the dealer's website</strong><p style={muted}>Create a secure inventory feed for the dealer website provider or web developer. The feed includes approved vehicles, descriptions, prices, inventory status and approved photo URLs. Your website provider must configure its importer to read this feed; direct one-click connections require a supported website platform/API.</p>
   {connection?<><div style={muted}>Connection: {connection.connection_name} · Created {new Date(connection.created_at).toLocaleDateString()} {connection.last_accessed_at?"· Last read "+new Date(connection.last_accessed_at).toLocaleString():"· Not read yet"}</div>
    {canManage&&<div style={{display:"flex",gap:8,flexWrap:"wrap",marginTop:9}}><button type="button" style={btn} disabled={busy} onClick={rotate}>Generate new feed URL</button>{connection.status==="active"?<button type="button" disabled={busy} onClick={()=>setStatus("paused")} style={{...btn,background:"#3a2d14",color:"#f2d98d"}}>Pause feed</button>:<button type="button" disabled={busy} onClick={()=>setStatus("active")} style={btn}>Resume feed</button>}</div>}</>:canManage&&<button type="button" style={btn} disabled={busy} onClick={connect}>Create secure website feed</button>}
   {newFeedUrl&&<div style={{marginTop:10}}><label style={muted}>Private feed URL — copy it now</label><input readOnly value={newFeedUrl} style={input} onFocus={e=>e.target.select()}/><button type="button" style={{...btn,marginTop:7}} onClick={()=>navigator.clipboard?.writeText(newFeedUrl)}>Copy feed URL</button></div>}
  </div>{message&&<p style={{fontSize:12,color:"#b8e5bd",marginBottom:0}}>{message}</p>}
 </section>;
}
