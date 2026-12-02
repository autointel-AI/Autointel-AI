import React, { useCallback, useEffect, useState } from "react";
import { supabase } from "./lib/supabase";

const tabs=[["dashboard","Dashboard"],["vehicles","Vehicles"],["repairs","Repair Orders"],["estimates","Estimates"],["rentals","Rentals"],["vin","VIN & Recalls"],["settings","Settings"]];
const money=v=>"$"+Number(v||0).toFixed(2);
const btn={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:8,padding:"12px 16px",fontWeight:800,cursor:"pointer"};
const input={width:"100%",padding:12,background:"#090909",border:"1px solid #65501f",borderRadius:8,color:"#fff"};
const panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:20,marginBottom:18};
const label={display:"grid",gap:6,color:"#d4af37",fontSize:12};
const field=(name,type="text",required=false)=><input name={name} type={type} required={required} style={input}/>;

export default function App(){
 const [user,setUser]=useState(null),[org,setOrg]=useState(null),[section,setSection]=useState("dashboard");
 const [data,setData]=useState({vehicles:[],repairs:[],estimates:[],rentals:[]});
 const [loading,setLoading]=useState(true),[busy,setBusy]=useState(false),[error,setError]=useState(""),[notice,setNotice]=useState("");
 const [orgName,setOrgName]=useState(""),[orgType,setOrgType]=useState("dealer"),[form,setForm]=useState(null);
 const [vin,setVin]=useState(""),[decoded,setDecoded]=useState(null),[recalls,setRecalls]=useState([]);
 const [query,setQuery]=useState("");
 const [vehicleMake,setVehicleMake]=useState("");
 const [vehicleYear,setVehicleYear]=useState("");
 const [vehicleVin,setVehicleVin]=useState("");
 const [vehicleMakes,setVehicleMakes]=useState([]);
 const [vehicleModels,setVehicleModels]=useState([]);

 const load=useCallback(async organization=>{
  if(!organization){setData({vehicles:[],repairs:[],estimates:[],rentals:[]});return;}
  setLoading(true);
  try{
   const tables=[["vehicles","vehicles"],["repairs","repair_orders"],["estimates","repair_estimates"],["rentals","rental_contracts"]];
   const pairs=await Promise.all(tables.map(async ([key,table])=>{
    const r=await supabase.from(table).select("*").eq("organization_id",organization.id).order("created_at",{ascending:false});
    if(r.error)throw r.error;return [key,r.data||[]];
   }));
   setData(Object.fromEntries(pairs));setError("");
  }catch(e){setError(e.message||"Could not load records.");}finally{setLoading(false);}
 },[]);
 useEffect(()=>{(async()=>{
  try{
   const {data:a,error:e}=await supabase.auth.getUser();if(e)throw e;setUser(a.user);
   const {data:m,error:me}=await supabase.from("organization_memberships").select("organization_id,organizations(id,name,organization_type)").eq("user_id",a.user.id);
   if(me)throw me;const first=m?.find(x=>x.organizations)?.organizations||null;setOrg(first);
  }catch(e){setError(e.message);}finally{setLoading(false);}
 })();},[]);
 useEffect(()=>{if(org)load(org);},[org,load]);
 useEffect(()=>{if(form!=="vehicle")return;let active=true;(async()=>{try{const r=await fetch("https://vpic.nhtsa.dot.gov/api/vehicles/GetMakesForVehicleType/car?format=json");const j=await r.json();if(active)setVehicleMakes((j.Results||[]).map(x=>x.MakeName).filter(Boolean).sort());}catch{if(active)setVehicleMakes([]);}})();return()=>{active=false;};},[form]);
 useEffect(()=>{if(form!=="vehicle"||!vehicleMake.trim()||!vehicleYear)return;let active=true;(async()=>{try{const u="https://vpic.nhtsa.dot.gov/api/vehicles/GetModelsForMakeYear/make/"+encodeURIComponent(vehicleMake.trim())+"/modelyear/"+encodeURIComponent(vehicleYear)+"?format=json";const r=await fetch(u);const j=await r.json();if(active)setVehicleModels((j.Results||[]).map(x=>x.Model_Name).filter(Boolean).sort());}catch{if(active)setVehicleModels([]);}})();return()=>{active=false;};},[form,vehicleMake,vehicleYear]);


 const fillVehicleFromVin=async()=>{
  const clean=vehicleVin.trim().toUpperCase();
  if(!/^[A-HJ-NPR-Z0-9]{17}$/.test(clean)){setError("Enter a valid 17-character VIN first.");return;}
  setBusy(true);setError("");
  try{
   const r=await fetch("https://vpic.nhtsa.dot.gov/api/vehicles/DecodeVinValues/"+encodeURIComponent(clean)+"?format=json");
   if(!r.ok)throw new Error("VIN lookup unavailable.");
   const j=await r.json();const d=j.Results?.[0];
   if(!d||(!d.Make&&!d.Model))throw new Error("No vehicle details found for this VIN.");
   setVehicleVin(clean);
   if(d.ModelYear)setVehicleYear(d.ModelYear);
   if(d.Make){setVehicleMake(d.Make);setVehicleModels([]);}
   const put=(name,value)=>{const el=document.querySelector('[name="'+name+'"]');if(el&&value)el.value=value;};
   put("model",d.Model);
   put("trim",d.Trim);
   put("engine",d.EngineModel);
   put("transmission",d.TransmissionStyle);
   put("body_style",d.BodyClass);
   put("drivetrain",d.DriveType);
   setNotice("VIN decoded. Review the details and fill in anything missing.");
   setDecoded(d);
   return d;
  }catch(e){setError(e.message||"Could not decode VIN.");}
  finally{setBusy(false);}
 };
 const createOrg=async e=>{
  e.preventDefault();setBusy(true);setError("");
  try{
   const {data:o,error:oe}=await supabase.from("organizations").insert({name:orgName.trim(),organization_type:orgType,created_by:user.id}).select().single();
   if(oe)throw oe;
   const {error:me}=await supabase.from("organization_memberships").insert({organization_id:o.id,user_id:user.id,role:"owner"});
   if(me)throw me;setOrg(o);setNotice("Workspace created.");
  }catch(e){setError(e.message);}finally{setBusy(false);}
 };
 const save=async e=>{
  e.preventDefault();if(!org)return;setBusy(true);setError("");const f=new FormData(e.currentTarget);const v=Object.fromEntries(f.entries());let table,payload;
  try{
   if(form==="vehicle"){table="vehicles";payload={organization_id:org.id,created_by:user.id,vin:v.vin.toUpperCase(),year:v.year?Number(v.year):null,make:v.make,model:v.model,trim:v.trim,exterior_color:v.exterior_color,interior_color:v.interior_color,body_style:v.body_style,drivetrain:v.drivetrain,engine:v.engine,transmission:v.transmission,mileage:v.mileage?Number(v.mileage):null,stock_number:v.stock_number,status:v.status||"in_stock",notes:v.notes};}
   if(form==="repair"){table="repair_orders";payload={organization_id:org.id,created_by:user.id,repair_order_number:v.repair_order_number,customer_name:v.customer_name,customer_phone:v.customer_phone,complaint:v.complaint,status:"open"};}
   if(form==="estimate"){const l=Number(v.labor_total||0),p=Number(v.parts_total||0),m=Number(v.materials_total||0),t=Number(v.tax_total||0);table="repair_estimates";payload={organization_id:org.id,created_by:user.id,estimate_number:v.estimate_number,labor_total:l,parts_total:p,materials_total:m,tax_total:t,grand_total:l+p+m+t,status:"draft",line_items:[]};}
   if(form==="rental"){table="rental_contracts";payload={organization_id:org.id,created_by:user.id,vehicle_id:v.vehicle_id,customer_name:v.customer_name,customer_phone:v.customer_phone,start_at:new Date(v.start_at).toISOString(),due_at:new Date(v.due_at).toISOString(),daily_rate:Number(v.daily_rate),deposit_amount:Number(v.deposit_amount||0),status:"active"};}
   const {error:e2}=await supabase.from(table).insert(payload);if(e2)throw e2;setForm(null);setNotice("Saved successfully.");await load(org);
  }catch(e){setError(e.message||"Could not save record.");}finally{setBusy(false);}
 };
 const decode=async e=>{
  e.preventDefault();setBusy(true);setError("");setDecoded(null);setRecalls([]);
  try{
   const clean=vin.trim().toUpperCase();if(!/^[A-HJ-NPR-Z0-9]{17}$/.test(clean))throw new Error("Enter a valid 17-character VIN.");
   const r=await fetch("https://vpic.nhtsa.dot.gov/api/vehicles/DecodeVinValues/"+encodeURIComponent(clean)+"?format=json");if(!r.ok)throw new Error("VIN lookup unavailable.");
   const j=await r.json();const d=j.Results?.[0];if(!d?.Make&&!d?.Model)throw new Error("No vehicle found.");setDecoded(d);
  }catch(e){setError(e.message);}finally{setBusy(false);}
 };
 const checkRecalls=async()=>{
  if(!decoded)return;setBusy(true);try{
   const u="https://api.nhtsa.gov/recalls/recallsByVehicle?make="+encodeURIComponent(decoded.Make)+"&model="+encodeURIComponent(decoded.Model)+"&modelYear="+encodeURIComponent(decoded.ModelYear);
   const r=await fetch(u);if(!r.ok)throw new Error("Recall search failed.");const j=await r.json();setRecalls(j.results||[]);
  }catch(e){setError(e.message);}finally{setBusy(false);}
 };
 const heading={fontSize:28,color:"#d4af37",margin:"0 0 8px"};
 const wrap={maxWidth:1400,margin:"auto",padding:24};
 const card=(title,value)=><div style={{...panel,flex:1,minWidth:130}}><div style={{color:"#aaa",fontSize:13}}>{title}</div><strong style={{display:"block",fontSize:30,color:"#d4af37",marginTop:8}}>{value}</strong></div>;
 const table=(heads,rows)=> <div style={{...panel,overflowX:"auto"}}><table style={{width:"100%",borderCollapse:"collapse",minWidth:550}}><thead><tr>{heads.map(h=><th key={h} style={{color:"#d4af37",textAlign:"left",padding:10,borderBottom:"1px solid #57451d"}}>{h}</th>)}</tr></thead><tbody>{rows.length?rows:<tr><td colSpan={heads.length} style={{padding:18,color:"#aaa"}}>No records yet. Use the button above to add your first record.</td></tr>}</tbody></table></div>;
 const formField=(title,name,type="text",required=false)=><label style={label} key={name}>{title}{field(name,type,required)}</label>;
 const startForm=(kind)=>{setError("");if(kind==="vehicle"){setVehicleMake("");setVehicleYear("");setVehicleVin("");setVehicleModels([]);}setForm(kind);};
 const content=()=>{
  if(section==="dashboard")return <><h1 style={heading}>Business Dashboard</h1><p style={{color:"#aaa"}}>Your automotive operations at a glance.</p><div style={{display:"flex",gap:12,flexWrap:"wrap",marginTop:22}}>{card("Vehicles",data.vehicles.length)}{card("Repair orders",data.repairs.length)}{card("Estimates",data.estimates.length)}{card("Rental contracts",data.rentals.length)}</div><div style={panel}><h3 style={{color:"#d4af37"}}>Quick actions</h3><div style={{display:"flex",gap:10,flexWrap:"wrap"}}>{[["Add vehicle","vehicle"],["New repair order","repair"],["Create estimate","estimate"],["New rental","rental"]].map(([t,k])=><button style={btn} onClick={()=>startForm(k)} key={k}>{t}</button>)}</div></div></>;
  if(section==="vehicles"){const rows=data.vehicles.filter(x=>(x.vin+" "+x.make+" "+x.model+" "+x.stock_number).toLowerCase().includes(query.toLowerCase())).map(x=><tr key={x.id}><td>{[x.year,x.make,x.model].filter(Boolean).join(" ")}</td><td>{x.vin}</td><td>{x.stock_number||"—"}</td><td>{x.mileage??"—"}</td><td>{x.status}</td></tr>);return <><h1 style={heading}>Vehicles</h1><div style={{display:"flex",gap:10,margin:"18px 0"}}><input style={{...input,maxWidth:320}} placeholder="Search inventory…" value={query} onChange={e=>setQuery(e.target.value)}/><button style={btn} onClick={()=>startForm("vehicle")}>+ Add vehicle</button></div>{table(["Vehicle","VIN","Stock #","Mileage","Status"],rows)}</>;}
  if(section==="repairs")return <><h1 style={heading}>Repair Orders</h1><button style={btn} onClick={()=>startForm("repair")}>+ New repair order</button>{table(["RO #","Customer","Phone","Complaint","Status"],data.repairs.map(x=><tr key={x.id}><td>{x.repair_order_number||"—"}</td><td>{x.customer_name}</td><td>{x.customer_phone||"—"}</td><td>{x.complaint||"—"}</td><td>{x.status}</td></tr>))}</>;
  if(section==="estimates")return <><h1 style={heading}>Estimates</h1><button style={btn} onClick={()=>startForm("estimate")}>+ Create estimate</button>{table(["Estimate #","Labor","Parts","Materials","Tax","Total","Status"],data.estimates.map(x=><tr key={x.id}><td>{x.estimate_number||"—"}</td><td>{money(x.labor_total)}</td><td>{money(x.parts_total)}</td><td>{money(x.materials_total)}</td><td>{money(x.tax_total)}</td><td>{money(x.grand_total)}</td><td>{x.status}</td></tr>))}</>;
  if(section==="rentals")return <><h1 style={heading}>Rentals</h1><button style={btn} onClick={()=>startForm("rental")}>+ New rental</button>{table(["Customer","Vehicle ID","Start","Due","Daily rate","Status"],data.rentals.map(x=><tr key={x.id}><td>{x.customer_name}</td><td>{x.vehicle_id}</td><td>{new Date(x.start_at).toLocaleDateString()}</td><td>{new Date(x.due_at).toLocaleDateString()}</td><td>{money(x.daily_rate)}</td><td>{x.status}</td></tr>))}</>;
  if(section==="vin")return <><h1 style={heading}>VIN & Recalls</h1><form onSubmit={decode} style={{...panel,display:"flex",gap:10,flexWrap:"wrap"}}><input style={{...input,flex:1,minWidth:200}} maxLength={17} value={vin} onChange={e=>setVin(e.target.value.toUpperCase())} placeholder="Enter 17-character VIN" required/><button style={btn} disabled={busy}>Decode VIN</button></form>{decoded&&<div style={panel}><h2 style={{color:"#d4af37"}}>{decoded.ModelYear} {decoded.Make} {decoded.Model} {decoded.Trim}</h2><p style={{color:"#ccc"}}>Engine: {decoded.EngineModel||"—"} · Body: {decoded.BodyClass||"—"} · Drive: {decoded.DriveType||"—"}</p><button style={btn} onClick={checkRecalls} disabled={busy}>Check recalls</button>{recalls.map((r,i)=><div key={i} style={{borderTop:"1px solid #57451d",padding:12}}><strong>{r.Component} — {r.NHTSACampaignNumber}</strong><p>{r.Summary}</p><p>{r.Remedy}</p></div>)}</div>}</>;
  if(section==="settings")return <><h1 style={heading}>Settings</h1><div style={panel}><h3 style={{color:"#d4af37"}}>Business workspace</h3><p>{org.name}</p><p style={{color:"#aaa"}}>Type: {org.organization_type}</p><p style={{color:"#aaa"}}>Signed in as: {user?.email}</p><button style={btn} onClick={()=>supabase.auth.signOut().then(()=>location.reload())}>Sign out</button></div></>;
  return null;
 };
 if(loading&&!user)return <div style={{background:"#080808",color:"#d4af37",minHeight:"100vh",padding:40}}>Loading AutoIntel…</div>;
 if(!org)return <main style={{background:"#080808",color:"#fff",minHeight:"100vh",display:"grid",placeItems:"center",padding:20}}><form onSubmit={createOrg} style={{...panel,width:"min(100%,480px)"}}><h1 style={heading}>Create your workspace</h1><p style={{color:"#aaa"}}>Your login works. Create a business workspace to start saving records.</p>{error&&<p style={{color:"#ff8888"}}>{error}</p>}<label style={label}>Company name<input style={input} value={orgName} onChange={e=>setOrgName(e.target.value)} required minLength={2}/></label><br/><label style={label}>Business type<select style={input} value={orgType} onChange={e=>setOrgType(e.target.value)}><option value="dealer">Dealership</option><option value="body_shop">Body shop</option><option value="fleet">Fleet / rental</option></select></label><br/><button style={btn} disabled={busy}>{busy?"Creating…":"Create workspace"}</button></form></main>;
 return <div style={{minHeight:"100vh",background:"radial-gradient(ellipse at top,#211b0d,#080808 55%)",color:"#fff",fontFamily:"Arial,sans-serif"}}><header style={{padding:"18px 4%",background:"#090909",borderBottom:"1px solid #57451d",display:"flex",justifyContent:"space-between",gap:10,flexWrap:"wrap"}}><strong style={{color:"#d4af37",fontSize:22,letterSpacing:2}}>AUTO<span style={{color:"#fff"}}>INTEL</span> AI</strong><span style={{color:"#aaa",fontSize:12}}>{org.name} · {user?.email}</span></header><nav style={{display:"flex",gap:7,padding:12,overflowX:"auto",background:"#101010",borderBottom:"1px solid #403316"}}>{tabs.map(([id,title])=><button key={id} onClick={()=>{setSection(id);setForm(null);setError("");}} style={{whiteSpace:"nowrap",padding:"10px 13px",borderRadius:8,border:section===id?"1px solid #d4af37":"1px solid #403316",background:section===id?"#2a210d":"#111",color:section===id?"#e4c45d":"#aaa",cursor:"pointer"}}>{title}</button>)}</nav><main style={wrap}>{notice&&<p style={{color:"#b8e5bd"}}>{notice}</p>}{error&&<p style={{color:"#ff8888"}}>{error}</p>}{form&&<form onSubmit={save} style={panel}><div style={{display:"flex",justifyContent:"space-between",alignItems:"center"}}><h2 style={{color:"#d4af37"}}>{({vehicle:"Add vehicle",repair:"New repair order",estimate:"New estimate",rental:"New rental contract"})[form]}</h2><button type="button" style={btn} onClick={()=>setForm(null)}>Close</button></div><div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(190px,1fr))",gap:13}}>
 {form==="vehicle"&&<><label style={label}>VIN (17 characters)<div style={{display:"flex",gap:8}}><input name="vin" value={vehicleVin} onChange={e=>setVehicleVin(e.target.value.toUpperCase())} maxLength={17} required placeholder="Enter VIN" style={input}/><button type="button" style={{...btn,whiteSpace:"nowrap"}} onClick={fillVehicleFromVin} disabled={busy}>Auto-fill</button></div></label><label style={label}>Year<input name="year" type="number" min="1900" max={new Date().getFullYear()+1} list="vehicle-year-options" value={vehicleYear} onChange={e=>setVehicleYear(e.target.value)} placeholder="Choose or type year" style={input}/><datalist id="vehicle-year-options">{Array.from({length:new Date().getFullYear()-1979+2},(_,i)=>new Date().getFullYear()+1-i).map(y=><option key={y} value={y}/>)}</datalist></label><label style={label}>Make<input name="make" list="vehicle-make-options" value={vehicleMake} onChange={e=>setVehicleMake(e.target.value)} placeholder="Choose or type make" style={input}/><datalist id="vehicle-make-options">{vehicleMakes.map(m=><option key={m} value={m}/>)}</datalist></label><label style={label}>Model<input name="model" list="vehicle-model-options" placeholder="Choose or type model" style={input}/><datalist id="vehicle-model-options">{vehicleModels.map(m=><option key={m} value={m}/>)}</datalist></label><label style={label}>Trim<input name="trim" list="vehicle-trim-options" placeholder="Select or type trim" style={input}/><datalist id="vehicle-trim-options">{["Base","S","SE","SEL","Limited","Platinum","XLE","LE","XSE","Sport","Touring","EX","EX-L","LX","Laramie","Big Horn","Tradesman","SLT","Denali","AT4","LT","LTZ","Premier","High Country","SLE","SV","SR","SR5","TRD Off-Road","TRD Pro","Titanium","ST","ST-Line","Premium","Prestige","Long Range","Performance"].map(x=><option key={x} value={x}/>)}</datalist></label><label style={label}>Exterior color<input name="exterior_color" list="vehicle-color-options" placeholder="Select or type exterior color" style={input}/><datalist id="vehicle-color-options">{["Black","White","Pearl White","Silver","Gray","Charcoal","Red","Burgundy","Blue","Navy Blue","Green","Brown","Beige","Gold","Orange","Yellow","Purple","Bronze","Two-tone","Other"].map(x=><option key={x} value={x}/>)}</datalist></label><label style={label}>Interior color<input name="interior_color" list="vehicle-interior-options" placeholder="Select or type interior color" style={input}/><datalist id="vehicle-interior-options">{["Black","Gray","Charcoal","Beige","Tan","Cream","Ivory","Brown","Cognac","Red","White","Blue","Other"].map(x=><option key={x} value={x}/>)}</datalist></label><label style={label}>Body style<input name="body_style" list="vehicle-body-options" placeholder="Choose or type body style" style={input}/><datalist id="vehicle-body-options">{["Sedan","SUV","Crossover","Coupe","Hatchback","Convertible","Pickup Truck","Cargo Van","Passenger Van","Minivan","Wagon","Roadster","Other"].map(x=><option key={x} value={x}/>)}</datalist></label><label style={label}>Drivetrain<select name="drivetrain" style={input} defaultValue=""><option value="">Select drivetrain</option>{["FWD","RWD","AWD","4WD","4x4"].map(x=><option key={x}>{x}</option>)}</select></label>{formField("Engine","engine")}{formField("Transmission","transmission")}{formField("Mileage","mileage","number")}{formField("Stock number","stock_number")}</>}
 {form==="repair"&&<>{formField("Repair order #","repair_order_number")}{formField("Customer name","customer_name","text",true)}{formField("Phone","customer_phone","tel")}{formField("Complaint","complaint")}</>}
 {form==="estimate"&&<>{formField("Estimate #","estimate_number")}{formField("Labor total","labor_total","number")}{formField("Parts total","parts_total","number")}{formField("Materials total","materials_total","number")}{formField("Tax total","tax_total","number")}</>}
 {form==="rental"&&<><label style={label}>Select vehicle<select name="vehicle_id" required style={input} defaultValue=""><option value="" disabled>Choose a vehicle from inventory</option>{data.vehicles.map(vehicle=><option key={vehicle.id} value={vehicle.id}>{[vehicle.year,vehicle.make,vehicle.model].filter(Boolean).join(" ")} · {vehicle.vin}</option>)}</select></label>{formField("Customer name","customer_name","text",true)}{formField("Phone","customer_phone","tel")}{formField("Start date/time","start_at","datetime-local",true)}{formField("Due date/time","due_at","datetime-local",true)}{formField("Daily rate","daily_rate","number",true)}{formField("Deposit","deposit_amount","number")}</>}
 </div><button style={{...btn,marginTop:18}} disabled={busy}>{busy?"Saving…":"Save record"}</button></form>}{loading?<p style={{color:"#aaa"}}>Loading records…</p>:content()}</main></div>;
}
