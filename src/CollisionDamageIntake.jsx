import React, { useEffect, useMemo, useState } from "react";

const gold="#d4af37";
const panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:16};
const field={width:"100%",boxSizing:"border-box",padding:11,background:"#090909",border:"1px solid #65501f",borderRadius:8,color:"#fff"};
const primary={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:8,padding:"11px 15px",fontWeight:800,cursor:"pointer"};
const secondary={background:"#211b0d",color:"#f0d477",border:"1px solid #765c20",borderRadius:8,padding:"10px 13px",fontWeight:700,cursor:"pointer"};
const money=n=>"$"+Number(n||0).toFixed(2);
const words=value=>String(value||"").toLowerCase().split(/[^a-z0-9]+/).filter(x=>x.length>2);
const vehicleComponents=[{label:"Front bumper",terms:["front bumper","bumper front"]},{label:"Hood",terms:["hood","bonnet"]},{label:"Left fender",terms:["left fender","driver fender","left front fender"]},{label:"Right fender",terms:["right fender","passenger fender","right front fender"]},{label:"Windshield",terms:["windshield","windscreen"]},{label:"Roof",terms:["roof"]},{label:"Left front door",terms:["left front door","driver door"]},{label:"Right front door",terms:["right front door","passenger door"]},{label:"Left rear door",terms:["left rear door"]},{label:"Right rear door",terms:["right rear door"]},{label:"Left quarter panel",terms:["left quarter","driver quarter"]},{label:"Right quarter panel",terms:["right quarter","passenger quarter"]},{label:"Trunk / liftgate",terms:["trunk","liftgate","tailgate"]},{label:"Rear bumper",terms:["rear bumper","bumper rear"]}];
const preparePhoto=async file=>{
 const heic=/heic|heif/i.test((file.type||"")+" "+file.name);
 const supported=["image/jpeg","image/png","image/webp"].includes(file.type);
 if(!heic&&supported&&file.size<=1.5*1024*1024)return file;
 const url=URL.createObjectURL(file);
 try{
  const image=new Image();
  await new Promise((resolve,reject)=>{image.onload=resolve;image.onerror=()=>reject(new Error(heic?"This phone could not convert its HEIC photo. Please save it as JPG and try again.":"This image could not be resized. Please choose a JPG, PNG or WebP photo."));image.src=url;});
  const scale=Math.min(1,1600/Math.max(image.naturalWidth,image.naturalHeight));
  const canvas=document.createElement("canvas");canvas.width=Math.max(1,Math.round(image.naturalWidth*scale));canvas.height=Math.max(1,Math.round(image.naturalHeight*scale));
  const context=canvas.getContext("2d");if(!context)throw new Error("Photo conversion is not supported by this browser.");
  context.drawImage(image,0,0,canvas.width,canvas.height);
  const blob=await new Promise(resolve=>canvas.toBlob(resolve,"image/jpeg",0.82));
  if(!blob)throw new Error("Could not convert the selected photo to JPG.");
  const name=(file.name||"damage-photo").replace(/\\.(heic|heif|png|webp|jpe?g)$/i,"")+".jpg";
  return new File([blob],name,{type:"image/jpeg",lastModified:file.lastModified});
 }finally{URL.revokeObjectURL(url);}
};

export default function CollisionDamageIntake({supabase,org,user,vehicles=[],customers=[],branches=[],partsInventory=[],supplierQuotes=[],laborRates={},role,onBuildEstimate=()=>{}}){
 const [details,setDetails]=useState({branch_id:"",customer_id:"",customer_name:"",customer_phone:"",vehicle_id:"",vin:"",vehicle_year:"",vehicle_make:"",vehicle_model:"",vehicle_trim:"",mileage:""});
 const [files,setFiles]=useState([]);
 const [photoLabels,setPhotoLabels]=useState([]);
 const [selectedPhotoView,setSelectedPhotoView]=useState("Front");
 const [photoConsent,setPhotoConsent]=useState(false);
 const [previews,setPreviews]=useState([]);
 const [caseRecord,setCaseRecord]=useState(null);
 const [assessment,setAssessment]=useState(null);
 const [selectedPartChoices,setSelectedPartChoices]=useState({});
 const [busy,setBusy]=useState(false);
 const [error,setError]=useState("");
 const [notice,setNotice]=useState("");
 const canCreate=["owner","admin","body_shop","technician"].includes(role);
 useEffect(()=>{
  const urls=files.map(file=>URL.createObjectURL(file));
  setPreviews(urls);
  return ()=>urls.forEach(url=>URL.revokeObjectURL(url));
 },[files]);
 const set=(key,value)=>setDetails(old=>({...old,[key]:value}));
 const chooseCustomer=id=>{
  const customer=customers.find(x=>x.id===id);
  setDetails(old=>({...old,customer_id:id,customer_name:customer?.display_name||old.customer_name,customer_phone:customer?.phone||old.customer_phone}));
 };
 const chooseVehicle=id=>{
  const vehicle=vehicles.find(x=>x.id===id);
  setDetails(old=>({...old,vehicle_id:id,branch_id:vehicle?.branch_id||old.branch_id,vin:vehicle?.vin||old.vin,vehicle_year:vehicle?.year||"",vehicle_make:vehicle?.make||"",vehicle_model:vehicle?.model||"",vehicle_trim:vehicle?.trim||"",mileage:vehicle?.mileage||""}));
 };
 const partMatches=useMemo(()=>{
  if(!assessment?.damage_areas)return [];
  return assessment.damage_areas.flatMap(area=>(area.parts_to_check||[]).map(candidate=>{
   const query=typeof candidate==="string"?candidate:candidate.description||"";
   const tokens=words(query);
   const matches=tokens.length?partsInventory.filter(item=>(details.branch_id?(!item.branch_id||item.branch_id===details.branch_id):!item.branch_id)).map(item=>{
    const hay=words([item.description,item.category,item.part_number,item.sku].join(" "));
    const score=tokens.filter(token=>hay.some(word=>word.includes(token)||token.includes(word))).length;
    return {item,score,matchReason:"description / category / part number"};
   }).filter(match=>match.item.is_active!==false&&match.score>=Math.min(2,tokens.length))
    .sort((a,b)=>b.score-a.score).slice(0,4).map(match=>match.item):[];
   const quoteMatches=tokens.length?supplierQuotes.map(quote=>{
    const linkedItem=partsInventory.find(item=>item.id===quote.inventory_item_id);
    const hay=words([linkedItem?.description,linkedItem?.part_number,quote.vendor_part_number,quote.notes].filter(Boolean).join(" "));
    const score=tokens.filter(token=>hay.some(word=>word.includes(token)||token.includes(word))).length;
    const effectiveBranch=quote.branch_id||linkedItem?.branch_id||null;
    return {...quote,linkedItem,score,effectiveBranch,fitmentStatus:"not_verified"};
   }).filter(quote=>(details.branch_id?(!quote.effectiveBranch||quote.effectiveBranch===details.branch_id):!quote.effectiveBranch)
      &&(!quote.expires_at||quote.expires_at>=new Date().toISOString().slice(0,10))
      &&quote.availability!=="unavailable"
      &&quote.score>=Math.min(2,tokens.length))
    .sort((a,b)=>b.score-a.score||Number(a.unit_price)-Number(b.unit_price)).slice(0,5):[];
   return {area:area.panel||area.area||"Vehicle",candidate:typeof candidate==="string"?{description:candidate}:candidate,matches,quoteMatches,fitmentStatus:"not_verified"};
  }));
 },[assessment,partsInventory,supplierQuotes,details.branch_id]);
 const costPreview=(()=>{
  const areas=assessment?.damage_areas||[];
  const body=areas.reduce((sum,area)=>sum+Number(area.body_labor_hours||0),0)*Number(laborRates.body??75);
  const paint=areas.reduce((sum,area)=>sum+Number(area.paint_labor_hours||0),0)*Number(laborRates.paint??75);
  const mechanical=areas.reduce((sum,area)=>sum+Number(area.mechanical_labor_hours||0),0)*Number(laborRates.mechanical??95);
  const parts=partMatches.reduce((sum,entry)=>sum+Number(entry.matches[0]?.unit_cost??entry.quoteMatches[0]?.unit_price??0)*Number(entry.candidate.quantity||1),0);
  const materials=Number(laborRates.materials||0);
  const unpriced=partMatches.filter(entry=>!entry.matches.length&&!entry.quoteMatches.length).length;
  const tax=(parts+materials)*(Number(laborRates.tax??10)/100);
  return {body,paint,mechanical,parts,materials,tax,total:body+paint+mechanical+parts+materials+tax,unpriced};
 })();
 const analyzeCase=async damageCase=>{
  const result=await supabase.functions.invoke("collision-damage-assessment",{body:{organizationId:org.id,damageCaseId:damageCase.id}});
  if(result.error){
   let detail="";
   try{detail=(await result.error.context?.json?.())?.error||"";}catch{}
   throw new Error(detail||result.error.message||"The AI assessment service could not be reached.");
  }
  if(result.data?.error)throw new Error(result.data.error);
  const next=result.data?.assessment;
  if(!next||!Array.isArray(next.damage_areas))throw new Error("The AI service returned an incomplete damage assessment.");
  setAssessment(next);
  setCaseRecord(old=>({...old,...damageCase,status:"analysed",ai_assessment:next}));
  setNotice("Photos saved securely. AI visual assessment completed. Review every suggested operation and price before presenting the estimate.");
 };
 const retryAssessment=async()=>{
  if(!caseRecord?.id)return;
  setBusy(true);setError("");setNotice("");
  try{await analyzeCase(caseRecord);}catch(e){setError(e.message||"Could not retry the AI damage assessment.");}
  finally{setBusy(false);}
 };
 const startAssessment=async()=>{
  setError("");setNotice("");setAssessment(null);
  if(!canCreate){setError("Your workspace role cannot create collision damage cases.");return;}
  if(!org?.id||!user?.id){setError("Sign in to a collision-enabled workspace first.");return;}
  if(!details.customer_name.trim()){setError("Enter the customer name before starting the damage intake.");return;}
  if(!files.length){setError("Take or upload clear vehicle photos.");return;}
  const requiredViews=["Front","Rear","Driver side","Passenger side","Damaged area"];
  const missingViews=requiredViews.filter(view=>!photoLabels.includes(view));
  if(missingViews.length){setError("Please add at least one photo for: "+missingViews.join(", ")+".");return;}
  if(!photoConsent){setError("Confirm you have permission to submit these vehicle photos for AI review.");return;}
  if(files.length>8){setError("Upload no more than 8 photos per damage case.");return;}
  const invalid=files.find(file=>!["image/jpeg","image/png","image/webp"].includes(file.type)||file.size>15*1024*1024);
  if(invalid){setError("Use JPG, PNG or WebP photos up to 15 MB each.");return;}
  setBusy(true);
  let createdCase=null;
  try{
   const insert=await supabase.from("collision_damage_cases").insert({
    organization_id:org.id,created_by:user.id,branch_id:details.branch_id||null,
    customer_id:details.customer_id||null,customer_name:details.customer_name.trim(),customer_phone:details.customer_phone||null,
    vehicle_id:details.vehicle_id||null,vin:details.vin.trim().toUpperCase()||null,
    vehicle_year:details.vehicle_year?Number(details.vehicle_year):null,vehicle_make:details.vehicle_make||null,
    vehicle_model:details.vehicle_model||null,vehicle_trim:details.vehicle_trim||null,
    mileage:details.mileage?Number(details.mileage):null,status:"intake"
   }).select("*").single();
   if(insert.error)throw insert.error;
   createdCase=insert.data;setCaseRecord(createdCase);
   for(let index=0;index<files.length;index++){
    const file=files[index];
    const ext=file.type==="image/png"?"png":file.type==="image/webp"?"webp":"jpg";
    const path=org.id+"/"+createdCase.id+"/"+crypto.randomUUID()+"."+ext;
    const uploaded=await supabase.storage.from("collision-damage").upload(path,file,{contentType:file.type,upsert:false});
    if(uploaded.error)throw uploaded.error;
    const saved=await supabase.from("collision_damage_photos").insert({
     organization_id:org.id,damage_case_id:createdCase.id,storage_path:path,
     original_filename:file.name||("damage-photo-"+(index+1)+"."+ext),content_type:file.type,size_bytes:file.size,
     view_label:photoLabels[index]||"Damaged area",created_by:user.id
    });
    if(saved.error)throw saved.error;
   }
   await supabase.from("collision_damage_cases").update({status:"photos_uploaded",updated_at:new Date().toISOString()}).eq("id",createdCase.id).eq("organization_id",org.id);
   await analyzeCase(createdCase);
  }catch(e){
   setError((e.message||"Could not complete damage intake.")+(createdCase?" Photos/case may already be saved. You can retry the assessment after checking the case.":""));
  }finally{setBusy(false);}
 };
 const buildEstimate=()=>{
  if(!caseRecord||!assessment)return;
  const reviewedPartMatches=partMatches.map((entry,index)=>({...entry,selectedChoice:selectedPartChoices[index]||null}));
  onBuildEstimate({damageCase:caseRecord,assessment,partMatches:reviewedPartMatches});
 };
 return <section style={{...panel,marginBottom:18}}>
  <div style={{display:"flex",justifyContent:"space-between",gap:12,alignItems:"center",flexWrap:"wrap"}}>
   <div><div style={{color:gold,fontSize:10,fontWeight:800,letterSpacing:1.4}}>AI-ASSISTED DAMAGE INTAKE</div><h2 style={{margin:"6px 0",fontSize:21}}>Photograph damage · Build a repair estimate</h2><p style={{margin:0,color:"#999",fontSize:12}}>Capture clear photos from several angles. AutoIntel will prepare a visual damage review and draft repair operations.</p></div>
   <span style={{border:"1px solid #57451d",borderRadius:30,padding:"6px 10px",fontSize:11,color:"#e8d184"}}>Private photo storage</span>
  </div>
  <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(190px,1fr))",gap:10,marginTop:15}}>
   <label style={{color:gold,fontSize:12}}>Branch<select style={field} value={details.branch_id} onChange={e=>set("branch_id",e.target.value)}><option value="">Workspace-wide</option>{branches.filter(b=>b.is_active).map(b=><option key={b.id} value={b.id}>{b.name}</option>)}</select></label>
   <label style={{color:gold,fontSize:12}}>Existing customer<select style={field} value={details.customer_id} onChange={e=>chooseCustomer(e.target.value)}><option value="">New / not linked</option>{customers.map(c=><option key={c.id} value={c.id}>{c.display_name}</option>)}</select></label>
   <label style={{color:gold,fontSize:12}}>Customer name *<input style={field} value={details.customer_name} onChange={e=>set("customer_name",e.target.value)} placeholder="Customer name"/></label>
   <label style={{color:gold,fontSize:12}}>Phone<input style={field} value={details.customer_phone} onChange={e=>set("customer_phone",e.target.value)} placeholder="Phone number"/></label>
   <label style={{color:gold,fontSize:12}}>Vehicle in inventory<select style={field} value={details.vehicle_id} onChange={e=>chooseVehicle(e.target.value)}><option value="">Enter vehicle details manually</option>{vehicles.map(v=><option key={v.id} value={v.id}>{[v.year,v.make,v.model].filter(Boolean).join(" ")} · {v.vin}</option>)}</select></label>
   <label style={{color:gold,fontSize:12}}>VIN<input style={field} value={details.vin} onChange={e=>set("vin",e.target.value.toUpperCase())} maxLength={17} placeholder="17-character VIN"/></label>
   <label style={{color:gold,fontSize:12}}>Year<input style={field} type="number" value={details.vehicle_year} onChange={e=>set("vehicle_year",e.target.value)} placeholder="Year"/></label>
   <label style={{color:gold,fontSize:12}}>Make<input style={field} value={details.vehicle_make} onChange={e=>set("vehicle_make",e.target.value)} placeholder="Make"/></label>
   <label style={{color:gold,fontSize:12}}>Model<input style={field} value={details.vehicle_model} onChange={e=>set("vehicle_model",e.target.value)} placeholder="Model"/></label>
   <label style={{color:gold,fontSize:12}}>Trim<input style={field} value={details.vehicle_trim} onChange={e=>set("vehicle_trim",e.target.value)} placeholder="Trim"/></label>
   <label style={{color:gold,fontSize:12}}>Mileage<input style={field} type="number" value={details.mileage} onChange={e=>set("mileage",e.target.value)} placeholder="Mileage"/></label>
  </div>
  <div style={{marginTop:15,padding:14,border:"1px dashed #806526",borderRadius:10,background:"#100e09"}}>
   <label style={{display:"block",color:gold,fontWeight:700,fontSize:13}}>Take or upload damage photos</label>
   <p style={{color:"#999",fontSize:11,margin:"5px 0 10px"}}>Required coverage: front, rear, driver side, passenger side, and at least one close-up of damage. Add up to 8 photos total. AutoIntel compresses large and iPhone HEIC photos before private upload.</p>
   <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(170px,1fr))",gap:9}}><label style={{color:gold,fontSize:12}}>Photo view<select style={field} value={selectedPhotoView} onChange={e=>setSelectedPhotoView(e.target.value)}>{["Front","Rear","Driver side","Passenger side","Damaged area"].map(view=><option key={view}>{view}</option>)}</select></label><label style={{color:gold,fontSize:12}}>Add photo(s)<input type="file" accept="image/*" capture="environment" multiple onChange={async e=>{setError("");try{const selected=Array.from(e.target.files||[]);const remaining=Math.max(0,8-files.length);const prepared=await Promise.all(selected.slice(0,remaining).map(preparePhoto));setFiles(old=>[...old,...prepared]);setPhotoLabels(old=>[...old,...prepared.map(()=>selectedPhotoView)]);if(selected.length>remaining)setError("A damage case can contain up to 8 photos.");e.target.value="";}catch(error){setError(error.message||"Could not prepare the selected photos.");}}} style={{...field,padding:7}}/></label></div>
   {previews.length>0&&<div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(105px,1fr))",gap:8,marginTop:12}}>
    {previews.map((url,index)=><div key={url} style={{border:"1px solid #57451d",borderRadius:8,overflow:"hidden",background:"#080808"}}><img src={url} alt={(photoLabels[index]||"Damage")+" photo"} style={{width:"100%",height:90,objectFit:"cover",display:"block"}}/><div style={{padding:6}}><select aria-label={"Photo "+(index+1)+" view"} style={{...field,padding:5,fontSize:10}} value={photoLabels[index]||"Damaged area"} onChange={e=>setPhotoLabels(old=>old.map((value,i)=>i===index?e.target.value:value))}>{["Front","Rear","Driver side","Passenger side","Damaged area"].map(view=><option key={view}>{view}</option>)}</select><div style={{fontSize:10,color:"#aaa",marginTop:4}}>{Math.round(files[index].size/1024)} KB</div></div></div>)}
   </div>}
  </div>
  <label style={{display:"flex",gap:9,alignItems:"flex-start",color:"#bbb",fontSize:11,marginTop:12,lineHeight:1.5}}>
   <input type="checkbox" checked={photoConsent} onChange={e=>setPhotoConsent(e.target.checked)} style={{marginTop:2,accentColor:gold}}/>
   <span>I confirm I have permission to submit these vehicle photos for AI review. Photos and vehicle details are sent to the AI service; customer name and phone number are not included in the AI request.</span>
  </label>
  <div style={{display:"flex",gap:9,flexWrap:"wrap",marginTop:13}}>
   <button type="button" disabled={busy||!canCreate} onClick={startAssessment} style={{...primary,opacity:(busy||!canCreate)?0.55:1}}>{busy?"Uploading & analyzing…":"Save photos & analyze damage"}</button>
   {assessment&&<button type="button" onClick={buildEstimate} style={secondary}>Create estimate from analysis</button>}{caseRecord&&!assessment&&<button type="button" disabled={busy} onClick={retryAssessment} style={secondary}>{busy?"Retrying…":"Retry AI assessment"}</button>}
   {assessment&&<button type="button" onClick={()=>{setAssessment(null);setCaseRecord(null);setFiles([]);setPhotoLabels([]);setPhotoConsent(false);setNotice("");setError("");}} style={{...secondary,background:"#151515",color:"#ccc",borderColor:"#444"}}>New damage case</button>}
  </div>
  {error&&<p role="alert" style={{color:"#ff9999",fontSize:12}}>{error}</p>}
  {notice&&<p role="status" style={{color:"#b8e5bd",fontSize:12}}>{notice}</p>}
  {assessment&&<div style={{marginTop:15,padding:15,background:"#0b0b0b",border:"1px solid #6b5422",borderRadius:10}}>
   <div style={{display:"flex",justifyContent:"space-between",gap:10,flexWrap:"wrap"}}><strong style={{color:gold}}>AI visual damage review</strong><span style={{fontSize:11,color:"#aaa"}}>Case {caseRecord?.id?.slice(0,8)} · Preliminary only</span></div>
   <p style={{color:"#ddd",fontSize:13,lineHeight:1.55}}>{assessment.summary}</p>
   <div style={{display:"flex",gap:8,flexWrap:"wrap",marginBottom:10}}><span style={{padding:"5px 8px",borderRadius:20,background:"#211b0d",color:"#f0d477",fontSize:11}}>Severity: {assessment.overall_severity||"Needs review"}</span><span style={{padding:"5px 8px",borderRadius:20,background:"#171717",color:"#ccc",fontSize:11}}>Confidence: {assessment.confidence||"Not rated"}</span></div>
   <div style={{marginBottom:12}}><strong style={{color:gold,fontSize:13}}>Vehicle component map · AI-identified areas</strong><p style={{fontSize:11,color:"#999",margin:"4px 0 8px"}}>Highlighted components were identified in the submitted photos. Confirm the exact panel and repairability during physical inspection.</p><div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(125px,1fr))",gap:6}}>{vehicleComponents.map(component=>{const affected=assessment.damage_areas.some(area=>{const text=[area.panel,area.area,area.repair_action].filter(Boolean).join(" ").toLowerCase();return component.terms.some(term=>text.includes(term));});return <div key={component.label} style={{padding:"8px 9px",borderRadius:7,border:"1px solid "+(affected?"#a84b42":"#373737"),background:affected?"#351b19":"#151515",color:affected?"#ffc0b8":"#888",fontSize:11,fontWeight:affected?800:500}}>{affected?"● ":"○ "}{component.label}</div>;})}</div></div>
   {(assessment.safety_notes||[]).length>0&&<div style={{padding:10,border:"1px solid #754b29",borderRadius:8,marginBottom:10}}><strong style={{color:"#f0b16c",fontSize:12}}>Safety / hidden-damage checks</strong>{assessment.safety_notes.map((x,i)=><p key={i} style={{margin:"5px 0 0",color:"#ccc",fontSize:12}}>{x}</p>)}</div>}
   <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(135px,1fr))",gap:8,marginBottom:12}}>
    {[["Body labor",costPreview.body],["Paint labor",costPreview.paint],["Mechanical labor",costPreview.mechanical],["Matched parts cost",costPreview.parts],["Paint & materials",costPreview.materials],["Estimated tax",costPreview.tax],["Preliminary total",costPreview.total]].map(([title,value])=><div key={title} style={{padding:10,background:"#171717",border:"1px solid #342b1b",borderRadius:8}}><div style={{fontSize:10,color:"#999"}}>{title}</div><strong style={{display:"block",color:title==="Preliminary total"?gold:"#eee",fontSize:16,marginTop:4}}>{money(value)}</strong></div>)}
   </div>
   {costPreview.unpriced>0&&<p style={{fontSize:11,color:"#e0bd72"}}>{costPreview.unpriced} suggested part item(s) have no match in this shop's inventory and need a supplier quote. This total is incomplete.</p>}
   <div style={{display:"grid",gap:8}}>
    {assessment.damage_areas.map((area,index)=><div key={index} style={{padding:10,background:"#151515",borderRadius:8,border:"1px solid #342b1b"}}>
     <strong style={{color:"#f0d477",fontSize:13}}>{area.panel||area.area||"Damage area"} · {area.severity||"Review"}</strong>
     <p style={{color:"#ccc",fontSize:12,margin:"5px 0"}}>{area.damage_type||"Visible damage"} — {area.repair_action||"Needs technician inspection"}</p>
     <div style={{fontSize:11,color:"#999"}}>Body {Number(area.body_labor_hours||0).toFixed(1)} h · Paint {Number(area.paint_labor_hours||0).toFixed(1)} h · Mechanical {Number(area.mechanical_labor_hours||0).toFixed(1)} h</div>
    </div>)}
   </div>
   {partMatches.length>0&&<div style={{marginTop:12}}><strong style={{color:gold,fontSize:13}}>Parts locator · in-house inventory</strong>{partMatches.map((entry,index)=><div key={index} style={{padding:"9px 0",borderBottom:"1px solid #2b261c"}}><div style={{fontSize:12,color:"#ddd"}}>{entry.area}: {entry.candidate.description}</div>{entry.matches.length?entry.matches.map(item=><div key={item.id} style={{display:"flex",justifyContent:"space-between",gap:8,alignItems:"center",flexWrap:"wrap",fontSize:11,color:"#9fdaa7",marginTop:4}}><span>Shop stock: {item.description} · {item.part_number||item.sku||"No part number"} · {money(item.unit_cost)} · Stock {item.on_hand}</span><button type="button" style={{...secondary,padding:"5px 8px",fontSize:10}} onClick={()=>setSelectedPartChoices(old=>({...old,[index]:{type:"inventory",id:item.id}}))}>{selectedPartChoices[index]?.type==="inventory"&&selectedPartChoices[index]?.id===item.id?"Selected":"Use this part"}</button></div>):null}{entry.quoteMatches.length>0&&entry.quoteMatches.map(quote=><div key={quote.id} style={{display:"flex",justifyContent:"space-between",gap:8,alignItems:"center",flexWrap:"wrap",fontSize:11,color:"#d8bd70",marginTop:4}}><span>{({oem:"OEM",aftermarket:"Aftermarket",recycled:"Recycled",unknown:"Unclassified"})[quote.part_type||"unknown"]} quote · {quote.vendor_name} · {quote.vendor_part_number||quote.linkedItem?.part_number||"Supplier part # not recorded"} · {money(quote.unit_price)} · {quote.availability==="in_stock"?"In stock":quote.availability==="limited"?"Limited":quote.availability==="backorder"?"Backorder":"Availability unconfirmed"}</span><button type="button" style={{...secondary,padding:"5px 8px",fontSize:10}} onClick={()=>setSelectedPartChoices(old=>({...old,[index]:{type:"quote",id:quote.id}}))}>{selectedPartChoices[index]?.type==="quote"&&selectedPartChoices[index]?.id===quote.id?"Selected":"Use quote"}</button></div>)}{!entry.matches.length&&!entry.quoteMatches.length&&<div style={{fontSize:11,color:"#e0bd72",marginTop:4}}>No matching shop stock or recorded supplier quote. A provider connection or manual supplier quote is required.</div>}</div>)}</div>}
   <p style={{fontSize:11,color:"#d8bd70",marginTop:10}}>OEM catalog, aftermarket and recycled-part searches require the shop\u2019s authorized catalog/supplier connections. This intake currently shows matching AutoIntel inventory only; it does not claim live external availability or verified fitment.</p>
   <p style={{fontSize:11,color:"#888",marginBottom:0}}>This is a preliminary planning total using the shop rates currently entered in Collision Suite, matched inventory cost, paint/material allowance and applicable tax setting. Verify all line items, supplements, supplier prices and local tax treatment. It is not an insurer-approved estimate. Photo review cannot confirm hidden structural damage, calibrations, airbag condition, repair procedures or exact part fitment. A qualified estimator must inspect and approve the final estimate.</p>
  </div>}
 </section>;
}
