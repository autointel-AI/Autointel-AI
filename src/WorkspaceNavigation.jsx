import React, { useEffect, useState } from "react";

const groups = [
  { label: "HOME", items: [["dashboard","Home"],["tasks","Tasks"],["opportunities","Opportunities"],["copilot","AI Copilot"]] },
  { label: "VEHICLES", items: [["vehicles","Vehicle Inventory"],["auctions","Auction Center"],["vehicle_intel","Vehicle Intelligence"],["vehicle_lifecycle","Vehicle Lifecycle"],["inspections","Inspections"],["vin","VIN & Vehicle History"],["gps","GPS & Fleet Tracking"]] },
  { label: "WORK", items: [["service_schedule","Service Scheduling"],["repairs","Repair Orders"],["estimates","Estimates"],["collision","Collision Center"],["parts","Parts & Purchasing"],["visual_repair","Diagrams & Repair"]] },
  { label: "CUSTOMERS", items: [["customers","Customer Hub"],["rentals","Rentals"],["tow","Tow Center"],["network","AutoIntel Network"]] },
  { label: "BUSINESS", items: [["branch_reports","Branch Reports"],["time_clock","Time Clock"],["subscriptions","Subscriptions"],["settings","Settings"]] },
  { label: "COMMAND CENTER", items: [["executive","Overview"],["profit_leaks","Profit Leak Detector"],["finance","Financial Intelligence"],["accounts","Receivables & Payables"],["collections","Collections & Payments"],["acquisition_sales","Acquisition & Sales"],["appraisal_pricing","Appraisal & Pricing"],["team","Employees"],["data_import","Data Import"],["ai_studio","AI Studio"]] },
];

const roleSections = {
  dealer: null,
  body_shop: new Set(["dashboard","tasks","copilot","vehicles","vin","vehicle_intel","inspections","customers","service_schedule","repairs","estimates","collision","parts","visual_repair","gps","network","subscriptions","settings"]),
  mechanic_shop: new Set(["dashboard","tasks","copilot","vehicles","vin","vehicle_intel","inspections","customers","service_schedule","repairs","estimates","parts","visual_repair","gps","subscriptions","settings"]),
  rental_company: new Set(["dashboard","tasks","copilot","vehicles","vin","vehicle_lifecycle","inspections","customers","rentals","tow","gps","network","subscriptions","settings"]),
  fleet: new Set(["dashboard","tasks","copilot","vehicles","vin","vehicle_intel","vehicle_lifecycle","inspections","service_schedule","repairs","parts","customers","rentals","tow","gps","network","subscriptions","settings"]),
  towing_company: new Set(["dashboard","tasks","copilot","tow","gps","network","customers","subscriptions","settings"]),
  finance_company: new Set(["dashboard","tasks","copilot","customers","finance","accounts","collections","subscriptions","settings"]),
};

export default function WorkspaceNavigation({ section, onNavigate, orgType="dealer", role="staff", permissions={}, isPlatformAdmin=false }) {
  const allowed = roleSections[orgType] || null;
  const owner = role === "owner";
  const ownerOrAdmin = ["owner","admin"].includes(role);
  const permissionFor = {dashboard:"dashboard",tasks:"tasks",opportunities:"sales",copilot:"dashboard",vehicles:"vehicles",auctions:"sales",vehicle_intel:"vehicles",vehicle_lifecycle:"vehicles",inspections:"vehicles",vin:"vehicles",gps:["vehicles","tow"],service_schedule:"service",repairs:"service",estimates:["service","collision"],collision:"collision",parts:"parts",visual_repair:["service","collision","parts"],customers:"customers",rentals:"rentals",tow:"tow",branch_reports:"reports",time_clock:"tasks",settings:"manage_team",subscriptions:"subscriptions",executive:"reports",profit_leaks:"financials",finance:"financials",accounts:"financials",collections:"financials",acquisition_sales:"sales",appraisal_pricing:"sales",team:"manage_team",data_import:"vehicles",ai_studio:"manage_team"};
  const visibleGroups = groups.map(group => ({
    ...group,
    items: group.items.filter(([id]) => {
      if (group.label === "COMMAND CENTER" && !ownerOrAdmin && permissions?.manage_team !== true && permissions?.financials !== true && permissions?.reports !== true) return false;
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
  if (isPlatformAdmin) visibleGroups.push({ label:"PLATFORM", items:[["platform_admin","Platform Admin"]] });
  const activeGroup = visibleGroups.find(group=>group.items.some(([id])=>id===section))?.label || "HOME";
  const [openGroup,setOpenGroup]=useState(activeGroup);
  useEffect(()=>{setOpenGroup(activeGroup);},[section,activeGroup]);
  const activeItems=visibleGroups.find(group=>group.label===openGroup)?.items||[];
  return <nav aria-label="Main workspace navigation" style={{padding:"10px 14px",background:"#101010",borderBottom:"1px solid #403316"}}>
    <div style={{display:"flex",gap:6,flexWrap:"wrap"}}>
      {visibleGroups.map(group=><button key={group.label} type="button" aria-expanded={openGroup===group.label} onClick={()=>setOpenGroup(current=>current===group.label?"":group.label)} style={{padding:"8px 10px",borderRadius:8,border:openGroup===group.label?"1px solid #d4af37":"1px solid #403316",background:openGroup===group.label?"#2a210d":"#151515",color:openGroup===group.label?"#f0d477":"#aaa",fontSize:10,fontWeight:800,letterSpacing:.3,cursor:"pointer"}}>{group.label} <span aria-hidden="true">{openGroup===group.label?"−":"+"}</span></button>)}
    </div>
    {openGroup&&<div style={{display:"flex",gap:6,flexWrap:"wrap",paddingTop:9}}>
      {activeItems.map(([id,title])=><button key={id} type="button" aria-current={section===id?"page":undefined} onClick={()=>onNavigate(id)} style={{whiteSpace:"nowrap",padding:"8px 10px",borderRadius:8,border:section===id?"1px solid #d4af37":"1px solid #403316",background:section===id?"#2a210d":"#111",color:section===id?"#f0d477":"#aaa",fontSize:12,fontWeight:section===id?800:500,cursor:"pointer"}}>{title}</button>)}
    </div>}
  </nav>;
}
