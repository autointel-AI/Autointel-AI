import React,{useState,useRef,useEffect} from "react";
import {CapacitorBarcodeScanner,CapacitorBarcodeScannerTypeHint,CapacitorBarcodeScannerCameraDirection,CapacitorBarcodeScannerAndroidScanningLibrary} from "@capacitor/barcode-scanner";

export function parseLicenseName(raw){
 if(!/ANSI\s|AAMVA/i.test(String(raw||"")))return "";
 const fields={};
 for(const line of String(raw||"").split(/[\r\n\x1e]+/)){
  const match=line.match(/^(?:DL|ID)?(DCS|DAC|DAD)([^\r\n]+)$/);
  if(match)fields[match[1]]=match[2].trim();
 }
 if(!fields.DAC||!fields.DCS)return "";
 return [fields.DAC,/^(NONE|NA|N\/A)$/i.test(fields.DAD||"")?null:fields.DAD,fields.DCS].filter(Boolean).join(" ");
}
export default function RentalIdScanner({onConfirm}){
 const [name,setName]=useState(""),[busy,setBusy]=useState(false),[message,setMessage]=useState("");
 const mounted=useRef(true);
 useEffect(()=>{mounted.current=true;return()=>{mounted.current=false;};},[]);
 async function scan(){
  setBusy(true);setMessage("");setName("");
  try{
   const result=await CapacitorBarcodeScanner.scanBarcode({hint:CapacitorBarcodeScannerTypeHint.ALL,scanInstructions:"Scan the barcode on the back of the driver license.",scanText:"Scan driver license",scanButton:false,cameraDirection:CapacitorBarcodeScannerCameraDirection.BACK,android:{scanningLibrary:CapacitorBarcodeScannerAndroidScanningLibrary.ZXING}});
   if(!mounted.current)return;
   const found=parseLicenseName(result?.ScanResult);
   if(found)setName(found);else setMessage("License name could not be read. Enter the customer name manually.");
  }catch{if(mounted.current)setMessage("Scanner unavailable or canceled. You can enter the customer name manually.");}
  finally{if(mounted.current)setBusy(false);}
 }
 return <section style={{gridColumn:"1 / -1",border:"1px solid #57451d",borderRadius:10,padding:12}}>
 <strong style={{color:"#d4af37"}}>Driver license scan</strong>
 <p style={{fontSize:12,color:"#aaa"}}>With the renter's permission, scan the back barcode to fill their name. Review the physical license separately. This does not verify identity, age, validity or driving eligibility. The raw barcode and license number are not saved by this feature.</p>
 <button type="button" disabled={busy} onClick={scan} style={{padding:10,background:"#d4af37",color:"#111",border:0,borderRadius:8}}>{busy?"Opening camera…":"Scan driver license"}</button>
 {name&&<div style={{marginTop:10}}><label>Review scanned name <input value={name} onChange={e=>setName(e.target.value)} style={{background:"#111",color:"#fff",padding:8,border:"1px solid #57451d"}}/></label> <button type="button" disabled={!name.trim()} onClick={()=>{onConfirm(name.trim());setName("");setMessage("Name copied to rental form. Review before saving.");}}>Use name</button> <button type="button" onClick={()=>setName("")}>Discard</button></div>}
 {message&&<p role="status" style={{fontSize:12}}>{message}</p>}
 </section>;
}
