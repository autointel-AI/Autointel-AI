import React,{useState} from "react";
import {
 CapacitorBarcodeScanner,
 CapacitorBarcodeScannerAndroidScanningLibrary,
 CapacitorBarcodeScannerCameraDirection,
 CapacitorBarcodeScannerTypeHint,
} from "@capacitor/barcode-scanner";

const gold="#d4af37",panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:15,marginBottom:14},field={width:"100%",boxSizing:"border-box",padding:12,background:"#090909",border:"1px solid #65501f",borderRadius:8,color:"#fff"},button={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:8,padding:"11px 14px",fontWeight:800,cursor:"pointer"};
const validVin=value=>/^[A-HJ-NPR-Z0-9]{17}$/.test(String(value||"").trim().toUpperCase());

export default function MobileVinScanner({onScan}){
 const [vin,setVin]=useState(""),[cameraError,setCameraError]=useState(""),[busy,setBusy]=useState(false);

 async function startCamera(){
  setCameraError("");
  setBusy(true);
  try{
   const result=await CapacitorBarcodeScanner.scanBarcode({
    hint:CapacitorBarcodeScannerTypeHint.ALL,
    scanInstructions:"Align the vehicle VIN barcode inside the camera view.",
    scanText:"Scan VIN",
    scanButton:false,
    cameraDirection:CapacitorBarcodeScannerCameraDirection.BACK,
    android:{scanningLibrary:CapacitorBarcodeScannerAndroidScanningLibrary.ZXING},
   });
   const found=String(result?.ScanResult||"").replace(/[^A-Z0-9]/gi,"").toUpperCase();
   if(validVin(found)){setVin(found);setCameraError("");}
   else if(found)setCameraError("A barcode was detected, but it is not a valid 17-character VIN. Try again or enter the VIN manually.");
   else setCameraError("No barcode was detected. Try again or enter the VIN manually.");
  }catch(e){
   const message=e?.message||"";
   if(!/cancel|dismiss/i.test(message))setCameraError(message||"Camera access was unavailable. Allow camera permission and try again, or enter the VIN manually.");
  }finally{setBusy(false);}
 }

 async function submit(e){
  e.preventDefault();
  const clean=vin.trim().toUpperCase();
  if(!validVin(clean)){setCameraError("Enter a valid 17-character VIN. The letters I, O and Q are not used.");return;}
  setBusy(true);setCameraError("");
  try{await onScan?.(clean);}
  finally{setBusy(false);}
 }

 return <section style={panel}>
  <div style={{display:"flex",justifyContent:"space-between",alignItems:"center",gap:10,flexWrap:"wrap"}}>
   <div><h3 style={{color:gold,margin:"0 0 4px"}}>Mobile VIN Scan & History Lookup</h3><p style={{color:"#aaa",fontSize:12,margin:0}}>Use the native camera scanner on iPhone and Android, or enter the VIN manually. AutoIntel will find the vehicle record and open its history-provider panel.</p></div>
   <button type="button" style={button} onClick={startCamera} disabled={busy}>{busy?"Opening scanner…":"Open camera scanner"}</button>
  </div>
  <form onSubmit={submit} style={{display:"flex",gap:8,marginTop:12,flexWrap:"wrap"}}>
   <input value={vin} onChange={e=>setVin(e.target.value.toUpperCase().replace(/[^A-HJ-NPR-Z0-9]/g,"").slice(0,17))} autoCapitalize="characters" autoCorrect="off" spellCheck={false} inputMode="text" placeholder="Enter or scan 17-character VIN" aria-label="Vehicle identification number" style={{...field,flex:"1 1 230px"}}/>
   <button disabled={busy} style={button}>{busy?"Looking up…":"Find vehicle & history"}</button>
  </form>
  {cameraError&&<p role="alert" style={{color:"#ffb3a8",fontSize:12,marginBottom:0}}>{cameraError}</p>}
  <p style={{color:"#777",fontSize:11,marginBottom:0}}>Camera scanning uses the native iOS/Android scanner and a browser fallback. Camera permission is required; manual VIN entry remains available on every device.</p>
 </section>;
}
