import React from "react";

const gold="#d4af37";
const panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:18,marginBottom:14};
const providers=[
 {name:"RepairLink Shop",category:"OEM parts sourcing",url:"https://www.repairlinkshop.com/Account/Login",description:"Open your dealership's RepairLink account for OEM catalog lookup, dealer pricing, availability and ordering.",mode:"Secure sign-in handoff",integration:"Direct catalog, pricing and order exchange requires OEConnection approval and an authorized integration."},
 {name:"CARFAX for Dealers",category:"Vehicle history",url:"https://www.carfaxonline.com/",description:"Open the dealership's CARFAX account to access vehicle history reports.",mode:"Secure sign-in handoff",integration:"In-app report retrieval requires an approved CARFAX dealer or data-partner agreement."},
 {name:"AutoCheck",category:"Vehicle history",url:"https://www.autocheck.com/members/gateway.do",description:"Open the dealership's Experian AutoCheck member account.",mode:"Secure sign-in handoff",integration:"Direct report access requires the appropriate Experian subscription and integration authorization."},
 {name:"NMVTIS title reports",category:"Title and brand history",url:"https://www.autocheck.com/members/gateway.do",description:"Open AutoCheck Members and select NMVTIS reports, where included in the dealership's subscription.",mode:"AutoCheck member handoff",integration:"NMVTIS data inside AutoIntel requires an authorized provider/data-access arrangement and applicable compliance controls."}
];
export default function DealerToolsCenter(){
 return <section style={{color:"#fff"}}>
  <div style={{...panel,background:"linear-gradient(120deg,#211a0a,#151515 65%)"}}>
   <div style={{color:gold,fontSize:12,letterSpacing:1.5,fontWeight:800}}>DEALER WORKSPACE</div>
   <h1 style={{margin:"8px 0",fontSize:27}}>Dealer Tools & Integrations</h1>
   <p style={{color:"#bbb",lineHeight:1.6,marginBottom:0}}>Connect the services your dealership already uses. Team members can launch their company's existing accounts here. AutoIntel will add deeper in-app data connections as each provider approves the integration.</p>
  </div>
  <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(245px,1fr))",gap:12}}>
   {providers.map(p=><article key={p.name} style={{...panel,marginBottom:0,display:"flex",flexDirection:"column",gap:9}}>
    <div style={{color:"#aaa",fontSize:11,textTransform:"uppercase",letterSpacing:1}}>{p.category}</div>
    <h2 style={{color:gold,fontSize:19,margin:0}}>{p.name}</h2>
    <p style={{color:"#ccc",fontSize:13,lineHeight:1.5,margin:0}}>{p.description}</p>
    <div style={{borderTop:"1px solid #403316",paddingTop:10,marginTop:"auto"}}>
     <div style={{fontSize:12,color:"#b8e5bd",fontWeight:700}}>{p.mode}</div>
     <p style={{fontSize:12,color:"#999",lineHeight:1.5,margin:"6px 0 12px"}}>{p.integration}</p>
     <a href={p.url} target="_blank" rel="noopener noreferrer" style={{display:"inline-block",background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",fontWeight:800,padding:"10px 13px",borderRadius:8,textDecoration:"none"}}>Open {p.name}</a>
    </div>
   </article>)}
  </div>
  <section style={{...panel,marginTop:14}}>
   <h2 style={{color:gold,fontSize:18,marginTop:0}}>How AutoIntel integrations will work</h2>
   <ol style={{color:"#ccc",lineHeight:1.8,paddingLeft:20}}>
    <li>Each dealership connects its own provider subscription; AutoIntel does not collect provider passwords in this launch panel.</li>
    <li>AutoIntel requests the provider's approved API, OAuth, or partner integration path.</li>
    <li>After approval, we securely store authorized tokens, scope access by dealership and employee role, and log report/order activity.</li>
    <li>Until a provider approves direct access, the official sign-in link remains available as a manual handoff.</li>
   </ol>
   <p style={{color:"#999",fontSize:12,marginBottom:0}}>Important: these launch links are available now in the development build. They do not mean a live API connection, report entitlement, or vendor approval has already been granted.</p>
  </section>
 </section>;
}
