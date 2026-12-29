import React,{useState} from "react";

const gold="#d4af37";
const types=[
 {id:"dealer",title:"Dealership",detail:"Sales, inventory, VINs and customers",icon:"🚘"},
 {id:"body_shop",title:"Auto Body Shop",detail:"Collision repair, estimates and parts",icon:"🛠️"},
 {id:"mechanic_shop",title:"Mechanic Shop",detail:"Service, repair orders and inspections",icon:"🔧"},
 {id:"rental_company",title:"Rental Company",detail:"Reservations, vehicles and returns",icon:"🚗"},
 {id:"towing_company",title:"Towing Company",detail:"Dispatch, drivers and trucks",icon:"🚛"},
 {id:"fleet",title:"Fleet Management",detail:"Vehicles, maintenance and operations",icon:"🚐"},
 {id:"finance_company",title:"Automotive Finance",detail:"Financing, receivables and payment operations",icon:"💼"}
];
const field={width:"100%",boxSizing:"border-box",padding:"14px 15px",background:"#090909",border:"1px solid #65501f",borderRadius:10,color:"#fff",fontSize:16};
const primary={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:10,padding:"14px 18px",fontWeight:800,fontSize:15,cursor:"pointer"};
const secondary={background:"transparent",color:"#ddd",border:"1px solid #51421f",borderRadius:10,padding:"13px 16px",fontWeight:700,fontSize:14,cursor:"pointer"};
export default function BusinessOnboarding({companyName,onCompanyNameChange,businessType,onBusinessTypeChange,error,busy,onSubmit,onBack,backLabel="Back to account portal"}){
 const [step,setStep]=useState(1);
 const selected=types.find(x=>x.id===businessType)||types[0];
 return <main style={{minHeight:"100vh",background:"radial-gradient(ellipse at top,#211b0d,#080808 58%)",color:"#fff",display:"grid",placeItems:"center",padding:"28px 16px",fontFamily:"Arial,sans-serif"}}>
  <section style={{width:"min(100%,620px)",background:"#111",border:"1px solid #57451d",borderRadius:20,padding:"clamp(20px,5vw,34px)",boxShadow:"0 22px 70px #0008"}}>
   <header style={{background:"#080808",border:"1px solid #332a16",borderRadius:16,padding:"24px 20px",textAlign:"center",marginBottom:26}}>
    <img src="/ato365-logo.svg" alt="" style={{width:240,maxWidth:"100%"}}/>
    <div style={{color:gold,fontSize:22,fontWeight:900,letterSpacing:1}}>ATO365 TECHNOLOGIES</div>
    <div style={{color:"#c4c8cf",fontSize:13,marginTop:5}}>One Platform. Every Day.</div>
    <p style={{fontSize:19,lineHeight:1.45,margin:"12px 0 6px"}}>Your entire automotive business.<br/>One platform.</p>
    <p style={{color:"#aaa",fontSize:14,margin:0}}>Welcome! Let’s get your business set up.</p>
   </header>
   <div style={{display:"flex",alignItems:"center",justifyContent:"space-between",gap:12,marginBottom:9}}>
    <span style={{color:gold,fontWeight:700,fontSize:13}}>STEP {step} OF 2</span>
    <span style={{color:"#999",fontSize:12}}>{step===1?"Choose your business":"Name your workspace"}</span>
   </div>
   <div aria-label={"Step "+step+" of 2"} style={{height:5,background:"#302817",borderRadius:9,overflow:"hidden",marginBottom:24}}><div style={{height:"100%",width:step===1?"50%":"100%",background:gold,borderRadius:9,transition:"width .2s"}}/></div>
   {step===1?<>
    <h1 style={{fontSize:24,lineHeight:1.25,margin:"0 0 8px"}}>What type of business do you operate?</h1>
    <p style={{color:"#aaa",fontSize:14,lineHeight:1.5,margin:"0 0 18px"}}>Choose the option that best describes your business. We’ll tailor your workspace around it.</p>
    <div role="group" aria-label="Business type" style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(min(100%,230px),1fr))",gap:10}}>
     {types.map(item=><button key={item.id} type="button" aria-pressed={businessType===item.id} onClick={()=>onBusinessTypeChange(item.id)} style={{display:"flex",alignItems:"center",gap:12,textAlign:"left",padding:14,minHeight:76,background:businessType===item.id?"#29220f":"#171717",border:businessType===item.id?"1.5px solid "+gold:"1px solid #3d3d3d",borderRadius:12,color:"#fff",cursor:"pointer"}}>
      <span aria-hidden="true" style={{fontSize:25,width:32,textAlign:"center"}}>{item.icon}</span>
      <span style={{flex:1,minWidth:0}}><strong style={{display:"block",fontSize:15}}>{item.title}</strong><span style={{display:"block",color:"#aaa",fontSize:12,lineHeight:1.4,marginTop:4}}>{item.detail}</span></span>
      <span aria-hidden="true" style={{color:businessType===item.id?gold:"#777",fontSize:19}}>{businessType===item.id?"✓":"›"}</span>
     </button>)}
    </div>
    <button type="button" onClick={()=>setStep(2)} style={{...primary,width:"100%",marginTop:22}}>Continue <span aria-hidden="true">→</span></button>
   </>:<>
    <h1 style={{fontSize:24,lineHeight:1.25,margin:"0 0 8px"}}>What’s your business called?</h1>
    <p style={{color:"#aaa",fontSize:14,lineHeight:1.5,margin:"0 0 20px"}}>We’ll use this name for your ATO365 workspace. You can manage your company details later in Settings.</p>
    <div style={{background:"#171717",border:"1px solid #3d321c",borderRadius:12,padding:14,marginBottom:20,display:"flex",alignItems:"center",gap:12}}>
     <span aria-hidden="true" style={{fontSize:26}}>{selected.icon}</span><span><strong>{selected.title}</strong><span style={{display:"block",color:"#aaa",fontSize:12,marginTop:3}}>Your workspace type</span></span>
     <button type="button" onClick={()=>setStep(1)} style={{...secondary,marginLeft:"auto",padding:"8px 10px",fontSize:12}}>Change</button>
    </div>
    <form onSubmit={onSubmit}>
     <label htmlFor="autointel-company-name" style={{display:"block",color:gold,fontSize:13,fontWeight:700,marginBottom:8}}>Company name</label>
     <input id="autointel-company-name" autoFocus autoComplete="organization" maxLength={120} minLength={2} required value={companyName} onChange={e=>onCompanyNameChange(e.target.value)} placeholder="e.g. Prestige Auto Works" style={field}/>
     <p style={{color:"#888",fontSize:12,lineHeight:1.5,margin:"9px 0 0"}}>You’ll be the workspace owner. Team members and additional setup can be added after your workspace is created.</p>
     {error&&<p role="alert" style={{color:"#ff9999",fontSize:13,marginTop:14}}>{error}</p>}
     <div style={{display:"flex",gap:10,marginTop:22}}>
      <button type="button" onClick={()=>setStep(1)} style={{...secondary,flex:"0 0 auto"}}>Back</button>
      <button type="submit" disabled={busy||companyName.trim().length<2} style={{...primary,flex:1,opacity:(busy||companyName.trim().length<2)?0.65:1,cursor:busy?"wait":"pointer"}}>{busy?"Creating your workspace…":"Create my workspace"}</button>
     </div>
    </form>
   </>}
   <p style={{color:"#777",fontSize:11,textAlign:"center",lineHeight:1.5,margin:"22px 0 0"}}>Secure sign-in · Your company data stays in its own workspace</p>
   <button type="button" onClick={onBack} style={{display:"block",margin:"16px auto 0",background:"transparent",border:0,color:"#aaa",fontSize:12,textDecoration:"underline",cursor:"pointer"}}>{backLabel}</button>
  </section>
 </main>;
}
