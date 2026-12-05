import React from "react";
import MobileVinScanner from "./MobileVinScanner";

const gold="#d4af37";
const panel={background:"#151515",border:"1px solid #40351f",borderRadius:13,padding:16};
const actions=[
  {label:"Scan a VIN",detail:"Find a vehicle and its connected history accounts",section:"vehicles",symbol:"⌕"},
  {label:"Browse auctions",detail:"Search connected auction inventory",section:"auctions",symbol:"⚑"},
  {label:"Find a part",detail:"Search stock, diagrams and supplier access",section:"parts",symbol:"⚙"},
  {label:"Start collision intake",detail:"Photograph damage and prepare an estimate",section:"collision",symbol:"▧"},
  {label:"Open repair orders",detail:"Track active shop work",section:"repairs",symbol:"🔧"},
  {label:"Manage rentals",detail:"Bookings, contracts and vehicle availability",section:"rentals",symbol:"🚗"},
  {label:"Dispatch tow jobs",detail:"Review requests and assign drivers",section:"tow",symbol:"🚚"},
  {label:"Manage customers",detail:"Customer profiles and communication",section:"customers",symbol:"♙"},
];

export default function WorkspaceDashboard({org,data={},orgType="dealer",role="staff",jobTitle="Employee",onNavigate=()=>{},onStartForm=()=>{},onVinScan=async()=>{}}){
 const isShop=["body_shop","mechanic_shop"].includes(orgType);
 const isFleet=["rental_company","fleet","towing_company"].includes(orgType);
 const metrics=isShop?[["Open estimates",(data.estimates||[]).filter(x=>x.status!=="closed").length,"estimates"],["Repair orders",(data.repairs||[]).length,"repairs"],["Parts in use","Open parts & purchasing","parts"]]:isFleet?[["Vehicles",(data.vehicles||[]).length,"vehicles"],["Rental contracts",(data.rentals||[]).length,"rentals"],["Tow jobs",(data.towJobs||[]).length,"tow"]]:[["Vehicles in inventory",(data.vehicles||[]).length,"vehicles"],["Repair orders",(data.repairs||[]).length,"repairs"],["Estimates",(data.estimates||[]).length,"estimates"],["Rental contracts",(data.rentals||[]).length,"rentals"]];
 const shortcuts=orgType==="body_shop"?actions.filter(x=>["collision","parts","repairs","customers"].includes(x.section)):orgType==="mechanic_shop"?actions.filter(x=>["parts","repairs","customers"].includes(x.section)):orgType==="rental_company"?actions.filter(x=>["vehicles","rentals","customers"].includes(x.section)):orgType==="towing_company"?actions.filter(x=>["tow","customers"].includes(x.section)):orgType==="fleet"?actions.filter(x=>["vehicles","repairs","rentals","tow","customers"].includes(x.section)):actions;
 const showCollision=["dealer","body_shop"].includes(orgType);
 return <section style={{color:"#fff"}}>
  <div style={{...panel,background:"linear-gradient(120deg,#17130a,#101010 60%,#241c0c)",borderColor:"#72591f",padding:22,marginBottom:16}}>
   <div style={{color:"#f0d477",fontSize:10,fontWeight:800,letterSpacing:1.6}}>AUTOINTEL AI · COMMAND CENTER</div>
   <h1 style={{fontSize:28,margin:"9px 0 5px"}}>Good to see you.</h1>
   <div style={{display:"flex",gap:7,flexWrap:"wrap",margin:"8px 0 10px"}}><span style={{fontSize:11,color:"#f0d477",border:"1px solid #72591f",borderRadius:20,padding:"4px 9px"}}>{jobTitle}</span><span style={{fontSize:11,color:"#bbb",border:"1px solid #444",borderRadius:20,padding:"4px 9px"}}>{role==="owner"?"Owner access":role==="admin"?"Company admin access":"Employee access"}</span></div>
   <p style={{color:"#b9b9b9",margin:0}}>Your {org?.name||"business"} workspace. Your available tools are based on your assigned role and company permissions.</p>
   <div style={{display:"flex",gap:8,flexWrap:"wrap",marginTop:17}}>
    <button type="button" onClick={()=>onNavigate("vehicles")} style={{background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:8,padding:"11px 14px",fontWeight:800,cursor:"pointer"}}>Find a vehicle</button>
    {showCollision&&<button type="button" onClick={()=>onNavigate("collision")} style={{background:"#211b0d",color:"#f0d477",border:"1px solid #765c20",borderRadius:8,padding:"11px 14px",fontWeight:700,cursor:"pointer"}}>Photo damage / estimate</button>}
    <button type="button" onClick={()=>onNavigate("tasks")} style={{background:"#111",color:"#ddd",border:"1px solid #514321",borderRadius:8,padding:"11px 14px",fontWeight:700,cursor:"pointer"}}>View tasks</button>
   </div>
  </div>
  <div style={{marginBottom:18}}><MobileVinScanner onScan={onVinScan}/></div>
  <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(160px,1fr))",gap:10,marginBottom:18}}>
   {metrics.map(([title,value,section])=><button key={title} type="button" onClick={()=>onNavigate(section)} style={{...panel,textAlign:"left",cursor:"pointer",color:"#fff"}}>
    <div style={{fontSize:11,color:"#aaa"}}>{title}</div><strong style={{display:"block",fontSize:26,color:gold,marginTop:8}}>{value}</strong><div style={{fontSize:11,color:"#8f8f8f",marginTop:5}}>Open workspace →</div>
   </button>)}
  </div>
  <div style={{display:"flex",justifyContent:"space-between",alignItems:"end",gap:10,flexWrap:"wrap",marginBottom:10}}>
   <div><h2 style={{fontSize:19,margin:"0 0 4px"}}>Where do you want to go?</h2><p style={{fontSize:12,color:"#999",margin:0}}>Common actions are one tap away.</p></div>
   <span style={{fontSize:11,color:"#9d8955"}}>Choose a department below</span>
  </div>
  <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(220px,1fr))",gap:10}}>
   {shortcuts.map(item=><button key={item.section} type="button" onClick={()=>onNavigate(item.section)} style={{...panel,textAlign:"left",cursor:"pointer",display:"flex",gap:12,alignItems:"flex-start",minHeight:90}}>
    <span aria-hidden="true" style={{display:"grid",placeItems:"center",width:36,height:36,flex:"0 0 36px",borderRadius:10,background:"#2a210d",color:gold,fontSize:20}}>{item.symbol}</span>
    <span><strong style={{display:"block",color:"#f3d77d",fontSize:14}}>{item.label}</strong><span style={{display:"block",color:"#999",fontSize:11,lineHeight:1.5,marginTop:5}}>{item.detail}</span></span>
   </button>)}
  </div>
  <div style={{...panel,marginTop:16,display:"flex",alignItems:"center",justifyContent:"space-between",gap:12,flexWrap:"wrap"}}>
   <div><strong style={{color:gold}}>Need to create something?</strong><div style={{color:"#999",fontSize:12,marginTop:4}}>Start a new record without hunting through menus.</div></div>
   <div style={{display:"flex",gap:7,flexWrap:"wrap"}}>
    <button type="button" onClick={()=>onStartForm("vehicle")} style={{background:"#211b0d",color:"#f0d477",border:"1px solid #765c20",borderRadius:8,padding:"9px 11px",cursor:"pointer"}}>+ Vehicle</button>
    <button type="button" onClick={()=>onStartForm("repair")} style={{background:"#211b0d",color:"#f0d477",border:"1px solid #765c20",borderRadius:8,padding:"9px 11px",cursor:"pointer"}}>+ Repair order</button>
    <button type="button" onClick={()=>onStartForm("estimate")} style={{background:"#211b0d",color:"#f0d477",border:"1px solid #765c20",borderRadius:8,padding:"9px 11px",cursor:"pointer"}}>+ Estimate</button>
   </div>
  </div>
 </section>;
}
