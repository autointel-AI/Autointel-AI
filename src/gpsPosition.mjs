// Normalize authorized Traccar position responses; authorization and tenant mapping
// must be performed server-side before calling this adapter.
export function normalizeTraccarPosition(position,authorizedDeviceId){
 if(!position||authorizedDeviceId==null||String(position.deviceId)!==String(authorizedDeviceId)||position.valid!==true)return null;
 const {latitude,longitude}=position;
 if(!Number.isFinite(latitude)||!Number.isFinite(longitude)||Math.abs(latitude)>90||Math.abs(longitude)>180)return null;
 const timestamp=Date.parse(position.fixTime);
 if(!Number.isFinite(timestamp))return null;
 return {latitude,longitude,recordedAt:new Date(timestamp).toISOString(),speedKph:Number.isFinite(position.speed)&&position.speed>=0?position.speed*1.852:null,ignition:typeof position.attributes?.ignition==="boolean"?position.attributes.ignition:null};
}
export function positionFreshness(recordedAt,now=Date.now(),maxAgeMs=300000){
 const t=Date.parse(recordedAt);
 if(!Number.isFinite(t)||t>now+60000)return "unknown";
 return now-t>maxAgeMs?"stale":"recent";
}
