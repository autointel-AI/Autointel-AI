import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
const cors={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, apikey, content-type","Access-Control-Allow-Methods":"GET, OPTIONS","Content-Type":"application/json"};
const json=(body,status=200)=>new Response(JSON.stringify(body),{status,headers:{...cors,"Cache-Control":"no-store"}});
const digest=async token=>Array.from(new Uint8Array(await crypto.subtle.digest("SHA-256",new TextEncoder().encode(token)))).map(x=>x.toString(16).padStart(2,"0")).join("");
Deno.serve(async req=>{
 if(req.method==="OPTIONS")return new Response("ok",{headers:cors});
 if(req.method!=="GET")return json({error:"Method not allowed"},405);
 const token=new URL(req.url).searchParams.get("token")||"";
 if(!/^[a-f0-9]{64}$/.test(token))return json({error:"Invalid feed token"},401);
 const url=Deno.env.get("SUPABASE_URL"),key=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
 if(!url||!key)return json({error:"Feed service is not configured"},503);
 const admin=createClient(url,key,{auth:{persistSession:false}});
 const {data:connection,error:ce}=await admin.from("vehicle_website_connections").select("id,organization_id,status").eq("feed_token_hash",await digest(token)).maybeSingle();
 if(ce||!connection||connection.status!=="active")return json({error:"Feed unavailable"},401);
 const {data:listings,error:le}=await admin.from("vehicle_listing_profiles").select("vehicle_id,asking_price,listing_description,updated_at").eq("organization_id",connection.organization_id).eq("published_to_website",true);
 if(le)return json({error:"Could not load inventory"},500);
 const ids=(listings||[]).map(x=>x.vehicle_id);if(!ids.length){await admin.from("vehicle_website_connections").update({last_accessed_at:new Date().toISOString()}).eq("id",connection.id);return json({schema:"autointel.vehicle-inventory.v1",generated_at:new Date().toISOString(),vehicles:[]});}
 const [{data:vehicles,error:ve},{data:media,error:me}]=await Promise.all([
  admin.from("vehicles").select("*").eq("organization_id",connection.organization_id).in("id",ids),
  admin.from("dealer_vehicle_media").select("id,vehicle_id,storage_path,photo_category,display_order").eq("organization_id",connection.organization_id).in("vehicle_id",ids).eq("approved_for_listing",true).order("display_order")
 ]);
 if(ve||me)return json({error:"Could not load listing details"},500);
 const active=(vehicles||[]).filter(v=>!["sold","wholesale_sold","disposed","deleted"].includes(String(v.status||"").toLowerCase()));
 const photosByVehicle=new Map();for(const p of media||[]){const {data:signed}=await admin.storage.from("dealer-vehicle-media").createSignedUrl(p.storage_path,86400);if(signed?.signedUrl){const a=photosByVehicle.get(p.vehicle_id)||[];a.push({url:signed.signedUrl,category:p.photo_category});photosByVehicle.set(p.vehicle_id,a);}}
 const profileById=new Map((listings||[]).map(x=>[x.vehicle_id,x]));
 const payload=active.map(v=>{const p=profileById.get(v.id);return {id:v.id,vin:v.vin,stock_number:v.stock_number,year:v.year,make:v.make,model:v.model,trim:v.trim,mileage:v.mileage,exterior_color:v.exterior_color,interior_color:v.interior_color,body_style:v.body_style,drivetrain:v.drivetrain,engine:v.engine,transmission:v.transmission,inventory_status:v.status,asking_price:p?.asking_price??null,description:p?.listing_description||"",photos:photosByVehicle.get(v.id)||[],updated_at:p?.updated_at||v.updated_at||null};});
 await admin.from("vehicle_website_connections").update({last_accessed_at:new Date().toISOString()}).eq("id",connection.id);
 return json({schema:"autointel.vehicle-inventory.v1",generated_at:new Date().toISOString(),vehicles:payload});
});
