import React,{useMemo,useState} from "react";
const gold="#d4af37",panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:15,marginBottom:14};
const currentYear=new Date().getFullYear();
const groups=[
 {id:"front",label:"Front end",keywords:["bumper","grille","headlight","hood","fender","radiator support","front"]},
 {id:"engine",label:"Engine",keywords:["engine","motor","intake","turbo","spark plug","belt","alternator","oil filter"]},
 {id:"cooling",label:"Cooling",keywords:["radiator","coolant","water pump","thermostat","fan","condenser","hose"]},
 {id:"brakes",label:"Brakes",keywords:["brake","rotor","caliper","pad","abs"]},
 {id:"suspension",label:"Suspension & steering",keywords:["strut","shock","control arm","ball joint","tie rod","rack","suspension","steering"]},
 {id:"wheels",label:"Wheels & tires",keywords:["wheel","tire","rim","hub","bearing","lug"]},
 {id:"body",label:"Body & doors",keywords:["door","mirror","window","glass","quarter panel","rocker","fender","body"]},
 {id:"electrical",label:"Electrical & lighting",keywords:["battery","alternator","starter","headlight","tail light","sensor","module","wire","lamp"]},
 {id:"interior",label:"Interior",keywords:["seat","dashboard","airbag","console","carpet","trim","switch","interior"]},
 {id:"rear",label:"Rear end",keywords:["trunk","tailgate","liftgate","tail light","rear bumper","hatch","rear"]},
 {id:"drivetrain",label:"Drivetrain",keywords:["transmission","axle","cv joint","differential","driveshaft","transfer case"]},
 {id:"exhaust",label:"Exhaust",keywords:["exhaust","muffler","catalytic","pipe","oxygen sensor"]}
];
const field={background:"#090909",border:"1px solid #65501f",borderRadius:8,color:"#fff",padding:10,width:"100%",boxSizing:"border-box"};
function VehicleFitmentPanel({onVehicleChange=()=>{}}){
 const [vehicle,setVehicle]=useState({year:String(currentYear),make:"",model:"",trim:"",engine:"",vin:""});
 const [decoded,setDecoded]=useState(null),[busy,setBusy]=useState(false),[error,setError]=useState(""),[notice,setNotice]=useState("");
 const set=(key,value)=>setVehicle(v=>{const next={...v,[key]:value};onVehicleChange(next);return next;});
 const decodeVin=async e=>{
  e.preventDefault();setError("");setNotice("");setDecoded(null);
  const vin=vehicle.vin.trim().toUpperCase();
  if(!/^[A-HJ-NPR-Z0-9]{17}$/.test(vin)){setError("Enter a valid 17-character VIN (letters I, O and Q are not used).");return;}
  setBusy(true);
  try{
   const url="https://vpic.nhtsa.dot.gov/api/vehicles/DecodeVinValues/"+encodeURIComponent(vin)+"?format=json&modelyear="+encodeURIComponent(vehicle.year||"");
   const response=await fetch(url,{headers:{Accept:"application/json"}});
   if(!response.ok)throw new Error("NHTSA VIN decoder is temporarily unavailable.");
   const payload=await response.json(),r=payload?.Results?.[0];
   if(!r)throw new Error("No vehicle details were returned for this VIN.");
   const next={year:r.ModelYear||vehicle.year,make:r.Make||"",model:r.Model||"",trim:r.Trim||"",engine:[r.DisplacementL&&r.DisplacementL+"L",r.EngineModel].filter(Boolean).join(" "),vin};
   setVehicle(v=>{const updated={...v,...next};onVehicleChange(updated);return updated;});setDecoded({vin,details:next,body:r.BodyClass||"",drive:r.DriveType||"",transmission:r.TransmissionStyle||""});
   setNotice("Basic vehicle details decoded from NHTSA vPIC. This does not verify parts fitment.");
  }catch(err){setError(err.message||"VIN decoding failed.");}
  finally{setBusy(false);}
 };
 const ready=vehicle.year&&vehicle.make.trim()&&vehicle.model.trim();
 return <div style={{...panel,marginTop:14}}>
  <div style={{display:"flex",justifyContent:"space-between",gap:10,flexWrap:"wrap",alignItems:"center"}}><div><h2 style={{color:gold,margin:"0 0 5px"}}>Vehicle fitment profile</h2><p style={{color:"#aaa",fontSize:12,margin:0}}>Choose a vehicle manually or decode its VIN to build a fitment profile.</p></div><span style={{fontSize:11,color:"#b8e5bd",border:"1px solid #35583a",borderRadius:20,padding:"5px 9px"}}>NHTSA vPIC decoder</span></div>
  <form onSubmit={decodeVin} style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(145px,1fr))",gap:9,marginTop:13}}>
   <label style={{color:gold,fontSize:12}}>Model year<select value={vehicle.year} onChange={e=>set("year",e.target.value)} style={field}>{Array.from({length:currentYear-1980+2},(_,i)=>currentYear+1-i).map(y=><option key={y} value={y}>{y}</option>)}</select></label>
   <label style={{color:gold,fontSize:12}}>Make<input value={vehicle.make} onChange={e=>set("make",e.target.value)} placeholder="e.g. Toyota" style={field}/></label>
   <label style={{color:gold,fontSize:12}}>Model<input value={vehicle.model} onChange={e=>set("model",e.target.value)} placeholder="e.g. Camry" style={field}/></label>
   <label style={{color:gold,fontSize:12}}>Trim<input value={vehicle.trim} onChange={e=>set("trim",e.target.value)} placeholder="e.g. XSE" style={field}/></label>
   <label style={{color:gold,fontSize:12}}>Engine<input value={vehicle.engine} onChange={e=>set("engine",e.target.value)} placeholder="Engine / displacement" style={field}/></label>
   <label style={{color:gold,fontSize:12}}>VIN (optional)<input value={vehicle.vin} onChange={e=>set("vin",e.target.value.toUpperCase())} maxLength={17} placeholder="17-character VIN" style={field}/></label>
   <div style={{display:"flex",alignItems:"end"}}><button type="submit" disabled={busy||vehicle.vin.trim().length!==17} style={{width:"100%",padding:11,border:0,borderRadius:8,background:"#d4af37",color:"#111",fontWeight:800,cursor:"pointer",opacity:(busy||vehicle.vin.trim().length!==17)?0.6:1}}>{busy?"Decoding…":"Decode VIN"}</button></div>
  </form>
  {error&&<p role="alert" style={{color:"#ff9999",fontSize:12}}>{error}</p>}
  {notice&&<p role="status" style={{color:"#b8e5bd",fontSize:12}}>{notice}</p>}
  {ready&&<div style={{marginTop:12,padding:12,background:"#0d0d0d",border:"1px solid #493a1b",borderRadius:9}}>
   <strong style={{color:gold}}>{[vehicle.year,vehicle.make,vehicle.model,vehicle.trim].filter(Boolean).join(" ")}</strong>
   <div style={{color:"#aaa",fontSize:12,marginTop:4}}>Engine: {vehicle.engine||"Not specified"}{decoded? " · Body: "+(decoded.body||"—")+" · Drive: "+(decoded.drive||"—"):""}</div>
   <div style={{fontSize:11,color:"#e2c66b",marginTop:8}}>Profile ready for catalog lookup. Exact OEM/aftermarket fitment is not confirmed until a licensed catalog provider returns a match.</div>
  </div>}
 </div>;
}
function RepairLinkHandoff({vehicle={},organizationType=""}){
 const [partSearch,setPartSearch]=useState("");
 const [notice,setNotice]=useState("");
 const details=[vehicle.year,vehicle.make,vehicle.model,vehicle.trim].filter(Boolean).join(" ");
 const handoff=[ "AutoIntel AI parts search handoff", "Vehicle: "+(details||"Not specified"), "Engine: "+(vehicle.engine||"Not specified"), "VIN: "+(vehicle.vin||"Not provided"), "Part / concern: "+(partSearch.trim()||"Not specified") ].join("\n");
 const copy=async()=>{
  try{await navigator.clipboard.writeText(handoff);setNotice("Vehicle and part-search details copied. Paste them into RepairLink Shop.");}
  catch{setNotice("Clipboard access was blocked. Select and copy the search details below.");}
 };
 return <section style={{...panel,marginTop:14}}>
  <div style={{display:"flex",justifyContent:"space-between",gap:10,alignItems:"center",flexWrap:"wrap"}}>
   <div><h2 style={{color:gold,margin:"0 0 5px"}}>RepairLink Shop · Dealer access</h2><p style={{color:"#aaa",fontSize:12,margin:0}}>Dealers with an active RepairLink account can sign in securely on the official RepairLink website.</p></div>
   <span style={{fontSize:11,color:"#e2c66b",border:"1px solid #57451d",borderRadius:20,padding:"5px 9px"}}>Account handoff · partner API pending</span>
  </div>
  <label style={{display:"block",color:gold,fontSize:12,marginTop:12}}>Part name, part number, or customer concern
   <input value={partSearch} onChange={e=>setPartSearch(e.target.value)} placeholder="e.g. front lower control arm" style={{...field,marginTop:5}}/>
  </label>
  <div style={{background:"#0b0b0b",border:"1px solid #40351f",borderRadius:8,padding:10,marginTop:9,color:"#ddd",fontSize:12,whiteSpace:"pre-wrap"}}>{handoff}</div>
  <div style={{display:"flex",gap:8,flexWrap:"wrap",marginTop:10}}>
   <button type="button" onClick={copy} style={{padding:"10px 13px",border:0,borderRadius:8,background:gold,color:"#111",fontWeight:800,cursor:"pointer"}}>Copy search details</button>
  </div>
  <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(190px,1fr))",gap:9,marginTop:12}}>
   <a href="https://www.repairlinkshop.com/Account/Login" target="_blank" rel="noopener noreferrer" style={{display:"block",padding:13,border:"1px solid #8a6d25",borderRadius:9,color:"#f0d477",textDecoration:"none",fontWeight:700}}>RepairLink Shop <span style={{display:"block",fontSize:11,color:"#aaa",fontWeight:400,marginTop:5}}>OEM parts lookup and ordering · Sign in</span></a>
  </div>
  {notice&&<p role="status" style={{color:"#b8e5bd",fontSize:12,marginBottom:0}}>{notice}</p>}
  <p style={{color:"#888",fontSize:11,marginBottom:0,marginTop:10}}>You will sign in with your own dealer-issued RepairLink credentials on the official OEConnection website. AutoIntel never asks for or stores that password. The copy button is a manual handoff only; live diagrams, dealer pricing, availability and ordering inside AutoIntel require OEConnection partner approval.</p>
 </section>;
}
export default function VehiclePartsExplorer({items=[],supplierQuotes=[],onAddToPurchaseOrder,organizationType=""}){
 const [selected,setSelected]=useState("front"),[search,setSearch]=useState("");
 const [vehicleProfile,setVehicleProfile]=useState({year:String(currentYear),make:"",model:"",trim:"",engine:"",vin:""});
 const group=groups.find(x=>x.id===selected)||groups[0];
 const matches=useMemo(()=>items.filter(item=>{
  const text=[item.description,item.category,item.part_number,item.sku].filter(Boolean).join(" ").toLowerCase();
  const groupMatch=group.keywords.some(k=>text.includes(k));
  return (search?true:groupMatch)&&(!search||text.includes(search.toLowerCase()));
 }),[items,group,search]);
 const itemById=useMemo(()=>new Map(items.map(item=>[item.id,item])),[items]);
 const quoteMatches=useMemo(()=>supplierQuotes.filter(quote=>{
  const item=itemById.get(quote.inventory_item_id);
  if(!item)return false;
  const text=[item.description,item.category,item.part_number,item.sku,quote.vendor_name,quote.vendor_part_number,quote.part_type].filter(Boolean).join(" ").toLowerCase();
  const groupMatch=group.keywords.some(k=>text.includes(k));
  return (search?true:groupMatch)&&(!search||text.includes(search.toLowerCase()));
 }).sort((a,b)=>Number(a.unit_price)-Number(b.unit_price)),[supplierQuotes,itemById,group,search]);
 const hot=(id,x,y)=> <g key={id} role="button" tabIndex="0" aria-label={groups.find(g=>g.id===id)?.label} onClick={()=>setSelected(id)} onKeyDown={e=>{if(e.key==="Enter"||e.key===" "){e.preventDefault();setSelected(id);}}} style={{cursor:"pointer"}}><circle cx={x} cy={y} r="17" fill={selected===id?"#d4af37":"#171717"} stroke={selected===id?"#fff":"#d4af37"} strokeWidth="2"/><circle cx={x} cy={y} r="5" fill={selected===id?"#111":"#d4af37"}/></g>;
 return <section style={{color:"#fff"}}>
  <VehicleFitmentPanel onVehicleChange={setVehicleProfile}/>
  {organizationType==="dealer"&&<RepairLinkHandoff vehicle={vehicleProfile}/>}
  <section style={{...panel,marginTop:14}}>
   <div style={{display:"flex",justifyContent:"space-between",gap:10,flexWrap:"wrap",alignItems:"center"}}><div><h2 style={{color:gold,margin:"0 0 5px"}}>Interactive vehicle parts diagram</h2><p style={{color:"#aaa",fontSize:12,margin:0}}>Choose a vehicle area or search by part name, part number, SKU or supplier. Search results span all categories when you enter a query.</p></div><input value={search} onChange={e=>setSearch(e.target.value)} placeholder="Search part, OEM/dealer #, SKU, vendor…" style={{...field,minWidth:190,width:"auto"}}/></div>
   <div style={{display:"grid",gridTemplateColumns:"minmax(0,1.25fr) minmax(220px,.75fr)",gap:14,marginTop:12}}>
    <div style={{background:"radial-gradient(ellipse at center,#252525,#090909)",border:"1px solid #3d321a",borderRadius:10,padding:8,alignSelf:"start"}}>
     <svg viewBox="0 0 760 330" role="img" aria-label="Illustrated side view of a car with selectable parts zones" style={{width:"100%",height:"auto",display:"block"}}>
      <defs><linearGradient id="bodyPaint" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stopColor="#777"/><stop offset=".45" stopColor="#252525"/><stop offset="1" stopColor="#080808"/></linearGradient></defs>
      <path d="M85 211 L112 170 Q128 150 183 142 L252 129 L312 77 Q335 59 379 58 L503 62 Q536 65 563 99 L613 151 L667 166 Q691 175 699 199 L704 225 L675 241 L99 241 L66 230 Z" fill="url(#bodyPaint)" stroke="#d4af37" strokeWidth="3"/>
      <path d="M267 126 L324 82 Q340 72 378 72 L423 72 L423 130 Z M437 72 L500 75 Q525 78 545 108 L561 130 L437 130 Z" fill="#101a22" stroke="#777" strokeWidth="2"/>
      <path d="M427 135 L427 224 M568 137 L589 222 M284 139 L269 222" stroke="#8b8b8b" strokeWidth="3"/>
      <path d="M100 185 L154 174 L174 197 L166 224 L85 224 Z M620 174 L673 187 L687 222 L619 222 Z" fill="#171717" stroke="#888" strokeWidth="2"/>
      <path d="M181 241 A49 49 0 0 1 279 241 M538 241 A49 49 0 0 1 636 241" fill="#090909" stroke="#888" strokeWidth="4"/>
      <circle cx="230" cy="241" r="31" fill="#080808" stroke="#aaa" strokeWidth="5"/><circle cx="230" cy="241" r="13" fill="#777" stroke="#d4af37" strokeWidth="3"/>
      <circle cx="587" cy="241" r="31" fill="#080808" stroke="#aaa" strokeWidth="5"/><circle cx="587" cy="241" r="13" fill="#777" stroke="#d4af37" strokeWidth="3"/>
      <path d="M91 226 L667 226" stroke="#d4af37" strokeWidth="2" opacity=".6"/>
      <text x="380" y="294" fill="#aaa" fontSize="15" textAnchor="middle">Select a highlighted point or a parts group</text>
      {hot("front",112,180)}{hot("engine",345,105)}{hot("cooling",160,190)}{hot("electrical",220,147)}{hot("body",470,164)}{hot("interior",390,112)}{hot("suspension",300,225)}{hot("wheels",230,241)}{hot("drivetrain",485,225)}{hot("exhaust",510,206)}{hot("rear",672,190)}{hot("brakes",587,241)}
     </svg>
    </div>
    <div><div style={{display:"grid",gridTemplateColumns:"repeat(2,minmax(0,1fr))",gap:7}}>{groups.map(g=><button key={g.id} onClick={()=>setSelected(g.id)} style={{padding:"9px 8px",borderRadius:8,border:selected===g.id?"1px solid #f0d477":"1px solid #40351f",background:selected===g.id?"#3a2d0e":"#101010",color:selected===g.id?"#f0d477":"#ddd",fontSize:12,textAlign:"left",cursor:"pointer"}}>{g.label}</button>)}</div></div>
   </div>
   <div style={{borderTop:"1px solid #40351f",paddingTop:12,marginTop:12}}><div style={{display:"flex",justifyContent:"space-between",gap:8,flexWrap:"wrap",alignItems:"center"}}><strong style={{color:gold}}>{group.label}</strong><span style={{color:"#aaa",fontSize:12}}>{matches.length} inventory · {quoteMatches.length} recorded quotes</span></div>
    {matches.length?<div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(200px,1fr))",gap:8,marginTop:10}}>{matches.slice(0,12).map(item=><div key={item.id} style={{background:"#0d0d0d",border:"1px solid #39301c",borderRadius:8,padding:10}}><strong>{item.description}</strong><div style={{color:"#aaa",fontSize:12,marginTop:4}}>{item.part_number||item.sku||"No part number"}</div><div style={{color:"#d4af37",fontSize:12,marginTop:4}}>On hand: {Number(item.on_hand||0)} · {item.location||"No location"}</div>{onAddToPurchaseOrder&&<button type="button" onClick={()=>onAddToPurchaseOrder(item)} style={{marginTop:9,width:"100%",padding:"8px 10px",border:0,borderRadius:7,background:"#d4af37",color:"#111",fontWeight:800,cursor:"pointer"}}>Add to draft purchase order</button>}</div>)}</div>:<p style={{color:"#aaa",fontSize:13,marginBottom:0}}>No matching parts are currently listed in your inventory. You can add parts in the inventory section.</p>}
   </div>
   {quoteMatches.length>0&&<div style={{marginTop:14,borderTop:"1px solid #40351f",paddingTop:12}}>
    <strong style={{color:gold}}>Supplier alternatives · recorded quotes</strong>
    <p style={{color:"#aaa",fontSize:11,margin:"5px 0 10px"}}>Quotes entered by your team. They are not live catalog results; verify exact vehicle fitment, current price, stock and return terms with the supplier.</p>
    <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(220px,1fr))",gap:8}}>
     {quoteMatches.slice(0,20).map(q=>{const item=itemById.get(q.inventory_item_id);return <div key={q.id} style={{background:"#0d0d0d",border:"1px solid #39301c",borderRadius:8,padding:10}}>
      <strong>{item?.description||"Part quote"}</strong>
      <div style={{color:"#aaa",fontSize:11,marginTop:4}}>Supplier: {q.vendor_name} · {String(q.part_type||"unknown").replace("_"," ")}</div>
      <div style={{color:"#ddd",fontSize:11}}>Part #: {q.vendor_part_number||item?.part_number||"Not recorded"}</div>
      <div style={{color:gold,fontSize:13,fontWeight:800,marginTop:5}}>{Number(q.unit_price||0).toLocaleString("en-US",{style:"currency",currency:"USD"})}</div>
      <div style={{color:"#aaa",fontSize:11}}>Availability: {String(q.availability||"unknown").replace("_"," ")}{q.delivery_days!=null?" · "+q.delivery_days+" day(s)":""}{q.expires_at?" · Quote expires "+q.expires_at:""}</div>
      {onAddToPurchaseOrder&&item?.part_number&&<button type="button" onClick={()=>onAddToPurchaseOrder(item)} style={{marginTop:8,width:"100%",padding:"8px 10px",border:0,borderRadius:7,background:"#d4af37",color:"#111",fontWeight:800,cursor:"pointer"}}>Add inventory part to draft PO</button>}
     </div>})}
    </div>
   </div>}
   <div style={{marginTop:12,padding:10,background:"#0d0d0d",borderRadius:8,color:"#aaa",fontSize:11}}>
    <strong style={{color:gold}}>Search context:</strong> {[vehicleProfile.year,vehicleProfile.make,vehicleProfile.model,vehicleProfile.trim].filter(Boolean).join(" ")||"Vehicle not selected"}{vehicleProfile.engine?" · "+vehicleProfile.engine:""}{vehicleProfile.vin?" · VIN "+vehicleProfile.vin:""}. Vehicle details are carried into the search workspace, but local inventory and recorded quotes do not prove vehicle fitment.
   </div>
   <p style={{color:"#888",fontSize:11,marginBottom:0}}>This is a visual category navigator, not an OEM exploded-parts diagram or a fitment confirmation. Exact year/make/model/VIN fitment, OEM illustrations and superseded part numbers require a licensed catalog data source.</p>
  </section>
 </section>;
}
