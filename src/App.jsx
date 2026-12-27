import React, { Suspense, lazy, useCallback, useEffect, useState } from "react";
import { supabase } from "./lib/supabase";
import MobileVinScanner from "./MobileVinScanner";
import RentalIdScanner from "./RentalIdScanner";
import DealerTransportPanel from "./DealerTransportPanel";
import WorkspaceNavigation from "./WorkspaceNavigation";
import WorkspaceDashboard from "./WorkspaceDashboard";
import { VehicleHistoryAccess } from "./ProviderAccessPanels";
import CopilotErrorBoundary from "./CopilotErrorBoundary";
import BusinessOnboarding from "./BusinessOnboarding";
import ScreenAIHelper from "./ScreenAIHelper";
import GPSFleetCenter from "./GPSFleetCenter";

// Load operational workspaces on demand so the initial login/dashboard bundle stays small.
const CollisionSuite = lazy(() => import("./CollisionSuite"));
const SubscriptionCenter = lazy(() => import("./SubscriptionCenter"));
const EmployeeManagement = lazy(() => import("./EmployeeManagement"));
const AICopilot = lazy(() => import("./AICopilot"));
const VisualRepairCenter = lazy(() => import("./VisualRepairCenter"));
const PlatformAdmin = lazy(() => import("./PlatformAdmin"));
const CustomerHub = lazy(() => import("./CustomerHub"));
const AIStudio = lazy(() => import("./AIStudio"));
const TaskCenter = lazy(() => import("./TaskCenter"));
const NetworkCenter = lazy(() => import("./NetworkCenter"));
const OpportunityEngine = lazy(() => import("./OpportunityEngine"));
const ExecutiveManager = lazy(() => import("./ExecutiveManager"));
const ProfitLeakCenter = lazy(() => import("./ProfitLeakCenter"));
const FinancialCenter = lazy(() => import("./FinancialCenter"));
const AccountsCenter = lazy(() => import("./AccountsCenter"));
const CollectionsCenter = lazy(() => import("./CollectionsCenter"));
const CustomerPortal = lazy(() => import("./CustomerPortal"));
const VehicleIntelligence = lazy(() => import("./VehicleIntelligence"));
const VehicleLifecycleCenter = lazy(() => import("./VehicleLifecycleCenter"));
const VehicleAcquisitionCenter = lazy(() => import("./VehicleAcquisitionCenter"));
const DealerVehiclePhotoStudio = lazy(() => import("./DealerVehiclePhotoStudio"));
const WebsitePublishingCenter = lazy(() => import("./WebsitePublishingCenter"));
const VehicleAppraisalCenter = lazy(() => import("./VehicleAppraisalCenter"));
const VehicleInspectionCenter = lazy(() => import("./VehicleInspectionCenter"));
const ServiceSchedulingCenter = lazy(() => import("./ServiceSchedulingCenter"));
const DataImportCenter = lazy(() => import("./DataImportCenter"));
const PartsInventoryCenter = lazy(() => import("./PartsInventoryCenter"));
const EmployeeTimeClock = lazy(() => import("./EmployeeTimeClock"));
const BranchPerformanceCenter = lazy(() => import("./BranchPerformanceCenter"));
const DealerToolsCenter = lazy(() => import("./DealerToolsCenter"));
const AuctionCenter = lazy(() => import("./AuctionCenter"));

const tabs=[["dashboard","Dashboard"],["opportunities","Opportunity Engine"],["customers","Customer Hub"],["vehicle_intel","Vehicle Intelligence"],["inspections","Vehicle Inspections"],["service_schedule","Service Scheduling"],["vehicles","Vehicles"],["auctions","Auction Center"],["vehicle_lifecycle","Vehicle Lifecycle"],["parts","Parts & Purchasing"],["branch_reports","Branch Reports"],["time_clock","Time Clock"],["repairs","Repair Orders"],["estimates","Estimates"],["rentals","Rentals"],["collision","Collision Suite"],["tow","Tow Center"],["network","ATO365 Network"],["vin","VIN & Recalls"],["subscriptions","Subscriptions"],["settings","Settings"]];
const money=v=>"$"+Number(v||0).toFixed(2);
const btn={background:"linear-gradient(135deg,#f0d477,#b58b24)",color:"#111",border:0,borderRadius:8,padding:"12px 16px",fontWeight:800,cursor:"pointer"};
const input={width:"100%",padding:12,background:"#090909",border:"1px solid #65501f",borderRadius:8,color:"#fff"};
const panel={background:"#151515",border:"1px solid #57451d",borderRadius:12,padding:20,marginBottom:18};
const label={display:"grid",gap:6,color:"#d4af37",fontSize:12};
const field=(name,type="text",required=false)=><input name={name} type={type} required={required} style={input}/>;

export default function App(){
 const [user,setUser]=useState(null),[org,setOrg]=useState(null),[section,setSection]=useState("dashboard");
 const [workspaceChoices,setWorkspaceChoices]=useState([]);
 const [showWorkspaceSetup,setShowWorkspaceSetup]=useState(false);
 const [orgRole,setOrgRole]=useState("");
 const [orgJobTitle,setOrgJobTitle]=useState("Employee");
 const [orgPermissions,setOrgPermissions]=useState({});
 const [data,setData]=useState({customers:[],vehicles:[],repairs:[],estimates:[],rentals:[],towJobs:[],towDrivers:[],towTrucks:[],towProfiles:[],branches:[]});
 const [loading,setLoading]=useState(true),[busy,setBusy]=useState(false),[error,setError]=useState(""),[notice,setNotice]=useState("");
 const [orgName,setOrgName]=useState(""),[orgType,setOrgType]=useState("dealer"),[form,setForm]=useState(null);
 const [rentalCustomerName,setRentalCustomerName]=useState("");
 const [vin,setVin]=useState(""),[decoded,setDecoded]=useState(null),[recalls,setRecalls]=useState([]);
 const [query,setQuery]=useState("");
 const [globalSearch,setGlobalSearch]=useState("");
 const [selectedCustomerId,setSelectedCustomerId]=useState("");
 const [selectedInventoryVehicleId,setSelectedInventoryVehicleId]=useState("");
 const [scannedHistoryVehicle,setScannedHistoryVehicle]=useState(null);
 const [vehicleIntelSearch,setVehicleIntelSearch]=useState("");
 const [isPlatformAdmin,setIsPlatformAdmin]=useState(false);
 const [access,setAccess]=useState({loading:false,modules:[],hasPlan:false,error:""});
 const [towSearch,setTowSearch]=useState({city:"",state:""}),[networkProviders,setNetworkProviders]=useState([]);
 const [vehicleMake,setVehicleMake]=useState("");
 const [vehicleYear,setVehicleYear]=useState("");
 const [vehicleVin,setVehicleVin]=useState("");
 const [vehicleMakes,setVehicleMakes]=useState([]);
 const [vehicleModels,setVehicleModels]=useState([]);
 const [progressLinks,setProgressLinks]=useState({});
 const [progressBusy,setProgressBusy]=useState("");
 const [progressCopied,setProgressCopied]=useState("");
 const [progressError,setProgressError]=useState("");
 const [progressDraft,setProgressDraft]=useState(null);
 const [progressPublished,setProgressPublished]=useState("");
 const publishCustomerProgress=async e=>{
  e.preventDefault();
  const draft=progressDraft;
  if(!draft||draft.organizationId!==org?.id||!["owner","admin"].includes(orgRole))return;
  const message=draft.message.trim();
  if(!message||message.length>2000)return;
  setProgressBusy(draft.repairId);setProgressError("");setProgressPublished("");
  try{
   const {error:publishError}=await supabase.from("customer_repair_updates").insert({organization_id:draft.organizationId,repair_order_id:draft.repairId,customer_id:draft.customerId,stage:draft.stage,message,created_by:user.id});
   if(publishError)throw publishError;
   setProgressDraft(current=>current===draft?null:current);
   setProgressPublished("Customer-visible repair update published.");
  }catch(e){setProgressError(e.message||"Could not publish repair update.");}
  finally{setProgressBusy("");}
 };

 const createCustomerProgressLink=async ro=>{
  if(!org?.id||!ro?.id||!ro?.customer_id){setProgressError("This repair order must have a linked customer before creating a progress link.");return;}
  setProgressBusy(ro.id);setProgressError("");
  try{
   const {data:result,error:invokeError}=await supabase.functions.invoke("customer-progress-share",{body:{action:"create",organization_id:org.id,repair_order_id:ro.id,customer_id:ro.customer_id}});
   if(invokeError||result?.error)throw new Error(result?.error||invokeError?.message||"Could not create the customer link.");
   setProgressLinks(current=>({...current,[ro.id]:{url:result.url,expiresAt:result.expiresAt,linkId:result.linkId}}));
  }catch(e){setProgressError(e.message||"Could not create the customer link.");}
  finally{setProgressBusy("");}
 };
 const revokeCustomerProgressLink=async ro=>{
  const link=progressLinks[ro.id];if(!link||!org?.id)return;
  setProgressBusy(ro.id);setProgressError("");
  try{
   const {data:result,error:invokeError}=await supabase.functions.invoke("customer-progress-share",{body:{action:"revoke",organization_id:org.id,link_id:link.linkId}});
   if(invokeError||result?.error)throw new Error(result?.error||invokeError?.message||"Could not revoke the link.");
   setProgressLinks(current=>{const next={...current};delete next[ro.id];return next;});
  }catch(e){setProgressError(e.message||"Could not revoke the customer link.");}
  finally{setProgressBusy("");}
 };

 const load=useCallback(async (organization,memberRole="",permissions={})=>{
  const empty={customers:[],vehicles:[],repairs:[],estimates:[],rentals:[],towJobs:[],towDrivers:[],towTrucks:[],towProfiles:[],branches:[]};
  if(!organization){setData(empty);return;}
  setLoading(true);
  try{
   const ownerOrAdmin=["owner","admin"].includes(memberRole);
   const allowed=key=>memberRole==="owner"||memberRole==="admin"||permissions?.[key]===true;
   const tables=[];
   if(allowed("customers"))tables.push(["customers","customers"]);
   if(allowed("vehicles"))tables.push(["vehicles","vehicles"]);
   if(allowed("service"))tables.push(["repairs","repair_orders"]);
   if(allowed("service")||allowed("collision"))tables.push(["estimates","repair_estimates"]);
   if(allowed("rentals"))tables.push(["rentals","rental_contracts"]);
   if(allowed("tow"))tables.push(["towJobs","tow_jobs"],["towDrivers","tow_drivers"],["towTrucks","tow_trucks"],["towProfiles","tow_company_profiles"]);
   if(ownerOrAdmin||allowed("tasks")||allowed("reports")||allowed("manage_team")||allowed("financials")||allowed("parts"))tables.push(["branches","organization_branches"]);
   const fetchAll=async table=>{
    const rows=[];let offset=0;const pageSize=1000;
    while(true){
     const {data:page,error:pageError}=await supabase.from(table).select("*").eq("organization_id",organization.id).order("created_at",{ascending:false}).range(offset,offset+pageSize-1);
     if(pageError)throw pageError;
     rows.push(...(page||[]));
     if((page||[]).length<pageSize)return rows;
     offset+=pageSize;
    }
   };
   const pairs=await Promise.all(tables.map(async ([key,table])=>[key,await fetchAll(table)]));
   setData({...empty,...Object.fromEntries(pairs)});setError("");
  }catch(e){setError(e.message||"Could not load records.");}finally{setLoading(false);}
 },[orgRole,orgPermissions]);;
 const clearWorkspaceState=()=>{
  setProgressDraft(null);setProgressLinks({});setProgressCopied("");setProgressError("");setProgressPublished("");
  setData({customers:[],vehicles:[],repairs:[],estimates:[],rentals:[],towJobs:[],towDrivers:[],towTrucks:[],towProfiles:[],branches:[]});
  setAccess({loading:false,modules:[],hasPlan:false,error:""});setSelectedCustomerId("");setSelectedInventoryVehicleId("");setScannedHistoryVehicle(null);setQuery("");setGlobalSearch("");setForm(null);
 };
 const selectWorkspace=async(membership,userId=user?.id)=>{
  const selected=membership?.organizations;
  if(!selected?.id||!userId)return;
  clearWorkspaceState();setLoading(true);setError("");
  try{
   const {data:permissionProfile,error:permissionError}=await supabase.from("organization_member_permissions").select("permissions").eq("organization_id",selected.id).eq("user_id",userId).maybeSingle();
   if(permissionError)throw permissionError;
   setOrg(selected);setOrgRole(membership.role||"");setOrgJobTitle(membership.job_title||(membership.role==="owner"?"Owner":membership.role==="admin"?"General Manager":"Employee"));setOrgPermissions(permissionProfile?.permissions||{});setSection("dashboard");setForm(null);
  }catch(e){setError(e.message||"Could not load this company workspace.");}
  finally{setLoading(false);}
 };
 useEffect(()=>{(async()=>{
  try{
   const {data:a,error:e}=await supabase.auth.getUser();if(e)throw e;setUser(a.user);
   if(!a.user){clearWorkspaceState();setOrg(null);setWorkspaceChoices([]);setOrgRole("");setOrgJobTitle("Employee");setOrgPermissions({});return;}
   // Signup metadata is only a workspace-form suggestion, never an authorization source.
   const requestedType=a.user.user_metadata?.requested_account_type;
   const supportedTypes=["dealer","body_shop","mechanic_shop","rental_company","fleet","towing_company","finance_company"];
   if(supportedTypes.includes(requestedType))setOrgType(requestedType);
   const requestedCompany=a.user.user_metadata?.company_name;
   if(typeof requestedCompany==="string"&&requestedCompany.trim())setOrgName(requestedCompany.trim());
   const hasEmployeeInvite=Boolean(a.user.user_metadata?.autointel_invitation_id);if(hasEmployeeInvite){const {data:inviteResult,error:inviteError}=await supabase.functions.invoke("organization-employees",{body:{action:"accept"}});if(inviteError||inviteResult?.error)throw new Error("Could not verify your employee invitation. Please refresh or contact your workspace owner.");}
   const {data:m,error:me}=await supabase.from("organization_memberships").select("organization_id,role,job_title,organizations(id,name,organization_type,subscription_enforcement_enabled,is_founding_owner)").eq("user_id",a.user.id).order("organization_id");
   if(me)throw me;const memberships=(m||[]).filter(x=>x.organizations?.id);if(memberships.length>1){setWorkspaceChoices(memberships);setOrg(null);setOrgRole("");setOrgJobTitle("Employee");setOrgPermissions({});}else if(memberships.length===1){setWorkspaceChoices([]);await selectWorkspace(memberships[0],a.user.id);}else{setWorkspaceChoices([]);setOrg(null);setOrgRole("");setOrgJobTitle("Employee");setOrgPermissions({});}
  }catch(e){setError(e.message);}finally{setLoading(false);}
 })();},[]);
 useEffect(()=>{if(org)load(org,orgRole,orgPermissions);},[org,orgRole,orgPermissions,load]);
 useEffect(()=>{if(!user?.id)return;let live=true;supabase.from("platform_admins").select("user_id").eq("user_id",user.id).maybeSingle().then(({data})=>{if(live)setIsPlatformAdmin(!!data);});return()=>{live=false;};},[user?.id]);
 useEffect(()=>{if(!org?.id||!org.subscription_enforcement_enabled||org.is_founding_owner){setAccess({loading:false,modules:[],hasPlan:!!org?.is_founding_owner,error:""});return;}let cancelled=false,expiryTimer=null;const refresh=async()=>{setAccess(s=>({...s,loading:true,error:""}));try{const [p,m]=await Promise.all([supabase.from("organization_plan_subscriptions").select("status,ends_at").eq("organization_id",org.id).in("status",["active","trialing"]),supabase.from("organization_subscriptions").select("status,ends_at,subscription_catalog(product_code)").eq("organization_id",org.id).in("status",["active","trialing"])]);if(p.error)throw p.error;if(m.error)throw m.error;const now=Date.now();const all=[...(p.data||[]),...(m.data||[])];const valid=x=>!x.ends_at||new Date(x.ends_at).getTime()>now;const plans=(p.data||[]).filter(valid);const modules=(m.data||[]).filter(valid).map(x=>x.subscription_catalog?.product_code).filter(Boolean);if(!cancelled)setAccess({loading:false,modules,hasPlan:plans.length>0,error:""});const expirations=all.map(x=>x.ends_at?new Date(x.ends_at).getTime():NaN).filter(t=>Number.isFinite(t)&&t>now);if(expirations.length)expiryTimer=window.setTimeout(()=>{if(!cancelled)refresh();},Math.max(0,Math.min(...expirations)-now+250));}catch(e){if(!cancelled)setAccess({loading:false,modules:[],hasPlan:false,error:e.message||"Could not verify subscription access."});}};refresh();return()=>{cancelled=true;if(expiryTimer!==null)window.clearTimeout(expiryTimer);};},[org?.id,org?.subscription_enforcement_enabled,org?.is_founding_owner]);
 useEffect(()=>{if(form!=="vehicle")return;let active=true;(async()=>{try{const r=await fetch("https://vpic.nhtsa.dot.gov/api/vehicles/GetMakesForVehicleType/car?format=json");const j=await r.json();if(active)setVehicleMakes((j.Results||[]).map(x=>x.MakeName).filter(Boolean).sort());}catch{if(active)setVehicleMakes([]);}})();return()=>{active=false;};},[form]);
 useEffect(()=>{if(form!=="vehicle"||!vehicleMake.trim()||!vehicleYear)return;let active=true;(async()=>{try{const u="https://vpic.nhtsa.dot.gov/api/vehicles/GetModelsForMakeYear/make/"+encodeURIComponent(vehicleMake.trim())+"/modelyear/"+encodeURIComponent(vehicleYear)+"?format=json";const r=await fetch(u);const j=await r.json();if(active)setVehicleModels((j.Results||[]).map(x=>x.Model_Name).filter(Boolean).sort());}catch{if(active)setVehicleModels([]);}})();return()=>{active=false;};},[form,vehicleMake,vehicleYear]);


 const fillVehicleFromVin=async()=>{
  const clean=vehicleVin.trim().toUpperCase();
  if(!/^[A-HJ-NPR-Z0-9]{17}$/.test(clean)){setError("Enter a valid 17-character VIN first.");return;}
  setBusy(true);setError("");
  try{
   const r=await fetch("https://vpic.nhtsa.dot.gov/api/vehicles/DecodeVinValues/"+encodeURIComponent(clean)+"?format=json");
   if(!r.ok)throw new Error("VIN lookup unavailable.");
   const j=await r.json();const d=j.Results?.[0];
   if(!d||(!d.Make&&!d.Model))throw new Error("No vehicle details found for this VIN.");
   setVehicleVin(clean);
   if(d.ModelYear)setVehicleYear(d.ModelYear);
   if(d.Make){setVehicleMake(d.Make);setVehicleModels([]);}
   const put=(name,value)=>{const el=document.querySelector('[name="'+name+'"]');if(el&&value)el.value=value;};
   put("model",d.Model);
   put("trim",d.Trim);
   put("engine",d.EngineModel);
   put("transmission",d.TransmissionStyle);
   put("body_style",d.BodyClass);
   put("drivetrain",d.DriveType);
   setNotice("VIN decoded. Review the details and fill in anything missing.");
   setDecoded(d);
   return d;
  }catch(e){setError(e.message||"Could not decode VIN.");}
  finally{setBusy(false);}
 };
 const handleInventoryVinScan=async scannedVin=>{
  setError("");setNotice("");
  const match=data.vehicles.find(v=>(v.vin||"").toUpperCase()===scannedVin);
  if(match){setSelectedInventoryVehicleId(match.id);setScannedHistoryVehicle(null);setNotice("Vehicle found in inventory. Its history accounts are displayed in the vehicle details.");return;}
  setBusy(true);
  try{
   const response=await fetch("https://vpic.nhtsa.dot.gov/api/vehicles/DecodeVinValues/"+encodeURIComponent(scannedVin)+"?format=json");
   if(!response.ok)throw new Error("VIN scanned, but vehicle details could not be decoded.");
   const result=await response.json(),decoded=result.Results?.[0]||{};
   setScannedHistoryVehicle({vin:scannedVin,year:decoded.ModelYear||"",make:decoded.Make||"",model:decoded.Model||"",trim:decoded.Trim||""});
   setSelectedInventoryVehicleId("");
   setNotice("VIN scanned. This vehicle is not in your inventory yet; you can still review the dealership's connected history-provider accounts.");
  }catch(e){setScannedHistoryVehicle({vin:scannedVin});setSelectedInventoryVehicleId("");setError(e.message||"VIN scanned. Provider history access is available below.");}
  finally{setBusy(false);}
 };
 const searchTowNetwork=async e=>{e?.preventDefault?.();setBusy(true);setError("");try{let q=supabase.from("tow_company_profiles").select("organization_id,company_name,phone,email,city,state,service_radius_miles,service_types,verification_status").eq("is_network_listed",true).eq("verification_status","verified");if(towSearch.city.trim())q=q.ilike("city","%"+towSearch.city.trim()+"%");if(towSearch.state.trim())q=q.ilike("state","%"+towSearch.state.trim()+"%");const {data:d,error:e2}=await q.limit(30);if(e2)throw e2;setNetworkProviders(d||[]);}catch(e){setError(e.message||"Could not search tow providers.");}finally{setBusy(false);}};
 const createOrg=async e=>{
  e.preventDefault();setBusy(true);setError("");setNotice("");
  try{
   const hadExistingWorkspaces=workspaceChoices.length>0||Boolean(org?.id);
   const {data:result,error:setupError}=await supabase.functions.invoke("create-workspace-with-trial",{body:{name:orgName.trim(),organization_type:orgType}});
   if(setupError)throw setupError;
   if(result?.error)throw new Error(result.error);
   if(!result?.organization?.id)throw new Error("Workspace setup did not return a valid company.");
   const {data:memberships,error:membershipsError}=await supabase.from("organization_memberships").select("organization_id,role,job_title,organizations(id,name,organization_type,subscription_enforcement_enabled,is_founding_owner)").eq("user_id",user.id).order("organization_id");
   if(membershipsError)throw membershipsError;
   const availableWorkspaces=(memberships||[]).filter(item=>item.organizations?.id);
   setWorkspaceChoices(availableWorkspaces.length>1?availableWorkspaces:[]);
   setOrg(result.organization);setOrgRole("owner");setOrgJobTitle("Owner");setOrgPermissions({});setShowWorkspaceSetup(false);setSection("dashboard");
   setNotice(result.trial?.status==="founding_owner"?"Prestige company workspace created. Permanent ATO365 owner access is active.":result.trial?.status==="trialing"?(hadExistingWorkspaces?"Company workspace added. It shares the owner account’s original 30-day trial and expiration date.":"Workspace created. Your 30-day free trial is active."):result.trial?.status==="suspended"?"Company workspace created. The shared trial period has ended; choose a subscription plan to reactivate modules.": "Workspace created. Trial activation is being verified; refresh Subscription Center shortly.");
   setOrgName("");
  }catch(e){setError(e.message||"Could not create your workspace.");}finally{setBusy(false);}
 };
 const save=async e=>{
  e.preventDefault();if(!org)return;setBusy(true);setError("");const f=new FormData(e.currentTarget);const v=Object.fromEntries(f.entries());let table,payload;
  try{
   if(form==="vehicle"){table="vehicles";payload={organization_id:org.id,created_by:user.id,branch_id:v.branch_id||null,vin:v.vin.toUpperCase(),year:v.year?Number(v.year):null,make:v.make,model:v.model,trim:v.trim,customer_id:v.customer_id||null,exterior_color:v.exterior_color,interior_color:v.interior_color,body_style:v.body_style,drivetrain:v.drivetrain,engine:v.engine,transmission:v.transmission,mileage:v.mileage?Number(v.mileage):null,stock_number:v.stock_number,status:v.status||"in_stock",notes:v.notes};}
   if(form==="repair"){table="repair_orders";payload={organization_id:org.id,created_by:user.id,branch_id:v.branch_id||null,customer_id:v.customer_id||null,repair_order_number:v.repair_order_number,customer_name:v.customer_name,customer_email:v.customer_email||null,customer_phone:v.customer_phone,complaint:v.complaint,status:"open"};}
   if(form==="estimate"){const l=Number(v.labor_total||0),p=Number(v.parts_total||0),m=Number(v.materials_total||0),t=Number(v.tax_total||0);table="repair_estimates";payload={organization_id:org.id,created_by:user.id,customer_id:v.customer_id||null,repair_order_id:v.repair_order_id||null,estimate_number:v.estimate_number,labor_total:l,parts_total:p,materials_total:m,tax_total:t,grand_total:l+p+m+t,status:"draft",line_items:[]};}
   if(form==="rental"){if(!v.customer_name.trim())throw new Error("Enter the renter name.");if(!(new Date(v.due_at)>new Date(v.start_at)))throw new Error("Return time must be after pickup time.");if(!Number.isFinite(Number(v.daily_rate))||Number(v.daily_rate)<=0||!Number.isFinite(Number(v.deposit_amount||0))||Number(v.deposit_amount||0)<0)throw new Error("Enter a positive daily rate and nonnegative deposit.");table="rental_contracts";payload={organization_id:org.id,created_by:user.id,branch_id:v.branch_id||null,vehicle_id:v.vehicle_id,customer_id:v.customer_id||null,customer_name:v.customer_name,customer_email:v.customer_email||null,customer_phone:v.customer_phone,start_at:new Date(v.start_at).toISOString(),due_at:new Date(v.due_at).toISOString(),daily_rate:Number(v.daily_rate),deposit_amount:Number(v.deposit_amount||0),status:"active"};}
   if(form==="tow_profile"){table="tow_company_profiles";payload={organization_id:org.id,company_name:v.company_name,phone:v.phone,email:v.email,street_address:v.street_address,city:v.city,state:v.state,postal_code:v.postal_code,service_radius_miles:Number(v.service_radius_miles||25),service_types:(v.service_types||"").split(",").map(x=>x.trim()).filter(Boolean),is_network_listed:v.is_network_listed==="on"};}
   if(form==="tow_driver"){table="tow_drivers";payload={organization_id:org.id,created_by:user.id,full_name:v.full_name,phone:v.phone,email:v.email,driver_status:v.driver_status||"available",notes:v.notes};}
   if(form==="tow_truck"){table="tow_trucks";payload={organization_id:org.id,created_by:user.id,unit_number:v.unit_number,truck_type:v.truck_type,license_plate:v.license_plate,vin:v.vin,truck_status:v.truck_status||"available",capacity_notes:v.capacity_notes};}
   if(form==="tow_job"){table="tow_jobs";payload={organization_id:org.id,created_by:user.id,branch_id:v.branch_id||null,job_number:v.job_number||null,customer_name:v.customer_name,customer_phone:v.customer_phone,pickup_address:v.pickup_address,delivery_address:v.delivery_address,vehicle_year:v.vehicle_year?Number(v.vehicle_year):null,vehicle_make:v.vehicle_make,vehicle_model:v.vehicle_model,vehicle_vin:v.vehicle_vin,tow_type:v.tow_type,job_status:v.job_status||"requested",quoted_price:Number(v.quoted_price||0),assigned_driver_id:v.assigned_driver_id||null,assigned_truck_id:v.assigned_truck_id||null,scheduled_at:v.scheduled_at?new Date(v.scheduled_at).toISOString():null,notes:v.notes};}
   const write= form==="tow_profile" ? await supabase.from(table).upsert(payload,{onConflict:"organization_id"}) : await supabase.from(table).insert(payload);if(write.error)throw write.error;setForm(null);setNotice("Saved successfully.");await load(org);
  }catch(e){setError(e.message||"Could not save record.");}finally{setBusy(false);}
 };
 const decode=async e=>{
  e.preventDefault();setBusy(true);setError("");setDecoded(null);setRecalls([]);
  try{
   const clean=vin.trim().toUpperCase();if(!/^[A-HJ-NPR-Z0-9]{17}$/.test(clean))throw new Error("Enter a valid 17-character VIN.");
   const r=await fetch("https://vpic.nhtsa.dot.gov/api/vehicles/DecodeVinValues/"+encodeURIComponent(clean)+"?format=json");if(!r.ok)throw new Error("VIN lookup unavailable.");
   const j=await r.json();const d=j.Results?.[0];if(!d?.Make&&!d?.Model)throw new Error("No vehicle found.");setDecoded(d);
  }catch(e){setError(e.message);}finally{setBusy(false);}
 };
 const checkRecalls=async()=>{
  if(!decoded)return;setBusy(true);try{
   const u="https://api.nhtsa.gov/recalls/recallsByVehicle?make="+encodeURIComponent(decoded.Make)+"&model="+encodeURIComponent(decoded.Model)+"&modelYear="+encodeURIComponent(decoded.ModelYear);
   const r=await fetch(u);if(!r.ok)throw new Error("Recall search failed.");const j=await r.json();setRecalls(j.results||[]);
  }catch(e){setError(e.message);}finally{setBusy(false);}
 };
 const heading={fontSize:28,color:"#d4af37",margin:"0 0 8px"};
 const wrap={maxWidth:1400,margin:"auto",padding:24};
 const card=(title,value)=><div style={{...panel,flex:1,minWidth:130}}><div style={{color:"#aaa",fontSize:13}}>{title}</div><strong style={{display:"block",fontSize:30,color:"#d4af37",marginTop:8}}>{value}</strong></div>;
 const table=(heads,rows)=> <div style={{...panel,overflowX:"auto"}}><table style={{width:"100%",borderCollapse:"collapse",minWidth:550}}><thead><tr>{heads.map(h=><th key={h} style={{color:"#d4af37",textAlign:"left",padding:10,borderBottom:"1px solid #57451d"}}>{h}</th>)}</tr></thead><tbody>{rows.length?rows:<tr><td colSpan={heads.length} style={{padding:18,color:"#aaa"}}>No records yet. Use the button above to add your first record.</td></tr>}</tbody></table></div>;
 const formField=(title,name,type="text",required=false)=><label style={label} key={name}>{title}{field(name,type,required)}</label>;
 const startForm=(kind)=>{setError("");if(kind==="rental")setRentalCustomerName("");if(kind==="vehicle"){setVehicleMake("");setVehicleYear("");setVehicleVin("");setVehicleModels([]);}setForm(kind);};
 const searchableRecords=[
  ...data.customers.map(x=>({section:"customers",customerId:x.id,title:x.display_name||"Customer",detail:[x.phone,x.email].filter(Boolean).join(" · "),search:[x.display_name,x.company_name,x.phone,x.alternate_phone,x.email].join(" ")})),
  ...data.vehicles.map(x=>({section:"vehicles",vehicleId:x.id,searchTerm:x.vin||x.stock_number||[x.year,x.make,x.model].filter(Boolean).join(" "),title:[x.year,x.make,x.model].filter(Boolean).join(" ")||"Vehicle",detail:[x.vin,x.stock_number].filter(Boolean).join(" · "),search:[x.year,x.make,x.model,x.vin,x.stock_number,x.status].join(" ")})),
  ...data.repairs.map(x=>({section:"repairs",title:"Repair Order "+(x.repair_order_number||""),detail:[x.customer_name,x.customer_phone,x.status].filter(Boolean).join(" · "),search:[x.repair_order_number,x.customer_name,x.customer_phone,x.complaint,x.status].join(" ")})),
  ...data.estimates.map(x=>({section:"estimates",title:"Estimate "+(x.estimate_number||""),detail:[x.status,money(x.grand_total)].filter(Boolean).join(" · "),search:[x.estimate_number,x.status,x.grand_total].join(" ")})),
  ...data.rentals.map(x=>({section:"rentals",title:"Rental · "+(x.customer_name||"Customer"),detail:[x.customer_phone,x.status].filter(Boolean).join(" · "),search:[x.customer_name,x.customer_phone,x.status,x.vehicle_id].join(" ")})),
  ...data.towJobs.map(x=>({section:"tow",title:"Tow Job "+(x.job_number||""),detail:[x.customer_name,x.pickup_address,x.job_status].filter(Boolean).join(" · "),search:[x.job_number,x.customer_name,x.customer_phone,x.pickup_address,x.delivery_address,x.vehicle_vin,x.vehicle_make,x.vehicle_model,x.job_status].join(" ")})),
  ...data.towDrivers.map(x=>({section:"tow",title:x.full_name||"Tow driver",detail:[x.phone,x.driver_status].filter(Boolean).join(" · "),search:[x.full_name,x.phone,x.email,x.driver_status].join(" ")})),
  ...data.towTrucks.map(x=>({section:"tow",title:"Truck "+(x.unit_number||""),detail:[x.truck_type,x.license_plate].filter(Boolean).join(" · "),search:[x.unit_number,x.truck_type,x.license_plate,x.vin,x.truck_status].join(" ")}))
 ];
 const navigationRecords=[
  ...tabs.map(([section,title])=>({kind:"navigation",section,title,detail:"Open workspace",search:title+" "+section})),
  ...([["executive","Owner Command Center"],["profit_leaks","Profit Leak Detector"],["finance","Financial Intelligence"],["accounts","Receivables & Payables"],["collections","Collections & Payments"],["acquisition_sales","Acquisition & Sales"],["appraisal_pricing","Appraisal & Pricing"],["team","Employees"],["data_import","Data Import"],["ai_studio","AI Studio"],["tasks","Tasks"],["visual_repair","Diagrams & Repair"],["copilot","AI Copilot"]].filter(([id])=>["owner","admin"].includes(orgRole)||!["executive","profit_leaks","finance","accounts","collections","acquisition_sales","appraisal_pricing","team","data_import","ai_studio"].includes(id)).map(([section,title])=>({kind:"navigation",section,title,detail:"Open workspace",search:title+" "+section})))
 ];
 const searchPool=[...navigationRecords,...searchableRecords];
 const globalResults=globalSearch.trim()?searchPool.filter(x=>x.search.toLowerCase().includes(globalSearch.trim().toLowerCase())).slice(0,10):[];
 const openSearchResult=item=>{
  setSection(item.section);
  if(item.customerId)setSelectedCustomerId(item.customerId);
  if(item.vehicleId)setSelectedInventoryVehicleId(item.vehicleId);
  if(item.searchTerm)setVehicleIntelSearch(item.searchTerm);
  setForm(null);setGlobalSearch("");setError("");
 };
 const handleGlobalSearchKeyDown=e=>{
  if(e.key==="Escape")setGlobalSearch("");
  if(e.key==="Enter"&&globalResults.length){e.preventDefault();openSearchResult(globalResults[0]);}
 };
 const moduleRequirements={service_schedule:["service_management","mechanical_suite"],repairs:["service_management","mechanical_suite"],estimates:["service_management","collision_suite"],rentals:["rental_fleet","loaner_management"],collision:["collision_suite"],tow:["tow_center"]};
 const moduleAllowed=section=>!!org?.is_founding_owner||!org?.subscription_enforcement_enabled||!moduleRequirements[section]||(access.hasPlan&&moduleRequirements[section].some(code=>access.modules.includes(code)));
 const sectionPermissions={
  dashboard:"dashboard",tasks:"tasks",opportunities:"sales",dealer_tools:"sales",auctions:"sales",acquisition_sales:"sales",appraisal_pricing:"sales",
  vehicles:"vehicles",vin:"vehicles",gps:["vehicles","tow"],vehicle_intel:"vehicles",vehicle_lifecycle:"vehicles",inspections:"vehicles",data_import:"vehicles",
  customers:"customers",service_schedule:"service",repairs:"service",estimates:["service","collision"],collision:"collision",visual_repair:["service","collision","parts"],
  parts:"parts",rentals:"rentals",tow:"tow",branch_reports:"reports",executive:"reports",profit_leaks:"financials",
  team:"manage_team",settings:"manage_team",time_clock:"tasks",finance:"financials",accounts:"financials",collections:"financials",subscriptions:"subscriptions"
 };
 const canAccessSection=id=>{
  if(orgRole==="owner")return true;
  if(id==="platform_admin")return isPlatformAdmin;
  if(["ai_studio","settings","executive","acquisition_sales","appraisal_pricing"].includes(id))return ["owner","admin"].includes(orgRole);
  if(["subscriptions","profit_leaks"].includes(id)&&orgRole!=="owner")return false;
  if(["finance","accounts","profit_leaks"].includes(id)&&orgRole==="admin")return false;
  const required=sectionPermissions[id];
  if(!required)return true;
  return Array.isArray(required)?required.some(key=>orgPermissions?.[key]===true):orgPermissions?.[required]===true;
 };
 const content=()=>{
  if(!canAccessSection(section))return <div style={panel}><h2 style={heading}>Access not assigned</h2><p style={{color:"#aaa"}}>Your company administrator has not assigned access to this area. Ask your owner or manager to update your employee permissions.</p></div>;
  if(section==="dealer_tools")return org?.organization_type==="dealer"?<DealerToolsCenter supabase={supabase} org={org} user={user}/>:<div style={panel}><h2 style={heading}>Dealer workspace only</h2><p style={{color:"#aaa"}}>Dealer Tools are available to dealership workspaces.</p></div>;
  if(section==="branch_reports")return <BranchPerformanceCenter supabase={supabase} org={org} user={user} role={orgRole}/>;
   if(section==="time_clock")return <EmployeeTimeClock supabase={supabase} org={org} user={user} role={orgRole}/>;
   if(section==="team")return <EmployeeManagement supabase={supabase} org={org} user={user} permissions={orgPermissions}/>;
   if(section==="data_import")return <DataImportCenter supabase={supabase} org={org} user={user} role={orgRole}/>;
  if(section==="copilot")return <CopilotErrorBoundary><AICopilot org={org} data={data} user={user} supabase={supabase} role={orgRole} permissions={orgPermissions}/></CopilotErrorBoundary>;
  if(section==="visual_repair")return <VisualRepairCenter org={org} user={user} supabase={supabase} role={orgRole} onNavigate={setSection}/>;
  if(section==="parts")return <PartsInventoryCenter supabase={supabase} org={org} user={user} role={orgRole} data={data} permissions={orgPermissions}/>;
   if(section==="customers")return <CustomerHub supabase={supabase} org={org} user={user} role={orgRole} initialCustomerId={selectedCustomerId}/>;
  if(section==="vehicle_intel")return <VehicleIntelligence supabase={supabase} org={org} user={user} role={orgRole} initialSearch={vehicleIntelSearch}/>;
  if(section==="vehicle_lifecycle")return <VehicleLifecycleCenter supabase={supabase} org={org} role={orgRole} onNavigate={setSection}/>;
  if(section==="inspections")return <VehicleInspectionCenter supabase={supabase} org={org} user={user} role={orgRole} onNavigate={setSection}/>;
  if(section==="acquisition_sales")return canAccessSection(section)?<VehicleAcquisitionCenter supabase={supabase} org={org} user={user} role={orgRole} onNavigate={setSection}/>:<div style={panel}><h2 style={heading}>Access restricted</h2><p style={{color:"#aaa"}}>Vehicle acquisition and sales financial records are available to owners and admins.</p></div>;
  if(section==="appraisal_pricing")return canAccessSection(section)?<VehicleAppraisalCenter supabase={supabase} org={org} user={user} role={orgRole} onNavigate={setSection}/>:<div style={panel}><h2 style={heading}>Access restricted</h2><p style={{color:"#aaa"}}>Appraisal and pricing intelligence is available to owners and admins.</p></div>;
  if(section==="auctions")return <>{org.organization_type==="dealer"&&<DealerTransportPanel key={org.id} vehicles={data.vehicles}/>}<AuctionCenter supabase={supabase} org={org} user={user} role={orgRole} onRefresh={()=>load(org)}/></>;
  if(section==="network")return <NetworkCenter supabase={supabase} org={org} user={user} role={orgRole}/>;
  if(section==="opportunities")return <OpportunityEngine supabase={supabase} org={org} user={user} data={data} onNavigate={setSection}/>;
  if(section==="executive")return <ExecutiveManager supabase={supabase} org={org} user={user} role={orgRole} data={data} onNavigate={setSection}/>;
  if(section==="finance")return <FinancialCenter supabase={supabase} org={org} user={user} role={orgRole} data={data} permissions={orgPermissions}/>;
  if(section==="accounts")return <AccountsCenter supabase={supabase} org={org} user={user} role={orgRole} data={data} permissions={orgPermissions}/>;
  if(section==="collections")return <CollectionsCenter supabase={supabase} org={org} user={user} role={orgRole} branches={data.branches||[]}/>;
  if(section==="tasks")return <TaskCenter supabase={supabase} org={org} user={user} branches={data.branches||[]}/>;
  if(section==="ai_studio")return ["owner","admin"].includes(orgRole)?<AIStudio supabase={supabase} org={org} user={user} role={orgRole}/>:<div style={panel}><h2 style={heading}>Access restricted</h2><p style={{color:"#aaa"}}>Organization owner or admin access is required.</p></div>;
  if(section==="platform_admin")return isPlatformAdmin?<PlatformAdmin supabase={supabase} user={user}/>:<div style={panel}><h2 style={heading}>Access restricted</h2><p style={{color:"#aaa"}}>Platform administrator access is required.</p></div>;
  if(org?.subscription_enforcement_enabled&&moduleRequirements[section]&&!moduleAllowed(section))return <div style={panel}><h1 style={heading}>Module access required</h1><p style={{color:"#aaa"}}>{access.loading?"Checking your company subscription…":access.error?"We could not verify your subscription. Please refresh or contact support.":"This module is not included in your active company subscription."}</p><button style={btn} onClick={()=>setSection("subscriptions")}>View plans and modules</button></div>;
  if(section==="profit_leaks")return <ProfitLeakCenter supabase={supabase} org={org} role={orgRole} onNavigate={setSection}/>;
  if(section==="service_schedule")return <ServiceSchedulingCenter supabase={supabase} org={org} user={user} role={orgRole} data={data} onNavigate={setSection}/>;
  if(section==="collision")return <CollisionSuite supabase={supabase} org={org} user={user} vehicles={data.vehicles} branches={data.branches||[]} role={orgRole} permissions={orgPermissions}/>;
  if(section==="subscriptions")return <SubscriptionCenter supabase={supabase} org={org} user={user}/>;
  if(section==="gps")return <GPSFleetCenter org={org} onNavigate={setSection}/>;
  if(section==="dashboard")return <WorkspaceDashboard org={org} data={data} orgType={org.organization_type||"dealer"} role={orgRole} jobTitle={orgJobTitle} onNavigate={setSection} onStartForm={startForm}/>;
  if(section==="vehicles"){const visible=data.vehicles.filter(x=>(x.vin+" "+x.make+" "+x.model+" "+x.stock_number).toLowerCase().includes(query.toLowerCase()));const selectedVehicle=visible.find(x=>x.id===selectedInventoryVehicleId)||data.vehicles.find(x=>x.id===selectedInventoryVehicleId)||null;const rows=visible.map(x=><tr key={x.id} onClick={()=>setSelectedInventoryVehicleId(x.id)} style={{cursor:"pointer",background:selectedInventoryVehicleId===x.id?"#28200d":"transparent"}}><td>{[x.year,x.make,x.model].filter(Boolean).join(" ")}</td><td>{x.vin}</td><td>{x.stock_number||"—"}</td><td>{(data.branches||[]).find(y=>y.id===x.branch_id)?.name||"Workspace-wide"}</td><td>{x.mileage??"—"}</td><td>{x.status}</td><td><button type="button" style={{...btn,padding:"6px 9px"}} onClick={e=>{e.stopPropagation();setSelectedInventoryVehicleId(x.id);}}>Manage listing</button></td></tr>);return <><h1 style={heading}>Vehicle Inventory</h1><p style={{color:"#aaa"}}>Scan VINs, review connected vehicle-history accounts, and manage vehicle details, photos, public descriptions, prices and website availability in one inventory workflow.</p><MobileVinScanner onScan={handleInventoryVinScan}/>{scannedHistoryVehicle&&<VehicleHistoryAccess vehicle={scannedHistoryVehicle} supabase={supabase} org={org} canManage={["owner","admin"].includes(orgRole)}/>}<div style={{display:"flex",gap:10,margin:"18px 0"}}><input style={{...input,maxWidth:320}} placeholder="Search inventory…" value={query} onChange={e=>setQuery(e.target.value)}/><button style={btn} onClick={()=>startForm("vehicle")}>+ Add vehicle</button></div>{table(["Vehicle","VIN","Stock #","Branch","Mileage","Status","Website"],rows)}{selectedVehicle?<section style={panel}><div style={{display:"flex",justifyContent:"space-between",gap:8,flexWrap:"wrap"}}><div><h2 style={{color:"#d4af37",margin:"0 0 4px"}}>{[selectedVehicle.year,selectedVehicle.make,selectedVehicle.model,selectedVehicle.trim].filter(Boolean).join(" ")}</h2><p style={{color:"#aaa",marginTop:0}}>VIN {selectedVehicle.vin} · {selectedVehicle.stock_number||"No stock number"} · {selectedVehicle.status}</p></div><button style={btn} onClick={()=>setSelectedInventoryVehicleId("")}>Close vehicle</button></div><VehicleHistoryAccess vehicle={selectedVehicle} supabase={supabase} org={org} canManage={["owner","admin"].includes(orgRole)}/><Suspense fallback={<p style={{color:"#aaa"}}>Loading inventory tools…</p>}><DealerVehiclePhotoStudio supabase={supabase} org={org} vehicle={selectedVehicle} canManage={["owner","admin"].includes(orgRole)}/><WebsitePublishingCenter supabase={supabase} org={org} vehicle={selectedVehicle} canManage={["owner","admin"].includes(orgRole)}/></Suspense></section>:<p style={{color:"#aaa"}}>Select a vehicle to manage its photo gallery and website listing.</p>}</>;}
  if(section==="repairs")return <><h1 style={heading}>Repair Orders</h1>{progressPublished&&<p role="status" style={{color:"#d4af37"}}>{progressPublished}</p>}{progressDraft?.organizationId===org.id&&["owner","admin"].includes(orgRole)&&<form style={panel} onSubmit={publishCustomerProgress}><h3 style={{color:"#d4af37"}}>Publish customer repair update</h3><p>Repair order: {progressDraft.orderNumber}</p><p style={{color:"#aaa"}}>This message is visible to the customer and anyone holding their active progress link. Do not include internal notes or sensitive information.</p><label style={label}>Stage<select style={input} value={progressDraft.stage} onChange={e=>setProgressDraft(d=>({...d,stage:e.target.value}))}>{["checked_in","diagnosis","estimate_pending","waiting_customer_approval","waiting_insurance_approval","waiting_for_parts","repairs_in_progress","quality_check","ready_for_pickup","completed","on_hold"].map(stage=><option key={stage} value={stage}>{stage.replaceAll("_"," ")}</option>)}</select></label><label style={label}>Customer message<textarea style={{...input,minHeight:80}} value={progressDraft.message} maxLength={2000} required onChange={e=>setProgressDraft(d=>({...d,message:e.target.value}))}/></label><button style={btn} disabled={!!progressBusy||!progressDraft.message.trim()}>Publish update</button><button type="button" style={btn} disabled={!!progressBusy} onClick={()=>setProgressDraft(null)}>Cancel</button></form>}<button style={btn} onClick={()=>startForm("repair")}>+ New repair order</button>{progressError&&<p role="alert" style={{color:"#ff9b9b"}}>{progressError}</p>}<section aria-label="Repair production overview" style={{...panel,marginTop:14}}><h2 style={{color:"#d4af37",marginTop:0}}>Live production overview</h2><p style={{color:"#aaa",fontSize:12}}>Current loaded repair orders, grouped by their recorded status. Only records available to your workspace permissions are shown.</p><div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(170px,1fr))",gap:10}}>{Array.from(new Set(data.repairs.map(x=>x.status||"Unspecified"))).sort().map(status=>{const orders=data.repairs.filter(x=>(x.status||"Unspecified")===status);return <article key={status} style={{background:"#0b0b0b",border:"1px solid #57451d",borderRadius:9,padding:12}}><strong style={{color:"#d4af37",textTransform:"capitalize"}}>{status.replace(/_/g," ")} · {orders.length}</strong>{orders.slice(0,5).map(x=><div key={x.id} style={{padding:"8px 0",borderBottom:"1px solid #333",fontSize:12}}>{x.repair_order_number||"Unnumbered order"} · {x.customer_name||"Customer not recorded"}</div>)}{orders.length>5&&<p style={{fontSize:11,color:"#aaa"}}>+{orders.length-5} more in the table below</p>}</article>})}</div>{!data.repairs.length&&<p style={{color:"#aaa"}}>No repair orders available.</p>}</section>{table(["RO #","Customer","Branch","Phone","Complaint","Status","Customer progress"],data.repairs.map(x=><tr key={x.id}><td>{x.repair_order_number||"—"}</td><td>{x.customer_name}</td><td>{(data.branches||[]).find(y=>y.id===x.branch_id)?.name||"Workspace-wide"}</td><td>{x.customer_phone||"—"}</td><td>{x.complaint||"—"}</td><td>{x.status}</td><td>{["owner","admin"].includes(orgRole)&&x.customer_id&&<button type="button" style={btn} disabled={!!progressBusy} onClick={()=>{setProgressPublished("");setProgressError("");setProgressDraft({organizationId:org.id,repairId:x.id,customerId:x.customer_id,orderNumber:x.repair_order_number||"Unnumbered",stage:"checked_in",message:""});}}>Publish update</button>}{progressLinks[x.id]?<><input aria-label="Customer progress link" readOnly value={progressLinks[x.id].url} style={{...input,width:190,fontSize:11}}/><div style={{fontSize:11,color:"#aaa"}}>Expires {new Date(progressLinks[x.id].expiresAt).toLocaleDateString()}</div><button type="button" style={btn} onClick={async()=>{try{await navigator.clipboard.writeText(progressLinks[x.id].url);setProgressCopied(x.id);}catch{setProgressError("Copy is unavailable in this browser. Select the link to copy it.");}}}> {progressCopied===x.id?"Copied":"Copy link"}</button>{x.customer_phone&&<a href={"sms:"+encodeURIComponent(x.customer_phone)+"?body="+encodeURIComponent("Track your vehicle repair progress: "+progressLinks[x.id].url)} style={{...btn,display:"inline-block",textDecoration:"none",marginLeft:6}}>Text customer</a>}<button type="button" style={btn} disabled={progressBusy===x.id} onClick={()=>revokeCustomerProgressLink(x)}>Revoke link</button></>:<button type="button" style={btn} disabled={progressBusy===x.id||!x.customer_id||!["owner","admin"].includes(orgRole)} onClick={()=>createCustomerProgressLink(x)}>{progressBusy===x.id?"Creating…":"Create customer link"}</button>}</td></tr>))}</>;
  if(section==="estimates")return <><h1 style={heading}>Estimates</h1><button style={btn} onClick={()=>startForm("estimate")}>+ Create estimate</button>{table(["Estimate #","Labor","Parts","Materials","Tax","Total","Status"],data.estimates.map(x=><tr key={x.id}><td>{x.estimate_number||"—"}</td><td>{money(x.labor_total)}</td><td>{money(x.parts_total)}</td><td>{money(x.materials_total)}</td><td>{money(x.tax_total)}</td><td>{money(x.grand_total)}</td><td>{x.status}</td></tr>))}</>;
  if(section==="rentals"){
   const now=Date.now(),active=data.rentals.filter(x=>x.status==="active"),overdue=active.filter(x=>Date.parse(x.due_at)<now),dueSoon=active.filter(x=>Date.parse(x.due_at)>=now&&Date.parse(x.due_at)<=now+86400000);
   return <><h1 style={heading}>Rental Command Center</h1><p style={{color:"#aaa"}}>Monitor rentals in your current workspace. Return alerts are calculated from recorded due dates when this screen renders.</p><div style={{display:"flex",gap:12,flexWrap:"wrap",margin:"18px 0"}}>{card("Active rentals",active.length)}{card("Due within 24 hours",dueSoon.length)}{card("Overdue",overdue.length)}</div><button style={btn} onClick={()=>startForm("rental")}>+ New rental</button>{table(["Customer","Vehicle","Branch","Start","Due","Daily rate","Status"],data.rentals.map(x=>{const vehicle=data.vehicles.find(v=>v.id===x.vehicle_id);return <tr key={x.id}><td>{x.customer_name}</td><td>{vehicle?[vehicle.year,vehicle.make,vehicle.model].filter(Boolean).join(" "):"Vehicle unavailable"}</td><td>{(data.branches||[]).find(y=>y.id===x.branch_id)?.name||"Workspace-wide"}</td><td>{new Date(x.start_at).toLocaleString()}</td><td>{new Date(x.due_at).toLocaleString()}</td><td>{money(x.daily_rate)}</td><td>{x.status==="active"&&Date.parse(x.due_at)<now?<strong style={{color:"#ffb86b"}}>Overdue</strong>:x.status==="active"&&Date.parse(x.due_at)<=now+86400000?<strong style={{color:"#d4af37"}}>Due soon</strong>:x.status}</td></tr>}))}</>;
  }
  if(section==="tow")return <><h1 style={heading}>Tow Company Operations</h1><p style={{color:"#aaa"}}>Manage your towing company, drivers, trucks, dispatch jobs and network visibility.</p><div style={{display:"flex",gap:12,flexWrap:"wrap",margin:"18px 0"}}>{card("Tow jobs",data.towJobs.length)}{card("Drivers",data.towDrivers.length)}{card("Trucks",data.towTrucks.length)}</div><div style={{...panel,display:"flex",gap:9,flexWrap:"wrap"}}><button style={btn} onClick={()=>startForm("tow_job")}>+ Create tow job</button><button style={btn} onClick={()=>startForm("tow_driver")}>+ Add driver</button><button style={btn} onClick={()=>startForm("tow_truck")}>+ Add truck</button><button style={btn} onClick={()=>startForm("tow_profile")}>Company profile</button></div><div style={panel}><h3 style={{color:"#d4af37"}}>Tow company profile</h3>{data.towProfiles[0]?<><strong>{data.towProfiles[0].company_name}</strong><p style={{color:"#aaa"}}>{[data.towProfiles[0].city,data.towProfiles[0].state].filter(Boolean).join(", ")} · {data.towProfiles[0].service_radius_miles} mile service radius</p><p style={{color:"#aaa"}}>Network listing: {data.towProfiles[0].is_network_listed?"Enabled":"Not listed"} · Verification: {data.towProfiles[0].verification_status}</p></>:<p style={{color:"#aaa"}}>Set up your company profile to manage your towing operation and request network listing.</p>}</div>{table(["Job #","Customer","Branch","Pickup","Tow type","Driver","Truck","Quote","Status"],data.towJobs.map(x=><tr key={x.id}><td>{x.job_number||"—"}</td><td>{x.customer_name}</td><td>{(data.branches||[]).find(y=>y.id===x.branch_id)?.name||"Workspace-wide"}</td><td>{x.pickup_address}</td><td>{x.tow_type}</td><td>{data.towDrivers.find(d=>d.id===x.assigned_driver_id)?.full_name||"—"}</td><td>{data.towTrucks.find(t=>t.id===x.assigned_truck_id)?.unit_number||"—"}</td><td>{money(x.quoted_price)}</td><td>{x.job_status}</td></tr>))}<div style={panel}><h3 style={{color:"#d4af37"}}>Drivers</h3>{data.towDrivers.length?data.towDrivers.map(d=><p key={d.id}>{d.full_name} · {d.phone||"No phone"} · {d.driver_status}</p>):<p style={{color:"#aaa"}}>No drivers added yet.</p>}</div><div style={panel}><h3 style={{color:"#d4af37"}}>Tow trucks</h3>{data.towTrucks.length?data.towTrucks.map(t=><p key={t.id}>{t.unit_number} · {t.truck_type} · {t.license_plate||"No plate"} · {t.truck_status}</p>):<p style={{color:"#aaa"}}>No trucks added yet.</p>}</div><div style={panel}><h3 style={{color:"#d4af37"}}>Tow Network — verified providers</h3><form onSubmit={searchTowNetwork} style={{display:"flex",gap:8,flexWrap:"wrap"}}><input style={{...input,flex:1,minWidth:150}} placeholder="City" value={towSearch.city} onChange={e=>setTowSearch(s=>({...s,city:e.target.value}))}/><input style={{...input,width:100}} placeholder="State" value={towSearch.state} onChange={e=>setTowSearch(s=>({...s,state:e.target.value}))}/><button style={btn} disabled={busy}>Search providers</button></form>{networkProviders.map(p=><div key={p.organization_id} style={{borderTop:"1px solid #57451d",padding:"12px 0"}}><strong>{p.company_name}</strong><div style={{color:"#aaa",fontSize:13}}>{[p.city,p.state].filter(Boolean).join(", ")} · {p.service_radius_miles} miles · {(p.service_types||[]).join(", ")}</div><div style={{color:"#aaa",fontSize:13}}>{p.phone||""} {p.email||""}</div></div>)}{!networkProviders.length&&<p style={{color:"#aaa"}}>Search for verified tow providers who have opted into the network.</p>}</div></>;
  if(section==="vin")return <><h1 style={heading}>VIN & Recalls</h1><form onSubmit={decode} style={{...panel,display:"flex",gap:10,flexWrap:"wrap"}}><input style={{...input,flex:1,minWidth:200}} maxLength={17} value={vin} onChange={e=>setVin(e.target.value.toUpperCase())} placeholder="Enter 17-character VIN" required/><button style={btn} disabled={busy}>Decode VIN</button></form>{/^[A-HJ-NPR-Z0-9]{17}$/.test(vin.trim().toUpperCase())&&<VehicleHistoryAccess vehicle={{vin:vin.trim().toUpperCase()}} supabase={supabase} org={org} canManage={["owner","admin"].includes(orgRole)}/>}{decoded&&<div style={panel}><h2 style={{color:"#d4af37"}}>{decoded.ModelYear} {decoded.Make} {decoded.Model} {decoded.Trim}</h2><p style={{color:"#ccc"}}>Engine: {decoded.EngineModel||"—"} · Body: {decoded.BodyClass||"—"} · Drive: {decoded.DriveType||"—"}</p><button style={btn} onClick={checkRecalls} disabled={busy}>Check recalls</button>{recalls.map((r,i)=><div key={i} style={{borderTop:"1px solid #57451d",padding:12}}><strong>{r.Component} — {r.NHTSACampaignNumber}</strong><p>{r.Summary}</p><p>{r.Remedy}</p></div>)}</div>}</>;
  if(section==="settings")return <><h1 style={heading}>Settings</h1><div style={panel}><h3 style={{color:"#d4af37"}}>Business workspace</h3><p>{org.name}</p><p style={{color:"#aaa"}}>Type: {org.organization_type}</p><p style={{color:"#aaa"}}>Signed in as: {user?.email}</p><button style={btn} onClick={()=>supabase.auth.signOut().then(()=>location.reload())}>Sign out</button></div></>;
  return null;
 };
 if(loading&&!user)return <div style={{background:"#080808",color:"#d4af37",minHeight:"100vh",padding:40}}>Loading ATO365…</div>;
 if(!org&&workspaceChoices.length)return <main style={{background:"#080808",color:"#fff",minHeight:"100vh",display:"grid",placeItems:"center",padding:20}}><section style={{...panel,width:"min(100%,560px)"}}><h1 style={heading}>Choose your company</h1><p style={{color:"#aaa"}}>Your account belongs to more than one ATO365 workspace. Select the company you want to open.</p>{error&&<p role="alert" style={{color:"#ff8888"}}>{error}</p>}<div style={{display:"grid",gap:10}}>{workspaceChoices.map((membership)=><button key={membership.organization_id} type="button" onClick={()=>selectWorkspace(membership)} style={{...panel,margin:0,textAlign:"left",cursor:"pointer",color:"#fff",background:"#101010"}}><strong style={{color:"#d4af37",fontSize:16}}>{membership.organizations.name}</strong><span style={{display:"block",color:"#aaa",fontSize:12,marginTop:5}}>{membership.organizations.organization_type?.replace(/_/g," ")} · {membership.role||"staff"}</span></button>)}</div></section></main>;
 if(showWorkspaceSetup)return <BusinessOnboarding companyName={orgName} onCompanyNameChange={setOrgName} businessType={orgType} onBusinessTypeChange={setOrgType} error={error} busy={busy} onSubmit={createOrg} onBack={()=>{setShowWorkspaceSetup(false);setError("");}} backLabel={org?.id?"Back to current company":"Back to account portal"}/>;
 if(!org&&!showWorkspaceSetup)return <Suspense fallback={<div style={{background:"#080808",color:"#d4af37",minHeight:"100vh",padding:40}}>Loading ATO365…</div>}><CustomerPortal supabase={supabase} user={user} onBusinessSetup={async()=>{const {data}=await supabase.auth.getUser();if(data?.user)setUser(data.user);setShowWorkspaceSetup(true);}}/></Suspense>;
 return <div style={{minHeight:"100vh",background:"radial-gradient(ellipse at top,#211b0d,#080808 55%)",color:"#fff",fontFamily:"Arial,sans-serif"}}><header style={{padding:"18px 4%",background:"#090909",borderBottom:"1px solid #57451d",display:"flex",alignItems:"center",justifyContent:"space-between",gap:12,flexWrap:"wrap"}}><strong style={{color:"#d4af37",fontSize:22,letterSpacing:2,flexShrink:0}}><div style={{display:"flex",alignItems:"center",justifyContent:"center",gap:8,maxWidth:"100%",flexWrap:"wrap"}}><img src="/ato365-logo.svg" alt="" style={{width:104,height:104,objectFit:"contain",display:"block",flexShrink:0}}/><div style={{textAlign:"center",minWidth:0}}><div style={{color:"#d4af37",fontSize:16,fontWeight:800,letterSpacing:1,lineHeight:1.2}}>ATO365 TECHNOLOGIES</div><div style={{color:"#c4c8cf",fontSize:11,letterSpacing:0.6,marginTop:5}}>One Platform. Every Day.</div></div></div></strong><div style={{position:"relative",flex:"1 1 280px",maxWidth:560}}><input aria-label="Search all company records and workspaces" value={globalSearch} onChange={e=>setGlobalSearch(e.target.value)} onKeyDown={handleGlobalSearchKeyDown} placeholder="Search anything: VIN, customer, repair order, parts, or open a workspace…" style={{...input,padding:"11px 13px"}}/>{globalSearch.trim()&&<div style={{position:"absolute",zIndex:20,top:"calc(100% + 6px)",left:0,right:0,background:"#171717",border:"1px solid #65501f",borderRadius:10,boxShadow:"0 12px 28px #000",maxHeight:360,overflowY:"auto"}}>{globalResults.length?globalResults.map((item,i)=><button key={item.section+"-"+i} onClick={()=>openSearchResult(item)} style={{display:"block",width:"100%",textAlign:"left",padding:"11px 13px",background:"transparent",border:0,borderBottom:"1px solid #302817",color:"#fff",cursor:"pointer"}}><strong>{item.title}</strong><div style={{color:"#aaa",fontSize:12,marginTop:3}}>{item.detail} · {item.kind==="navigation"?"WORKSPACE":item.section}</div></button>):<div style={{padding:13,color:"#aaa",fontSize:13}}>No matching company records found.</div>}</div>}</div><div style={{display:"flex",alignItems:"center",gap:10,flexWrap:"wrap"}}><span style={{color:"#aaa",fontSize:12}}>{org.name} · {orgJobTitle} · {user?.email}</span>{orgRole==="owner"&&<button type="button" style={{...btn,padding:"8px 11px"}} onClick={()=>{setError("");setNotice("");setOrgName("");setOrgType("dealer");setForm(null);setShowWorkspaceSetup(true);}}>+ Add company workspace</button>}{["owner","admin"].includes(orgRole)&&<button type="button" style={{...btn,padding:"8px 11px"}} onClick={()=>{setSection("executive");setForm(null);setError("");}}>Command Center</button>}{workspaceChoices.length>1&&<button type="button" style={{...btn,padding:"8px 11px"}} onClick={()=>{clearWorkspaceState();setOrg(null);setSection("dashboard");setError("");}}>Switch company</button>}</div></header><WorkspaceNavigation section={section} orgType={org.organization_type||"dealer"} role={orgRole} permissions={orgPermissions} isPlatformAdmin={isPlatformAdmin} onNavigate={id=>{setSection(id);setForm(null);setError("");}}/><main style={wrap}>{notice&&<p style={{color:"#b8e5bd"}}>{notice}</p>}{error&&<p style={{color:"#ff8888"}}>{error}</p>}{form&&<form onSubmit={save} style={panel}><div style={{display:"flex",justifyContent:"space-between",alignItems:"center"}}><h2 style={{color:"#d4af37"}}>{({vehicle:"Add vehicle",repair:"New repair order",estimate:"New estimate",rental:"New rental contract"})[form]}</h2><button type="button" style={btn} onClick={()=>setForm(null)}>Close</button></div><div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(190px,1fr))",gap:13}}>
 {form==="vehicle"&&<><label style={label}>Branch<select name="branch_id" style={input} defaultValue=""><option value="">Workspace-wide / unassigned</option>{(data.branches||[]).filter(b=>b.is_active).map(b=><option key={b.id} value={b.id}>{b.name}</option>)}</select></label><label style={label}>Link customer<select name="customer_id" style={input} defaultValue=""><option value="">No linked customer</option>{data.customers.map(c=><option key={c.id} value={c.id}>{c.display_name}</option>)}</select></label><label style={label}>VIN (17 characters)<div style={{display:"flex",gap:8}}><input name="vin" value={vehicleVin} onChange={e=>setVehicleVin(e.target.value.toUpperCase())} maxLength={17} required placeholder="Enter VIN" style={input}/><button type="button" style={{...btn,whiteSpace:"nowrap"}} onClick={fillVehicleFromVin} disabled={busy}>Auto-fill</button></div></label><label style={label}>Year<input name="year" type="number" min="1900" max={new Date().getFullYear()+1} list="vehicle-year-options" value={vehicleYear} onChange={e=>setVehicleYear(e.target.value)} placeholder="Choose or type year" style={input}/><datalist id="vehicle-year-options">{Array.from({length:new Date().getFullYear()-1979+2},(_,i)=>new Date().getFullYear()+1-i).map(y=><option key={y} value={y}/>)}</datalist></label><label style={label}>Make<input name="make" list="vehicle-make-options" value={vehicleMake} onChange={e=>setVehicleMake(e.target.value)} placeholder="Choose or type make" style={input}/><datalist id="vehicle-make-options">{vehicleMakes.map(m=><option key={m} value={m}/>)}</datalist></label><label style={label}>Model<input name="model" list="vehicle-model-options" placeholder="Choose or type model" style={input}/><datalist id="vehicle-model-options">{vehicleModels.map(m=><option key={m} value={m}/>)}</datalist></label><label style={label}>Trim<input name="trim" list="vehicle-trim-options" placeholder="Select or type trim" style={input}/><datalist id="vehicle-trim-options">{["Base","S","SE","SEL","Limited","Platinum","XLE","LE","XSE","Sport","Touring","EX","EX-L","LX","Laramie","Big Horn","Tradesman","SLT","Denali","AT4","LT","LTZ","Premier","High Country","SLE","SV","SR","SR5","TRD Off-Road","TRD Pro","Titanium","ST","ST-Line","Premium","Prestige","Long Range","Performance"].map(x=><option key={x} value={x}/>)}</datalist></label><label style={label}>Exterior color<input name="exterior_color" list="vehicle-color-options" placeholder="Select or type exterior color" style={input}/><datalist id="vehicle-color-options">{["Black","White","Pearl White","Silver","Gray","Charcoal","Red","Burgundy","Blue","Navy Blue","Green","Brown","Beige","Gold","Orange","Yellow","Purple","Bronze","Two-tone","Other"].map(x=><option key={x} value={x}/>)}</datalist></label><label style={label}>Interior color<input name="interior_color" list="vehicle-interior-options" placeholder="Select or type interior color" style={input}/><datalist id="vehicle-interior-options">{["Black","Gray","Charcoal","Beige","Tan","Cream","Ivory","Brown","Cognac","Red","White","Blue","Other"].map(x=><option key={x} value={x}/>)}</datalist></label><label style={label}>Body style<input name="body_style" list="vehicle-body-options" placeholder="Choose or type body style" style={input}/><datalist id="vehicle-body-options">{["Sedan","SUV","Crossover","Coupe","Hatchback","Convertible","Pickup Truck","Cargo Van","Passenger Van","Minivan","Wagon","Roadster","Other"].map(x=><option key={x} value={x}/>)}</datalist></label><label style={label}>Drivetrain<select name="drivetrain" style={input} defaultValue=""><option value="">Select drivetrain</option>{["FWD","RWD","AWD","4WD","4x4"].map(x=><option key={x}>{x}</option>)}</select></label>{formField("Engine","engine")}{formField("Transmission","transmission")}{formField("Mileage","mileage","number")}{formField("Stock number","stock_number")}</>}
 {form==="repair"&&<><label style={label}>Branch<select name="branch_id" style={input} defaultValue=""><option value="">Workspace-wide / unassigned</option>{(data.branches||[]).filter(b=>b.is_active).map(b=><option key={b.id} value={b.id}>{b.name}</option>)}</select></label>{formField("Repair order #","repair_order_number")}<label style={label}>Link customer<select name="customer_id" style={input} defaultValue=""><option value="">No linked customer</option>{data.customers.map(c=><option key={c.id} value={c.id}>{c.display_name}</option>)}</select></label>{formField("Customer name","customer_name","text",true)}{formField("Customer email","customer_email","email")}{formField("Phone","customer_phone","tel")}{formField("Complaint","complaint")}</>}
 {form==="estimate"&&<>{formField("Estimate #","estimate_number")}<label style={label}>Link customer<select name="customer_id" style={input} defaultValue=""><option value="">No linked customer</option>{data.customers.map(c=><option key={c.id} value={c.id}>{c.display_name}</option>)}</select></label><label style={label}>Repair order (optional)<select name="repair_order_id" style={input} defaultValue=""><option value="">No linked repair order</option>{data.repairs.map(r=><option key={r.id} value={r.id}>{r.repair_order_number||r.id.slice(0,8)} · {r.customer_name||"Customer"}</option>)}</select></label>{formField("Labor total","labor_total","number")}{formField("Parts total","parts_total","number")}{formField("Materials total","materials_total","number")}{formField("Tax total","tax_total","number")}</>}
 {form==="tow_profile"&&<>{formField("Company name","company_name","text",true)}{formField("Phone","phone","tel")}{formField("Email","email","email")}{formField("Street address","street_address")}{formField("City","city")}{formField("State","state")}{formField("ZIP code","postal_code")}<label style={label}>Service radius (miles)<input name="service_radius_miles" type="number" min="1" max="500" defaultValue="25" style={input}/></label><label style={label}>Services (comma separated)<input name="service_types" defaultValue="flatbed,wheel_lift,roadside" style={input}/></label><label style={{...label,display:"flex",alignItems:"center",gap:8}}><input name="is_network_listed" type="checkbox"/> Request listing in ATO365 Tow Network</label></>}
 {form==="tow_driver"&&<>{formField("Driver name","full_name","text",true)}{formField("Phone","phone","tel")}{formField("Email","email","email")}<label style={label}>Driver status<select name="driver_status" style={input}><option value="available">Available</option><option value="on_job">On job</option><option value="off_duty">Off duty</option><option value="inactive">Inactive</option></select></label>{formField("Notes","notes")}</>}
 {form==="tow_truck"&&<>{formField("Unit number","unit_number","text",true)}<label style={label}>Truck type<select name="truck_type" style={input}><option value="flatbed">Flatbed</option><option value="wheel_lift">Wheel lift</option><option value="heavy_duty">Heavy duty</option><option value="rotator">Rotator</option><option value="roadside">Roadside</option><option value="other">Other</option></select></label>{formField("License plate","license_plate")}{formField("VIN","vin") }<label style={label}>Truck status<select name="truck_status" style={input}><option value="available">Available</option><option value="on_job">On job</option><option value="maintenance">Maintenance</option><option value="out_of_service">Out of service</option></select></label>{formField("Capacity / equipment notes","capacity_notes")}</>}
 {form==="tow_job"&&<><label style={label}>Branch<select name="branch_id" style={input} defaultValue=""><option value="">Workspace-wide / unassigned</option>{(data.branches||[]).filter(b=>b.is_active).map(b=><option key={b.id} value={b.id}>{b.name}</option>)}</select></label>{formField("Job number","job_number")}{formField("Customer name","customer_name","text",true)}{formField("Customer phone","customer_phone","tel")}{formField("Pickup address","pickup_address","text",true)}{formField("Delivery address","delivery_address")}<label style={label}>Tow type<select name="tow_type" style={input}><option value="flatbed">Flatbed</option><option value="wheel_lift">Wheel lift</option><option value="heavy_duty">Heavy duty</option><option value="rotator">Rotator</option><option value="roadside">Roadside</option><option value="other">Other</option></select></label>{formField("Vehicle year","vehicle_year","number")}{formField("Vehicle make","vehicle_make")}{formField("Vehicle model","vehicle_model")}{formField("Vehicle VIN","vehicle_vin")}{formField("Quoted price","quoted_price","number")}<label style={label}>Assign driver<select name="assigned_driver_id" style={input} defaultValue=""><option value="">Unassigned</option>{data.towDrivers.map(d=><option key={d.id} value={d.id}>{d.full_name}</option>)}</select></label><label style={label}>Assign truck<select name="assigned_truck_id" style={input} defaultValue=""><option value="">Unassigned</option>{data.towTrucks.map(t=><option key={t.id} value={t.id}>{t.unit_number} — {t.truck_type}</option>)}</select></label>{formField("Scheduled pickup","scheduled_at","datetime-local")}{formField("Notes","notes")}</>}
 {form==="rental"&&<><RentalIdScanner onConfirm={setRentalCustomerName}/><label style={label}>Branch<select name="branch_id" style={input} defaultValue=""><option value="">Workspace-wide / unassigned</option>{(data.branches||[]).filter(b=>b.is_active).map(b=><option key={b.id} value={b.id}>{b.name}</option>)}</select></label><label style={label}>Select vehicle<select name="vehicle_id" required style={input} defaultValue=""><option value="" disabled>Choose a vehicle from inventory</option>{data.vehicles.map(vehicle=><option key={vehicle.id} value={vehicle.id}>{[vehicle.year,vehicle.make,vehicle.model].filter(Boolean).join(" ")} · {vehicle.vin}</option>)}</select></label><label style={label}>Link customer<select name="customer_id" style={input} defaultValue=""><option value="">No linked customer</option>{data.customers.map(c=><option key={c.id} value={c.id}>{c.display_name}</option>)}</select></label><label style={label}>Customer name<input name="customer_name" required style={input} value={rentalCustomerName} onChange={e=>setRentalCustomerName(e.target.value)}/></label>{formField("Customer email","customer_email","email")}{formField("Phone","customer_phone","tel")}{formField("Start date/time","start_at","datetime-local",true)}{formField("Due date/time","due_at","datetime-local",true)}{formField("Daily rate","daily_rate","number",true)}{formField("Deposit","deposit_amount","number")}</>}
 </div><button style={{...btn,marginTop:18}} disabled={busy}>{busy?"Saving…":"Save record"}</button></form>}{loading?<p style={{color:"#aaa"}}>Loading records…</p>:<Suspense fallback={<p style={{color:"#aaa"}}>Loading workspace module…</p>}>{content()}</Suspense>}</main><ScreenAIHelper key={org.id} org={org} user={user} supabase={supabase} section={section} sectionLabel={section.replace(/_/g," ")} role={orgRole} form={form} dataSummary={{customers:data.customers.length,vehicles:data.vehicles.length,repairs:data.repairs.length,estimates:data.estimates.length,rentals:data.rentals.length,towJobs:data.towJobs.length}}/></div>;
}
