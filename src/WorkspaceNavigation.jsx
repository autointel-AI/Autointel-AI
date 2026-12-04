import React from "react";

const groups = [
  { label: "HOME", items: [["dashboard","Dashboard"],["tasks","Tasks"],["opportunities","Opportunities"],["copilot","AI Copilot"]] },
  { label: "INVENTORY & BUYING", items: [["vehicles","Vehicle Inventory"],["auctions","Auction Center"],["vehicle_intel","Vehicle Intelligence"],["vehicle_lifecycle","Vehicle Lifecycle"],["inspections","Inspections"],["vin","VIN & Recalls"]] },
  { label: "SERVICE & COLLISION", items: [["service_schedule","Service Scheduling"],["repairs","Repair Orders"],["estimates","Estimates"],["collision","Collision Center"],["parts","Parts & Purchasing"],["visual_repair","Diagrams & Repair"]] },
  { label: "CUSTOMERS & FLEET", items: [["customers","Customer Hub"],["rentals","Rentals"],["tow","Tow Center"],["network","AutoIntel Network"]] },
  { label: "BUSINESS MANAGEMENT", items: [["branch_reports","Branch Reports"],["time_clock","Time Clock"],["finance","Financial Intelligence"],["accounts","Receivables & Payables"],["collections","Collections & Payments"],["subscriptions","Subscriptions"],["settings","Settings"]] },
  { label: "OWNER TOOLS", items: [["executive","Owner Command Center"],["profit_leaks","Profit Leak Detector"],["finance","Financial Intelligence"],["accounts","Receivables & Payables"],["collections","Collections & Payments"],["acquisition_sales","Acquisition & Sales"],["appraisal_pricing","Appraisal & Pricing"],["team","Employees"],["data_import","Data Import"],["ai_studio","AI Studio"]] },
];

const roleSections = {
  dealer: null,
  body_shop: new Set(["dashboard","tasks","vehicles","vin","vehicle_intel","customers","service_schedule","repairs","estimates","collision","parts","visual_repair","network","subscriptions","settings"]),
  mechanic_shop: new Set(["dashboard","tasks","vehicles","vin","vehicle_intel","customers","service_schedule","repairs","estimates","parts","visual_repair","subscriptions","settings"]),
  rental_company: new Set(["dashboard","tasks","vehicles","vin","vehicle_lifecycle","inspections","customers","rentals","tow","network","subscriptions","settings"]),
  fleet: new Set(["dashboard","tasks","vehicles","vin","vehicle_intel","vehicle_lifecycle","inspections","service_schedule","repairs","parts","customers","rentals","tow","network","subscriptions","settings"]),
  towing_company: new Set(["dashboard","tasks","tow","network","customers","subscriptions","settings"]),
};

export default function WorkspaceNavigation({ section, onNavigate, orgType="dealer", role="staff", isPlatformAdmin=false }) {
  const allowed = roleSections[orgType] || null;
  const owner = ["owner","admin"].includes(role);
  const visibleGroups = groups.map(group => ({
    ...group,
    items: group.items.filter(([id]) => {
      if (group.label === "OWNER TOOLS" && !owner) return false;
      if (["finance","accounts","collections"].includes(id) && !owner) return false;
      const ownerExtras = ["executive","profit_leaks","finance","accounts","collections","team","data_import","ai_studio"];
      if (allowed && !allowed.has(id) && !(owner && ownerExtras.includes(id))) return false;
      return true;
    }),
  })).filter(group => group.items.length);
  if (isPlatformAdmin) visibleGroups.push({ label:"PLATFORM", items:[["platform_admin","Platform Admin"]] });
  return <nav aria-label="Main workspace navigation" style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(190px,1fr))",gap:10,padding:"12px 16px",background:"#101010",borderBottom:"1px solid #403316"}}>
    {visibleGroups.map(group => <section key={group.label} style={{minWidth:0}}>
      <div style={{fontSize:9,fontWeight:800,letterSpacing:1.2,color:"#8f7b48",padding:"2px 5px 7px"}}>{group.label}</div>
      <div style={{display:"flex",gap:5,flexWrap:"wrap"}}>
        {group.items.map(([id,title]) => <button key={id} type="button" aria-current={section===id?"page":undefined} onClick={()=>onNavigate(id)} style={{whiteSpace:"nowrap",padding:"8px 10px",borderRadius:8,border:section===id?"1px solid #d4af37":"1px solid #403316",background:section===id?"#2a210d":"#111",color:section===id?"#f0d477":"#aaa",fontSize:12,fontWeight:section===id?800:500,cursor:"pointer"}}>{title}</button>)}
      </div>
    </section>)}
  </nav>;
}
