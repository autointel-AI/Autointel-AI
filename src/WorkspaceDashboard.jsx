import React from "react";

const gold="#d4af37";
const panel={background:"#151515",border:"1px solid #40351f",borderRadius:13,padding:16};
const actions=[
  {label:"Scan a VIN",detail:"Find a vehicle and its connected history accounts",section:"vehicles",symbol:"⌕"},
  {label:"Browse auctions",detail:"Search connected auction inventory",section:"auctions",symbol:"⚑"},
  {label:"Find a part",detail:"Search stock, diagrams and supplier access",section:"parts",symbol:"⚙"},
  {label:"Start collision intake",detail:"Photograph damage and prepare an estimate",section:"collision",symbol:"▧"},
  {label:"Open repair orders",detail:"Track active shop work",section:"repairs",symbol:"🔧"},
  {label:"Manage customers",detail:"Customer profiles and communication",section:"customers",symbol:"♙"},
];

export default function WorkspaceDashboard({org,data={},orgType="dealer",role="staff",jobTitle="Employee",onNavigate=()=>{},onStartForm=()=>{}}){
 const isShop=["body_shop","mechanic_shop"].includes(orgType);
 const isFleet=["rental_company","fleet","towing_company"].includes(orgType);
 const metrics=isShop?[["Open estimates",(data.estimates||[]).filter(x=>x.status!=="closed").length,"estimates"],["Repair orders",(data.repairs||[]).length,"repairs"],["Parts in use","Open parts & purchasing","parts"]]:isFleet?[["Vehicles",(data.vehicles||[]).length,"vehicles"],["Rental contracts",(data.rentals||[]).length,"rentals"],["Tow jobs",(data.towJobs||[]).length,"tow"]]:[["Vehicles in inventory",(data.vehicles||[]).length,"vehicles"],["Repair orders",(data.repairs||[]).length,"repairs"],["Estimates",(data.estimates||[]).length,"estimates"],["Rental contracts",(data.rentals||[]).length,"rentals"]];
 const shortcuts=orgType==="body_shop"?actions.filter(x=>["collision","parts","repairs","customers"].includes(x.section)):orgType==="mechanic_shop"?actions.filter(x=>["parts","repairs","customers"].includes(x.section)):isFleet?actions.filter(x=>["vehicles","repairs","customers"].includes(x.section)):actions;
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
  {(()=>{
   const workByType={
    dealer:{label:"Open your first repair order",detail:"Start tracking a vehicle that needs work.",section:"repairs",done:(data.repairs||[]).length>0},
    body_shop:{label:"Start your first collision estimate",detail:"Open the collision workspace to begin an estimate.",section:"collision",done:(data.estimates||[]).length>0},
    mechanic_shop:{label:"Create your first repair order",detail:"Record the customer's concern and work to perform.",section:"repairs",done:(data.repairs||[]).length>0},
    rental_company:{label:"Create your first rental",detail:"Set up a rental using a vehicle in your fleet.",section:"rentals",done:(data.rentals||[]).length>0},
    towing_company:{label:"Create your first dispatch job",detail:"Record a pickup and assign a driver or truck.",section:"tow",done:(data.towJobs||[]).length>0},
    fleet:{label:"Schedule your first maintenance job",detail:"Start tracking service work for a fleet vehicle.",section:"repairs",done:(data.repairs||[]).length>0}
   };
   const work=workByType[orgType]||workByType.dealer;
   const firstAsset=orgType==="towing_company"
    ?{label:"Add your first tow truck",detail:"Register a truck so dispatch can assign equipment.",section:"tow",done:(data.towTrucks||[]).length>0}
    :{label:"Add your first vehicle",detail:"Create a vehicle record or scan its VIN.",section:"vehicles",done:(data.vehicles||[]).length>0};
   const steps=[
    firstAsset,
    {label:"Add your first customer",detail:"Create or import a customer profile.",section:"customers",done:(data.customers||[]).length>0},
    {...work}
   ];
   const completed=steps.filter(x=>x.done).length;
   if(completed===steps.length)return null;
   return <div style={{...panel,marginBottom:18,borderColor:"#72591f",background:"linear-gradient(135deg,#17130a,#101010)"}}>
    <div style={{display:"flex",justifyContent:"space-between",alignItems:"center",gap:10,flexWrap:"wrap"}}>
     <div><div style={{fontSize:10,color:"#f0d477",fontWeight:800,letterSpacing:1.4}}>YOUR FIRST STEPS</div><h2 style={{fontSize:19,margin:"6px 0 4px"}}>Let’s get your business up and running.</h2><p style={{fontSize:12,color:"#aaa",margin:0}}>Complete these simple steps at your own pace. You can come back anytime.</p></div>
     <strong style={{color:gold,fontSize:14}}>{completed} of 3 complete</strong>
    </div>
    <div role="progressbar" aria-label="Setup progress" aria-valuemin={0} aria-valuemax={3} aria-valuenow={completed} style={{height:6,background:"#302817",borderRadius:8,overflow:"hidden",margin:"15px 0"}}>
     <div style={{height:"100%",width:(completed/3*100)+"%",background:gold,transition:"width .2s"}}/>
    </div>
    <div style={{display:"grid",gap:8}}>
     {steps.map((step,index)=><div key={step.label} style={{display:"flex",alignItems:"center",gap:11,padding:11,borderRadius:10,background:"#0d0d0d",border:"1px solid "+(step.done?"#514321":"#34302a")}}>
      <span aria-hidden="true" style={{width:25,height:25,flex:"0 0 25px",display:"grid",placeItems:"center",borderRadius:"50%",background:step.done?"#263b2b":"#29220f",color:step.done?"#a8e0b0":gold,fontWeight:800}}>{step.done?"✓":index+1}</span>
      <span style={{flex:1,minWidth:0}}><strong style={{display:"block",fontSize:13,color:step.done?"#a8e0b0":"#f2f2f2",textDecoration:step.done?"line-through":"none"}}>{step.label}</strong><span style={{display:"block",fontSize:11,color:"#999",marginTop:3}}>{step.detail}</span></span>
      {!step.done&&<button type="button" onClick={()=>onNavigate(step.section)} style={{background:"#2a210d",color:"#f0d477",border:"1px solid #765c20",borderRadius:8,padding:"8px 10px",fontSize:12,fontWeight:700,cursor:"pointer",whiteSpace:"nowrap"}}>Start</button>}
     </div>)}
    </div>
   </div>;
  })()}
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
