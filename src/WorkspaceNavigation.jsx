import React, { useEffect, useMemo, useState } from "react";

const groups = [
  { label: "DAILY WORK", items: [["dashboard","Dashboard"],["tasks","My Tasks"],["copilot","AI Assistant"],["opportunities","Sales & Opportunities"]] },
  { label: "SALES & VEHICLES", items: [["vehicles","Vehicle Inventory"],["acquisition_sales","Vehicle Acquisition & Sales"],["appraisal_pricing","Appraisal & Pricing"],["auctions","Auction Center"],["vehicle_intel","Vehicle History & Intelligence"],["vin","VIN & Recalls"],["inspections","Vehicle Inspections"],["vehicle_lifecycle","Vehicle Lifecycle"],["dealer_tools","Dealer Tools"]] },
  { label: "SERVICE, REPAIR & PARTS", items: [["service_schedule","Service Scheduling"],["repairs","Repair Orders"],["estimates","Repair Estimates"],["collision","Collision Center"],["visual_repair","Repair Diagrams"],["parts","Parts & Purchasing"]] },
  { label: "CUSTOMERS & TRANSPORTATION", items: [["customers","Customers"],["rentals","Rental Management"],["tow","Towing & Roadside"],["network","Service Provider Network"]] },
  { label: "REPORTS & COMPANY", items: [["branch_reports","Reports & Branches"],["time_clock","Employee Time Clock"],["team","Employee Management"],["subscriptions","Plans & Subscriptions"],["settings","Company Settings"]] },
  { label: "FINANCE & PAYMENTS", items: [["finance","Financial Overview"],["accounts","Receivables & Payables"],["collections","Collections & Payments"],["profit_leaks","Profit Leak Detector"]] },
  { label: "OWNER & ADVANCED TOOLS", items: [["executive","Owner Dashboard"],["data_import","Data Import"],["ai_studio","AI Studio"]] },
];

const roleSections = {
  dealer: null,
  body_shop: new Set(["dashboard","tasks","copilot","vehicles","vin","vehicle_intel","customers","service_schedule","repairs","estimates","collision","parts","visual_repair","network","subscriptions","settings"]),
  mechanic_shop: new Set(["dashboard","tasks","copilot","vehicles","vin","vehicle_intel","customers","service_schedule","repairs","estimates","parts","visual_repair","subscriptions","settings"]),
  rental_company: new Set(["dashboard","tasks","copilot","vehicles","vin","vehicle_lifecycle","inspections","customers","rentals","tow","network","subscriptions","settings"]),
  fleet: new Set(["dashboard","tasks","copilot","vehicles","vin","vehicle_intel","vehicle_lifecycle","inspections","service_schedule","repairs","parts","customers","rentals","tow","network","subscriptions","settings"]),
  towing_company: new Set(["dashboard","tasks","copilot","tow","network","customers","subscriptions","settings"]),
};

const permissionFor = {dashboard:"dashboard",tasks:"tasks",opportunities:"sales",copilot:"dashboard",dealer_tools:"sales",vehicles:"vehicles",auctions:"sales",vehicle_intel:"vehicles",vehicle_lifecycle:"vehicles",inspections:"vehicles",vin:"vehicles",service_schedule:"service",repairs:"service",estimates:["service","collision"],collision:"collision",parts:"parts",visual_repair:["service","collision","parts"],customers:"customers",rentals:"rentals",tow:"tow",branch_reports:"reports",time_clock:"tasks",settings:"manage_team",subscriptions:"subscriptions",executive:"reports",profit_leaks:"financials",finance:"financials",accounts:"financials",collections:"financials",acquisition_sales:"sales",appraisal_pricing:"sales",team:"manage_team",data_import:"vehicles",ai_studio:"manage_team"};

export default function WorkspaceNavigation({ section, onNavigate, orgType="dealer", role="staff", permissions={}, isPlatformAdmin=false }) {
  const allowed = roleSections[orgType] || null;
  const owner = role === "owner";
  const ownerOrAdmin = ["owner","admin"].includes(role);
  const visibleGroups = useMemo(() => {
    const filtered = groups.map(group => ({
      ...group,
      items: group.items.filter(([id]) => {
        if (group.label === "OWNER & ADVANCED TOOLS" && !ownerOrAdmin && permissions?.manage_team !== true && permissions?.financials !== true && permissions?.reports !== true) return false;
        if (["settings","ai_studio","executive","acquisition_sales","appraisal_pricing"].includes(id) && !ownerOrAdmin) return false;
        if (["collections","profit_leaks"].includes(id) && !owner) return false;
        if (["finance","accounts"].includes(id) && !owner && permissions?.financials !== true) return false;
        const ownerExtras = ["executive","profit_leaks","finance","accounts","collections","team","data_import","ai_studio"];
        if (allowed && !allowed.has(id) && !(owner && ownerExtras.includes(id)) && !(id === "team" && (ownerOrAdmin || permissions?.manage_team === true)) && !(["finance","accounts"].includes(id) && permissions?.financials === true)) return false;
        if (role === "admin" && ["finance","accounts","collections","profit_leaks","subscriptions"].includes(id)) return false;
        if (!owner) {
          const required = permissionFor[id];
          if (Array.isArray(required) ? !required.some(key => permissions?.[key] === true) : required && permissions?.[required] !== true) return false;
        }
        return true;
      }),
    })).filter(group => group.items.length);
    if (isPlatformAdmin) filtered.push({ label:"PLATFORM", items:[["platform_admin","Platform Admin"]] });
    return filtered;
  }, [allowed, owner, ownerOrAdmin, permissions, role, isPlatformAdmin]);

  const allItems = visibleGroups.flatMap(group => group.items.map(([id,title]) => ({id,title,group:group.label})));
  const preferredWork = orgType === "towing_company" ? "tow" : orgType === "rental_company" ? "rentals" : orgType === "body_shop" ? "collision" : orgType === "mechanic_shop" ? "service_schedule" : "repairs";
  const primaryIds = ["dashboard","vehicles","customers",preferredWork].filter((id,index,array) => array.indexOf(id) === index && allItems.some(item => item.id === id));
  const [showAll,setShowAll] = useState(false);
  const [search,setSearch] = useState("");
  const [openGroup,setOpenGroup] = useState("HOME");
  const activeGroup = visibleGroups.find(group=>group.items.some(([id])=>id===section))?.label || "HOME";
  useEffect(()=>{setOpenGroup(activeGroup);},[section,activeGroup]);

  const matches = search.trim()
    ? allItems.filter(item => (item.title+" "+item.group).toLowerCase().includes(search.trim().toLowerCase())).slice(0,12)
    : [];

  return <nav className="workspace-nav" aria-label="Main workspace navigation" style={{padding:"12px 14px",background:"#101010",borderBottom:"1px solid #403316"}}>
    <div className="workspace-nav-primary" style={{display:"flex",alignItems:"center",gap:8,flexWrap:"wrap"}}>
      {primaryIds.map(id => {
        const item = allItems.find(x=>x.id===id);
        const active = section===id;
        const label = id==="dashboard"?"Home":id==="vehicles"?"Vehicles":id==="customers"?"Customers":id==="tow"?"Tow jobs":id==="rentals"?"Rentals":id==="collision"?"Collision":id==="service_schedule"?"Schedule":"Repair orders";
        return <button className="workspace-nav-link" key={id} type="button" aria-current={active?"page":undefined} onClick={()=>onNavigate(id)} style={{padding:"10px 14px",borderRadius:9,border:active?"1px solid #d4af37":"1px solid #403316",background:active?"#2a210d":"#151515",color:active?"#f0d477":"#ddd",fontSize:13,fontWeight:active?800:600,cursor:"pointer"}}>{label}</button>;
      })}
      <button className="workspace-nav-tools-toggle" type="button" aria-expanded={showAll} onClick={()=>setShowAll(value=>!value)} style={{marginLeft:"auto",padding:"10px 14px",borderRadius:9,border:"1px solid #665321",background:showAll?"#2a210d":"#19150c",color:"#f0d477",fontSize:13,fontWeight:800,cursor:"pointer"}}>{showAll?"Close tools":"All tools"} {showAll?"−":"＋"}</button>
    </div>
    {showAll && <div style={{paddingTop:12}}>
      <label style={{display:"block",fontSize:11,color:"#cbb36d",fontWeight:700,marginBottom:6}} htmlFor="workspace-tool-search">FIND A TOOL</label>
      <input id="workspace-tool-search" type="search" value={search} onChange={event=>setSearch(event.target.value)} placeholder="Search tools, for example: parts, invoices, employees…" style={{width:"100%",maxWidth:520,padding:"11px 13px",borderRadius:9,border:"1px solid #57451d",background:"#090909",color:"#fff",fontSize:14,marginBottom:10}}/>
      {search.trim() ? <div className="workspace-nav-search-results" style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(190px,1fr))",gap:7}}>
        {matches.map(item=><button key={item.id} type="button" onClick={()=>{onNavigate(item.id);setSearch("");setShowAll(false);}} style={{textAlign:"left",padding:"11px 12px",borderRadius:8,border:section===item.id?"1px solid #d4af37":"1px solid #393126",background:section===item.id?"#2a210d":"#151515",color:"#eee",cursor:"pointer"}}>
          <strong style={{display:"block",fontSize:13}}>{item.title}</strong><span style={{display:"block",fontSize:10,color:"#9e906f",marginTop:4}}>{item.group}</span>
        </button>)}
        {!matches.length&&<p style={{color:"#aaa",fontSize:13}}>No tools match that search.</p>}
      </div> : <div className="workspace-nav-groups" style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(220px,1fr))",gap:12}}>
        {visibleGroups.map(group=><section key={group.label} style={{border:"1px solid #302817",borderRadius:10,padding:10,background:"#121212"}}>
          <h3 style={{margin:"2px 0 8px",fontSize:10,letterSpacing:1,color:"#bda45c"}}>{group.label}</h3>
          <div style={{display:"grid",gap:5}}>
            {group.items.map(([id,title])=><button key={id} type="button" aria-current={section===id?"page":undefined} onClick={()=>{onNavigate(id);setShowAll(false);}} style={{textAlign:"left",padding:"9px 10px",borderRadius:7,border:section===id?"1px solid #d4af37":"1px solid transparent",background:section===id?"#2a210d":"#181818",color:section===id?"#f0d477":"#ccc",fontSize:12,cursor:"pointer"}}>{title}</button>)}
          </div>
        </section>)}
      </div>}
    </div>}
  </nav>;
}
