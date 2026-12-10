import React from "react";

const gold = "#d4af37";
const panel = { background:"#151515", border:"1px solid #40351f", borderRadius:13, padding:16 };
const button = { borderRadius:9, padding:"12px 14px", fontWeight:800, cursor:"pointer", minHeight:44 };
const businessActions = {
  dealer: [
    ["Scan a VIN / add vehicle","Decode a VIN and add it to inventory.","vehicles","⌕"],
    ["Review inventory","Find vehicles, photos and listing details.","vehicles","▣"],
    ["Appraise a vehicle","Open appraisal and pricing tools.","appraisal_pricing","$"],
    ["Find parts","Search parts, stock and purchasing.","parts","⚙"],
    ["Start a repair","Create and track a repair order.","repairs","🔧"],
    ["View customers","Find customer records and activity.","customers","♙"],
    ["GPS & fleet tracking","Open provider setup and location visibility.","gps","⌖"],
  ],
  body_shop: [
    ["Start collision intake","Review damage photos and prepare an estimate.","collision","▧"],
    ["Create an estimate","Build a repair estimate for a customer.","estimates","$"],
    ["Find parts","Search parts and purchasing.","parts","⚙"],
    ["Track repairs","Open repair orders and shop work.","repairs","🔧"],
    ["Schedule service","Manage upcoming shop work.","service_schedule","◷"],
    ["View customers","Find customer records and activity.","customers","♙"],
    ["GPS & fleet tracking","Open provider setup and location visibility.","gps","⌖"],
  ],
  mechanic_shop: [
    ["Create a repair order","Record a customer concern and work to perform.","repairs","🔧"],
    ["Schedule service","Manage upcoming shop work.","service_schedule","◷"],
    ["Scan / add a vehicle","Decode a VIN and add vehicle details.","vehicles","⌕"],
    ["Find parts","Search parts and purchasing.","parts","⚙"],
    ["Create an estimate","Prepare a repair estimate.","estimates","$"],
    ["View customers","Find customer records and activity.","customers","♙"],
    ["GPS & fleet tracking","Open provider setup and location visibility.","gps","⌖"],
  ],
  rental_company: [
    ["Create a rental","Start a rental contract for a fleet vehicle.","rentals","▣"],
    ["View fleet vehicles","Review vehicle records and availability.","vehicles","⌕"],
    ["Vehicle inspections","Record vehicle condition and inspections.","inspections","✓"],
    ["View customers","Find renter profiles and details.","customers","♙"],
    ["Schedule service","Keep rental vehicles maintained.","service_schedule","◷"],
    ["Review subscriptions","Check available workspace modules.","subscriptions","◇"],
    ["GPS & fleet tracking","Open provider setup and location visibility.","gps","⌖"],
  ],
  towing_company: [
    ["Create a dispatch job","Record pickup, destination and job details.","tow","↗"],
    ["Manage drivers & trucks","Open your tow fleet and dispatch tools.","tow","▣"],
    ["Find customers","Look up customer contact details.","customers","♙"],
    ["Join the provider network","Manage your AutoIntel network profile.","network","◎"],
    ["GPS & fleet tracking","Open provider setup and location visibility.","gps","⌖"],
  ],
  fleet: [
    ["View fleet vehicles","Review your vehicles and records.","vehicles","⌕"],
    ["Schedule maintenance","Create and track repair work.","service_schedule","◷"],
    ["Create a repair order","Record service needs and work performed.","repairs","🔧"],
    ["Manage rentals","Review rental or loaner activity.","rentals","▣"],
    ["Inspect a vehicle","Record vehicle condition.","inspections","✓"],
    ["Find parts","Search parts and purchasing.","parts","⚙"],
    ["GPS & fleet tracking","Open provider setup and location visibility.","gps","⌖"],
  ],
  finance_company: [
    ["Review financial intelligence","Open financing, balances and company financial insights.","finance","$"],
    ["Manage receivables & payables","Review invoices, bills and account balances.","accounts","⇄"],
    ["Collections & payments","Track payments, collections and account follow-up.","collections","$"],
    ["View customers","Find customer accounts and activity.","customers","♙"],
  ],
};
const metricConfig = {
  dealer: [["Inventory vehicles","vehicles"],["Repair orders","repairs"],["Estimates","estimates"],["Customers","customers"]],
  body_shop: [["Open estimates","estimates"],["Repair orders","repairs"],["Customers","customers"]],
  mechanic_shop: [["Repair orders","repairs"],["Estimates","estimates"],["Customers","customers"]],
  rental_company: [["Fleet vehicles","vehicles"],["Rental contracts","rentals"],["Customers","customers"]],
  towing_company: [["Tow jobs","towJobs"],["Drivers","towDrivers"],["Trucks","towTrucks"]],
  fleet: [["Fleet vehicles","vehicles"],["Repair orders","repairs"],["Rental contracts","rentals"]],
  finance_company: [["Customers","customers"]],
};
export default function WorkspaceDashboard({org,data={},orgType="dealer",role="staff",jobTitle="Employee",onNavigate=()=>{},onStartForm=()=>{}}) {
  const actions = businessActions[orgType] || businessActions.dealer;
  const metrics = metricConfig[orgType] || metricConfig.dealer;
  const setupSteps = orgType === "towing_company"
    ? [{label:"Add a tow truck",detail:"Register a truck for dispatch.",section:"tow",done:(data.towTrucks||[]).length>0},{label:"Add a driver",detail:"Add a driver to your dispatch team.",section:"tow",done:(data.towDrivers||[]).length>0},{label:"Create your first dispatch job",detail:"Record a pickup and destination.",section:"tow",done:(data.towJobs||[]).length>0}]
    : orgType === "finance_company"
      ? [{label:"Add your first customer",detail:"Create or import a customer account.",section:"customers",done:(data.customers||[]).length>0},{label:"Review financial intelligence",detail:"Open your company finance workspace.",section:"finance",done:false},{label:"Set up collections",detail:"Review payments and follow-up workflows.",section:"collections",done:false}]
      : [{label:"Add your first vehicle",detail:"Create a vehicle record or scan its VIN.",section:"vehicles",done:(data.vehicles||[]).length>0},{label:"Add your first customer",detail:"Create or import a customer profile.",section:"customers",done:(data.customers||[]).length>0},{label:orgType==="body_shop"?"Start a collision estimate":orgType==="rental_company"?"Create your first rental":orgType==="mechanic_shop"?"Create your first repair order":"Open your first repair order",detail:"Start your main day-to-day workflow.",section:orgType==="body_shop"?"collision":orgType==="rental_company"?"rentals":"repairs",done:orgType==="body_shop"?(data.estimates||[]).length>0:orgType==="rental_company"?(data.rentals||[]).length>0:(data.repairs||[]).length>0}];
  const completed=setupSteps.filter(x=>x.done).length;
  const greetingName=jobTitle||"Team member";
  return <section style={{color:"#fff",display:"grid",gap:18}}>
    <div style={{...panel,background:"linear-gradient(120deg,#17130a,#101010 60%,#241c0c)",borderColor:"#72591f",padding:22}}>
      <div style={{color:"#f0d477",fontSize:10,fontWeight:800,letterSpacing:1.6}}>AUTOINTEL AI · YOUR WORKSPACE</div>
      <h1 style={{fontSize:27,margin:"9px 0 5px"}}>Welcome back.</h1>
      <div style={{display:"flex",gap:7,flexWrap:"wrap",margin:"8px 0 10px"}}><span style={{fontSize:11,color:"#f0d477",border:"1px solid #72591f",borderRadius:20,padding:"4px 9px"}}>{greetingName}</span><span style={{fontSize:11,color:"#bbb",border:"1px solid #444",borderRadius:20,padding:"4px 9px"}}>{role==="owner"?"Owner access":role==="admin"?"Company admin access":"Employee access"}</span></div>
      <p style={{color:"#b9b9b9",margin:0}}>Here are the most useful things to do in {org?.name||"your company"} today.</p>
      <div style={{display:"flex",gap:8,flexWrap:"wrap",marginTop:17}}>
        <button type="button" onClick={()=>onNavigate(actions[0]?.[2]||"vehicles")} style={{...button,background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0}}>Start a task <span aria-hidden="true">→</span></button>
        <button type="button" onClick={()=>onNavigate("copilot")} style={{...button,background:"#211b0d",color:"#f0d477",border:"1px solid #765c20"}}>Ask AI Assist</button>
        {role==="owner"&&<button type="button" onClick={()=>onNavigate("executive")} style={{...button,background:"#111",color:"#ddd",border:"1px solid #514321"}}><span>Command Center</span><span style={{display:"block",fontSize:9,letterSpacing:1}}>COMMAND CENTER</span></button>}
      </div>
    </div>
    <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(145px,1fr))",gap:10}}>
      {metrics.map(([label,key])=><button key={key} type="button" onClick={()=>onNavigate(key==="towJobs"||key==="towDrivers"||key==="towTrucks"?"tow":key)} style={{...panel,textAlign:"left",cursor:"pointer",color:"#fff",minHeight:88}}>
        <span style={{fontSize:11,color:"#aaa"}}>{label}</span><strong style={{display:"block",fontSize:25,color:gold,marginTop:8}}>{(data[key]||[]).length}</strong><span style={{fontSize:11,color:"#8f8f8f"}}>View details →</span>
      </button>)}
    </div>
    {completed<setupSteps.length&&<div style={{...panel,borderColor:"#72591f",background:"linear-gradient(135deg,#17130a,#101010)"}}>
      <div style={{display:"flex",justifyContent:"space-between",alignItems:"center",gap:10,flexWrap:"wrap"}}>
        <div><div style={{fontSize:10,color:"#f0d477",fontWeight:800,letterSpacing:1.4}}>QUICK SETUP</div><h2 style={{fontSize:19,margin:"6px 0 4px"}}>Get started in three steps</h2><p style={{fontSize:12,color:"#aaa",margin:0}}>Complete these when you’re ready. You can return anytime.</p></div>
        <strong style={{color:gold,fontSize:14}}>{completed}/3 complete</strong>
      </div>
      <div role="progressbar" aria-label="Workspace setup progress" aria-valuemin={0} aria-valuemax={3} aria-valuenow={completed} style={{height:6,background:"#302817",borderRadius:8,overflow:"hidden",margin:"15px 0"}}>
        <div style={{height:"100%",width:(completed/3*100)+"%",background:gold,transition:"width .2s"}}/>
      </div>
      <div style={{display:"grid",gap:8}}>{setupSteps.map((step,i)=><div key={step.label} style={{display:"flex",alignItems:"center",gap:11,padding:11,borderRadius:10,background:"#0d0d0d",border:"1px solid "+(step.done?"#514321":"#34302a")}}>
        <span aria-hidden="true" style={{width:26,height:26,flex:"0 0 26px",display:"grid",placeItems:"center",borderRadius:"50%",background:step.done?"#263b2b":"#29220f",color:step.done?"#a8e0b0":gold,fontWeight:800}}>{step.done?"✓":i+1}</span>
        <span style={{flex:1,minWidth:0}}><strong style={{display:"block",fontSize:13,color:step.done?"#a8e0b0":"#f2f2f2"}}>{step.label}</strong><span style={{display:"block",fontSize:11,color:"#999",marginTop:3}}>{step.detail}</span></span>
        {!step.done&&<button type="button" onClick={()=>onNavigate(step.section)} style={{...button,background:"#2a210d",color:"#f0d477",border:"1px solid #765c20",padding:"8px 12px",fontSize:12}}>Start</button>}
      </div>)}</div>
    </div>}
    <div>
      <div style={{marginBottom:10}}><h2 style={{fontSize:19,margin:"0 0 4px"}}>What do you need to do?</h2><p style={{fontSize:12,color:"#999",margin:0}}>Choose a task. AutoIntel will take you to the right place.</p></div>
      <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(min(100%,230px),1fr))",gap:10}}>
        {actions.map(([title,detail,section,symbol])=><button key={title} type="button" onClick={()=>onNavigate(section)} style={{...panel,textAlign:"left",cursor:"pointer",display:"flex",gap:12,alignItems:"flex-start",minHeight:94,color:"#fff"}}>
          <span aria-hidden="true" style={{display:"grid",placeItems:"center",width:38,height:38,flex:"0 0 38px",borderRadius:10,background:"#2a210d",color:gold,fontSize:19}}>{symbol}</span>
          <span><strong style={{display:"block",color:"#f3d77d",fontSize:14}}>{title}</strong><span style={{display:"block",color:"#999",fontSize:11,lineHeight:1.5,marginTop:5}}>{detail}</span></span>
        </button>)}
      </div>
    </div>
    <div style={{...panel,display:"flex",alignItems:"center",justifyContent:"space-between",gap:12,flexWrap:"wrap"}}>
      <div><strong style={{color:gold}}>Create a new record</strong><div style={{color:"#999",fontSize:12,marginTop:4}}>Use a quick action instead of searching through menus.</div></div>
      <div style={{display:"flex",gap:7,flexWrap:"wrap"}}>
        <button type="button" onClick={()=>onStartForm("vehicle")} style={{...button,background:"#211b0d",color:"#f0d477",border:"1px solid #765c20"}}>+ Vehicle</button>
        {["dealer","body_shop","mechanic_shop","fleet"].includes(orgType)&&<button type="button" onClick={()=>onStartForm("repair")} style={{...button,background:"#211b0d",color:"#f0d477",border:"1px solid #765c20"}}>+ Repair order</button>}
        {["dealer","body_shop","mechanic_shop"].includes(orgType)&&<button type="button" onClick={()=>onStartForm("estimate")} style={{...button,background:"#211b0d",color:"#f0d477",border:"1px solid #765c20"}}>+ Estimate</button>}
        {orgType==="rental_company"&&<button type="button" onClick={()=>onStartForm("rental")} style={{...button,background:"#211b0d",color:"#f0d477",border:"1px solid #765c20"}}>+ Rental</button>}
        {orgType==="towing_company"&&<button type="button" onClick={()=>onNavigate("tow")} style={{...button,background:"#211b0d",color:"#f0d477",border:"1px solid #765c20"}}>+ Dispatch job</button>}
      </div>
    </div>
  </section>;
}
