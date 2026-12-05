import React,{useCallback,useEffect,useMemo,useState} from "react";
import { VehicleHistoryAccess } from "./ProviderAccessPanels";
import MobileVinScanner from "./MobileVinScanner";

const gold="#d4af37",panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:16,marginBottom:14},input={width:"100%",boxSizing:"border-box",padding:11,background:"#090909",border:"1px solid #65501f",borderRadius:8,color:"#fff"},btn={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:8,padding:"10px 14px",fontWeight:800,cursor:"pointer"},muted={color:"#aaa",fontSize:13},money=n=>Number(n||0).toLocaleString("en-US",{style:"currency",currency:"USD"}),date=v=>v?new Date(v+"T12:00:00").toLocaleDateString():"—",vehicleTitle=v=>[v.year,v.make,v.model,v.trim].filter(Boolean).join(" ")||"Vehicle";
const categories=[
 {value:"vehicle_purchase_price",label:"Vehicle purchase price",department:"dealership",direction:"expense"},
 {value:"auction_buyer_fee",label:"Auction buyer fee",department:"dealership",direction:"expense"},
 {value:"auction_service_fee",label:"Auction / gate / service fee",department:"dealership",direction:"expense"},
 {value:"transportation",label:"Vehicle transportation",department:"transport",direction:"expense"},
 {value:"reconditioning",label:"Reconditioning / labor",department:"service",direction:"expense"},
 {value:"parts",label:"Parts used on vehicle",department:"parts",direction:"expense"},
 {value:"inspection",label:"Inspection / diagnostics",department:"service",direction:"expense"},
 {value:"detailing",label:"Detailing / cleaning",department:"service",direction:"expense"},
 {value:"repair",label:"Other repair expense",department:"service",direction:"expense"},
 {value:"title_registration",label:"Title / registration",department:"dealership",direction:"expense"},
 {value:"other_vehicle_expense",label:"Other vehicle expense",department:"dealership",direction:"expense"},
 {value:"sale_proceeds",label:"Vehicle sale proceeds",department:"dealership",direction:"income"}
];
export default function VehicleAcquisitionCenter({supabase,org,user,role,onNavigate}){
 const allowed=["owner","admin"].includes(role);
 const [vehicles,setVehicles]=useState([]),[selectedId,setSelectedId]=useState(""),[search,setSearch]=useState(""),[scannedVehicle,setScannedVehicle]=useState(null);
 const [deal,setDeal]=useState(null),[transactions,setTransactions]=useState([]),[latestAppraisal,setLatestAppraisal]=useState(null);
 const [dealForm,setDealForm]=useState({acquisition_method:"auction",auction_name:"",auction_lot_number:"",seller_name:"",purchased_at:"",purchase_odometer:"",sale_channel:"retail",buyer_name:"",sold_at:"",sale_odometer:"",notes:""});
 const [txForm,setTxForm]=useState({category:"vehicle_purchase_price",transaction_date:new Date().toISOString().slice(0,10),amount:"",counterparty:"",description:"",reference_number:"",payment_method:""});
 const [loading,setLoading]=useState(true),[detailLoading,setDetailLoading]=useState(false),[saving,setSaving]=useState(""),[error,setError]=useState(""),[notice,setNotice]=useState("");
 const selected=vehicles.find(v=>v.id===selectedId)||null;
 const loadVehicles=useCallback(async()=>{
  if(!org?.id||!allowed){setLoading(false);return;}
  setLoading(true);setError("");
  try{const {data,error}=await supabase.from("vehicles").select("id,vin,year,make,model,trim,mileage,stock_number,status").eq("organization_id",org.id).order("updated_at",{ascending:false});if(error)throw error;setVehicles(data||[]);setSelectedId(old=>(data||[]).some(v=>v.id===old)?old:(data||[])[0]?.id||"");}
  catch(e){setError(e.message||"Could not load vehicles.");}finally{setLoading(false);}
 },[org?.id,supabase,allowed]);
 useEffect(()=>{loadVehicles();},[loadVehicles]);
 const loadDetail=useCallback(async v=>{
  if(!v||!org?.id)return;setDetailLoading(true);setError("");
  try{
   const [d,t,a]=await Promise.all([
    supabase.from("vehicle_deal_records").select("*").eq("organization_id",org.id).eq("vehicle_id",v.id).maybeSingle(),
    supabase.from("financial_transactions").select("id,transaction_date,direction,department,category,amount,description,reference_number,counterparty,payment_method,status,notes").eq("organization_id",org.id).eq("vehicle_id",v.id).order("transaction_date",{ascending:false}).order("created_at",{ascending:false}),
    supabase.from("vehicle_appraisals").select("id,appraisal_date,valuation_source,retail_market_value,wholesale_market_value,trade_in_value,exit_channel,estimated_max_bid,condition_grade").eq("organization_id",org.id).eq("vehicle_id",v.id).order("appraisal_date",{ascending:false}).order("created_at",{ascending:false}).limit(1).maybeSingle()
   ]);
   if(d.error)throw d.error;if(t.error)throw t.error;if(a.error)throw a.error;
   setDeal(d.data||null);setTransactions(t.data||[]);setLatestAppraisal(a.data||null);
   setDealForm({acquisition_method:d.data?.acquisition_method||"auction",auction_name:d.data?.auction_name||"",auction_lot_number:d.data?.auction_lot_number||"",seller_name:d.data?.seller_name||"",purchased_at:d.data?.purchased_at||"",purchase_odometer:d.data?.purchase_odometer??"",sale_channel:d.data?.sale_channel||"retail",buyer_name:d.data?.buyer_name||"",sold_at:d.data?.sold_at||"",sale_odometer:d.data?.sale_odometer??"",notes:d.data?.notes||""});
  }catch(e){setError(e.message||"Could not load vehicle deal history.");}finally{setDetailLoading(false);}
 },[org?.id,supabase]);
 useEffect(()=>{if(selected)loadDetail(selected);else{setDeal(null);setTransactions([]);setLatestAppraisal(null);}},[selectedId,selected?.id,loadDetail]);
 const filtered=useMemo(()=>{const q=search.trim().toLowerCase();return q?vehicles.filter(v=>[v.vin,v.year,v.make,v.model,v.trim,v.stock_number,v.status].filter(Boolean).join(" ").toLowerCase().includes(q)):vehicles;},[vehicles,search]);
 const handleVinScan=useCallback(async scannedVin=>{
  setError("");setNotice("");
  const match=vehicles.find(v=>(v.vin||"").toUpperCase()===scannedVin);
  if(match){setSelectedId(match.id);setScannedVehicle(null);setNotice("Vehicle found in this dealership's inventory. History accounts are ready below.");return;}
  setSaving("vin");
  try{
   const response=await fetch("https://vpic.nhtsa.dot.gov/api/vehicles/DecodeVinValues/"+encodeURIComponent(scannedVin)+"?format=json");
   if(!response.ok)throw new Error("VIN was scanned, but vehicle details could not be decoded.");
   const result=await response.json(),decoded=result.Results?.[0]||{};
   setScannedVehicle({vin:scannedVin,year:decoded.ModelYear||"",make:decoded.Make||"",model:decoded.Model||"",trim:decoded.Trim||""});
   setNotice("VIN scanned. This vehicle is not yet in your inventory; provider history access is shown below so you can research it before adding it.");
  }catch(e){setScannedVehicle({vin:scannedVin});setError(e.message||"VIN scanned. You can still open the provider history accounts below.");}
  finally{setSaving("");}
 },[vehicles]);
 const posted=transactions.filter(t=>t.status==="posted");
 const expenses=posted.filter(t=>t.direction==="expense").reduce((n,t)=>n+Number(t.amount||0),0);
 const income=posted.filter(t=>t.direction==="income").reduce((n,t)=>n+Number(t.amount||0),0);
 const costsByCategory=useMemo(()=>categories.filter(c=>c.direction==="expense").map(c=>({...c,total:posted.filter(t=>t.direction==="expense"&&t.category===c.value).reduce((n,t)=>n+Number(t.amount||0),0)})).filter(c=>c.total>0),[posted]);
 const saveDeal=async e=>{
  e.preventDefault();if(!selected||!allowed)return;setSaving("deal");setError("");setNotice("");
  try{
   const payload={organization_id:org.id,vehicle_id:selected.id,...dealForm,purchase_odometer:dealForm.purchase_odometer===""?null:Number(dealForm.purchase_odometer),sale_odometer:dealForm.sale_odometer===""?null:Number(dealForm.sale_odometer),purchased_at:dealForm.purchased_at||null,sold_at:dealForm.sold_at||null,auction_name:dealForm.auction_name||null,auction_lot_number:dealForm.auction_lot_number||null,seller_name:dealForm.seller_name||null,buyer_name:dealForm.buyer_name||null,notes:dealForm.notes||null,updated_by:user.id,updated_at:new Date().toISOString()};
   const {organization_id,vehicle_id,...updatePayload}=payload;const result=deal?await supabase.from("vehicle_deal_records").update(updatePayload).eq("id",deal.id).eq("organization_id",org.id).select("*").single():await supabase.from("vehicle_deal_records").insert({...payload,created_by:user.id}).select("*").single();
   if(result.error)throw result.error;setDeal(result.data);setNotice("Acquisition and disposition details saved. Vehicle lifecycle events were added where dates were provided.");
  }catch(e){setError(e.message||"Could not save deal details.");}finally{setSaving("");}
 };
 const saveTransaction=async e=>{
  e.preventDefault();if(!selected||!allowed)return;
  const category=categories.find(c=>c.value===txForm.category);if(!category)return;
  const amount=Number(txForm.amount);if(!Number.isFinite(amount)||amount<=0){setError("Enter an amount greater than zero.");return;}
  if(!txForm.description.trim()){setError("Enter a description for the financial record.");return;}
  setSaving("transaction");setError("");setNotice("");
  try{
   const payload={organization_id:org.id,vehicle_id:selected.id,transaction_date:txForm.transaction_date,direction:category.direction,department:category.department,category:category.value,amount,currency:"USD",description:txForm.description.trim(),reference_number:txForm.reference_number.trim()||null,counterparty:txForm.counterparty.trim()||null,payment_method:txForm.payment_method||null,status:"posted",created_by:user.id};
   const {data,error}=await supabase.from("financial_transactions").insert(payload).select("id,transaction_date,direction,department,category,amount,description,reference_number,counterparty,payment_method,status,notes").single();
   if(error)throw error;setTransactions(old=>[data,...old]);setTxForm(old=>({...old,amount:"",description:"",reference_number:""}));setNotice("Financial transaction posted to the vehicle ledger and linked to its lifecycle.");
  }catch(e){setError(e.message||"Could not post the financial transaction.");}finally{setSaving("");}
 };
 if(!allowed)return <section style={panel}><h2 style={{color:gold}}>Access restricted</h2><p style={muted}>Vehicle acquisition and sales financial records are available to organization owners and admins only.</p></section>;
 return <section style={{color:"#fff"}}>
  <div style={{display:"flex",justifyContent:"space-between",gap:12,flexWrap:"wrap",alignItems:"center"}}><div><h1 style={{color:gold,margin:"0 0 5px"}}>Vehicle Acquisition & Sales</h1><p style={{...muted,marginTop:0}}>Track auction purchases, fees, transportation, reconditioning, parts and final sale proceeds for each VIN.</p></div><button style={btn} onClick={()=>onNavigate?.("vehicle_intel")}>Open Vehicle Intelligence</button></div>
  {error&&<p style={{color:"#ff9999"}}>{error}</p>}{notice&&<p style={{color:"#b8e5bd"}}>{notice}</p>}
  <MobileVinScanner onScan={handleVinScan}/>
  {scannedVehicle&&selected?.vin?.toUpperCase()!==scannedVehicle.vin&&<VehicleHistoryAccess vehicle={scannedVehicle} supabase={supabase} org={org} canManage={allowed}/>}
  <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(270px,1fr))",gap:14,alignItems:"start"}}>
   <section style={panel}><h3 style={{color:gold,marginTop:0}}>Vehicle inventory</h3><input style={input} value={search} onChange={e=>setSearch(e.target.value)} placeholder="Search VIN, stock #, make, model…"/>{loading?<p style={muted}>Loading vehicles…</p>:filtered.length?filtered.map(v=><button key={v.id} onClick={()=>setSelectedId(v.id)} style={{display:"block",width:"100%",textAlign:"left",padding:11,marginTop:8,borderRadius:8,border:selectedId===v.id?"1px solid #d4af37":"1px solid #403316",background:selectedId===v.id?"#28200d":"#0c0c0c",color:"#fff",cursor:"pointer"}}><strong>{vehicleTitle(v)}</strong><div style={muted}>{v.vin} · {v.stock_number||"No stock #"} · {v.status}</div></button>):<p style={muted}>No vehicles found.</p>}</section>
   <div>{selected?<><section style={panel}><div style={{display:"flex",justifyContent:"space-between",gap:8,flexWrap:"wrap"}}><div><h2 style={{color:gold,margin:"0 0 4px"}}>{vehicleTitle(selected)}</h2><div style={muted}>VIN {selected.vin} · {selected.stock_number||"No stock number"}</div></div><span style={{color:gold}}>{selected.status}</span></div>{detailLoading?<p style={muted}>Loading vehicle deal…</p>:<><div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(125px,1fr))",gap:9,marginTop:14}}>{[["Recorded expenses",money(expenses)],["Recorded income",money(income)],["Recorded net",money(income-expenses)]].map(([k,v])=><div key={k} style={{background:"#0b0b0b",padding:11,borderRadius:8}}><div style={muted}>{k}</div><strong style={{fontSize:20,color:gold}}>{v}</strong></div>)}</div><p style={muted}>Recorded net is based only on posted vehicle-linked transactions. It is not a complete profit figure unless all acquisition, recon, overhead and sale activity has been entered.</p></>}</section>
    <VehicleHistoryAccess vehicle={selected} supabase={supabase} org={org} canManage={allowed}/>
    <section style={panel}><div style={{display:"flex",justifyContent:"space-between",gap:8,alignItems:"center",flexWrap:"wrap"}}><h3 style={{color:gold,margin:0}}>Latest appraisal & bid guidance</h3><button type="button" style={btn} onClick={()=>onNavigate?.("appraisal_pricing")}>Open Appraisal Center</button></div>{latestAppraisal?<><div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(130px,1fr))",gap:9,marginTop:12}}>{[["Appraisal date",date(latestAppraisal.appraisal_date)],["Retail estimate",latestAppraisal.retail_market_value===null?"—":money(latestAppraisal.retail_market_value)],["Wholesale estimate",latestAppraisal.wholesale_market_value===null?"—":money(latestAppraisal.wholesale_market_value)],["Trade-in estimate",latestAppraisal.trade_in_value===null?"—":money(latestAppraisal.trade_in_value)],["Max auction bid",latestAppraisal.estimated_max_bid===null?"—":money(latestAppraisal.estimated_max_bid)]].map(([k,v])=><div key={k} style={{background:"#0b0b0b",padding:10,borderRadius:8}}><div style={muted}>{k}</div><strong style={{color:gold}}>{v}</strong></div>)}</div><p style={muted}>Dealer-entered estimate · {latestAppraisal.valuation_source.replaceAll("_"," ")} · Condition: {latestAppraisal.condition_grade}. Verify current market evidence before bidding.</p></>:<p style={muted}>No appraisal saved yet. Create one to see a recommended maximum bid here.</p>}</section>
    <section style={panel}><h3 style={{color:gold,marginTop:0}}>Acquisition & disposition details</h3><form onSubmit={saveDeal}><div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(170px,1fr))",gap:10}}>
     <label style={muted}>Acquisition method<select style={input} value={dealForm.acquisition_method} onChange={e=>setDealForm(f=>({...f,acquisition_method:e.target.value}))}><option value="auction">Auction</option><option value="dealer">Dealer</option><option value="private">Private purchase</option><option value="trade_in">Trade-in</option><option value="other">Other</option></select></label>
     <label style={muted}>Purchase date<input type="date" style={input} value={dealForm.purchased_at} onChange={e=>setDealForm(f=>({...f,purchased_at:e.target.value}))}/></label>
     <label style={muted}>Auction / seller name<input style={input} value={dealForm.auction_name} onChange={e=>setDealForm(f=>({...f,auction_name:e.target.value}))} placeholder="Manheim, ADESA…"/></label>
     <label style={muted}>Auction lot #<input style={input} value={dealForm.auction_lot_number} onChange={e=>setDealForm(f=>({...f,auction_lot_number:e.target.value}))}/></label>
     <label style={muted}>Seller<input style={input} value={dealForm.seller_name} onChange={e=>setDealForm(f=>({...f,seller_name:e.target.value}))}/></label>
     <label style={muted}>Purchase odometer<input type="number" min="0" style={input} value={dealForm.purchase_odometer} onChange={e=>setDealForm(f=>({...f,purchase_odometer:e.target.value}))}/></label>
     <label style={muted}>Sale channel<select style={input} value={dealForm.sale_channel} onChange={e=>setDealForm(f=>({...f,sale_channel:e.target.value}))}><option value="retail">Retail</option><option value="wholesale">Wholesale</option><option value="auction">Auction</option><option value="private">Private</option><option value="other">Other</option></select></label>
     <label style={muted}>Sale date<input type="date" style={input} value={dealForm.sold_at} onChange={e=>setDealForm(f=>({...f,sold_at:e.target.value}))}/></label>
     <label style={muted}>Buyer<input style={input} value={dealForm.buyer_name} onChange={e=>setDealForm(f=>({...f,buyer_name:e.target.value}))}/></label>
     <label style={muted}>Sale odometer<input type="number" min="0" style={input} value={dealForm.sale_odometer} onChange={e=>setDealForm(f=>({...f,sale_odometer:e.target.value}))}/></label>
    </div><label style={{...muted,display:"block",marginTop:10}}>Deal notes<textarea style={{...input,minHeight:72,resize:"vertical"}} value={dealForm.notes} onChange={e=>setDealForm(f=>({...f,notes:e.target.value}))}/></label><button style={{...btn,marginTop:12}} disabled={saving==="deal"}>{saving==="deal"?"Saving…":"Save deal details"}</button></form></section>
    <section style={panel}><h3 style={{color:gold,marginTop:0}}>Post vehicle cost or sale proceeds</h3><p style={muted}>This creates one posted entry in the company financial ledger. Do not enter the same expense again in Financial Intelligence. Sale proceeds are recorded as income.</p><form onSubmit={saveTransaction}><div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(165px,1fr))",gap:10}}>
     <label style={muted}>Transaction category<select style={input} value={txForm.category} onChange={e=>setTxForm(f=>({...f,category:e.target.value}))}>{categories.map(c=><option key={c.value} value={c.value}>{c.label} · {c.direction}</option>)}</select></label>
     <label style={muted}>Date<input type="date" required style={input} value={txForm.transaction_date} onChange={e=>setTxForm(f=>({...f,transaction_date:e.target.value}))}/></label>
     <label style={muted}>Amount (USD)<input type="number" min="0.01" step="0.01" required style={input} value={txForm.amount} onChange={e=>setTxForm(f=>({...f,amount:e.target.value}))} placeholder="0.00"/></label>
     <label style={muted}>Vendor / buyer<input style={input} value={txForm.counterparty} onChange={e=>setTxForm(f=>({...f,counterparty:e.target.value}))}/></label>
     <label style={muted}>Reference / invoice #<input style={input} value={txForm.reference_number} onChange={e=>setTxForm(f=>({...f,reference_number:e.target.value}))}/></label>
     <label style={muted}>Payment method<select style={input} value={txForm.payment_method} onChange={e=>setTxForm(f=>({...f,payment_method:e.target.value}))}><option value="">Not specified</option><option value="cash">Cash</option><option value="check">Check</option><option value="card">Card</option><option value="wire">Wire transfer</option><option value="financing">Financing</option><option value="other">Other</option></select></label>
    </div><label style={{...muted,display:"block",marginTop:10}}>Description<input required style={input} value={txForm.description} onChange={e=>setTxForm(f=>({...f,description:e.target.value}))} placeholder="Example: 2024 Honda Accord auction purchase"/></label><button style={{...btn,marginTop:12}} disabled={saving==="transaction"}>{saving==="transaction"?"Posting…":categories.find(c=>c.value===txForm.category)?.direction==="income"?"Post sale proceeds":"Post vehicle expense"}</button></form></section>
    <section style={panel}><h3 style={{color:gold,marginTop:0}}>Vehicle financial ledger</h3>{costsByCategory.length>0&&<div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(150px,1fr))",gap:8,marginBottom:12}}>{costsByCategory.map(c=><div key={c.value} style={{background:"#0b0b0b",padding:9,borderRadius:7}}><div style={muted}>{c.label}</div><strong>{money(c.total)}</strong></div>)}</div>}{posted.length?posted.map(t=><div key={t.id} style={{borderTop:"1px solid #403316",padding:"10px 0",display:"flex",justifyContent:"space-between",gap:10,flexWrap:"wrap"}}><div><strong>{t.description}</strong><div style={muted}>{date(t.transaction_date)} · {t.category.replaceAll("_"," ")} · {t.counterparty||"No vendor/buyer"}{t.reference_number?" · Ref "+t.reference_number:""}</div></div><strong style={{color:t.direction==="income"?"#9ad5a3":"#fff"}}>{t.direction==="income"?"+":"−"}{money(t.amount)}</strong></div>):<p style={muted}>No posted vehicle transactions yet.</p>}{transactions.some(t=>t.status==="void")&&<p style={muted}>Voided entries are excluded from recorded totals.</p>}</section>
   </>:<section style={panel}><p style={muted}>Select a vehicle to record acquisition details, expenses and sale proceeds.</p></section>}</div>
  </div>
 </section>;
}
