import React,{useCallback,useEffect,useMemo,useState} from "react";

const gold="#d4af37",panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:16,marginBottom:14},btn={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:8,padding:"9px 13px",fontWeight:800,cursor:"pointer"},muted={color:"#aaa",fontSize:13};
const money=n=>"$"+Number(n||0).toLocaleString("en-US",{minimumFractionDigits:2,maximumFractionDigits:2});
const dayMs=86400000;
const daysBetween=(a,b)=>Math.max(0,Math.floor((new Date(b).setHours(0,0,0,0)-new Date(a).setHours(0,0,0,0))/dayMs));
const dateLabel=x=>x?new Date(x).toLocaleDateString():"Date unavailable";
const activeRepairStatus=["open","in_progress","waiting_parts"];
const activeRentalStatus=["active","open","out"];
export default function ProfitLeakCenter({supabase,org,role,onNavigate}){
 const [raw,setRaw]=useState({documents:[],payments:[],adjustments:[],repairs:[],estimates:[],rentals:[],vehicles:[],parts:[],quotes:[]});
 const [loading,setLoading]=useState(true),[busy,setBusy]=useState(false),[error,setError]=useState(""),[loadedAt,setLoadedAt]=useState(null);
 const allowed=["owner","admin"].includes(role);
 const load=useCallback(async()=>{
  if(!org?.id||!allowed){setLoading(false);return;}
  setLoading(true);setError("");
  try{
   const fetchAll=async makeQuery=>{
    const rows=[];let offset=0;const pageSize=1000;
    while(true){
     const {data,error}=await makeQuery().range(offset,offset+pageSize-1);
     if(error)throw error;
     rows.push(...(data||[]));
     if((data||[]).length<pageSize)return rows;
     offset+=pageSize;
    }
   };
   const results=await Promise.all([
    fetchAll(()=>supabase.from("ar_ap_documents").select("id,direction,document_number,party_name,due_date,total_amount,document_status,created_at,branch_id,reference_number").eq("organization_id",org.id).eq("document_status","open").order("id",{ascending:true})),
    fetchAll(()=>supabase.from("ar_ap_payments").select("id,document_id,amount").eq("organization_id",org.id).order("id",{ascending:true})),
    fetchAll(()=>supabase.from("ar_ap_adjustments").select("id,document_id,payment_id,adjustment_type,amount,status").eq("organization_id",org.id).eq("status","applied").order("id",{ascending:true})),
    fetchAll(()=>supabase.from("repair_orders").select("id,branch_id,repair_order_number,customer_name,status,opened_at,updated_at").eq("organization_id",org.id).in("status",activeRepairStatus).order("id",{ascending:true})),
    fetchAll(()=>supabase.from("repair_estimates").select("id,repair_order_id,estimate_number,grand_total,status,created_at,updated_at").eq("organization_id",org.id).eq("status","draft").order("id",{ascending:true})),
    fetchAll(()=>supabase.from("rental_contracts").select("id,branch_id,customer_name,due_at,returned_at,daily_rate,status,vehicle_id").eq("organization_id",org.id).in("status",activeRentalStatus).order("id",{ascending:true})),
    fetchAll(()=>supabase.from("vehicles").select("id,branch_id,year,make,model,stock_number,status,created_at").eq("organization_id",org.id).in("status",["in_stock","available","inventory"]).order("id",{ascending:true})),
    fetchAll(()=>supabase.from("parts_inventory").select("id,branch_id,sku,part_number,description,on_hand,reorder_point,unit_cost,is_active").eq("organization_id",org.id).eq("is_active",true).order("id",{ascending:true})),
    fetchAll(()=>supabase.from("parts_supplier_quotes").select("id,inventory_item_id,branch_id,vendor_name,unit_price,expires_at,quoted_at").eq("organization_id",org.id).order("id",{ascending:true}))
   ]);
   const keys=["documents","payments","adjustments","repairs","estimates","rentals","vehicles","parts","quotes"];
   setRaw(Object.fromEntries(keys.map((k,i)=>[k,results[i].data||[]])));
   setLoadedAt(new Date().toISOString());
  }catch(e){setError(e.message||"Could not calculate profit-leak review findings.");}
  finally{setLoading(false);}
 },[supabase,org?.id,allowed]);
 useEffect(()=>{load();},[load]);
 const findings=useMemo(()=>{
  const now=new Date(),today=now.toISOString().slice(0,10);
  const paid=new Map(),credits=new Map(),reversals=new Map();
  raw.payments.forEach(p=>paid.set(p.document_id,(paid.get(p.document_id)||0)+Number(p.amount||0)));
  raw.adjustments.forEach(a=>{
   const map=a.adjustment_type==="credit_note"?credits:a.adjustment_type==="payment_reversal"?reversals:null;
   if(map)map.set(a.document_id,(map.get(a.document_id)||0)+Number(a.amount||0));
  });
  const docs=raw.documents.map(d=>({...d,balance:Math.max(0,Number(d.total_amount||0)-(paid.get(d.id)||0)+(reversals.get(d.id)||0)-(credits.get(d.id)||0))})).filter(d=>d.balance>0.005);
  const overdue=docs.filter(d=>d.due_date&&d.due_date<today);
  const overdueReceivables=overdue.filter(d=>d.direction==="receivable");
  const overduePayables=overdue.filter(d=>d.direction==="payable");
  const overdueRental=raw.rentals.filter(r=>!r.returned_at&&r.due_at&&new Date(r.due_at)<now);
  const rentalExposure=overdueRental.reduce((sum,r)=>sum+Math.max(1,Math.ceil((now-new Date(r.due_at))/dayMs))*Number(r.daily_rate||0),0);
  const staleRepairs=raw.repairs.filter(r=>activeRepairStatus.includes(r.status)&&r.updated_at&&now-new Date(r.updated_at)>=7*dayMs);
  const staleEstimates=raw.estimates.filter(e=>e.updated_at&&now-new Date(e.updated_at)>=3*dayMs);
  const agedVehicles=raw.vehicles.filter(v=>v.status==="in_stock"&&v.created_at&&now-new Date(v.created_at)>=60*dayMs);
  const lowStock=raw.parts.filter(p=>Number(p.on_hand)<=Number(p.reorder_point));
  const outOfStock=lowStock.filter(p=>Number(p.on_hand)<=0);
  const validQuotes=raw.quotes.filter(q=>q.inventory_item_id&&Number(q.unit_price)>0&&(!q.expires_at||new Date(q.expires_at)>=now));
  const quoteGroups=new Map();
  validQuotes.forEach(q=>{const arr=quoteGroups.get(q.inventory_item_id)||[];arr.push(q);quoteGroups.set(q.inventory_item_id,arr);});
  const quoteSpreads=[...quoteGroups.entries()].map(([id,quotes])=>{const distinct=[...new Map(quotes.map(q=>[q.vendor_name||"Unknown vendor",q])).values()];if(distinct.length<2)return null;const prices=distinct.map(q=>Number(q.unit_price)).sort((a,b)=>a-b);const part=raw.parts.find(p=>p.id===id);return {id,part:part?.description||part?.part_number||part?.sku||"Inventory item",vendors:distinct.length,low:prices[0],high:prices[prices.length-1],spread:prices[prices.length-1]-prices[0]};}).filter(x=>x&&x.spread>0).sort((a,b)=>b.spread-a.spread).slice(0,5);
  const duplicateGroups=new Map();
  docs.filter(d=>d.direction==="payable"&&d.reference_number).forEach(d=>{const key=[String(d.party_name||"").trim().toLowerCase(),String(d.reference_number).trim().toLowerCase(),Number(d.total_amount).toFixed(2)].join("|");const arr=duplicateGroups.get(key)||[];arr.push(d);duplicateGroups.set(key,arr);});
  const duplicateBills=[...duplicateGroups.values()].filter(x=>x.length>1);
  const sum=rows=>rows.reduce((s,x)=>s+x.balance,0);
  const pendingEstimateValue=staleEstimates.reduce((s,e)=>s+Number(e.grand_total||0),0);
  return {overdueReceivables,overduePayables,receivableBalance:sum(overdueReceivables),payableBalance:sum(overduePayables),overdueRental,rentalExposure,staleRepairs,staleEstimates,pendingEstimateValue,agedVehicles,lowStock,outOfStock,quoteSpreads,duplicateBills};
 },[raw]);
 const totalSignals=findings.overdueReceivables.length+findings.overduePayables.length+findings.overdueRental.length+findings.staleRepairs.length+findings.staleEstimates.length+findings.agedVehicles.length+findings.lowStock.length+findings.quoteSpreads.length+findings.duplicateBills.length;
 if(!allowed)return <section style={panel}><h2 style={{color:gold}}>Owner / Admin access required</h2><p style={muted}>Financial and margin review findings are restricted to workspace owners and administrators.</p></section>;
 const go=(section)=>onNavigate?.(section);
 const card=(title,value,caption)=> <div style={{...panel,margin:0,minWidth:140,flex:"1 1 160px"}}><div style={muted}>{title}</div><strong style={{display:"block",fontSize:25,color:gold,margin:"7px 0"}}>{value}</strong><div style={muted}>{caption}</div></div>;
 const item=(title,detail,level,button,action)=> <div style={{borderTop:"1px solid #403316",padding:"12px 0",display:"flex",justifyContent:"space-between",gap:12,alignItems:"center",flexWrap:"wrap"}}><div style={{flex:"1 1 230px"}}><strong style={{color:level==="high"?"#f0d477":"#fff"}}>{title}</strong><div style={{...muted,marginTop:4}}>{detail}</div></div><button style={{...btn,background:"#2a2413",color:"#e8ce76",border:"1px solid #57451d"}} onClick={()=>go(action)}>{button}</button></div>;
 return <div style={{color:"#fff"}}>
  <div style={{display:"flex",justifyContent:"space-between",gap:12,alignItems:"center",flexWrap:"wrap"}}><div><h1 style={{color:gold,margin:"0 0 5px"}}>AI Profit Leak Detector</h1><p style={muted}>Evidence-based alerts for cash collection, stalled work, rental exposure, inventory and supplier pricing.</p></div><button style={btn} onClick={load} disabled={loading}>Refresh review</button></div>
  <section style={{...panel,background:"#211b0c"}}><strong style={{color:"#f0d477"}}>Important: review signals, not booked losses.</strong><p style={{...muted,marginBottom:0}}>The first version uses deterministic rules against your saved business records. Estimated rental exposure assumes the recorded daily rate and must be checked against extensions, returns and billing. Supplier price spread is per unit, not guaranteed savings. The detector never sends messages, changes invoices or makes payments.</p></section>
  {error&&<p style={{color:"#ff9999"}}>{error}</p>}
  {loading?<section style={panel}>Calculating organization-scoped findings…</section>:<>
   <div style={{display:"flex",gap:10,flexWrap:"wrap",marginBottom:14}}>
    {card("Review signals",totalSignals,"Across current records")}
    {card("Overdue receivables",money(findings.receivableBalance),findings.overdueReceivables.length+" unpaid document(s)")}
    {card("Overdue vendor bills",money(findings.payableBalance),findings.overduePayables.length+" document(s)")}
    {card("Potential rental exposure",money(findings.rentalExposure),findings.overdueRental.length+" overdue contract(s); verify")}
   </div>
   <section style={panel}><h2 style={{color:gold,marginTop:0}}>Cash collection & vendor review</h2>
    {findings.overdueReceivables.length?item("Overdue customer balances",money(findings.receivableBalance)+" across "+findings.overdueReceivables.length+" documents. Applied credits and payment reversals are included; review each account before collection.","high","Open receivables","accounts"): <p style={muted}>No overdue customer balances detected.</p>}
    {findings.overduePayables.length?item("Overdue vendor bills",money(findings.payableBalance)+" across "+findings.overduePayables.length+" documents. Confirm approval status and cash timing before paying.","normal","Open payables","accounts"): <p style={muted}>No overdue vendor bills detected.</p>}
    {findings.duplicateBills.length?item("Possible duplicate vendor bills",findings.duplicateBills.length+" vendor/reference/amount groups repeat. These are candidates only; verify source invoices before changing or paying.","high","Review bills","accounts"):null}
   </section>
   <section style={panel}><h2 style={{color:gold,marginTop:0}}>Service & estimate delays</h2>
    {findings.staleRepairs.length?item("Repair orders with no update for 7+ days",findings.staleRepairs.length+" active repair order(s) have not been updated in at least seven days. Check parts, approvals, technician assignment and customer status.","high","Open repair orders","repairs"): <p style={muted}>No stale active repair orders detected.</p>}
    {findings.staleEstimates.length?item("Draft estimates waiting 3+ days",findings.staleEstimates.length+" draft estimate(s) with a combined quoted value of "+money(findings.pendingEstimateValue)+". This is pending estimate value, not earned revenue.","normal","Review estimates","estimates"): <p style={muted}>No aging draft estimates detected.</p>}
   </section>
   <section style={panel}><h2 style={{color:gold,marginTop:0}}>Rental, inventory & purchasing</h2>
    {findings.overdueRental.length?item("Rental contracts past due",findings.overdueRental.length+" contract(s); estimated time extension value "+money(findings.rentalExposure)+" at recorded daily rates. Verify vehicle return, extensions and invoices.","high","Review rentals","rentals"): <p style={muted}>No overdue active rental contracts detected.</p>}
    {findings.agedVehicles.length?item("Inventory held 60+ days",findings.agedVehicles.length+" in-stock vehicle(s). Acquisition cost is not stored in the current vehicle record, so no profit/loss amount is inferred.","normal","Review inventory","vehicles"): <p style={muted}>No 60+ day in-stock vehicles detected.</p>}
    {findings.lowStock.length?item("Parts at or below reorder point",findings.lowStock.length+" active part(s), including "+findings.outOfStock.length+" with zero on-hand. Check open jobs and supplier lead times before ordering.","high","Review parts","parts"): <p style={muted}>No low-stock parts detected.</p>}
    {findings.quoteSpreads.length?findings.quoteSpreads.map(q=>item("Supplier price spread · "+q.part,money(q.spread)+" per unit between "+q.vendors+" current quotes (low "+money(q.low)+", high "+money(q.high)+"). Confirm fitment, delivery and return terms.","normal","Compare quotes","parts")): <p style={muted}>No comparable active supplier quote spreads detected.</p>}
   </section>
   <p style={muted}>Calculated {loadedAt?new Date(loadedAt).toLocaleString():"—"}. Findings are limited by the records and branch access available to this signed-in owner/admin. Missing data is not treated as zero savings.</p>
  </>}
 </div>;
}
