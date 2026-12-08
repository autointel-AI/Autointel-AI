import React,{useCallback,useEffect,useMemo,useState} from "react";

const gold="#d4af37",panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:16,marginBottom:14},field={width:"100%",boxSizing:"border-box",padding:10,background:"#090909",border:"1px solid #65501f",borderRadius:8,color:"#fff"},button={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:8,padding:"10px 14px",fontWeight:800,cursor:"pointer"};
const auctions=[
 {key:"manheim",name:"Manheim",group:"National wholesale",url:"https://www.manheim.com/",note:"Wholesale dealer auctions, digital lanes, condition reports and purchase history",api:"Official developer APIs exist; API access requires provider review and approval."},
 {key:"openlane_adesa",name:"OPENLANE / ADESA",group:"National wholesale",url:"https://www.openlane.com/",note:"Nationwide digital wholesale marketplace and ADESA auction network",api:"Provider-specific integration approval required."},
 {key:"acv",name:"ACV Auctions",group:"Digital wholesale",url:"https://www.acvauctions.com/",note:"Digital dealer auctions, condition information and purchase workflows",api:"API access and permitted use must be confirmed with ACV."},
 {key:"americas_auction",name:"America's Auto Auction",group:"Regional & national",url:"https://www.americasaa.com/",note:"Multiple auction locations and dealer lanes across the country",api:"Connection method to be confirmed with the auction group."},
 {key:"copart",name:"Copart",group:"Salvage & specialty",url:"https://www.copart.com/",note:"Salvage, clean-title and specialty vehicle auctions",api:"Dealer account and approved data access required."},
 {key:"iaai",name:"IAA",group:"Salvage & insurance",url:"https://www.iaai.com/",note:"Insurance, salvage and used vehicle auctions",api:"Dealer account and approved data access required."},
 {key:"servnet",name:"ServNet Auctions",group:"Independent auction network",url:"https://www.servnetauctions.com/",note:"Independent wholesale auction locations",api:"Feed or API availability must be confirmed per auction."},
 {key:"xlerate",name:"XLerate Group",group:"Independent auction network",url:"https://www.xlerategroup.com/",note:"Independent wholesale auction locations",api:"Feed or API availability must be confirmed per auction."},
 {key:"independent_custom",name:"Other / independent auction",group:"Custom connection",url:"",note:"Add a local or regional auction that your dealership already uses",api:"AutoIntel will review the provider's approved feed or integration option."}
];
const statusText={not_connected:"Not connected",requested:"Request submitted",approval_pending:"Provider approval pending",sandbox_testing:"Integration testing",connected:"Connected",paused:"Paused",rejected:"Not approved"};
const money=v=>v==null?"—":Number(v).toLocaleString("en-US",{style:"currency",currency:"USD",maximumFractionDigits:0});

export default function AuctionCenter({supabase,org,user,role="staff",onRefresh}){
 const [connections,setConnections]=useState([]),[inventory,setInventory]=useState([]),[search,setSearch]=useState(""),[auctionFilter,setAuctionFilter]=useState("all"),[busy,setBusy]=useState(false),[message,setMessage]=useState(""),[error,setError]=useState(""),[accountLabels,setAccountLabels]=useState({});
 const [pendingImport,setPendingImport]=useState(null);
 const canManage=["owner","admin"].includes(role);
 const load=useCallback(async()=>{
  if(!org?.id)return;
  setBusy(true);setError("");
  try{
   const [c,v]=await Promise.all([
    supabase.from("dealer_auction_connections").select("id,auction_key,status,account_label,enabled_for_search,last_sync_at,last_sync_status,last_sync_message").eq("organization_id",org.id),
    supabase.from("dealer_auction_inventory").select("id,auction_key,external_listing_id,auction_location,sale_type,vin,year,make,model,trim,mileage,announced_condition,current_bid,buy_now_price,sale_end_at,listing_url,photo_urls,last_seen_at,purchase_status,purchase_price,auction_fees,transport_cost,purchased_at,title_status,purchase_reference,imported_vehicle_id").eq("organization_id",org.id).order("last_seen_at",{ascending:false}).limit(300)
   ]);
   if(c.error)throw c.error;if(v.error)throw v.error;
   setConnections(c.data||[]);setInventory(v.data||[]);
  }catch(e){setError(e.message||"Auction workspace could not be loaded.");}
  finally{setBusy(false);}
 },[supabase,org?.id]);
 useEffect(()=>{load();},[load]);
 const connectionMap=useMemo(()=>Object.fromEntries(connections.map(x=>[x.auction_key,x])),[connections]);
 const requestConnection=async auction=>{
  if(!canManage)return;
  setBusy(true);setError("");setMessage("");
  try{
   const prior=connectionMap[auction.key];
   const accountLabel=(accountLabels[auction.key]||"").trim()||null;
   if(prior){
    if(prior.status!=="requested")throw new Error("This auction connection is already being processed. Contact AutoIntel support to change its provider status.");
    const {error:e}=await supabase.from("dealer_auction_connections").update({account_label:accountLabel,updated_at:new Date().toISOString()}).eq("id",prior.id).eq("organization_id",org.id);
    if(e)throw e;
   }else{
    const {error:e}=await supabase.from("dealer_auction_connections").insert({organization_id:org.id,auction_key:auction.key,auction_name:auction.name,status:"requested",connection_method:"provider_api",requested_by:user?.id||null,account_label:accountLabel,enabled_for_search:true});
    if(e)throw e;
   }
   setMessage(prior ? "Your pending connection request has been updated." : "Connection request saved. AutoIntel will use the provider-approved connection process; no auction password was collected.");
   await load();
  }catch(e){setError(e.message||"Could not submit the connection request.");}
  finally{setBusy(false);}
 };
 const toggleSearch=async auction=>{
  if(!canManage)return;
  const row=connectionMap[auction.key];if(!row)return;
  setBusy(true);setError("");
  try{const {error:e}=await supabase.from("dealer_auction_connections").update({enabled_for_search:!row.enabled_for_search,updated_at:new Date().toISOString()}).eq("id",row.id).eq("organization_id",org.id);if(e)throw e;await load();}
  catch(e){setError(e.message||"Could not update auction selection.");}finally{setBusy(false);}
 };
 const filtered=inventory.filter(v=>{
  const hay=[v.vin,v.year,v.make,v.model,v.trim,v.auction_location,v.announced_condition,v.external_listing_id].join(" ").toLowerCase();
  return (auctionFilter==="all"||v.auction_key===auctionFilter)&&(!search.trim()||hay.includes(search.trim().toLowerCase()));
 });
 const importPurchasedVehicle=async listing=>{
  if(!canManage||!listing?.vin||!user?.id)return;
  setBusy(true);setError("");setMessage("");
  try{
   let vehicleId=listing.imported_vehicle_id||null;
   if(!vehicleId){
    const existing=await supabase.from("vehicles").select("id").eq("organization_id",org.id).eq("vin",listing.vin).maybeSingle();
    if(existing.error)throw existing.error;
    vehicleId=existing.data?.id||null;
   }
   if(!vehicleId){
    const inserted=await supabase.from("vehicles").insert({
     organization_id:org.id,vin:listing.vin,year:listing.year,make:listing.make,model:listing.model,trim:listing.trim,
     mileage:listing.mileage,status:"in_stock",created_by:user.id,
     notes:["Purchased through "+(auctions.find(a=>a.key===listing.auction_key)?.name||listing.auction_key),
       listing.auction_location?"Auction location: "+listing.auction_location:null,
       listing.purchase_reference?"Auction reference: "+listing.purchase_reference:null,
       listing.purchase_price!=null?"Purchase price: "+money(listing.purchase_price):null,
       listing.auction_fees!=null?"Auction fees: "+money(listing.auction_fees):null,
       listing.transport_cost!=null?"Transport: "+money(listing.transport_cost):null,
       listing.title_status?"Title status: "+listing.title_status:null].filter(Boolean).join("\n")
    }).select("id").single();
    if(inserted.error)throw inserted.error;
    vehicleId=inserted.data.id;
   }
   const linked=await supabase.from("dealer_auction_inventory").update({
    imported_vehicle_id:vehicleId,purchase_status:"imported",purchased_at:listing.purchased_at||new Date().toISOString(),updated_at:new Date().toISOString()
   }).eq("id",listing.id).eq("organization_id",org.id);
   if(linked.error)throw linked.error;
   setPendingImport(null);setMessage("Vehicle added to AutoIntel inventory and linked to its auction listing.");
   await load();if(onRefresh)await onRefresh();
  }catch(e){setError(e.message||"Could not add the purchased vehicle to AutoIntel inventory.");}
  finally{setBusy(false);}
 };

 const connectedCount=connections.filter(x=>x.status==="connected").length;
 const selectedCount=connections.filter(x=>x.enabled_for_search).length;
 return <main>
  <h1 style={{color:gold,fontSize:28,margin:"0 0 6px"}}>Auction Center</h1>
  <p style={{color:"#aaa",marginTop:0}}>Connect the auctions your dealership already uses. Search authorized auction inventory from one AutoIntel workspace and bring purchased vehicles into your dealership inventory.</p>
  <div style={{display:"flex",gap:10,flexWrap:"wrap",margin:"16px 0"}}>
   {[["Auction connections",connections.length],["Connected auctions",connectedCount],["Selected for search",selectedCount],["Imported into inventory",inventory.filter(v=>v.imported_vehicle_id).length]].map(([label,value])=><div key={label} style={{...panel,flex:"1 1 150px",margin:0}}><div style={{color:"#aaa",fontSize:12}}>{label}</div><strong style={{display:"block",fontSize:26,color:gold,marginTop:5}}>{value}</strong></div>)}
  </div>
  {message&&<div role="status" style={{...panel,color:"#b8e5bd"}}>{message}</div>}
  {error&&<div role="alert" style={{...panel,color:"#ff9999"}}>{error}</div>}
  <section style={panel}>
   <h2 style={{color:gold,fontSize:19,margin:"0 0 5px"}}>Choose your auction sources</h2>
   <p style={{color:"#aaa",fontSize:12,marginTop:0}}>Pick only the auctions your dealership wants in its search results. Each dealership manages its own account connection and permissions.</p>
   <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(245px,1fr))",gap:10}}>
    {auctions.map(a=>{
     const row=connectionMap[a.key],status=row?.status||"not_connected";
     return <article key={a.key} style={{background:"#0c0c0c",border:"1px solid #493a1b",borderRadius:10,padding:13,display:"flex",flexDirection:"column",gap:7}}>
      <div style={{display:"flex",justifyContent:"space-between",gap:8,alignItems:"start"}}><strong style={{color:gold}}>{a.name}</strong><span style={{fontSize:10,color:status==="connected"?"#9ed8a5":"#e5c875",textAlign:"right"}}>{statusText[status]}</span></div>
      <span style={{fontSize:10,color:"#aaa"}}>{a.group}</span>
      <p style={{color:"#bbb",fontSize:12,margin:"2px 0",minHeight:48}}>{a.note}</p>
      <p style={{color:"#888",fontSize:11,margin:"0 0 4px"}}>{a.api}</p>
      {row?.account_label&&<div style={{fontSize:11,color:"#aaa"}}>Account label: {row.account_label}</div>}
      {canManage&&<label style={{fontSize:11,color:gold}}>Optional account nickname<input value={accountLabels[a.key]??row?.account_label??""} onChange={e=>setAccountLabels(s=>({...s,[a.key]:e.target.value}))} placeholder="e.g. Main dealership account" style={{...field,marginTop:5}}/></label>}
      <div style={{display:"flex",gap:7,flexWrap:"wrap",marginTop:"auto"}}>
       {a.url&&<a href={a.url} target="_blank" rel="noopener noreferrer" style={{color:"#f0d477",fontSize:11,padding:"8px 2px"}}>Auction website ↗</a>}
       {canManage&&status!=="connected"&&<button disabled={busy||["requested","approval_pending","sandbox_testing"].includes(status)} onClick={()=>requestConnection(a)} style={{...button,padding:"8px 10px",fontSize:11}}>{busy?"Saving…":status==="rejected"?"Request review":"Connect my account"}</button>}
       {canManage&&row&&status==="connected"&&<button disabled={busy} onClick={()=>toggleSearch(a)} style={{background:"#1a1a1a",border:"1px solid #65501f",borderRadius:7,color:"#eee",padding:"8px 10px",fontSize:11}}>{row.enabled_for_search?"Included in search":"Excluded from search"}</button>}
      </div>
     </article>;
    })}
   </div>
   {!canManage&&<p style={{color:"#999",fontSize:12}}>You can view dealership auction connections. Ask an owner or admin to connect another auction.</p>}
  </section>
  <section style={panel}>
   <div style={{display:"flex",justifyContent:"space-between",gap:10,alignItems:"center",flexWrap:"wrap"}}><div><h2 style={{color:gold,fontSize:19,margin:"0 0 4px"}}>Unified auction inventory</h2><p style={{color:"#aaa",fontSize:12,margin:0}}>Authorized auction listings appear here after each provider approves and enables the connection.</p></div><button type="button" onClick={load} disabled={busy} style={{...button,padding:"8px 12px"}}>{busy?"Loading…":"Refresh"}</button></div>
   <div style={{display:"flex",gap:8,flexWrap:"wrap",margin:"14px 0"}}><input value={search} onChange={e=>setSearch(e.target.value)} placeholder="Search VIN, make, model, auction…" style={{...field,flex:"1 1 240px"}}/><select value={auctionFilter} onChange={e=>setAuctionFilter(e.target.value)} style={{...field,width:"auto",minWidth:170}}><option value="all">All auction sources</option>{auctions.map(a=><option key={a.key} value={a.key}>{a.name}</option>)}</select></div>
   {pendingImport&&<div style={{...panel,borderColor:"#a98735"}}><strong style={{color:gold}}>Confirm auction purchase</strong><p style={{color:"#ddd",fontSize:13}}>Confirm that your dealership has purchased {[pendingImport.year,pendingImport.make,pendingImport.model].filter(Boolean).join(" ")} (VIN {pendingImport.vin}). AutoIntel will add it to Vehicle Inventory and link the auction record. If the VIN is already in your inventory, AutoIntel will link the existing vehicle instead of creating a duplicate.</p><div style={{display:"flex",gap:8}}><button type="button" disabled={busy} onClick={()=>importPurchasedVehicle(pendingImport)} style={button}>{busy?"Adding…":"Confirm & add to inventory"}</button><button type="button" disabled={busy} onClick={()=>setPendingImport(null)} style={{background:"#222",color:"#ddd",border:"1px solid #65501f",borderRadius:8,padding:"10px 14px"}}>Cancel</button></div></div>}
   {filtered.length?<div style={{overflowX:"auto"}}><table style={{width:"100%",borderCollapse:"collapse",minWidth:900}}><thead><tr>{["Vehicle","VIN","Auction / location","Mileage","Condition","Current bid","Buy now","Purchase status","Listing","AutoIntel"].map(x=><th key={x} style={{textAlign:"left",padding:9,color:gold,borderBottom:"1px solid #57451d",fontSize:12}}>{x}</th>)}</tr></thead><tbody>{filtered.map(v=><tr key={v.id} style={{borderBottom:"1px solid #302817"}}><td style={{padding:9}}>{[v.year,v.make,v.model,v.trim].filter(Boolean).join(" ")}</td><td style={{padding:9,fontSize:11}}>{v.vin||"—"}</td><td style={{padding:9}}>{auctions.find(a=>a.key===v.auction_key)?.name||v.auction_key}<div style={{fontSize:11,color:"#999"}}>{v.auction_location||"—"}</div></td><td style={{padding:9}}>{v.mileage?.toLocaleString?.()??"—"}</td><td style={{padding:9}}>{v.announced_condition||"—"}</td><td style={{padding:9}}>{money(v.current_bid)}</td><td style={{padding:9}}>{money(v.buy_now_price)}</td><td style={{padding:9}}>{v.purchase_status||"listing"}{v.purchase_price!=null?<div style={{fontSize:11,color:"#999"}}>Paid: {money(v.purchase_price)}</div>:null}</td><td style={{padding:9}}>{v.listing_url?<a href={v.listing_url} target="_blank" rel="noopener noreferrer" style={{color:"#f0d477"}}>Open ↗</a>:"—"}</td><td style={{padding:9}}>{v.imported_vehicle_id?<span style={{color:"#9ed8a5",fontSize:11}}>In inventory</span>:canManage&&v.vin?<button type="button" disabled={busy} onClick={()=>setPendingImport(v)} style={{...button,padding:"7px 9px",fontSize:11}}>Add purchased vehicle</button>:"—"}</td></tr>)}</tbody></table></div>:<div style={{padding:20,textAlign:"center",background:"#0b0b0b",borderRadius:9,color:"#aaa"}}><strong style={{display:"block",color:"#eee",marginBottom:6}}>No auction listings have synced yet</strong>Once an auction provider approves the connection and enables inventory access, its eligible listings will appear here. Your team can then review vehicles before adding purchases to dealership inventory.</div>}
  </section>
  <p style={{color:"#777",fontSize:11}}>Security: AutoIntel does not ask dealers to paste auction passwords into this screen. Provider credentials and live inventory access require approved OAuth/API/feed authorization and secure server-side storage. A connection request does not mean a live integration is active.</p>
 </main>;
}
