import React,{useMemo,useState} from "react";

const panel={background:"#101010",border:"1px solid #57451d",borderRadius:10,padding:12,margin:"12px 0"};
const input={width:"100%",boxSizing:"border-box",padding:10,background:"#090909",border:"1px solid #65501f",borderRadius:8,color:"#fff"};
const money=n=>"$"+Number(n||0).toLocaleString("en-US",{minimumFractionDigits:2,maximumFractionDigits:2});
const title=s=>String(s||"").replace(/_/g," ").replace(/\\b\\w/g,x=>x.toUpperCase());

export default function UnifiedPartsSearch({items=[],supplierQuotes=[],onAddToPurchaseOrder,canPurchase=false}){
 const [query,setQuery]=useState("");
 const [kind,setKind]=useState("all");
 const [availability,setAvailability]=useState("all");
 const [expanded,setExpanded]=useState("");
 const rows=useMemo(()=>{
  const term=query.trim().toLowerCase();
  return items.map(item=>{
   const quotes=supplierQuotes.filter(q=>q.inventory_item_id===item.id);
   const haystack=[item.description,item.sku,item.part_number,item.category,...quotes.flatMap(q=>[q.vendor_name,q.vendor_part_number,q.part_type,q.notes])].filter(Boolean).join(" ").toLowerCase();
   const matches=!term||haystack.includes(term);
   const filtered=quotes.filter(q=>(kind==="all"||q.part_type===kind)&&(availability==="all"||q.availability===availability));
   return {item,quotes:filtered,hasMatch:matches&&(!term||filtered.length>0||[item.description,item.sku,item.part_number,item.category].filter(Boolean).join(" ").toLowerCase().includes(term))};
  }).filter(x=>x.hasMatch).sort((a,b)=>String(a.item.description||"").localeCompare(String(b.item.description||"")));
 },[items,supplierQuotes,query,kind,availability]);
 return <section style={panel}>
  <div style={{display:"flex",justifyContent:"space-between",gap:8,flexWrap:"wrap",alignItems:"center"}}>
   <div><h2 style={{color:"#d4af37",fontSize:18,margin:"0 0 4px"}}>Unified Parts Search</h2><p style={{color:"#999",fontSize:11,margin:0}}>Search inventory and recorded supplier quotes together by description, OEM/dealer part number, SKU, supplier or supplier part number.</p></div>
   <strong style={{color:"#d4af37",fontSize:12}}>{rows.length} matching parts</strong>
  </div>
  <label style={{display:"block",color:"#d4af37",fontSize:11,marginTop:12}}>Search all parts categories<input value={query} onChange={e=>setQuery(e.target.value)} placeholder="e.g. bumper, 12345-AB, SKU, supplier part number…" style={{...input,marginTop:5}} /></label>
  <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(150px,1fr))",gap:8,marginTop:8}}>
   <label style={{color:"#d4af37",fontSize:11}}>Part type<select value={kind} onChange={e=>setKind(e.target.value)} style={{...input,marginTop:5}}><option value="all">All types</option><option value="oem">OEM</option><option value="aftermarket">Aftermarket</option><option value="recycled">Recycled</option><option value="unknown">Unclassified</option></select></label>
   <label style={{color:"#d4af37",fontSize:11}}>Availability<select value={availability} onChange={e=>setAvailability(e.target.value)} style={{...input,marginTop:5}}><option value="all">Any availability</option><option value="in_stock">In stock</option><option value="limited">Limited</option><option value="backorder">Backorder</option><option value="unavailable">Unavailable</option><option value="unknown">Not confirmed</option></select></label>
  </div>
  <div style={{marginTop:10,display:"grid",gap:8}}>
   {rows.map(({item,quotes})=><article key={item.id} style={{border:"1px solid #403316",borderRadius:8,padding:10}}>
    <div style={{display:"flex",justifyContent:"space-between",gap:8,flexWrap:"wrap",alignItems:"center"}}>
     <div><strong style={{color:"#e5c76b"}}>{item.description||"Unnamed part"}</strong><div style={{fontSize:10,color:"#999",marginTop:3}}>SKU: {item.sku||"—"} · Dealer/OEM #: {item.part_number||"Not recorded"} · Category: {item.category||"Unclassified"}</div><div style={{fontSize:10,color:"#999"}}>On hand: {Number(item.on_hand||0)} · {quotes.length} matching supplier quote(s)</div></div>
     <div style={{display:"flex",gap:7,alignItems:"center"}}>{canPurchase&&<button type="button" onClick={()=>onAddToPurchaseOrder?.(item)} style={{background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:7,padding:"7px 10px",fontWeight:800,cursor:"pointer"}}>Add to draft PO</button>}<button type="button" onClick={()=>setExpanded(x=>x===item.id?"":item.id)} style={{background:"#282318",color:"#e4c45d",border:"1px solid #57451d",borderRadius:7,padding:"7px 10px",cursor:"pointer"}}>{expanded===item.id?"Hide quotes":"View quotes"}</button></div>
    </div>
    {expanded===item.id&&<div style={{marginTop:9,borderTop:"1px solid #403316",paddingTop:8}}>
     {quotes.length?quotes.map(q=><div key={q.id} style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(130px,1fr))",gap:6,padding:"7px 0",borderBottom:"1px solid #292319",fontSize:11}}>
      <div><strong>{q.vendor_name||"Supplier"}</strong><div style={{color:"#999"}}>{q.vendor_part_number||"Supplier part # not recorded"}</div></div>
      <div><strong style={{color:"#d4af37"}}>{money(q.unit_price)}</strong><div style={{color:"#999"}}>{title(q.part_type||"unknown")}</div></div>
      <div>{title(q.availability||"unknown")}<div style={{color:"#999"}}>{q.delivery_days==null?"ETA unknown":q.delivery_days+" day(s)"}</div></div>
      <div>{q.return_policy||"Return terms not recorded"}<div style={{color:"#999"}}>{q.source==="manual"?"Manually recorded":"Source: "+(q.source||"unverified")}</div></div>
     </div>):<p style={{color:"#999",fontSize:11}}>No quotes match these filters. Clear filters to see other recorded quotes.</p>}
    </div>}
   </article>)}
   {!rows.length&&<p style={{color:"#999",fontSize:12,padding:8}}>No matching inventory parts. Try a different part number, description, supplier or category.</p>}
  </div>
  <p style={{color:"#777",fontSize:10,marginBottom:0}}>Quote records are not live provider inventory. Confirm fitment, current stock, total charges and return terms with the supplier before approval.</p>
 </section>;
}
