import React,{useEffect,useRef,useState} from "react";
import {Capacitor} from "@capacitor/core";

const gold="#d4af37",panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:15,marginBottom:14},field={width:"100%",boxSizing:"border-box",padding:12,background:"#090909",border:"1px solid #65501f",borderRadius:8,color:"#fff"},button={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:8,padding:"11px 14px",fontWeight:800,cursor:"pointer"};
const validVin=value=>/^[A-HJ-NPR-Z0-9]{17}$/.test(String(value||"").trim().toUpperCase());

export default function MobileVinScanner({onScan}){
 const [vin,setVin]=useState(""),[cameraOpen,setCameraOpen]=useState(false),[cameraError,setCameraError]=useState(""),[canOpenSettings,setCanOpenSettings]=useState(false),[busy,setBusy]=useState(false);
 const videoRef=useRef(null),streamRef=useRef(null),timerRef=useRef(null),detectorRef=useRef(null);
 useEffect(()=>()=>{if(timerRef.current)clearInterval(timerRef.current);if(streamRef.current)streamRef.current.getTracks().forEach(track=>track.stop());},[]);
 function stopCamera(){if(timerRef.current)clearInterval(timerRef.current);timerRef.current=null;if(streamRef.current)streamRef.current.getTracks().forEach(track=>track.stop());streamRef.current=null;detectorRef.current=null;setCameraOpen(false);}
 async function startCamera(){
  setCameraError("");setCanOpenSettings(false);
  // Use the native ML Kit scanner in the iPhone app. Browser BarcodeDetector is
  // not consistently available in iOS Safari, so native builds must not depend on it.
  if(Capacitor.isNativePlatform()){
   try{
    const {BarcodeScanner,BarcodeFormat,LensFacing}=await import("@capacitor-mlkit/barcode-scanning");
    const {supported}=await BarcodeScanner.isSupported();
    if(!supported)throw new Error("This device does not support the native barcode scanner. Enter the VIN manually.");
    // iOS requires an explicit camera authorization flow. Android uses the
    // Google Play Services scanner below, which does not request CAMERA access.
    if(Capacitor.getPlatform()==="ios"){
     const current=await BarcodeScanner.checkPermissions();
     if(current.camera!=="granted"){
      const requested=await BarcodeScanner.requestPermissions();
      if(requested.camera!=="granted"){
       setCanOpenSettings(true);
       throw new Error("Camera access is not enabled. Allow AutoIntel AI to use the camera in iPhone Settings, or enter the VIN manually.");
      }
     }
    }
    if(Capacitor.getPlatform()==="android"){
     const {available}=await BarcodeScanner.isGoogleBarcodeScannerModuleAvailable();
     if(!available){
      await BarcodeScanner.installGoogleBarcodeScannerModule();
      setCameraError("Google's barcode scanner module is being installed by Google Play Services. When installation finishes, tap Open camera scanner again, or enter the VIN manually.");
      return;
     }
    }
    const {barcodes=[]}=await BarcodeScanner.scan({formats:[BarcodeFormat.Code39,BarcodeFormat.Code128],lensFacing:LensFacing.Back});
    const found=barcodes.map(item=>(item.rawValue||item.displayValue||"").replace(/[^A-Z0-9]/gi,"").toUpperCase()).find(validVin);
    if(found){setVin(found);setCameraError("");}
    else setCameraError("No valid 17-character VIN barcode was found. You can enter the VIN manually.");
   }catch(e){setCameraError(e.message||"The camera scanner could not start. Check camera permission or enter the VIN manually.");}
   return;
  }
  if(!("BarcodeDetector" in window)){setCameraError("Automatic camera barcode scanning is not supported by this browser. Enter the 17-character VIN below, or use the AutoIntel iPhone app.");return;}
  try{
   const available=typeof window.BarcodeDetector.getSupportedFormats==="function"?await window.BarcodeDetector.getSupportedFormats():["code_39","code_128","itf","qr_code"];
   const formats=["code_39","code_128"].filter(format=>available.includes(format));
   if(!formats.length)throw new Error("This browser does not support VIN barcode formats. Enter the VIN manually or use the AutoIntel iPhone app.");
   const detector=new window.BarcodeDetector({formats});
   const stream=await navigator.mediaDevices.getUserMedia({video:{facingMode:{ideal:"environment"}},audio:false});
   streamRef.current=stream;detectorRef.current=detector;setCameraOpen(true);
   requestAnimationFrame(()=>{if(videoRef.current){videoRef.current.srcObject=stream;videoRef.current.play().catch(()=>{});}});
   timerRef.current=setInterval(async()=>{
    const video=videoRef.current;if(!video||video.readyState<2||!detectorRef.current)return;
    try{const codes=await detectorRef.current.detect(video);const found=codes.map(x=>(x.rawValue||"").replace(/[^A-Z0-9]/gi,"").toUpperCase()).find(validVin);if(found){setVin(found);stopCamera();}}
    catch{/* Keep scanning; camera frames can be temporarily unavailable. */}
   },350);
  }catch(e){setCameraError(e.message||"Camera access was blocked. Allow camera access and try again.");stopCamera();}
 }
 async function submit(e){e.preventDefault();const clean=vin.trim().toUpperCase();if(!validVin(clean)){setCameraError("Enter a valid 17-character VIN. The letters I, O and Q are not used.");return;}setBusy(true);setCameraError("");try{await onScan?.(clean);}finally{setBusy(false);}}
 return <section style={panel}>
  <div style={{display:"flex",justifyContent:"space-between",alignItems:"center",gap:10,flexWrap:"wrap"}}><div><h3 style={{color:gold,margin:"0 0 4px"}}>Mobile VIN Scan & History Lookup</h3><p style={{color:"#aaa",fontSize:12,margin:0}}>Scan the VIN barcode on the windshield or door label, or enter the VIN manually. AutoIntel will find the dealer's inventory record and open its history-provider panel.</p></div><button type="button" style={button} onClick={startCamera}>Open camera scanner</button></div>
  {cameraOpen&&<div style={{marginTop:12}}><video ref={videoRef} muted playsInline autoPlay style={{width:"100%",maxHeight:280,objectFit:"cover",background:"#000",borderRadius:9}}/><p style={{color:"#aaa",fontSize:11}}>Hold the VIN barcode steady inside the camera view. Scanning stops when a valid 17-character VIN is detected.</p><button type="button" onClick={stopCamera} style={{...button,background:"#302710",color:"#f0d477"}}>Stop camera</button></div>}
  <form onSubmit={submit} style={{display:"flex",gap:8,marginTop:12,flexWrap:"wrap"}}><input value={vin} onChange={e=>setVin(e.target.value.toUpperCase().replace(/[^A-HJ-NPR-Z0-9]/g,"").slice(0,17))} autoCapitalize="characters" autoCorrect="off" spellCheck={false} inputMode="text" placeholder="Enter or scan 17-character VIN" aria-label="Vehicle identification number" style={{...field,flex:"1 1 230px"}}/><button disabled={busy} style={button}>{busy?"Looking up…":"Find vehicle & history"}</button></form>
  {cameraError&&<p role="alert" style={{color:"#ffb3a8",fontSize:12,marginBottom:0}}>{cameraError}</p>}
  {canOpenSettings&&<button type="button" style={{...button,marginTop:8}} onClick={async()=>{try{const {BarcodeScanner}=await import("@capacitor-mlkit/barcode-scanning");await BarcodeScanner.openSettings();}catch(e){setCameraError(e.message||"Unable to open iPhone Settings. Open Settings manually and enable AutoIntel AI camera access.");}}}>Open iPhone Settings</button>}
  <p style={{color:"#777",fontSize:11,marginBottom:0}}>Native iPhone scanning uses the device camera and requests permission only when started. Browser scanning requires HTTPS and BarcodeDetector support. Manual VIN entry remains available on every phone.</p>
 </section>;
}
