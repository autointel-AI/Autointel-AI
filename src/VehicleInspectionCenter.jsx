import React,{useCallback,useEffect,useMemo,useState} from "react";

const gold="#d4af37",panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:15,marginBottom:13},input={width:"100%",boxSizing:"border-box",padding:10,background:"#090909",border:"1px solid #65501f",borderRadius:8,color:"#fff"},btn={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:8,padding:"10px 14px",fontWeight:800,cursor:"pointer"},muted={color:"#aaa",fontSize:13},vehicleTitle=v=>[v.year,v.make,v.model,v.trim].filter(Boolean).join(" ")||"Vehicle",date=v=>v?new Date(v+"T12:00:00").toLocaleDateString():"—";
const localToday=()=>{const d=new Date();return d.getFullYear()+"-"+String(d.getMonth()+1).padStart(2,"0")+"-"+String(d.getDate()).padStart(2,"0");};
const items=[["exterior","Exterior panels & paint"],["glass_lights","Glass, mirrors & lights"],["tires_wheels","Tires, wheels & brakes"],["interior","Interior & upholstery"],["dashboard","Dashboard & warning lights"],["engine_bay","Engine bay & fluids"],["undercarriage","Undercarriage & frame"],["mechanical","Mechanical / road test"],["keys_accessories","Keys & accessories"]];
const blankChecklist=()=>Object.fromEntries(items.map(([k])=>[k,{condition:"not_checked",notes:""}]));
const conditions=[["not_checked","Not checked"],["good","Good"],["attention","Needs attention"],["damage","Damage found"],["not_applicable","N/A"]];
const categories=[["front","Front"],["rear","Rear"],["driver_side","Driver side"],["passenger_side","Passenger side"],["interior","Interior"],["odometer","Odometer"],["damage","Damage close-up"],["documents","Documents"],["other","Other"]];
export default function VehicleInspectionCenter({supabase,org,user,role,onNavigate}){
 const [vehicles,setVehicles]=useState([]),[selectedVehicleId,setSelectedVehicleId]=useState(""),[search,setSearch]=useState("");
 const [inspections,setInspections]=useState([]),[selectedInspectionId,setSelectedInspectionId]=useState("");
 const [photos,setPhotos]=useState([]),[form,setForm]=useState({inspection_type:"intake",inspection_date:localToday(),odometer:"",overall_condition:"unknown",damage_summary:"",notes:"",checklist:blankChecklist()});
 const [photoCategory,setPhotoCategory]=useState("damage"),[photoCaption,setPhotoCaption]=useState(""),[uploading,setUploading]=useState(false),[saving,setSaving]=useState(false),[loading,setLoading]=useState(true),[detailLoading,setDetailLoading]=useState(false),[error,setError]=useState(""),[notice,setNotice]=useState("");
 const selectedVehicle=vehicles.find(v=>v.id===selectedVehicleId)||null,selectedInspection=inspections.find(x=>x.id===selectedInspectionId)||null;
 const canEdit=!!selectedInspection&&selectedInspection.status==="draft";
 const filteredVehicles=useMemo(()=>{const q=search.trim().toLowerCase();return q?vehicles.filter(v=>[v.vin,v.year,v.make,v.model,v.trim,v.stock_number].filter(Boolean).join(" ").toLowerCase().includes(q)):vehicles;},[vehicles,search]);
 const loadVehicles=useCallback(async()=>{
  if(!org?.id){setLoading(false);return;}setLoading(true);setError("");
  try{const {data,error}=await supabase.from("vehicles").select("id,vin,year,make,model,trim,mileage,stock_number,status").eq("organization_id",org.id).order("updated_at",{ascending:false});if(error)throw error;setVehicles(data||[]);setSelectedVehicleId(old=>(data||[]).some(v=>v.id===old)?old:(data||[])[0]?.id||"");}
  catch(e){setError(e.message||"Could not load vehicles.");}finally{setLoading(false);}
 },[org?.id,supabase]);
 useEffect(()=>{loadVehicles();},[loadVehicles]);
 const loadInspections=useCallback(async vehicle=>{
  if(!vehicle||!org?.id)return;setDetailLoading(true);setError("");
  try{const {data,error}=await supabase.from("vehicle_inspections").select("*").eq("organization_id",org.id).eq("vehicle_id",vehicle.id).order("inspection_date",{ascending:false}).order("created_at",{ascending:false});if(error)throw error;setInspections(data||[]);setSelectedInspectionId(old=>(data||[]).some(x=>x.id===old)?old:(data||[])[0]?.id||"");}
  catch(e){setError(e.message||"Could not load inspection history.");}finally{setDetailLoading(false);}
 },[org?.id,supabase]);
 useEffect(()=>{if(selectedVehicle){loadInspections(selectedVehicle);setSelectedInspectionId("");setPhotos([]);setForm({inspection_type:"intake",inspection_date:localToday(),odometer:String(selectedVehicle.mileage??""),overall_condition:"unknown",damage_summary:"",notes:"",checklist:blankChecklist()});}else{setInspections([]);setSelectedInspectionId("");setPhotos([]);}},[selectedVehicleId,selectedVehicle?.id,loadInspections]);
 const loadPhotos=useCallback(async inspection=>{
  if(!inspection||!org?.id)return;setPhotos([]);
  try{const {data,error}=await supabase.from("vehicle_inspection_photos").select("*").eq("organization_id",org.id).eq("inspection_id",inspection.id).order("created_at",{ascending:false});if(error)throw error;
   const hydrated=await Promise.all((data||[]).map(async p=>{const {data:signed,error:signedError}=await supabase.storage.from("vehicle-inspection-media").createSignedUrl(p.storage_path,3600);return {...p,signedUrl:signedError?null:signed?.signedUrl};}));setPhotos(hydrated);
  }catch(e){setError(e.message||"Could not load inspection photos.");}
 },[org?.id,supabase]);
 useEffect(()=>{if(selectedInspection){setForm({inspection_type:selectedInspection.inspection_type,inspection_date:selectedInspection.inspection_date,odometer:selectedInspection.odometer??"",overall_condition:selectedInspection.overall_condition,damage_summary:selectedInspection.damage_summary||"",notes:selectedInspection.notes||"",checklist:selectedInspection.checklist||blankChecklist()});loadPhotos(selectedInspection);}else{setPhotos([]);}},[selectedInspectionId,selectedInspection?.id,loadPhotos]);
 const updateChecklist=(key,field,value)=>setForm(f=>({...f,checklist:{...f.checklist,[key]:{...(f.checklist[key]||{}),[field]:value}}}));
 const saveInspection=async e=>{
  e.preventDefault();if(!selectedVehicle)return;setSaving(true);setError("");setNotice("");
  try{const payload={organization_id:org.id,vehicle_id:selectedVehicle.id,inspection_type:form.inspection_type,inspection_date:form.inspection_date,odometer:form.odometer===""?null:Number(form.odometer),overall_condition:form.overall_condition,damage_summary:form.damage_summary.trim()||null,notes:form.notes.trim()||null,checklist:form.checklist,updated_at:new Date().toISOString()};
   if(selectedInspection){if(!canEdit)throw new Error("Completed or cancelled inspections cannot be changed. Create a follow-up inspection.");const {organization_id,vehicle_id,...updatePayload}=payload;const {data,error}=await supabase.from("vehicle_inspections").update(updatePayload).eq("id",selectedInspection.id).eq("organization_id",org.id).select("*").single();if(error)throw error;setInspections(old=>old.map(x=>x.id===data.id?data:x));setNotice("Inspection draft updated.");}
   else{const {data,error}=await supabase.from("vehicle_inspections").insert({...payload,created_by:user.id}).select("*").single();if(error)throw error;setInspections(old=>[data,...old]);setSelectedInspectionId(data.id);setNotice("Inspection created. You can now attach photos and complete it.");}
  }catch(e){setError(e.message||"Could not save inspection.");}finally{setSaving(false);}
 };
 const createNew=()=>{setSelectedInspectionId("");setPhotos([]);setForm({inspection_type:"intake",inspection_date:localToday(),odometer:String(selectedVehicle?.mileage??""),overall_condition:"unknown",damage_summary:"",notes:"",checklist:blankChecklist()});setNotice("");setError("");};
 const uploadPhotos=async e=>{
  const files=Array.from(e.target.files||[]);e.target.value="";if(!files.length)return;
  if(!selectedInspection||!canEdit){setError("Save a draft inspection before adding photos.");return;}
  setUploading(true);setError("");setNotice("");let uploaded=0;
  try{
   for(const file of files){
    if(!["image/jpeg","image/png","image/webp","image/heic"].includes(file.type))throw new Error(file.name+": use a JPEG, PNG, WebP or HEIC image.");
    if(file.size>12*1024*1024)throw new Error(file.name+": image exceeds the 12 MB limit.");
    const ext=(file.name.split(".").pop()||"jpg").toLowerCase().replace(/[^a-z0-9]/g,"")||"jpg";
    const path=org.id+"/"+selectedVehicle.id+"/"+selectedInspection.id+"/"+crypto.randomUUID()+"."+ext;
    const {error:uploadError}=await supabase.storage.from("vehicle-inspection-media").upload(path,file,{contentType:file.type,cacheControl:"3600",upsert:false});if(uploadError)throw uploadError;
    const {data,error:rowError}=await supabase.from("vehicle_inspection_photos").insert({organization_id:org.id,vehicle_id:selectedVehicle.id,inspection_id:selectedInspection.id,storage_path:path,photo_category:photoCategory,caption:photoCaption.trim()||file.name,created_by:user.id}).select("*").single();
    if(rowError)throw new Error("Photo uploaded but its record could not be saved: "+rowError.message);
    const {data:signed}=await supabase.storage.from("vehicle-inspection-media").createSignedUrl(path,3600);setPhotos(old=>[{...data,signedUrl:signed?.signedUrl||null},...old]);uploaded++;
   }
   setNotice(uploaded+" photo(s) uploaded securely.");
  }catch(e){setError(e.message||"Photo upload failed. Try again.");}finally{setUploading(false);}
 };
 const completeInspection=async()=>{
  if(!selectedInspection||!canEdit)return;
  if(!window.confirm("Complete this inspection? Completed inspections are locked. Create a follow-up inspection for later changes."))return;
  setSaving(true);setError("");setNotice("");
  try{const {data,error}=await supabase.from("vehicle_inspections").update({status:"completed",completed_at:new Date().toISOString(),completed_by:user.id,updated_at:new Date().toISOString()}).eq("id",selectedInspection.id).eq("organization_id",org.id).select("*").single();if(error)throw error;setInspections(old=>old.map(x=>x.id===data.id?data:x));setNotice("Inspection completed and added to vehicle lifecycle history.");}
  catch(e){setError(e.message||"Could not complete inspection.");}finally{setSaving(false);}
 };
 if(!org?.id)return <section style={panel}><h2 style={{color:gold}}>Choose a business workspace</h2><p style={muted}>Vehicle inspections are available inside a business workspace.</p></section>;
 return <section style={{color:"#fff"}}>
  <div style={{display:"flex",justifyContent:"space-between",gap:12,flexWrap:"wrap",alignItems:"center"}}><div><h1 style={{color:gold,margin:"0 0 5px"}}>Vehicle Inspections & Damage Capture</h1><p style={{...muted,marginTop:0}}>Digital condition reports, damage notes and secure photo evidence for every vehicle.</p></div><button style={btn} onClick={()=>onNavigate?.("vehicle_intel")}>Vehicle Intelligence</button></div>
  <p style={{...muted,background:"#211b0c",border:"1px solid #57451d",borderRadius:8,padding:10}}>Photos are stored in a private organization-scoped bucket. Only signed-in members of the same business can view them. Use clear, well-lit photos and record existing damage before work begins.</p>
  {error&&<p style={{color:"#ff9999"}}>{error}</p>}{notice&&<p style={{color:"#b8e5bd"}}>{notice}</p>}
  <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(270px,1fr))",gap:13,alignItems:"start"}}>
   <section style={panel}><h3 style={{color:gold,marginTop:0}}>Vehicle inventory</h3><input style={input} value={search} onChange={e=>setSearch(e.target.value)} placeholder="Search VIN, stock number, make or model…"/>{loading?<p style={muted}>Loading…</p>:filteredVehicles.length?filteredVehicles.map(v=><button key={v.id} onClick={()=>setSelectedVehicleId(v.id)} style={{display:"block",width:"100%",textAlign:"left",padding:10,marginTop:8,borderRadius:8,border:selectedVehicleId===v.id?"1px solid #d4af37":"1px solid #403316",background:selectedVehicleId===v.id?"#28200d":"#0c0c0c",color:"#fff",cursor:"pointer"}}><strong>{vehicleTitle(v)}</strong><div style={muted}>{v.vin} · {v.stock_number||"No stock #"} · {v.status}</div><div style={muted}>{v.mileage??"Mileage unknown"} miles</div></button>):<p style={muted}>No vehicles found.</p>}
    {selectedVehicle&&<><h3 style={{color:gold,marginTop:20}}>Inspection history</h3><button style={{...btn,width:"100%"}} onClick={createNew}>+ New inspection</button>{detailLoading?<p style={muted}>Loading history…</p>:inspections.length?inspections.map(i=><button key={i.id} onClick={()=>setSelectedInspectionId(i.id)} style={{display:"block",width:"100%",textAlign:"left",padding:10,marginTop:8,borderRadius:8,border:selectedInspectionId===i.id?"1px solid #d4af37":"1px solid #403316",background:selectedInspectionId===i.id?"#28200d":"#0c0c0c",color:"#fff"}}><strong>{i.inspection_type.replaceAll("_"," ")} · {date(i.inspection_date)}</strong><div style={muted}>{i.overall_condition} · {i.status} · {i.odometer??"—"} mi</div></button>):<p style={muted}>No inspections recorded.</p>}</>}
   </section>
   <div>{selectedVehicle?<><section style={panel}><h2 style={{color:gold,margin:"0 0 5px"}}>{vehicleTitle(selectedVehicle)}</h2><div style={muted}>VIN {selectedVehicle.vin} · {selectedVehicle.stock_number||"No stock number"}</div></section>
    <form onSubmit={saveInspection}><section style={panel}><div style={{display:"flex",justifyContent:"space-between",gap:8,alignItems:"center",flexWrap:"wrap"}}><h3 style={{color:gold,margin:0}}>{selectedInspection?"Inspection details":"New inspection"}</h3>{selectedInspection&&<span style={muted}>{selectedInspection.status.toUpperCase()}</span>}</div><div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(145px,1fr))",gap:9,marginTop:12}}>
     <label style={muted}>Inspection type<select style={input} disabled={!canEdit&&!!selectedInspection} value={form.inspection_type} onChange={e=>setForm(f=>({...f,inspection_type:e.target.value}))}><option value="intake">Inventory intake</option><option value="pre_purchase">Pre-purchase / auction</option><option value="delivery">Customer delivery</option><option value="rental_return">Rental return</option><option value="service">Service inspection</option><option value="collision">Collision intake</option><option value="other">Other</option></select></label>
     <label style={muted}>Date<input type="date" required disabled={!canEdit&&!!selectedInspection} style={input} value={form.inspection_date} onChange={e=>setForm(f=>({...f,inspection_date:e.target.value}))}/></label>
     <label style={muted}>Odometer<input type="number" min="0" disabled={!canEdit&&!!selectedInspection} style={input} value={form.odometer} onChange={e=>setForm(f=>({...f,odometer:e.target.value}))}/></label>
     <label style={muted}>Overall condition<select style={input} disabled={!canEdit&&!!selectedInspection} value={form.overall_condition} onChange={e=>setForm(f=>({...f,overall_condition:e.target.value}))}><option value="unknown">Not assessed</option><option value="excellent">Excellent</option><option value="good">Good</option><option value="fair">Fair</option><option value="poor">Poor</option><option value="unsafe">Unsafe</option></select></label>
    </div>
    <h4 style={{color:gold,marginBottom:7}}>Condition checklist</h4>{items.map(([key,label])=><div key={key} style={{borderTop:"1px solid #403316",padding:"9px 0",display:"grid",gridTemplateColumns:"minmax(130px,1fr) minmax(125px,0.8fr)",gap:8,alignItems:"center"}}><strong style={{fontSize:13}}>{label}</strong><select disabled={!canEdit&&!!selectedInspection} style={input} value={form.checklist?.[key]?.condition||"not_checked"} onChange={e=>updateChecklist(key,"condition",e.target.value)}>{conditions.map(([v,t])=><option value={v} key={v}>{t}</option>)}</select><input disabled={!canEdit&&!!selectedInspection} style={{...input,gridColumn:"1 / -1"}} value={form.checklist?.[key]?.notes||""} onChange={e=>updateChecklist(key,"notes",e.target.value)} placeholder="Notes / damage description…"/></div>)}
    <label style={{...muted,display:"block",marginTop:10}}>Damage summary<textarea disabled={!canEdit&&!!selectedInspection} style={{...input,minHeight:70}} value={form.damage_summary} onChange={e=>setForm(f=>({...f,damage_summary:e.target.value}))} placeholder="Describe visible damage, location, severity and any safety concerns…"/></label>
    <label style={{...muted,display:"block",marginTop:10}}>Additional notes<textarea disabled={!canEdit&&!!selectedInspection} style={{...input,minHeight:60}} value={form.notes} onChange={e=>setForm(f=>({...f,notes:e.target.value}))}/></label>
    {(!selectedInspection||canEdit)&&<button disabled={saving} style={{...btn,marginTop:12}}>{saving?"Saving…":selectedInspection?"Save inspection draft":"Create inspection"}</button>}
    </section></form>
    {selectedInspection&&<><section style={panel}><h3 style={{color:gold,marginTop:0}}>Photo evidence</h3>{canEdit?<><div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(145px,1fr))",gap:9}}><label style={muted}>Photo category<select style={input} value={photoCategory} onChange={e=>setPhotoCategory(e.target.value)}>{categories.map(([v,t])=><option key={v} value={v}>{t}</option>)}</select></label><label style={muted}>Caption<input style={input} value={photoCaption} onChange={e=>setPhotoCaption(e.target.value)} placeholder="Optional caption"/></label></div><label style={{...btn,display:"inline-block",marginTop:10,cursor:uploading?"wait":"pointer",opacity:uploading?0.6:1}}>{uploading?"Uploading photos…":"Add photos"}<input type="file" accept="image/jpeg,image/png,image/webp,image/heic" multiple disabled={uploading} onChange={uploadPhotos} style={{display:"none"}}/></label><p style={muted}>JPEG, PNG, WebP or HEIC · 12 MB maximum per photo.</p></>:<p style={muted}>This inspection is locked. Create a follow-up inspection to add more evidence.</p>}
     {photos.length?<div style={{display:"grid",gridTemplateColumns:"repeat(auto-fill,minmax(125px,1fr))",gap:9,marginTop:12}}>{photos.map(p=><div key={p.id} style={{background:"#0b0b0b",borderRadius:8,overflow:"hidden",border:"1px solid #403316"}}>{p.signedUrl?<img src={p.signedUrl} alt={p.caption||p.photo_category} style={{width:"100%",height:110,objectFit:"cover"}}/>:<div style={{height:110,display:"grid",placeItems:"center",color:"#aaa"}}>Photo unavailable</div>}<div style={{padding:7}}><strong style={{fontSize:12}}>{p.photo_category.replaceAll("_"," ")}</strong><div style={muted}>{p.caption||""}</div></div></div>)}</div>:<p style={muted}>No photos attached yet.</p>}
    </section><section style={panel}><h3 style={{color:gold,marginTop:0}}>Complete inspection</h3>{canEdit?<><p style={muted}>Completing locks the inspection and its checklist. Photos and findings remain linked to this vehicle's history. Create a follow-up inspection if more work is needed.</p><button type="button" disabled={saving||uploading} style={btn} onClick={completeInspection}>{saving?"Saving…":"Mark inspection completed"}</button></>:<p style={muted}>This inspection is {selectedInspection.status}. Completed inspections are preserved as historical records.</p>}</section></>}</>:<section style={panel}><p style={muted}>Select a vehicle to create or review an inspection.</p></section>}</div>
  </div>
 </section>;
}
