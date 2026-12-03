import React,{useMemo,useState} from "react";

const gold="#d4af37",panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:16,marginBottom:14},muted={color:"#aaa",fontSize:12},money=n=>"$"+Number(n||0).toLocaleString("en-US",{minimumFractionDigits:2,maximumFractionDigits:2});
const day=(v)=>{if(!v)return null;const d=new Date(String(v).slice(0,10)+"T00:00:00");return Number.isNaN(d.getTime())?null:d;};
const samePeriod=(v,period)=>{const d=day(v);if(!d)return false;const now=new Date(),start=new Date(now.getFullYear(),now.getMonth(),now.getDate());if(period==="all")return true;if(period==="month")return d>=new Date(now.getFullYear(),now.getMonth(),1);if(period==="year")return d>=new Date(now.getFullYear(),0,1);const days=period==="90"?90:30;const from=new Date(start);from.setDate(from.getDate()-days+1);return d>=from&&d<=start;};

export default function PaymentReconciliationDashboard({docs=[],payments=[],adjustments=[],links=[],branchFilter="all",branches=[]}){
 const [period,setPeriod]=useState("30");
 const docsById=useMemo(()=>new Map(docs.map(d=>[d.id,d])),[docs]);
 const visibleDoc=d=>!!d&&(branchFilter==="all"||(d.branch_id||"")===branchFilter);
 const appliedFor=id=>adjustments.filter(a=>a.document_id===id&&a.status==="applied").reduce((sum,a)=>sum+(a.adjustment_type==="credit_note"?-Number(a.amount):Number(a.amount)),0);
 const paidFor=id=>payments.filter(p=>p.document_id===id).reduce((sum,p)=>sum+Number(p.amount||0),0);
 const balance=d=>Math.max(0,Number(d.total_amount||0)-paidFor(d.id)+appliedFor(d.id));
 const openAR=docs.filter(d=>visibleDoc(d)&&d.direction==="receivable"&&d.document_status==="open"&&balance(d)>0);
 const openAP=docs.filter(d=>visibleDoc(d)&&d.direction==="payable"&&d.document_status==="open"&&balance(d)>0);
 const incoming=payments.filter(p=>visibleDoc(docsById.get(p.document_id))&&docsById.get(p.document_id)?.direction==="receivable"&&samePeriod(p.payment_date||p.created_at,period));
 const outgoing=payments.filter(p=>visibleDoc(docsById.get(p.document_id))&&docsById.get(p.document_id)?.direction==="payable"&&samePeriod(p.payment_date||p.created_at,period));
 const collected=incoming.reduce((s,p)=>s+Number(p.amount||0),0),vendorPaid=outgoing.reduce((s,p)=>s+Number(p.amount||0),0);
 const overdue=(items)=>items.filter(d=>{const due=day(d.due_date);return due&&due<day(new Date().toISOString().slice(0,10));});
 const overdueAR=overdue(openAR),overdueAP=overdue(openAP);
 const aging=[{label:"Current",sum:openAR.filter(d=>{const x=day(d.due_date);return !x||x>=day(new Date().toISOString().slice(0,10));})},{label:"1–30 days",sum:overdueAR.filter(d=>{const n=Math.floor((day(new Date().toISOString().slice(0,10))-day(d.due_date))/86400000);return n<=30;})},{label:"31–60 days",sum:overdueAR.filter(d=>{const n=Math.floor((day(new Date().toISOString().slice(0,10))-day(d.due_date))/86400000);return n>30&&n<=60;})},{label:"61–90 days",sum:overdueAR.filter(d=>{const n=Math.floor((day(new Date().toISOString().slice(0,10))-day(d.due_date))/86400000);return n>60&&n<=90;})},{label:"90+ days",sum:overdueAR.filter(d=>Math.floor((day(new Date().toISOString().slice(0,10))-day(d.due_date))/86400000)>90)}].map(x=>({...x,amount:x.sum.reduce((s,d)=>s+balance(d),0)}));
 const stripePayments=payments.filter(p=>visibleDoc(docsById.get(p.document_id))&&String(p.reference_number||"").startsWith("stripe:"));
 const stripeRefs=new Set(stripePayments.map(p=>String(p.reference_number||"").replace(/^stripe:/,"")));
 const stripeLinks=links.filter(l=>visibleDoc(docsById.get(l.document_id))&&l.provider==="stripe");
 const unmatched=stripePayments.filter(p=>!stripeLinks.some(l=>l.provider_reference===String(p.reference_number||"").replace(/^stripe:/,"")));
 const pendingLinks=stripeLinks.filter(l=>["draft","active","failed"].includes(l.status));
 const pendingAdjustments=adjustments.filter(a=>visibleDoc(docsById.get(a.document_id))&&a.status==="pending");
 const recent=[...payments].filter(p=>visibleDoc(docsById.get(p.document_id))).sort((a,b)=>String(b.payment_date||b.created_at||"").localeCompare(String(a.payment_date||a.created_at||""))).slice(0,10);
 const kpi=(label,value,detail)=> <div style={{...panel,margin:0,minWidth:0}}><div style={muted}>{label}</div><div style={{fontSize:23,fontWeight:800,color:gold,margin:"7px 0"}}>{value}</div><div style={muted}>{detail}</div></div>;
 const bar=(label,amount)=> <div key={label} style={{display:"flex",justifyContent:"space-between",gap:12,padding:"9px 0",borderBottom:"1px solid #333"}}><span>{label}</span><strong>{money(amount)}</strong></div>;
 return <div>
  <div style={{...panel,display:"flex",justifyContent:"space-between",gap:12,alignItems:"center",flexWrap:"wrap"}}><div><h2 style={{color:gold,margin:"0 0 5px"}}>Accounting & reconciliation</h2><p style={muted}>Ledger-based overview · open balances are a current snapshot; collection totals use the selected payment date range.</p></div><label style={{display:"grid",gap:5,color:gold,fontSize:12}}>Payment date range<select value={period} onChange={e=>setPeriod(e.target.value)} style={{background:"#090909",color:"#fff",border:"1px solid #65501f",borderRadius:7,padding:10}}><option value="30">Last 30 days</option><option value="90">Last 90 days</option><option value="month">Month to date</option><option value="year">Year to date</option><option value="all">All recorded payments</option></select></label></div>
  <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(185px,1fr))",gap:10,marginBottom:14}}>
   {kpi("Customer payments received",money(collected),incoming.length+" posted payments in selected period")}
   {kpi("Customer receivables open",money(openAR.reduce((s,d)=>s+balance(d),0)),openAR.length+" open invoices")}
   {kpi("Overdue customer balances",money(overdueAR.reduce((s,d)=>s+balance(d),0)),overdueAR.length+" past-due invoices")}
   {kpi("Vendor bills outstanding",money(openAP.reduce((s,d)=>s+balance(d),0)),openAP.length+" open vendor bills")}
   {kpi("Overdue vendor bills",money(overdueAP.reduce((s,d)=>s+balance(d),0)),overdueAP.length+" past-due bills")}
   {kpi("Vendor payments recorded",money(vendorPaid),outgoing.length+" posted payments in selected period")}
  </div>
  <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(260px,1fr))",gap:12}}>
   <div style={panel}><h3 style={{color:gold,marginTop:0}}>Accounts receivable aging</h3>{aging.map(x=>bar(x.label,x.amount))}<p style={muted}>Aging is calculated from invoice due dates and remaining balances, after posted payments and applied credit notes.</p></div>
   <div style={panel}><h3 style={{color:gold,marginTop:0}}>Payment reconciliation</h3>{bar("Stripe payments posted",stripePayments.reduce((s,p)=>s+Number(p.amount||0),0))}{bar("Stripe payment count",stripePayments.length)}{bar("Unmatched Stripe references",unmatched.length)}{bar("Active / failed payment links",pendingLinks.length)}{bar("Pending credit / reversal requests",pendingAdjustments.length)}<p style={muted}>Stripe references are matched to stored checkout-session IDs. This is an internal ledger cross-check, not a bank payout or processor settlement reconciliation.</p>{unmatched.length>0&&<p style={{color:"#f0c36d",fontSize:12}}>Review unmatched Stripe entries against the Stripe Dashboard before closing the books.</p>}</div>
  </div>
  <div style={panel}><h3 style={{color:gold,marginTop:0}}>Recent posted payments</h3>{recent.length?<div style={{overflowX:"auto"}}><table style={{width:"100%",borderCollapse:"collapse",fontSize:13}}><thead><tr style={{color:gold,textAlign:"left"}}>{["Date","Customer / vendor","Invoice","Method","Reference","Amount"].map(x=><th key={x} style={{padding:"9px 7px",borderBottom:"1px solid #57451d"}}>{x}</th>)}</tr></thead><tbody>{recent.map(p=>{const d=docsById.get(p.document_id);return <tr key={p.id}><td style={{padding:"9px 7px",borderBottom:"1px solid #292929"}}>{p.payment_date||String(p.created_at||"").slice(0,10)}</td><td style={{padding:"9px 7px",borderBottom:"1px solid #292929"}}>{d?.party_name||"Unknown record"}</td><td style={{padding:"9px 7px",borderBottom:"1px solid #292929"}}>{d?.document_number||String(p.document_id||"").slice(0,8)}</td><td style={{padding:"9px 7px",borderBottom:"1px solid #292929"}}>{p.payment_method||"—"}</td><td style={{padding:"9px 7px",borderBottom:"1px solid #292929",maxWidth:180,overflowWrap:"anywhere"}}>{p.reference_number||"—"}</td><td style={{padding:"9px 7px",borderBottom:"1px solid #292929",fontWeight:700}}>{money(p.amount)}</td></tr>;})}</tbody></table></div>:<p style={muted}>No posted payments match this branch filter yet.</p>}</div>
  <p style={muted}>All figures come from AutoIntel's organization-scoped AR/AP ledger. Pending adjustment requests are not included in balances. Refunds, processor fees, bank deposits and payout settlement are not represented unless separately recorded in a connected accounting source.</p>
 </div>;
}
