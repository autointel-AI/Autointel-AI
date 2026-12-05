import React,{useCallback,useEffect,useState} from "react";

const categories=[
 ["dealership","Dealership"],["body_shop","Body shop"],["mechanic","Mechanical repair"],
 ["parts_supplier","Parts supplier"],["towing","Towing"],["rental","Rental"],
 ["transport","Vehicle transport"],["insurance_support","Insurance support"],
 ["finance_provider","Finance provider"]
];
const panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:16,marginBottom:14};
const input={width:"100%",boxSizing:"border-box",padding:11,background:"#090909",border:"1px solid #65501f",borderRadius:8,color:"#fff"};
const gold="#d4af37";
const button={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:8,padding:"10px 14px",fontWeight:800,cursor:"pointer"};

export default function NetworkCenter({supabase,org,user,role}){
 const [profile,setProfile]=useState(null),[providers,setProviders]=useState([]),[form,setForm]=useState({company_name:org?.name||"",categories:[],description:"",contact_phone:"",contact_email:user?.email||"",website_url:"",street_address:"",city:"",state:"",postal_code:"",service_radius_miles:25,accepts_referrals:false});
 const [search,setSearch]=useState(""),[category,setCategory]=useState(""),[loading,setLoading]=useState(true),[saving,setSaving]=useState(false),[error,setError]=useState(""),[notice,setNotice]=useState("");
 const canManage=["owner","admin"].includes(role);
 const load=useCallback(async()=>{
  if(!org?.id)return;setLoading(true);setError("");
  const [mine,listed]=await Promise.all([
   supabase.from("network_provider_profiles").select("*").eq("organization_id",org.id).maybeSingle(),
   supabase.from("network_provider_profiles").select("organization_id,company_name,categories,description,contact_phone,contact_email,website_url,city,state,service_radius_miles,accepts_referrals").eq("is_listed",true).eq("verification_status","verified").order("company_name").limit(100)
  ]);
  if(mine.error||listed.error)setError((mine.error||listed.error).message);
  if(mine.data){setProfile(mine.data);setForm({...mine.data});}
  setProviders(listed.data||[]);setLoading(false);
 },[org?.id,supabase]);
 useEffect(()=>{load();},[load]);
 const update=(key,value)=>setForm(f=>({...f,[key]:value}));
 const toggle=value=>update("categories",form.categories.includes(value)?form.categories.filter(x=>x!==value):[...form.categories,value]);
 const save=async e=>{
  e.preventDefault();if(!canManage)return;
  if(!form.categories.length){setError("Choose at least one business category.");return;}
  setSaving(true);setError("");setNotice("");
  const payload={company_name:form.company_name.trim(),categories:form.categories,description:form.description||null,contact_phone:form.contact_phone||null,contact_email:form.contact_email||null,website_url:form.website_url||null,street_address:form.street_address||null,city:form.city||null,state:form.state||null,postal_code:form.postal_code||null,service_radius_miles:Number(form.service_radius_miles||25),accepts_referrals:!!form.accepts_referrals,updated_at:new Date().toISOString()};
  const result=profile
   ?await supabase.from("network_provider_profiles").update(payload).eq("organization_id",org.id)
   :await supabase.from("network_provider_profiles").insert({...payload,organization_id:org.id,created_by:user.id});
  if(result.error)setError(result.error.message);
  else setNotice("Your AutoIntel Network profile has been saved. New listings stay pending until AutoIntel verifies the business.");
  setSaving(false);await load();
 };
 const filtered=providers.filter(p=>(!category||p.categories?.includes(category))&&(!search||[p.company_name,p.city,p.state,(p.categories||[]).join(" ")].join(" ").toLowerCase().includes(search.toLowerCase())));
 if(loading)return <p style={{color:"#aaa"}}>Loading AutoIntel Network…</p>;
 return <section style={{color:"#fff"}}>
  <h1 style={{color:gold}}>AutoIntel Network</h1>
  <p style={{color:"#aaa"}}>Connect dealerships, repair facilities, parts suppliers, towing, rentals and vehicle transport providers.</p>
  {error&&<p style={{color:"#ff9999"}}>{error}</p>}{notice&&<p style={{color:"#b8e5bd"}}>{notice}</p>}
  <section style={panel}>
   <h3 style={{color:gold,marginTop:0}}>Your business network profile</h3>
   {profile&&<p style={{fontSize:12,color:"#aaa"}}>Verification: {profile.verification_status} · Directory listing: {profile.is_listed?"Published":"Not published"}</p>}
   {!canManage?<p style={{color:"#aaa"}}>Only organization owners and admins can manage the provider profile.</p>:<form onSubmit={save}>
    <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(190px,1fr))",gap:10}}>
     <label>Business name<input required style={input} value={form.company_name||""} onChange={e=>update("company_name",e.target.value)}/></label>
     <label>Phone<input style={input} value={form.contact_phone||""} onChange={e=>update("contact_phone",e.target.value)}/></label>
     <label>Business email<input type="email" style={input} value={form.contact_email||""} onChange={e=>update("contact_email",e.target.value)}/></label>
     <label>Website<input style={input} value={form.website_url||""} onChange={e=>update("website_url",e.target.value)}/></label>
     <label>Street address<input style={input} value={form.street_address||""} onChange={e=>update("street_address",e.target.value)}/></label>
     <label>City<input style={input} value={form.city||""} onChange={e=>update("city",e.target.value)}/></label>
     <label>State<input style={input} value={form.state||""} onChange={e=>update("state",e.target.value)}/></label>
     <label>ZIP<input style={input} value={form.postal_code||""} onChange={e=>update("postal_code",e.target.value)}/></label>
     <label>Service radius (miles)<input type="number" min="1" max="1000" style={input} value={form.service_radius_miles||25} onChange={e=>update("service_radius_miles",e.target.value)}/></label>
    </div>
    <label style={{display:"block",marginTop:12}}>Business description<textarea style={{...input,minHeight:76}} value={form.description||""} onChange={e=>update("description",e.target.value)}/></label>
    <div style={{marginTop:14,color:gold,fontWeight:700}}>Business categories</div>
    <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(160px,1fr))",gap:8,marginTop:8}}>
     {categories.map(([value,label])=><label key={value} style={{display:"flex",gap:8,alignItems:"center",color:"#ddd",fontSize:13}}><input type="checkbox" checked={(form.categories||[]).includes(value)} onChange={()=>toggle(value)}/>{label}</label>)}
    </div>
    <label style={{display:"flex",gap:8,alignItems:"center",marginTop:14,color:"#ddd"}}><input type="checkbox" checked={!!form.accepts_referrals} onChange={e=>update("accepts_referrals",e.target.checked)}/> Accept qualified business referrals</label>
    <button style={{...button,marginTop:14}} disabled={saving}>{saving?"Saving…":profile?"Update network profile":"Register business"}</button>
   </form>}
  </section>
  <section style={panel}>
   <h3 style={{color:gold,marginTop:0}}>Verified provider directory</h3>
   <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(180px,1fr))",gap:9}}>
    <input style={input} placeholder="Search company, city or state" value={search} onChange={e=>setSearch(e.target.value)}/>
    <select style={input} value={category} onChange={e=>setCategory(e.target.value)}><option value="">All categories</option>{categories.map(([v,l])=><option key={v} value={v}>{l}</option>)}</select>
   </div>
   {filtered.length?filtered.map(p=><article key={p.organization_id} style={{borderTop:"1px solid #57451d",padding:"13px 0"}}>
    <div style={{fontWeight:800,color:"#fff"}}>{p.company_name}</div>
    <div style={{fontSize:12,color:"#d8c27a",marginTop:4}}>{(p.categories||[]).map(c=>categories.find(x=>x[0]===c)?.[1]||c).join(" · ")}</div>
    <div style={{fontSize:13,color:"#aaa",marginTop:4}}>{[p.city,p.state].filter(Boolean).join(", ")} · {p.service_radius_miles} mile service radius</div>
    {p.description&&<p style={{fontSize:13,color:"#ccc"}}>{p.description}</p>}
    <div style={{fontSize:13,color:"#ccc"}}>{p.contact_phone||""} {p.contact_email||""}</div>
    {p.website_url&&<a href={p.website_url} target="_blank" rel="noreferrer" style={{color:"#e0c15b"}}>Website</a>}
   </article>):<p style={{color:"#888"}}>No verified providers match yet. Register your business to begin building the network.</p>}
  </section>
 </section>;
}
