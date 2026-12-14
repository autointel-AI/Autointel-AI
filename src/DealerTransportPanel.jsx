import React,{useState} from "react";
export default function DealerTransportPanel({vehicles=[]}){
 const [id,setId]=useState(""),[pickup,setPickup]=useState(""),[delivery,setDelivery]=useState(""),[notice,setNotice]=useState("");
 const vehicle=vehicles.find(v=>v.id===id);
 const copy=async()=>{try{await navigator.clipboard.writeText(["Vehicle: "+[vehicle.year,vehicle.make,vehicle.model].filter(Boolean).join(" "),"VIN: "+(vehicle.vin||""),"Pickup: "+pickup.trim(),"Delivery: "+delivery.trim()].join("\n"));setNotice("Transport details copied. Review and submit in your provider account.");}catch{setNotice("Clipboard unavailable. Enter the displayed details in your provider account manually.");}};
 const field={background:"#090909",color:"#fff",border:"1px solid #65501f",borderRadius:8,padding:10,width:"100%",boxSizing:"border-box"};
 return <section style={{background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:15,marginBottom:14}}>
 <h2 style={{color:"#d4af37",marginTop:0}}>Dealer Transportation Center</h2>
 <p style={{color:"#aaa"}}>Prepare a vehicle shipment using your own authorized provider account. Live API access is pending; no load is posted from this screen.</p>
 <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(190px,1fr))",gap:10}}>
 <label>Vehicle<select style={field} value={id} onChange={e=>{setId(e.target.value);setNotice("");}}><option value="">Select inventory vehicle</option>{vehicles.map(v=><option key={v.id} value={v.id}>{[v.year,v.make,v.model,v.vin].filter(Boolean).join(" ")}</option>)}</select></label>
 <label>Pickup location<input style={field} value={pickup} onChange={e=>setPickup(e.target.value)}/></label>
 <label>Delivery location<input style={field} value={delivery} onChange={e=>setDelivery(e.target.value)}/></label></div>
 <button type="button" disabled={!vehicle||!pickup.trim()||!delivery.trim()} onClick={copy} style={{marginTop:12,padding:10,borderRadius:8,background:"#d4af37",color:"#111",border:0}}>Copy shipment details</button>
 {notice&&<p role="status">{notice}</p>}
 <div style={{display:"flex",gap:18,flexWrap:"wrap",marginTop:12}}><a href="https://www.centraldispatch.com/" target="_blank" rel="noopener noreferrer" style={{color:"#d4af37"}}>Open Central Dispatch</a><a href="https://superdispatch.com/" target="_blank" rel="noopener noreferrer" style={{color:"#d4af37"}}>Open Super Dispatch</a></div>
 <p style={{color:"#aaa",fontSize:12}}>Provider subscriptions and approved API credentials are required for direct posting, carrier assignment, tracking and delivery documents.</p></section>;
}
