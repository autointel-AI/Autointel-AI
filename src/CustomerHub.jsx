import React, { useCallback, useEffect, useState } from "react";

const gold = "#d4af37";
const panel = { background:"#151515", border:"1px solid #57451d", borderRadius:12, padding:16, marginBottom:14 };
const input = { width:"100%", boxSizing:"border-box", padding:11, background:"#090909", border:"1px solid #65501f", borderRadius:8, color:"#fff" };
const button = { background:"linear-gradient(135deg,#f0d477,#b58b24)", color:"#111", border:0, borderRadius:8, padding:"11px 15px", fontWeight:800, cursor:"pointer" };
const label = { display:"grid", gap:6, color:gold, fontSize:12 };

const blank = { customer_type:"individual", first_name:"", last_name:"", company_name:"", email:"", phone:"", alternate_phone:"", preferred_contact_method:"phone", street_address:"", city:"", state:"", postal_code:"", notes:"" };
const displayName = value => value.customer_type === "individual" ? [value.first_name,value.last_name].filter(Boolean).join(" ") : (value.company_name || [value.first_name,value.last_name].filter(Boolean).join(" "));

export default function CustomerHub({ supabase, org, user, role, initialCustomerId = "" }) {
  const [customers,setCustomers] = useState([]);
  const [selected,setSelected] = useState(null);
  const [events,setEvents] = useState([]);
  const [related,setRelated] = useState({vehicles:[],repairs:[],estimates:[],rentals:[],tows:[]});
  const [form,setForm] = useState(blank);
  const [showForm,setShowForm] = useState(false);
  const [note,setNote] = useState("");
  const [search,setSearch] = useState("");
  const [loading,setLoading] = useState(true);
  const [saving,setSaving] = useState(false);
  const [error,setError] = useState("");
  const [notice,setNotice] = useState("");
  const [portalUserId,setPortalUserId] = useState("");
  const [portalAccess,setPortalAccess] = useState([]);
  const [portalRequests,setPortalRequests] = useState([]);
  const [repairUpdates,setRepairUpdates] = useState([]);
  const [progressDrafts,setProgressDrafts] = useState({});
  const [progressBusy,setProgressBusy] = useState(false);
  const [shareLinkBusy,setShareLinkBusy] = useState(false);
  const [progressShareLinks,setProgressShareLinks] = useState({});
  const [portalBusy,setPortalBusy] = useState(false);

  const loadCustomers = useCallback(async () => {
    if (!org?.id) return;
    setLoading(true); setError("");
    const {data,error} = await supabase.from("customers").select("*").eq("organization_id",org.id).order("updated_at",{ascending:false});
    if (error) setError(error.message);
    else {
      setCustomers(data || []);
      if (selected) {
        const fresh = (data || []).find(x => x.id === selected.id);
        if (fresh) setSelected(fresh);
      }
    }
    setLoading(false);
  },[org?.id,selected?.id,supabase]);

  const loadProfile = useCallback(async customer => {
    if (!customer) { setEvents([]); setRelated({vehicles:[],repairs:[],estimates:[],rentals:[],tows:[]}); setRepairUpdates([]); return; }
    setSelected(customer);
    const [eventRows,vehicles,repairs,estimates,rentals,tows,portalRows,requestRows,progressRows] = await Promise.all([
      supabase.from("activity_events").select("*").eq("organization_id",org.id).eq("customer_id",customer.id).order("created_at",{ascending:false}).limit(50),
      supabase.from("vehicles").select("id,year,make,model,vin,status").eq("organization_id",org.id).eq("customer_id",customer.id),
      supabase.from("repair_orders").select("id,repair_order_number,status,complaint,created_at").eq("organization_id",org.id).eq("customer_id",customer.id),
      supabase.from("repair_estimates").select("id,estimate_number,status,grand_total,created_at").eq("organization_id",org.id).eq("customer_id",customer.id),
      supabase.from("rental_contracts").select("id,status,start_at,due_at,daily_rate").eq("organization_id",org.id).eq("customer_id",customer.id),
      supabase.from("tow_jobs").select("id,job_number,job_status,pickup_address,created_at").eq("organization_id",org.id).eq("customer_id",customer.id),
      supabase.from("customer_portal_access").select("id,user_id,is_active,granted_at").eq("organization_id",org.id).eq("customer_id",customer.id).order("created_at",{ascending:false}),
      supabase.from("customer_portal_actions").select("*").eq("organization_id",org.id).eq("customer_id",customer.id).order("created_at",{ascending:false}),
      supabase.from("customer_repair_updates").select("id,repair_order_id,stage,message,created_at").eq("organization_id",org.id).eq("customer_id",customer.id).order("created_at",{ascending:false})
    ]);
    const failure=[eventRows,vehicles,repairs,estimates,rentals,tows,portalRows,requestRows,progressRows].find(x=>x.error);
    if (failure) { setError(failure.error.message); return; }
    setEvents(eventRows.data || []);
    setRelated({vehicles:vehicles.data||[],repairs:repairs.data||[],estimates:estimates.data||[],rentals:rentals.data||[],tows:tows.data||[]});
    setPortalAccess(portalRows.data||[]);
    setPortalRequests(requestRows.data||[]);
    setRepairUpdates(progressRows.data||[]);
  },[org?.id,supabase]);

  useEffect(()=>{ loadCustomers(); },[loadCustomers]);

  useEffect(()=>{ if(!initialCustomerId || !customers.length) return; const match=customers.find(c=>c.id===initialCustomerId); if(match && selected?.id!==match.id) loadProfile(match); },[initialCustomerId,customers,selected?.id,loadProfile]);

  const saveCustomer = async e => {
    e.preventDefault();
    const name = displayName(form).trim();
    if (!name) { setError("Enter a customer name or business name."); return; }
    setSaving(true); setError(""); setNotice("");
    const payload = {...form,display_name:name,organization_id:org.id,created_by:user.id};
    Object.keys(payload).forEach(k=>{ if (payload[k] === "") payload[k] = null; });
    const {data,error} = await supabase.from("customers").insert(payload).select("*").single();
    if (error) setError(error.message);
    else {
      setShowForm(false); setForm(blank); setNotice("Customer profile created.");
      await loadCustomers(); await loadProfile(data);
    }
    setSaving(false);
  };

  const grantPortalAccess = async e => {
    e.preventDefault();
    if (!selected || !["owner","admin"].includes(role)) return;
    const clean=portalUserId.trim();
    if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(clean)) { setError("Enter the customer's Supabase account UUID from their Customer Portal."); return; }
    setPortalBusy(true); setError(""); setNotice("");
    const {error}=await supabase.from("customer_portal_access").insert({organization_id:org.id,customer_id:selected.id,user_id:clean,granted_by:user.id});
    if(error) setError(error.message);
    else { setPortalUserId(""); setNotice("Customer portal access granted."); await loadProfile(selected); }
    setPortalBusy(false);
  };
  const updatePortalRequest = async (row,status) => {
    if (!["owner","admin"].includes(role)) return;
    setPortalBusy(true); setError(""); setNotice("");
    const response=status==="reviewing"?"The business is reviewing your request.":status==="declined"?"The business could not accept this request.":status==="accepted"?"The business confirmed your estimate approval.":"The business marked this request as handled.";
    const {error}=await supabase.from("customer_portal_actions").update({status,business_response:response,responded_by:user.id,responded_at:new Date().toISOString()}).eq("id",row.id).eq("organization_id",org.id);
    if(error) setError(error.message);
    else { setNotice("Customer request updated."); await loadProfile(selected); }
    setPortalBusy(false);
  };

  const sendRepairProgress = async repair => {
    if (!selected || !["owner","admin"].includes(role)) return;
    const draft=progressDrafts[repair.id]||{stage:"diagnosis",message:""};
    if (!draft.message.trim()) { setError("Enter a short customer-facing repair update."); return; }
    setProgressBusy(true); setError(""); setNotice("");
    const {error}=await supabase.from("customer_repair_updates").insert({
      organization_id:org.id,customer_id:selected.id,repair_order_id:repair.id,
      stage:draft.stage,message:draft.message.trim(),created_by:user.id
    });
    if(error) setError(error.message);
    else { setProgressDrafts(v=>({...v,[repair.id]:{stage:"diagnosis",message:""}})); setNotice("Repair update published to the customer's portal. No email or text message was sent."); await loadProfile(selected); }
    setProgressBusy(false);
  };

  const createProgressShareLink = async repair => {
    if (!selected || !["owner","admin"].includes(role)) return;
    setShareLinkBusy(true); setError(""); setNotice("");
    try {
      const {data,error}=await supabase.functions.invoke("customer-progress-share",{body:{
        action:"create",organization_id:org.id,customer_id:selected.id,repair_order_id:repair.id
      }});
      if(error) throw error;
      if(data?.error) throw new Error(data.error);
      if(!data?.url||!data?.linkId) throw new Error("The progress link was not returned.");
      setProgressShareLinks(current=>({...current,[repair.id]:data}));
      setNotice("Secure customer progress link created. It expires in 30 days; copy it and share it with the verified customer.");
    } catch(e) { setError(e.message||"Could not create a customer progress link."); }
    finally { setShareLinkBusy(false); }
  };
  const revokeProgressShareLink = async repair => {
    const link=progressShareLinks[repair.id];
    if(!link?.linkId) return;
    setShareLinkBusy(true); setError(""); setNotice("");
    try {
      const {data,error}=await supabase.functions.invoke("customer-progress-share",{body:{action:"revoke",organization_id:org.id,link_id:link.linkId}});
      if(error) throw error;
      if(data?.error) throw new Error(data.error);
      setProgressShareLinks(current=>{const next={...current};delete next[repair.id];return next;});
      setNotice("Customer progress link revoked.");
    } catch(e) { setError(e.message||"Could not revoke the progress link."); }
    finally { setShareLinkBusy(false); }
  };
  const togglePortalAccess = async row => {
    if (!["owner","admin"].includes(role)) return;
    setPortalBusy(true); setError(""); setNotice("");
    const {error}=await supabase.from("customer_portal_access").update({is_active:!row.is_active}).eq("id",row.id).eq("organization_id",org.id);
    if(error) setError(error.message);
    else { setNotice(row.is_active?"Customer portal access disabled.":"Customer portal access restored."); await loadProfile(selected); }
    setPortalBusy(false);
  };

  const addNote = async e => {
    e.preventDefault();
    if (!selected || !note.trim()) return;
    setSaving(true); setError(""); setNotice("");
    const {error} = await supabase.from("activity_events").insert({
      organization_id:org.id, customer_id:selected.id, event_type:"note_added",
      source_module:"crm", entity_type:"customer", entity_id:selected.id,
      summary:note.trim(), details:{note:note.trim()}, actor_user_id:user.id
    });
    if (error) setError(error.message);
    else { setNote(""); setNotice("Note added to the customer timeline."); await loadProfile(selected); }
    setSaving(false);
  };

  const filtered = customers.filter(c => [c.display_name,c.company_name,c.email,c.phone,c.alternate_phone].filter(Boolean).join(" ").toLowerCase().includes(search.toLowerCase()));
  const field = (title,key,type="text") => <label style={label}>{title}<input style={input} type={type} value={form[key]||""} onChange={e=>setForm(s=>({...s,[key]:e.target.value}))}/></label>;
  const stat = (title,value) => <div style={{...panel,flex:"1 1 110px",margin:0}}><div style={{color:"#aaa",fontSize:12}}>{title}</div><strong style={{display:"block",fontSize:25,color:gold,marginTop:6}}>{value}</strong></div>;
  const rows = (title,items,render) => <section style={panel}><h3 style={{color:gold,marginTop:0}}>{title}</h3>{items.length ? items.map((item,i)=><div key={item.id||i} style={{padding:"9px 0",borderTop:"1px solid #403316"}}>{render(item)}</div>) : <p style={{color:"#888",marginBottom:0}}>No linked records yet.</p>}</section>;

  return <section style={{color:"#fff"}}>
    <h1 style={{color:gold,marginBottom:4}}>Customer Hub</h1>
    <p style={{color:"#aaa",marginTop:0}}>One customer profile connecting sales, vehicles, service, collision, rentals and towing.</p>
    <div style={{display:"flex",gap:10,flexWrap:"wrap",margin:"16px 0"}}>
      {stat("Customers",customers.length)}
      {stat("Vehicles",related.vehicles.length)}
      {stat("Repair orders",related.repairs.length)}
      {stat("Rentals",related.rentals.length)}
    </div>
    {error && <p style={{color:"#ff8888"}}>{error}</p>}
    {notice && <p style={{color:"#b8e5bd"}}>{notice}</p>}
    <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(260px,1fr))",gap:14,alignItems:"start"}}>
      <section style={panel}>
        <div style={{display:"flex",justifyContent:"space-between",alignItems:"center",gap:8}}>
          <h3 style={{color:gold,margin:"0 0 12px"}}>Customer directory</h3>
          <button style={button} onClick={()=>{setForm(blank);setShowForm(v=>!v);}}>+ Add customer</button>
        </div>
        <input style={input} value={search} onChange={e=>setSearch(e.target.value)} placeholder="Search name, phone or email"/>
        {loading ? <p style={{color:"#aaa"}}>Loading customers…</p> : filtered.length ? filtered.map(c=><button key={c.id} onClick={()=>loadProfile(c)} style={{display:"block",width:"100%",textAlign:"left",padding:12,marginTop:8,borderRadius:8,border:selected?.id===c.id?"1px solid #d4af37":"1px solid #403316",background:selected?.id===c.id?"#28200d":"#0c0c0c",color:"#fff",cursor:"pointer"}}><strong>{c.display_name}</strong><div style={{fontSize:12,color:"#aaa",marginTop:4}}>{c.phone||c.email||"No contact information"} · {c.status}</div></button>) : <p style={{color:"#888"}}>No customers found. Add your first customer.</p>}
      </section>
      <div>
        {showForm && <form onSubmit={saveCustomer} style={panel}>
          <h3 style={{color:gold,marginTop:0}}>New customer</h3>
          <label style={label}>Customer type<select style={input} value={form.customer_type} onChange={e=>setForm(s=>({...s,customer_type:e.target.value}))}><option value="individual">Individual</option><option value="business">Business</option><option value="fleet">Fleet</option><option value="insurance">Insurance company</option><option value="other">Other</option></select></label>
          <div style={{display:"grid",gridTemplateColumns:"1fr 1fr",gap:9,marginTop:10}}>{field("First name","first_name")}{field("Last name","last_name")}</div>
          {field("Company name","company_name")}
          <div style={{display:"grid",gridTemplateColumns:"1fr 1fr",gap:9,marginTop:10}}>{field("Phone","phone","tel")}{field("Email","email","email")}</div>
          {field("Alternate phone","alternate_phone","tel")}
          <label style={label}>Preferred contact<select style={input} value={form.preferred_contact_method} onChange={e=>setForm(s=>({...s,preferred_contact_method:e.target.value}))}><option value="phone">Phone</option><option value="sms">Text</option><option value="email">Email</option><option value="none">No contact</option></select></label>
          <div style={{display:"grid",gridTemplateColumns:"1fr 1fr",gap:9,marginTop:10}}>{field("City","city")}{field("State","state")}</div>
          {field("Street address","street_address")}{field("ZIP code","postal_code")}
          <label style={label}>Notes<textarea style={{...input,minHeight:72}} value={form.notes||""} onChange={e=>setForm(s=>({...s,notes:e.target.value}))}/></label>
          <button style={{...button,marginTop:12}} disabled={saving}>{saving?"Saving…":"Save customer"}</button>
        </form>}
        {selected ? <>
          <section style={panel}>
            <div style={{display:"flex",justifyContent:"space-between",gap:8,flexWrap:"wrap"}}>
              <div><h2 style={{color:gold,margin:"0 0 5px"}}>{selected.display_name}</h2><div style={{color:"#aaa",fontSize:13}}>{selected.customer_type} · {selected.status}</div></div>
              <div style={{color:"#aaa",fontSize:13}}>{selected.phone||"No phone"}<br/>{selected.email||"No email"}</div>
            </div>
            <p style={{color:"#bbb"}}>{[selected.street_address,selected.city,selected.state,selected.postal_code].filter(Boolean).join(", ")||"No address saved"}</p>
            {selected.notes && <p style={{color:"#aaa"}}>{selected.notes}</p>}
          </section>
          <section style={panel}>
            <h3 style={{color:gold,marginTop:0}}>Customer Portal access</h3>
            <p style={{color:"#aaa",fontSize:12}}>The customer signs in with an email link, copies their account UUID from the portal, and shares it with your staff. Only link an account after verifying the customer’s identity.</p>
            {["owner","admin"].includes(role) && <form onSubmit={grantPortalAccess} style={{display:"flex",gap:8,flexWrap:"wrap"}}>
              <input style={{...input,flex:"1 1 260px"}} value={portalUserId} onChange={e=>setPortalUserId(e.target.value)} placeholder="Customer account UUID" required/>
              <button style={button} disabled={portalBusy}>Grant access</button>
            </form>}
            {portalAccess.length?portalAccess.map(row=><div key={row.id} style={{display:"flex",justifyContent:"space-between",alignItems:"center",gap:8,borderTop:"1px solid #403316",padding:"9px 0",marginTop:8}}><span style={{fontSize:12,wordBreak:"break-all"}}>{row.user_id} · {row.is_active?"Active":"Disabled"}</span>{["owner","admin"].includes(role)&&<button style={{...button,background:row.is_active?"#432323":"#2b2719",color:row.is_active?"#fff":gold}} disabled={portalBusy} onClick={()=>togglePortalAccess(row)}>{row.is_active?"Disable":"Restore"}</button>}</div>):<p style={{color:"#888",fontSize:12}}>No portal accounts linked yet.</p>}
          </section>
          {["owner","admin"].includes(role) && <section style={panel}>
            <h3 style={{color:gold,marginTop:0}}>Customer Portal requests</h3>
            {portalRequests.length?portalRequests.map(row=><div key={row.id} style={{borderTop:"1px solid #403316",padding:"10px 0"}}>
              <strong>{row.action_type.replaceAll("_"," ")} · {row.status}</strong>
              <p style={{color:"#aaa",fontSize:12}}>{row.message||"No message"} · {new Date(row.created_at).toLocaleString()}</p>
              {row.preferred_at&&<p style={{color:"#aaa",fontSize:12}}>Preferred time requested: {new Date(row.preferred_at).toLocaleString()} (not booked)</p>}
              {row.status!=="completed"&&row.status!=="declined"&&row.status!=="accepted"&&<div style={{display:"flex",gap:7,flexWrap:"wrap"}}>
                <button style={button} disabled={portalBusy} onClick={()=>updatePortalRequest(row,"reviewing")}>Mark reviewing</button>
                {row.action_type==="estimate_approval"&&<button style={button} disabled={portalBusy} onClick={()=>updatePortalRequest(row,"accepted")}>Accept estimate approval</button>}<button style={{...button,background:"#292313",color:gold}} disabled={portalBusy} onClick={()=>updatePortalRequest(row,"completed")}>Mark handled</button>
                <button style={{...button,background:"#432323",color:"#fff"}} disabled={portalBusy} onClick={()=>updatePortalRequest(row,"declined")}>Decline</button>
              </div>}
              {row.signature_name&&<div style={{background:"#101010",border:"1px solid #57451d",borderRadius:8,padding:10,marginTop:8,color:"#e7d7a5",fontSize:12}}><strong>Customer electronic acknowledgment</strong><div>Name: {row.signature_name}</div><div>Captured: {row.signature_captured_at?new Date(row.signature_captured_at).toLocaleString():"Timestamp unavailable"}</div><div>Method: Typed-name acknowledgment</div></div>}{row.business_response&&<p style={{color:"#b8e5bd",fontSize:12}}>{row.business_response}</p>}
            </div>):<p style={{color:"#888",fontSize:12}}>No customer portal requests yet.</p>}
          </section>}
          {rows("Linked vehicles",related.vehicles,v=><><strong>{[v.year,v.make,v.model].filter(Boolean).join(" ")}</strong><div style={{color:"#aaa",fontSize:12}}>{v.vin} · {v.status}</div></>)}
          {rows("Repair orders",related.repairs,v=><>
            <strong>RO {v.repair_order_number||"—"}</strong><div style={{color:"#aaa",fontSize:12}}>{v.complaint||"No complaint"} · {v.status}</div>
            {repairUpdates.filter(u=>u.repair_order_id===v.id).map(u=><div key={u.id} style={{borderLeft:"2px solid #80652a",padding:"6px 9px",marginTop:7,background:"#101010"}}><strong style={{color:gold,fontSize:12}}>{u.stage.replaceAll("_"," ")}</strong><div style={{fontSize:12,color:"#ddd"}}>{u.message}</div><div style={{fontSize:11,color:"#888"}}>{new Date(u.created_at).toLocaleString()}</div></div>)}
            {["owner","admin"].includes(role)&&<div style={{display:"grid",gap:8,marginTop:10}}>
              <div style={{display:"flex",gap:8,flexWrap:"wrap"}}>
                <button type="button" style={{...button,background:"#2b220f",color:"#f0d477",border:"1px solid #715923"}} disabled={shareLinkBusy} onClick={()=>createProgressShareLink(v)}>{shareLinkBusy?"Working…":"Create secure customer progress link"}</button>
                {progressShareLinks[v.id]?.url&&<button type="button" style={{...button,background:"#202020",color:"#f0d477",border:"1px solid #715923"}} onClick={()=>navigator.clipboard?.writeText(progressShareLinks[v.id].url).then(()=>setNotice("Progress link copied."),()=>setError("Could not copy automatically. Select and copy the link below."))}>Copy link</button>}
                {progressShareLinks[v.id]?.linkId&&<button type="button" style={{...button,background:"#432323",color:"#fff"}} disabled={shareLinkBusy} onClick={()=>revokeProgressShareLink(v)}>Revoke link</button>}
              </div>
              {progressShareLinks[v.id]?.url&&<div style={{padding:9,background:"#0c0c0c",border:"1px solid #403316",borderRadius:8,overflowWrap:"anywhere",fontSize:12}}>
                <div style={{color:"#aaa",marginBottom:5}}>Share only with the verified customer · Expires {new Date(progressShareLinks[v.id].expiresAt).toLocaleDateString()}</div>
                <a href={progressShareLinks[v.id].url} target="_blank" rel="noreferrer" style={{color:"#f0d477"}}>{progressShareLinks[v.id].url}</a>
              </div>}
            </div>}
            {["owner","admin"].includes(role)&&<div style={{display:"grid",gridTemplateColumns:"minmax(140px,1fr) minmax(180px,2fr) auto",gap:7,marginTop:9}}>
              <select style={input} value={(progressDrafts[v.id]||{}).stage||"diagnosis"} onChange={e=>setProgressDrafts(d=>({...d,[v.id]:{stage:e.target.value,message:d[v.id]?.message||""}}))}>{[["checked_in","Checked in"],["diagnosis","Diagnosis"],["estimate_pending","Estimate pending"],["waiting_customer_approval","Waiting for your approval"],["waiting_insurance_approval","Waiting for insurer approval"],["waiting_for_parts","Waiting for parts"],["repairs_in_progress","Repairs in progress"],["quality_check","Quality check"],["ready_for_pickup","Ready for pickup"],["completed","Completed"],["on_hold","On hold"]].map(([value,title])=><option key={value} value={value}>{title}</option>)}</select>
              <input style={input} value={(progressDrafts[v.id]||{}).message||""} onChange={e=>setProgressDrafts(d=>({...d,[v.id]:{stage:d[v.id]?.stage||"diagnosis",message:e.target.value}}))} placeholder="Message the customer"/>
              <button style={button} disabled={progressBusy||!(progressDrafts[v.id]?.message||"").trim()} onClick={()=>sendRepairProgress(v)}>Publish update</button>
            </div>}
          </>)}
          {rows("Estimates",related.estimates,v=><><strong>Estimate {v.estimate_number||"—"}</strong><div style={{color:"#aaa",fontSize:12}}>{Number(v.grand_total||0).toLocaleString("en-US",{style:"currency",currency:"USD"})} · {v.status}</div></>)}
          {rows("Rental contracts",related.rentals,v=><><strong>{v.status}</strong><div style={{color:"#aaa",fontSize:12}}>{new Date(v.start_at).toLocaleDateString()} – {new Date(v.due_at).toLocaleDateString()}</div></>)}
          {rows("Tow jobs",related.tows,v=><><strong>Job {v.job_number||"—"}</strong><div style={{color:"#aaa",fontSize:12}}>{v.pickup_address||"Pickup not recorded"} · {v.job_status}</div></>)}
          <section style={panel}>
            <h3 style={{color:gold,marginTop:0}}>Customer activity timeline</h3>
            <form onSubmit={addNote} style={{display:"flex",gap:8,flexWrap:"wrap"}}>
              <input style={{...input,flex:"1 1 180px"}} value={note} onChange={e=>setNote(e.target.value)} placeholder="Add a note or customer interaction…"/>
              <button style={button} disabled={saving||!note.trim()}>Add note</button>
            </form>
            {events.length ? events.map(event=><div key={event.id} style={{borderTop:"1px solid #403316",padding:"10px 0",marginTop:10}}><strong>{event.summary}</strong><div style={{color:"#888",fontSize:12,marginTop:4}}>{event.source_module} · {new Date(event.created_at).toLocaleString()}</div></div>) : <p style={{color:"#888"}}>No activity recorded yet.</p>}
          </section>
        </> : <section style={panel}><h3 style={{color:gold}}>Customer 360°</h3><p style={{color:"#aaa"}}>Select a customer to see their connected vehicles, repairs, estimates, rentals, tow jobs and activity history.</p></section>}
      </div>
    </div>
  </section>;
}
