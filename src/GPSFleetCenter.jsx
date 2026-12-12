import React from "react";

const providers=[["Traccar","Multi-brand hardware gateway","https://www.traccar.org/"],["Teltonika","Aftermarket telematics hardware","https://teltonika-gps.com/"],["Samsara","Commercial fleet telematics","https://www.samsara.com/"],["Geotab","Fleet telematics","https://www.geotab.com/"],["Bouncie","Vehicle tracking","https://www.bouncie.com/"],["PassTime","Automotive finance telematics","https://passtimegps.com/"],["Spireon","Vehicle telematics","https://www.spireon.com/"]];
const gold="#d4af37";
const panel={background:"#151515",border:"1px solid #493a1b",borderRadius:12,padding:16};
const pill={fontSize:10,fontWeight:800,letterSpacing:.5,color:"#f0d477",background:"#2b220f",border:"1px solid #715923",borderRadius:20,padding:"5px 9px"};
export default function GPSFleetCenter({org,onNavigate=()=>{}}){
  const business=org?.organization_type||"automotive";
  const audience=business==="towing_company"?"dispatchers and authorized drivers":business==="rental_company"?"rental managers and authorized staff":business==="fleet"?"fleet managers and assigned staff":"authorized vehicle and operations staff";
  return <section style={{color:"#fff",display:"grid",gap:14}}>
    <header style={{...panel,background:"linear-gradient(125deg,#191408,#101010 70%)",borderColor:"#72591f"}}>
      <div style={{fontSize:10,color:gold,fontWeight:800,letterSpacing:1.5}}>AUTOINTEL AI · LOCATION SERVICES</div>
      <h1 style={{fontSize:25,margin:"9px 0 6px"}}>GPS & Fleet Tracking</h1>
      <p style={{color:"#aaa",fontSize:13,lineHeight:1.6,margin:"0 0 13px"}}>Connect the GPS provider your company already uses. AutoIntel is designed to support different providers across separate company workspaces.</p>
      <div style={{display:"flex",gap:8,flexWrap:"wrap"}}><span style={pill}>Provider-neutral design</span><span style={pill}>Company-specific connections</span><span style={pill}>Privacy-controlled access</span></div>
    </header>
    <div style={{...panel,borderColor:"#65501f"}}>
      <div style={{display:"flex",justifyContent:"space-between",alignItems:"center",gap:10,flexWrap:"wrap"}}>
        <div><h2 style={{fontSize:17,margin:"0 0 4px"}}>Live fleet map</h2><p style={{fontSize:12,color:"#999",margin:0}}>Vehicle locations will appear here after a provider is securely connected and verified.</p></div>
        <span style={{...pill,color:"#f0c878"}}>GPS connection pending</span>
      </div>
      <div role="status" aria-live="polite" style={{marginTop:14,minHeight:190,borderRadius:10,border:"1px dashed #5b4a25",background:"radial-gradient(ellipse at 50% 45%,#1d1a12,#0c0c0c 72%)",display:"grid",placeItems:"center",padding:20,textAlign:"center"}}>
        <div style={{maxWidth:360}}>
          <div aria-hidden="true" style={{fontSize:34,color:gold}}>⌖</div>
          <strong style={{display:"block",fontSize:14,marginTop:8}}>No verified GPS feed yet</strong>
          <p style={{fontSize:12,color:"#999",lineHeight:1.6,margin:"7px 0 0"}}>No live or last-known locations are being displayed. Connect and test an authorized provider before vehicles appear on this map.</p>
        </div>
      </div>
      <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(145px,1fr))",gap:9,marginTop:12}}>
        {[["Live vehicles","Available after provider verification"],["Last update","Timestamp shown for every device"],["Trips & routes","Visible when provider history is available"],["Alerts","Geofence, movement and overdue rules"]].map(([title,desc])=><div key={title} style={{background:"#0d0d0d",border:"1px solid #34302a",borderRadius:9,padding:11}}><strong style={{fontSize:12,color:gold}}>{title}</strong><p style={{fontSize:11,color:"#999",lineHeight:1.5,margin:"5px 0 0"}}>{desc}</p></div>)}
      </div>
    </div>
    <div style={panel}>
      <h2 style={{fontSize:17,margin:"0 0 6px"}}>Connect your company’s GPS provider</h2>
      <p style={{fontSize:12,color:"#999",lineHeight:1.6,margin:"0 0 12px"}}>Each company will authorize its own GPS account. AutoIntel will normalize approved provider data so the same fleet tools work across supported systems.</p>
      <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(190px,1fr))",gap:9}}>
        {[["1","Choose your provider","Select the GPS vendor already used by this company."],["2","Authorize securely","Connect through the provider’s official API or OAuth flow. Credentials stay server-side."],["3","Verify a test vehicle","Confirm device mapping, timestamps, location freshness and webhook security."],["4","Enable fleet tools","Turn on maps, trip history, geofences and alerts after testing."]].map(([num,title,desc])=><article key={num} style={{background:"#0d0d0d",border:"1px solid #393126",borderRadius:9,padding:12}}><span style={{color:gold,fontWeight:900,fontSize:12}}>STEP {num}</span><strong style={{display:"block",fontSize:13,marginTop:6}}>{title}</strong><p style={{fontSize:11,color:"#999",lineHeight:1.5,margin:"5px 0 0"}}>{desc}</p></article>)}
      </div>
      <p style={{fontSize:11,color:"#e0c77e",margin:"13px 0 0"}}>Status: provider directory available. Credentials flow and live data adapters are not yet enabled. No GPS vendor is represented as connected.</p>
    </div>
    <div style={panel}><h2 style={{fontSize:17}}>Universal GPS provider directory</h2><p style={{color:"#aaa",fontSize:12}}>Integration candidates only. Verify hardware model, protocol, account authorization and commercial API rights before connecting. No credentials are collected here.</p><div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(190px,1fr))",gap:9}}>{providers.map(([name,description,url])=><article key={name} style={{...panel,padding:12}}><strong style={{color:gold}}>{name}</strong><p style={{fontSize:12,color:"#aaa"}}>{description}</p><span style={pill}>Not connected</span><p><a href={url} target="_blank" rel="noopener noreferrer" style={{color:gold,fontSize:12}}>Provider website</a></p></article>)}</div></div>
    <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(220px,1fr))",gap:10}}>
      <div style={panel}><h3 style={{color:gold,fontSize:14,margin:"0 0 7px"}}>Privacy & permissions</h3><p style={{fontSize:12,color:"#aaa",lineHeight:1.6,margin:0}}>Location visibility is intended for {audience}. Access will be scoped by company, branch, role and vehicle assignment, with access logs and retention controls.</p></div>
      <div style={panel}><h3 style={{color:gold,fontSize:14,margin:"0 0 7px"}}>Customer progress sharing</h3><p style={{fontSize:12,color:"#aaa",lineHeight:1.6,margin:"0 0 10px"}}>Customers will see only the job status, approved updates and ETA explicitly shared with them—not internal notes or unrestricted driver location.</p><button type="button" onClick={()=>onNavigate("customers")} style={{background:"#2a210d",border:"1px solid #715923",borderRadius:8,color:"#f0d477",padding:"9px 12px",fontWeight:800,cursor:"pointer",minHeight:40}}>Open Customer Hub →</button></div>
    </div>
    <p style={{fontSize:11,color:"#777",margin:0}}>This screen is the GPS setup and release-status entry point. It does not simulate vehicle locations or claim that a provider integration is live.</p>
  </section>;
}
