import React, { useEffect, useMemo, useState } from "react";
import { RepairLinkAccess } from "./ProviderAccessPanels";
import CollisionDamageIntake from "./CollisionDamageIntake";

const gold = "#d4af37";
const panel = { background:"#151515", border:"1px solid #57451d", borderRadius:12, padding:18, marginBottom:16 };
const input = { width:"100%", padding:11, background:"#090909", border:"1px solid #65501f", borderRadius:8, color:"#fff", boxSizing:"border-box" };
const button = { background:"linear-gradient(135deg,#f0d477,#b58b24)", color:"#111", border:0, borderRadius:8, padding:"11px 15px", fontWeight:800, cursor:"pointer" };
const label = { display:"grid", gap:6, color:gold, fontSize:12 };
const blankLine = () => ({ id: crypto.randomUUID(), operation:"body", description:"", quantity:1, rate:75, inventory_item_id:"", part_number:"" });


function TotalLossWorksheet({ record, onSave }) {
  const [values,setValues] = useState({base_market_value:"",mileage_adjustment:0,condition_adjustment:0,options_adjustment:0,sales_tax_rate:0,fees:0,deductible:record.deductible||0,loan_payoff:0,owner_retained_salvage:0,comps_notes:"",...(record.total_loss_analysis||{})});
  const [saving,setSaving] = useState(false);
  const [message,setMessage] = useState("");
  const num = key => Number(values[key]||0);
  const acv = num("base_market_value")+num("mileage_adjustment")+num("condition_adjustment")+num("options_adjustment");
  const tax = acv*num("sales_tax_rate")/100;
  const settlement = acv+tax+num("fees")-num("deductible")-num("owner_retained_salvage");
  const equity = settlement-num("loan_payoff");
  const money = n => "$"+n.toLocaleString("en-US",{minimumFractionDigits:2,maximumFractionDigits:2});
  const set = (key,value) => setValues(v=>({...v,[key]:value}));
  const fields = [["Base pre-loss market value","base_market_value"],["Mileage adjustment (+/-)","mileage_adjustment"],["Condition adjustment (+/-)","condition_adjustment"],["Options adjustment (+/-)","options_adjustment"],["Sales tax rate (%)","sales_tax_rate"],["Other applicable fees","fees"],["Deductible","deductible"],["Loan payoff","loan_payoff"],["Owner-retained salvage deduction","owner_retained_salvage"]];
  const save = async () => {
    setSaving(true);setMessage("");
    try { await onSave(record.id,{total_loss_analysis:{...values,calculated_acv:Number(acv.toFixed(2)),estimated_tax:Number(tax.toFixed(2)),estimated_settlement:Number(settlement.toFixed(2)),estimated_equity:Number(equity.toFixed(2)),updated_at:new Date().toISOString()}}); setMessage("Worksheet saved."); }
    catch(e){setMessage(e.message||"Could not save worksheet.");}
    finally{setSaving(false);}
  };
  return <div style={{...panel,marginTop:12,background:"#101010"}}>
    <h4 style={{color:gold,margin:"0 0 8px"}}>Total-loss valuation worksheet · {record.estimate_number||record.id.slice(0,8)}</h4>
    <p style={{color:"#aaa",fontSize:12,marginTop:0}}>Internal estimate only — not an appraisal, insurer valuation, or settlement offer. Document comparable vehicles and verify policy/state requirements.</p>
    <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(180px,1fr))",gap:10}}>
      {fields.map(([title,key])=><label key={key} style={label}>{title}<input style={input} type="number" step="0.01" value={values[key]??0} onChange={e=>set(key,e.target.value)}/></label>)}
    </div>
    <label style={{...label,marginTop:10}}>Comparable vehicles / valuation notes<textarea style={{...input,minHeight:70}} value={values.comps_notes||""} onChange={e=>set("comps_notes",e.target.value)} placeholder="Record source, date, mileage, trim, condition and adjustments."/></label>
    <div style={{...panel,background:"#080808",marginTop:12,marginBottom:10}}>
      {[["Adjusted estimated ACV",acv],["Estimated sales tax",tax],["Estimated net settlement",settlement],["Estimated equity / (shortfall)",equity]].map(([k,v])=><div key={k} style={{display:"flex",justifyContent:"space-between",gap:12,padding:"6px 0",color:k==="Estimated net settlement"?gold:"#ddd"}}><span>{k}</span><strong>{money(v)}</strong></div>)}
    </div>
    <button type="button" style={button} disabled={saving} onClick={save}>{saving?"Saving…":"Save valuation worksheet"}</button>
    {message&&<span style={{color:"#b8e5bd",marginLeft:10,fontSize:12}}>{message}</span>}
  </div>;
}

export default function CollisionSuite({ supabase, org, user, vehicles=[], branches=[], role, permissions={} }) {
  const [records,setRecords] = useState([]);
  const [customers,setCustomers] = useState([]);
  const [partsInventory,setPartsInventory] = useState([]);
  const [supplierQuotes,setSupplierQuotes] = useState([]);
  const [partsInventoryError,setPartsInventoryError] = useState("");
  const [poTarget,setPoTarget] = useState(null);
  const [poVendor,setPoVendor] = useState("");
  const [poNumber,setPoNumber] = useState("");
  const [poExpectedDate,setPoExpectedDate] = useState("");
  const [poBusy,setPoBusy] = useState(false);
  const [loading,setLoading] = useState(true);
  const [saving,setSaving] = useState(false);
  const [error,setError] = useState("");
  const [notice,setNotice] = useState("");
  const [showForm,setShowForm] = useState(false);
  const [branchFilter,setBranchFilter] = useState("all");
  const [form,setForm] = useState({
    estimate_number:"", estimate_type:"initial", parent_estimate_id:"", damage_case_id:"", branch_id:"", customer_id:"", customer_name:"",
    customer_phone:"", insurer_name:"", claim_number:"", claim_status:"intake", date_of_loss:"", adjuster_name:"", adjuster_email:"", adjuster_phone:"", deductible:0, authorization_status:"pending", vehicle_id:"", vin:"",
    vehicle_year:"", vehicle_make:"", vehicle_model:"", vehicle_trim:"", mileage:"",
    supplement_status:"draft", insurer_approved_amount:"", insurer_response_date:"", insurer_response_notes:"",
    body_labor_rate:75, paint_labor_rate:75, mechanical_labor_rate:95,
    materials_total:0, other_charges:0, tax_rate:10, notes:""
  });
  const [lines,setLines] = useState([{...blankLine(),rate:75}]);

  const load = async () => {
    if (!org?.id) return;
    setLoading(true);
    const [estimateResult,customerResult,partsResult,quotesResult] = await Promise.all([
      supabase.from("collision_estimates").select("*").eq("organization_id",org.id).order("created_at",{ascending:false}),
      supabase.from("customers").select("id,display_name,email,phone").eq("organization_id",org.id).order("display_name",{ascending:true}),
      supabase.from("parts_inventory").select("id,sku,part_number,description,category,on_hand,unit_cost,branch_id,is_active").eq("organization_id",org.id).eq("is_active",true).order("description"),
      supabase.from("parts_supplier_quotes").select("id,branch_id,inventory_item_id,vendor_name,vendor_part_number,unit_price,availability,delivery_days,expires_at,part_type,source,notes,quoted_at").eq("organization_id",org.id).order("quoted_at",{ascending:false}).limit(500)
    ]);
    if (estimateResult.error) setError(estimateResult.error.message);
    else setRecords(estimateResult.data || []);
    if (customerResult.error) setError(customerResult.error.message);
    else setCustomers(customerResult.data || []);
    if (partsResult.error) { setPartsInventory([]); setPartsInventoryError("Branch inventory could not be loaded for this account. Ask an owner or admin to check parts permissions."); }
    else { setPartsInventory(partsResult.data || []); setPartsInventoryError(""); }
    if(quotesResult.error) setSupplierQuotes([]); else setSupplierQuotes(quotesResult.data||[]);
    setLoading(false);
  };
  useEffect(()=>{ load(); },[org?.id]);

  const lineTotal = line => Number(line.quantity||0) * Number(line.rate||0);
  const totals = useMemo(()=>{
    const labor = lines.filter(x=>["body","paint","mechanical"].includes(x.operation)).reduce((s,x)=>s+lineTotal(x),0);
    const parts = lines.filter(x=>x.operation==="part").reduce((s,x)=>s+lineTotal(x),0);
    const sublet = lines.filter(x=>x.operation==="sublet").reduce((s,x)=>s+lineTotal(x),0);
    const materials = Number(form.materials_total||0);
    const other = Number(form.other_charges||0)+sublet;
    const taxable = parts + materials + other;
    const tax = taxable * Number(form.tax_rate||0)/100;
    return {labor,parts,materials,other,tax,grand: labor+parts+materials+other+tax};
  },[lines,form.materials_total,form.other_charges,form.tax_rate]);

  const chooseVehicle = id => {
    const v = vehicles.find(x=>x.id===id);
    setForm(f=>({...f,vehicle_id:id,vin:v?.vin||"",vehicle_year:v?.year||"",vehicle_make:v?.make||"",vehicle_model:v?.model||"",vehicle_trim:v?.trim||"",mileage:v?.mileage||""}));
  };
  const chooseCustomer = id => {
    const c = customers.find(x=>x.id===id);
    setForm(f=>({...f,customer_id:id,customer_name:c?.display_name||f.customer_name,customer_phone:c?.phone||f.customer_phone}));
  };
  const updateLine = (id,key,value) => setLines(rows=>rows.map(x=>{ if(x.id!==id)return x; if(key==="operation"){const rate=value==="body"?Number(form.body_labor_rate||0):value==="paint"?Number(form.paint_labor_rate||0):value==="mechanical"?Number(form.mechanical_labor_rate||0):0;return {...x,operation:value,rate};} return {...x,[key]:value};}));

  const save = async e => {
    e.preventDefault();
    if (!form.customer_name.trim()) { setError("Customer name is required."); return; }
    setSaving(true); setError(""); setNotice("");
    try {
      const payload = {
        organization_id:org.id, created_by:user.id, branch_id:form.branch_id||null, damage_case_id:form.damage_case_id||null,
        customer_id:form.estimate_type==="supplement"?(records.find(x=>x.id===form.parent_estimate_id)?.customer_id||form.customer_id||null):(form.customer_id||null),
        vehicle_id:form.vehicle_id||null,
        parent_estimate_id:form.estimate_type==="supplement"?(form.parent_estimate_id||null):null,
        estimate_number:form.estimate_number||null, estimate_type:form.estimate_type,
        version_number:form.estimate_type==="supplement" ? (records.find(x=>x.id===form.parent_estimate_id)?.version_number||1)+1 : 1,
        supplement_status:form.estimate_type==="supplement"?form.supplement_status:null,
        insurer_approved_amount:form.estimate_type==="supplement"&&form.insurer_approved_amount!==""?Number(form.insurer_approved_amount):null,
        insurer_response_date:form.estimate_type==="supplement"?(form.insurer_response_date||null):null,
        insurer_response_notes:form.estimate_type==="supplement"?(form.insurer_response_notes||null):null,
        customer_name:form.estimate_type==="supplement"?(records.find(x=>x.id===form.parent_estimate_id)?.customer_name||form.customer_name):form.customer_name,
        customer_phone:form.estimate_type==="supplement"?(records.find(x=>x.id===form.parent_estimate_id)?.customer_phone||form.customer_phone||null):(form.customer_phone||null),
        insurer_name:form.insurer_name||null, claim_number:form.claim_number||null,
        claim_status:form.claim_status, date_of_loss:form.date_of_loss||null,
        adjuster_name:form.adjuster_name||null, adjuster_email:form.adjuster_email||null,
        adjuster_phone:form.adjuster_phone||null, deductible:Number(form.deductible||0),
        authorization_status:form.authorization_status,
        vin:form.vin||null, vehicle_year:form.vehicle_year?Number(form.vehicle_year):null,
        vehicle_make:form.vehicle_make||null, vehicle_model:form.vehicle_model||null,
        vehicle_trim:form.vehicle_trim||null, mileage:form.mileage?Number(form.mileage):null,
        body_labor_rate:Number(form.body_labor_rate||0), paint_labor_rate:Number(form.paint_labor_rate||0),
        mechanical_labor_rate:Number(form.mechanical_labor_rate||0), labor_hours:lines.filter(x=>["body","paint","mechanical"].includes(x.operation)).reduce((s,x)=>s+Number(x.quantity||0),0),
        labor_total:Number(totals.labor.toFixed(2)), parts_total:Number(totals.parts.toFixed(2)),
        materials_total:Number(totals.materials.toFixed(2)), other_charges:Number(totals.other.toFixed(2)),
        tax_total:Number(totals.tax.toFixed(2)), grand_total:Number(totals.grand.toFixed(2)),
        line_items:lines.filter(x=>x.description.trim()).map(x=>({...x,quantity:Number(x.quantity||0),rate:Number(x.rate||0),amount:Number(lineTotal(x).toFixed(2)),inventory_item_id:x.operation==="part"?(x.inventory_item_id||null):null,part_number:x.operation==="part"?(x.part_number||null):null,inventory_branch_id:x.operation==="part"?(partsInventory.find(p=>p.id===x.inventory_item_id)?.branch_id||null):null,fitment_check:x.operation==="part"?"not_verified":null})),
        notes:form.notes||null, status:"draft"
      };
      const {data:createdEstimate,error:writeError} = await supabase.from("collision_estimates").insert(payload).select("id").single();
      if (writeError) throw writeError;
      let savedNotice="Collision estimate saved.";
      if(form.damage_case_id&&createdEstimate?.id){
        const linked=await supabase.from("collision_damage_cases").update({collision_estimate_id:createdEstimate.id,status:"estimate_created",updated_at:new Date().toISOString()}).eq("id",form.damage_case_id).eq("organization_id",org.id);
        if(linked.error)savedNotice="Collision estimate saved. The damage case link needs a retry: "+linked.error.message;
      }
      setNotice(savedNotice);
      setShowForm(false);
      setLines([{...blankLine(),rate:Number(form.body_labor_rate||75)}]);
      await load();
    } catch (e) { setError(e.message||"Could not save estimate."); }
    finally { setSaving(false); }
  };

  const buildFromDamageCase = ({damageCase,assessment,partMatches}) => {
    const suggested=[];
    for(const area of assessment.damage_areas||[]){
      const panelName=area.panel||area.area||"Vehicle";
      const addLabor=(operation,hours,rate)=>{const quantity=Number(hours||0);if(quantity>0)suggested.push({id:crypto.randomUUID(),operation,description:panelName+" — "+(area.repair_action||area.damage_type||"inspect and repair"),quantity,rate:Number(rate),inventory_item_id:"",part_number:""});};
      addLabor("body",area.body_labor_hours,form.body_labor_rate||75);
      addLabor("paint",area.paint_labor_hours,form.paint_labor_rate||75);
      addLabor("mechanical",area.mechanical_labor_hours,form.mechanical_labor_rate||95);
    }
    for(const entry of partMatches||[]){
      const choice=entry.selectedChoice||null;
      const item=choice?.type==="inventory"?(entry.matches||[]).find(candidate=>candidate.id===choice.id)||null:(!choice?entry.matches?.[0]||null:null);
      const quote=choice?.type==="quote"?(entry.quoteMatches||[]).find(candidate=>candidate.id===choice.id)||null:(!choice?entry.quoteMatches?.[0]||null:null);
      const description=item?.description||quote?.linkedItem?.description||entry.candidate.description||"Suggested component";
      const quoteLabel=quote?" — "+({oem:"OEM",aftermarket:"aftermarket",recycled:"recycled",unknown:"unclassified"}[quote.part_type||"unknown"])+" quote from "+quote.vendor_name:"";
      suggested.push({id:crypto.randomUUID(),operation:"part",description:description+quoteLabel,quantity:Number(entry.candidate.quantity||1),rate:Number(item?.unit_cost??quote?.unit_price??0),inventory_item_id:item?.id||"",part_number:item?.part_number||quote?.vendor_part_number||"",supplier_quote_id:quote?.id||null,supplier_part_type:quote?.part_type||null,supplier_name:quote?.vendor_name||null,fitment_check:"not_verified"});
    }
    setForm(old=>({...old,estimate_type:"initial",parent_estimate_id:"",damage_case_id:damageCase.id,branch_id:damageCase.branch_id||"",customer_id:damageCase.customer_id||"",customer_name:damageCase.customer_name||"",customer_phone:damageCase.customer_phone||"",vehicle_id:damageCase.vehicle_id||"",vin:damageCase.vin||"",vehicle_year:damageCase.vehicle_year||"",vehicle_make:damageCase.vehicle_make||"",vehicle_model:damageCase.vehicle_model||"",vehicle_trim:damageCase.vehicle_trim||"",mileage:damageCase.mileage||"",notes:"Drafted from AI visual damage review. Verify all visible and hidden damage, OEM fitment, labor operations, supplier pricing, calibrations and insurer requirements before submitting."}));
    setLines(suggested.length?suggested:[blankLine()]);
    setShowForm(true);setNotice("Draft estimate prepared from the damage photos. Review every operation, part and rate before saving.");
  };

  const visibleRecords = records.filter(x=>branchFilter==="all" ? true : branchFilter==="" ? !x.branch_id : x.branch_id===branchFilter);
  const updateClaim = async (id, changes) => {
    setError(""); setNotice("");
    const {error:updateError}=await supabase.from("collision_estimates").update(changes).eq("id",id).eq("organization_id",org.id);
    if(updateError){setError(updateError.message);return;}
    setRecords(rows=>rows.map(row=>row.id===id?{...row,...changes}:row));
    setNotice("Claim workflow updated.");
  };
  const createPartsPurchaseOrder = async () => {
    if (!poTarget || !poVendor.trim() || !poNumber.trim()) return;
    const selectedParts=(poTarget.line_items||[]).filter(x=>x.operation==="part"&&x.inventory_item_id);
    if (!selectedParts.length) { setError("This estimate has no parts linked to branch inventory."); return; }
    const branchId=poTarget.branch_id||null;
    if(selectedParts.some(line=>!partsInventory.some(p=>p.id===line.inventory_item_id))) { setError("A linked inventory item is no longer available. Refresh the parts list and reopen this estimate."); return; }
    if(selectedParts.some(line=>(partsInventory.find(p=>p.id===line.inventory_item_id)?.branch_id||null)!==branchId)) { setError("Each linked part must belong to the same branch as the estimate."); return; }
    const poLines=selectedParts.map(line=>{
      const item=partsInventory.find(p=>p.id===line.inventory_item_id);
      return {inventory_item_id:item.id,description:line.description||item.description,quantity:Number(line.quantity||0),unit_cost:Number(item.unit_cost||0)};
    });
    if(poLines.some(line=>!Number.isFinite(line.quantity)||line.quantity<=0)) { setError("Every linked part needs a quantity greater than zero."); return; }
    setPoBusy(true);setError("");setNotice("");
    try {
      const {data,error:poError}=await supabase.rpc("create_parts_purchase_order",{
        p_organization_id:org.id,p_po_number:poNumber.trim(),p_vendor_name:poVendor.trim(),
        p_expected_date:poExpectedDate||null,p_branch_id:branchId,p_tax_amount:0,
        p_notes:"Prepared from collision estimate "+(poTarget.estimate_number||poTarget.id.slice(0,8))+". Verify supplier quote and fitment before ordering.",
        p_lines:poLines
      });
      if(poError) throw poError;
      setNotice("Draft purchase order "+String(data||"").slice(0,8)+" created from estimate parts. It has not been approved or ordered.");
      setPoTarget(null);setPoVendor("");setPoNumber("");setPoExpectedDate("");
    } catch(e) { setError(e.message||"Could not prepare the parts purchase order."); }
    finally { setPoBusy(false); }
  };
  const createFinalInvoice = async record => {
    setSaving(true); setError(""); setNotice("");
    try {
      const {data,error:invoiceError}=await supabase.rpc("create_collision_final_invoice",{p_estimate_id:record.id});
      if(invoiceError) throw invoiceError;
      const result=Array.isArray(data)?data[0]:data;
      if(!result?.invoice_id) throw new Error("Invoice creation returned no invoice reference.");
      const now=new Date().toISOString();
      setRecords(rows=>rows.map(row=>(row.id===record.id||(row.parent_estimate_id===record.id&&["approved","partially_approved"].includes(row.supplement_status)))?{...row,final_invoice_id:result.invoice_id,final_invoice_created_at:now}:row));
      setNotice("Final repair invoice "+(result.document_number||result.invoice_id.slice(0,8))+" created in Collections & Payments for $"+Number(result.total_amount||0).toFixed(2)+".");
    } catch(e) { setError(e.message||"Could not create final repair invoice."); }
    finally { setSaving(false); }
  };
  const money = n => "$"+Number(n||0).toFixed(2);
  const escapeHtml = value => String(value??"").replace(/[&<>"']/g,char=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[char]));
  const printEstimate = async record => {
    setError("");setNotice("");
    const printWindow=window.open("","_blank");
    if(!printWindow){setError("Your browser blocked the print window. Allow pop-ups for AutoIntel and try again.");return;}
    try {
      let photoRows=[];
      if(record.damage_case_id){
        const [photosResult,caseResult]=await Promise.all([
          supabase.from("collision_damage_photos").select("storage_path,original_filename,view_label").eq("organization_id",org.id).eq("damage_case_id",record.damage_case_id).order("created_at").limit(8),
          supabase.from("collision_damage_cases").select("ai_assessment").eq("organization_id",org.id).eq("id",record.damage_case_id).maybeSingle()
        ]);
        if(photosResult.error)throw photosResult.error;
        const signed=await Promise.all((photosResult.data||[]).map(async photo=>{
          const result=await supabase.storage.from("collision-damage").createSignedUrl(photo.storage_path,300);
          return result.error?null:{...photo,url:result.data?.signedUrl};
        }));
        photoRows=signed.filter(Boolean);
        record={...record,ai_assessment:caseResult.data?.ai_assessment||null};
      }
      const rows=(record.line_items||[]).map(line=>'<tr><td>'+escapeHtml(line.operation)+'</td><td>'+escapeHtml(line.description)+'</td><td>'+escapeHtml(line.part_number||"—")+'</td><td class="num">'+Number(line.quantity||0).toFixed(2)+'</td><td class="num">'+money(line.rate)+'</td><td class="num">'+money(line.amount??Number(line.quantity||0)*Number(line.rate||0))+'</td></tr>').join("");
      const photos=photoRows.map(photo=>'<figure><img src="'+escapeHtml(photo.url)+'" alt="'+escapeHtml(photo.view_label)+'"><figcaption>'+escapeHtml(photo.view_label||"Damage photo")+'</figcaption></figure>').join("");
      const assessment=record.ai_assessment;
      const damage=assessment?.damage_areas?.map(area=>'<li><b>'+escapeHtml(area.panel)+'</b> — '+escapeHtml(area.damage_type)+'; '+escapeHtml(area.repair_action)+'</li>').join("")||"";
      const html='<!doctype html><html><head><meta charset="utf-8"><title>Collision estimate '+escapeHtml(record.estimate_number||record.id.slice(0,8))+'</title><style>@page{size:letter;margin:0.55in}*{box-sizing:border-box}body{font:12px Arial,sans-serif;color:#202020;margin:0}.top{display:flex;justify-content:space-between;border-bottom:3px solid #b28a2b;padding-bottom:14px}.brand{font-size:23px;font-weight:800;letter-spacing:1px;color:#171717}.gold{color:#9a741d}.muted{color:#666}.draft{border:2px solid #a13c32;color:#a13c32;padding:7px 12px;font-weight:800;letter-spacing:1px}.grid{display:grid;grid-template-columns:1fr 1fr;gap:12px;margin:16px 0}.box{border:1px solid #ccc;border-radius:5px;padding:10px}.box h3{margin:0 0 7px;font-size:11px;text-transform:uppercase;color:#8b681c}.box p{margin:3px 0}.table{width:100%;border-collapse:collapse;margin-top:14px}.table th{background:#eee;text-align:left}.table th,.table td{padding:7px 6px;border-bottom:1px solid #ddd;vertical-align:top}.num{text-align:right;white-space:nowrap}.totals{margin:14px 0 0 auto;width:280px}.totals div{display:flex;justify-content:space-between;padding:5px 0;border-bottom:1px solid #ddd}.grand{font-size:17px;font-weight:800;color:#8a6415}.photos{display:grid;grid-template-columns:repeat(3,1fr);gap:10px;margin-top:12px}.photos figure{margin:0;break-inside:avoid}.photos img{width:100%;height:150px;object-fit:contain;border:1px solid #ddd}.photos figcaption{font-size:10px;color:#555;margin-top:3px}.note{font-size:10px;color:#555;line-height:1.45;margin-top:18px}.sign{display:grid;grid-template-columns:1fr 1fr;gap:40px;margin-top:32px}.sign div{border-top:1px solid #777;padding-top:5px;font-size:10px;color:#555}@media print{.no-print{display:none}}</style></head><body><header class="top"><div><div class="brand">AUTOINTEL <span class="gold">AI</span></div><div class="muted">'+escapeHtml(org?.name||"Collision Repair Center")+'</div><div class="muted">Collision repair estimate</div></div><div class="draft">PRELIMINARY · FOR REVIEW</div></header><div class="grid"><section class="box"><h3>Estimate / customer</h3><p><b>Estimate:</b> '+escapeHtml(record.estimate_number||record.id.slice(0,8))+'</p><p><b>Date:</b> '+new Date(record.created_at||Date.now()).toLocaleDateString()+'</p><p><b>Customer:</b> '+escapeHtml(record.customer_name)+'</p><p><b>Phone:</b> '+escapeHtml(record.customer_phone||"—")+'</p><p><b>Insurer:</b> '+escapeHtml(record.insurer_name||"—")+'</p><p><b>Claim #:</b> '+escapeHtml(record.claim_number||"—")+'</p></section><section class="box"><h3>Vehicle</h3><p><b>Vehicle:</b> '+escapeHtml([record.vehicle_year,record.vehicle_make,record.vehicle_model,record.vehicle_trim].filter(Boolean).join(" ")||"—")+'</p><p><b>VIN:</b> '+escapeHtml(record.vin||"—")+'</p><p><b>Mileage:</b> '+escapeHtml(record.mileage??"—")+'</p><p><b>Loss date:</b> '+escapeHtml(record.date_of_loss||"—")+'</p><p><b>Authorization:</b> '+escapeHtml(record.authorization_status||"Pending")+'</p></section></div><h3 class="gold">Repair operations & parts</h3><table class="table"><thead><tr><th>Type</th><th>Description</th><th>Part #</th><th class="num">Qty / hrs</th><th class="num">Rate</th><th class="num">Amount</th></tr></thead><tbody>'+rows+'</tbody></table><div class="totals"><div><span>Labor</span><b>'+money(record.labor_total)+'</b></div><div><span>Parts</span><b>'+money(record.parts_total)+'</b></div><div><span>Materials</span><b>'+money(record.materials_total)+'</b></div><div><span>Other / sublet</span><b>'+money(record.other_charges)+'</b></div><div><span>Tax</span><b>'+money(record.tax_total)+'</b></div><div class="grand"><span>Preliminary total</span><b>'+money(record.grand_total)+'</b></div></div>'+(damage?'<h3 class="gold" style="margin-top:24px">AI visual damage review · estimator verification required</h3><ul>'+damage+'</ul>':"")+(photos?'<h3 class="gold" style="margin-top:24px">Vehicle photo documentation</h3><div class="photos">'+photos+'</div>':"")+'<p class="note"><b>Important:</b> This document is a preliminary repair estimate prepared for review. AI photo analysis is not a physical inspection and cannot confirm hidden damage, structural measurements, OEM repair procedures, calibration requirements, airbag condition, part fitment, supplier availability, coverage or insurer approval. Labor operations, parts, materials, tax and all repair procedures must be verified and edited by a qualified estimator. Do not treat this draft as authorization to repair or as a final insurer-approved estimate. Notes: '+escapeHtml(record.notes||"—")+'</p><div class="sign"><div>Estimator name / signature</div><div>Customer / adjuster acknowledgment</div></div><button class="no-print" onclick="window.print()">Print / Save as PDF</button></body></html>';
      printWindow.opener=null;printWindow.document.open();printWindow.document.write(html);printWindow.document.close();
      setTimeout(()=>{try{printWindow.focus();printWindow.print();}catch{}},700);
    } catch(e) { printWindow.close();setError(e.message||"Could not prepare the estimate PDF."); }
  };
  const field = (title,name,type="text") => <label style={label} key={name}>{title}<input style={input} type={type} value={form[name]} onChange={e=>setForm(f=>({...f,[name]:e.target.value}))}/></label>;

  return <section style={{color:"#fff"}}>
    <h1 style={{fontSize:28,color:gold,margin:"0 0 6px"}}>AutoIntel AI Collision Suite</h1>
    <p style={{color:"#aaa",marginTop:0}}>Collision estimating, insurance claims, supplements and repair documentation.</p>
    <RepairLinkAccess vehicle={{vin:form.vin,year:form.vehicle_year,make:form.vehicle_make,model:form.vehicle_model,trim:form.vehicle_trim}} supabase={supabase} org={org} canManage={["owner","admin"].includes(role)}/>
    <CollisionDamageIntake supabase={supabase} org={org} user={user} vehicles={vehicles} customers={customers} branches={branches} partsInventory={partsInventory} supplierQuotes={supplierQuotes} laborRates={{body:form.body_labor_rate,paint:form.paint_labor_rate,mechanical:form.mechanical_labor_rate,tax:form.tax_rate,materials:form.materials_total}} role={role} onBuildEstimate={buildFromDamageCase}/>
    <div style={{display:"flex",gap:12,flexWrap:"wrap",margin:"18px 0"}}>
      {[[ "Estimates",visibleRecords.length ],["Drafts",visibleRecords.filter(x=>x.status==="draft").length],["Submitted",visibleRecords.filter(x=>x.status==="submitted").length],["Total estimated",money(visibleRecords.reduce((s,x)=>s+Number(x.grand_total||0),0))]].map(([k,v])=><div key={k} style={{...panel,flex:"1 1 145px",margin:0}}><div style={{color:"#aaa",fontSize:12}}>{k}</div><strong style={{display:"block",fontSize:25,color:gold,marginTop:8}}>{v}</strong></div>)}
    </div>
    <div style={{...panel,display:"flex",gap:10,alignItems:"center",flexWrap:"wrap"}}>
      <button style={button} onClick={()=>{setError("");setNotice("");setForm(f=>({...f,estimate_type:"initial",parent_estimate_id:""}));setShowForm(true);}}>+ New collision estimate</button>
      <button style={{...button,background:"#282318",color:gold,border:"1px solid #65501f"}} onClick={()=>{setForm(f=>({...f,estimate_type:"supplement"}));setShowForm(true);}}>+ Create supplement</button>
      <label style={{...label,minWidth:210}}>Branch report filter<select style={input} value={branchFilter} onChange={e=>setBranchFilter(e.target.value)}><option value="all">All branches</option><option value="">Workspace-wide / unassigned</option>{branches.filter(b=>b.is_active).map(b=><option key={b.id} value={b.id}>{b.name}</option>)}</select></label>
    </div>
    {error&&<p style={{color:"#ff8888"}}>{error}</p>}{notice&&<p style={{color:"#b8e5bd"}}>{notice}</p>}
    {showForm&&<form onSubmit={save} style={panel}>
      <div style={{display:"flex",justifyContent:"space-between",gap:10,alignItems:"center"}}><h2 style={{color:gold,marginTop:0}}>{form.estimate_type==="supplement"?"New supplement":"New collision estimate"}</h2><button type="button" style={{...button,background:"#282318",color:gold}} onClick={()=>setShowForm(false)}>Close</button></div>
      <h3 style={{color:gold}}>Customer, claim and vehicle</h3>
      <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(185px,1fr))",gap:12}}>
        <label style={label}>Branch<select style={input} value={form.branch_id} onChange={e=>setForm(f=>({...f,branch_id:e.target.value}))}><option value="">Workspace-wide / unassigned</option>{branches.filter(b=>b.is_active).map(b=><option key={b.id} value={b.id}>{b.name}</option>)}</select></label>
        {field("Estimate number","estimate_number")}
        <label style={label}>Link billing customer<select style={input} value={form.customer_id} onChange={e=>chooseCustomer(e.target.value)}><option value="">Select customer record…</option>{customers.map(c=><option key={c.id} value={c.id}>{c.display_name}{c.email?" · "+c.email:""}</option>)}</select></label>
        {field("Customer name *","customer_name")}
        {field("Customer phone","customer_phone","tel")}
        {field("Insurance company","insurer_name")}
        {field("Claim number","claim_number")}
        <label style={label}>Claim stage<select style={input} value={form.claim_status} onChange={e=>setForm(f=>({...f,claim_status:e.target.value}))}>{[["intake","Intake"],["inspection","Inspection"],["estimate_in_progress","Estimate in progress"],["submitted","Submitted to insurer"],["supplement_requested","Supplement requested"],["approved","Approved"],["repair_authorized","Repair authorized"],["in_repair","In repair"],["quality_check","Quality check"],["ready_for_delivery","Ready for delivery"],["closed","Closed"],["denied","Denied"],["total_loss","Total loss"]].map(([v,t])=><option value={v} key={v}>{t}</option>)}</select></label>
        {field("Date of loss","date_of_loss","date")}
        {field("Adjuster name","adjuster_name")}
        {field("Adjuster email","adjuster_email","email")}
        {field("Adjuster phone","adjuster_phone","tel")}
        {field("Customer deductible ($)","deductible","number")}
        <label style={label}>Repair authorization<select style={input} value={form.authorization_status} onChange={e=>setForm(f=>({...f,authorization_status:e.target.value}))}>{[["pending","Pending"],["requested","Requested"],["authorized","Authorized"],["declined","Declined"],["not_required","Not required"]].map(([v,t])=><option value={v} key={v}>{t}</option>)}</select></label>
        <label style={label}>Link inventory vehicle<select style={input} value={form.vehicle_id} onChange={e=>chooseVehicle(e.target.value)}><option value="">Enter vehicle details manually</option>{vehicles.map(v=><option key={v.id} value={v.id}>{[v.year,v.make,v.model].filter(Boolean).join(" ")} · {v.vin}</option>)}</select></label>
        {field("VIN","vin")}{field("Year","vehicle_year","number")}{field("Make","vehicle_make")}{field("Model","vehicle_model")}{field("Trim","vehicle_trim")}{field("Mileage","mileage","number")}
      </div>
      {form.estimate_type==="supplement"&&<label style={{...label,marginTop:14}}>Original estimate<select style={input} required value={form.parent_estimate_id} onChange={e=>setForm(f=>({...f,parent_estimate_id:e.target.value}))}><option value="">Choose original estimate</option>{visibleRecords.filter(x=>x.estimate_type==="initial").map(x=><option key={x.id} value={x.id}>{x.estimate_number||x.id.slice(0,8)} · {x.customer_name} · {x.vin||"No VIN"}</option>)}</select></label>}
      {form.estimate_type==="supplement"&&<div style={{...panel,marginTop:14,background:"#101010"}}>
        <h3 style={{color:gold,marginTop:0}}>Insurance supplement review</h3>
        <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(185px,1fr))",gap:12}}>
          <label style={label}>Insurer response stage<select style={input} value={form.supplement_status} onChange={e=>setForm(f=>({...f,supplement_status:e.target.value}))}>{[["draft","Draft"],["submitted","Submitted"],["under_review","Under review"],["needs_information","More information requested"],["partially_approved","Partially approved"],["approved","Approved"],["rejected","Rejected"]].map(([v,t])=><option key={v} value={v}>{t}</option>)}</select></label>
          {field("Insurer-approved amount ($)","insurer_approved_amount","number")}
          {field("Insurer response date","insurer_response_date","date")}
        </div>
        <label style={{...label,marginTop:10}}>Insurer response / reviewer notes<textarea style={{...input,minHeight:70}} value={form.insurer_response_notes} onChange={e=>setForm(f=>({...f,insurer_response_notes:e.target.value}))} placeholder="Record approved / denied line items, explanation and any requested documentation."/></label>
        <p style={{color:"#999",fontSize:11}}>Internal tracking only. This does not submit the supplement to an insurer or verify an insurer decision.</p>
      </div>}
      <h3 style={{color:gold}}>Repair operations and parts</h3>
      <p style={{color:"#aaa",fontSize:11,marginTop:-5}}>Link part lines to this estimate branch inventory to check on-hand quantity and carry the part into a draft purchase order. Inventory linkage is not OEM fitment verification.</p>
      {partsInventoryError&&<p style={{color:"#ffbf80",fontSize:11}}>{partsInventoryError}</p>}
      <div style={{display:"grid",gap:9}}>
        {lines.map((line,i)=><div key={line.id} style={{display:"grid",gridTemplateColumns:"minmax(120px,1fr) minmax(150px,2fr) 85px 100px 110px auto",gap:8,alignItems:"end",padding:10,border:"1px solid #403316",borderRadius:8}}>
          <label style={label}>Type<select style={input} value={line.operation} onChange={e=>updateLine(line.id,"operation",e.target.value)}>{[["body","Body labor"],["paint","Paint labor"],["mechanical","Mechanical labor"],["part","Part"],["sublet","Sublet"]].map(([v,t])=><option value={v} key={v}>{t}</option>)}</select></label>
          <label style={label}>Description<input style={input} value={line.description} onChange={e=>updateLine(line.id,"description",e.target.value)} placeholder="Operation or part description"/></label>
          {line.operation==="part"&&<label style={label}>Link branch inventory<select style={input} value={line.inventory_item_id||""} onChange={e=>{const item=partsInventory.find(p=>p.id===e.target.value);updateLine(line.id,"inventory_item_id",e.target.value);updateLine(line.id,"part_number",item?.part_number||"");if(item)updateLine(line.id,"description",item.description);}}><option value="">Manual / not linked</option>{partsInventory.filter(p=>(p.branch_id||"")===(form.branch_id||"")).map(p=><option key={p.id} value={p.id}>{p.sku} · {p.part_number||"No part #"} · {p.description} · On hand: {Number(p.on_hand)}</option>)}</select>{line.inventory_item_id&&(()=>{const item=partsInventory.find(p=>p.id===line.inventory_item_id);return item?<span style={{color:Number(item.on_hand)>=Number(line.quantity||0)?"#9ed6a5":"#ffbf80",fontSize:10}}>Branch stock: {Number(item.on_hand)} · Last recorded unit cost: {money(item.unit_cost)} · {Number(item.on_hand)>=Number(line.quantity||0)?"Quantity currently available":"Shortage: prepare a purchase order"} </span>:null;})()}</label>}
          <label style={label}>Hours / Qty<input style={input} type="number" min="0" step="0.1" value={line.quantity} onChange={e=>updateLine(line.id,"quantity",e.target.value)}/></label>
          <label style={label}>Rate / Price<input style={input} type="number" min="0" step="0.01" value={line.rate} onChange={e=>updateLine(line.id,"rate",e.target.value)}/></label>
          <label style={label}>Line total<input style={input} readOnly value={money(lineTotal(line))}/></label>
          <button type="button" onClick={()=>setLines(rows=>rows.filter(x=>x.id!==line.id))} style={{...button,background:"#3a1717",color:"#ffb4b4",padding:"10px"}}>×</button>
        </div>)}
      </div>
      <button type="button" style={{...button,marginTop:10,background:"#282318",color:gold,border:"1px solid #65501f"}} onClick={()=>setLines(rows=>[...rows,{...blankLine(),rate:Number(form.body_labor_rate||75)}])}>+ Add operation / part</button>
      <h3 style={{color:gold}}>Rates and totals</h3>
      <div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(170px,1fr))",gap:12}}>
        {field("Body labor rate ($/hr)","body_labor_rate","number")}
        {field("Paint labor rate ($/hr)","paint_labor_rate","number")}
        {field("Mechanical labor rate ($/hr)","mechanical_labor_rate","number")}
        {field("Additional materials","materials_total","number")}
        {field("Other charges","other_charges","number")}
        {field("Tax rate (%)","tax_rate","number")}
      </div>
      <div style={{...panel,marginTop:16,background:"#0d0d0d"}}>
        {Object.entries({Labor:totals.labor,Parts:totals.parts,Materials:totals.materials,"Other / sublet":totals.other,Tax:totals.tax,"ESTIMATE TOTAL":totals.grand}).map(([k,v])=><div key={k} style={{display:"flex",justifyContent:"space-between",padding:"6px 0",borderBottom:"1px solid #302715",fontWeight:k==="ESTIMATE TOTAL"?900:500,color:k==="ESTIMATE TOTAL"?gold:"#ddd"}}><span>{k}</span><span>{money(v)}</span></div>)}
      </div>
      <label style={label}>Estimator notes / damage observations<textarea style={{...input,minHeight:90}} value={form.notes} onChange={e=>setForm(f=>({...f,notes:e.target.value}))}/></label>
      <button type="submit" disabled={saving} style={{...button,marginTop:16}}>{saving?"Saving…":"Save collision estimate"}</button>
      <p style={{color:"#999",fontSize:11}}>Preliminary software calculations only. Verify labor operations, parts pricing, tax rules, OEM procedures and insurer requirements before submitting an estimate. Link a customer record to enable final billing. Inventory stock is branch-scoped; a selected inventory item does not establish vehicle fitment.</p>
    </form>}
    <div style={panel}>
      <h3 style={{color:gold,marginTop:0}}>Collision estimate history</h3>
      {loading?<p style={{color:"#aaa"}}>Loading estimates…</p>:visibleRecords.length===0?<p style={{color:"#aaa"}}>No collision estimates in this branch filter. Create your first estimate above.</p>:
      <div style={{overflowX:"auto"}}><table style={{width:"100%",borderCollapse:"collapse",minWidth:1250}}><thead><tr>{["Estimate","Customer / Claim","Billing customer","Vehicle","Branch","Claim stage","Authorization","Supplement review","Approved amount","Estimate status","Final invoice","Parts PO","PDF / Print","Created"].map(x=><th key={x} style={{textAlign:"left",color:gold,padding:10,borderBottom:"1px solid #57451d"}}>{x}</th>)}</tr></thead><tbody>{visibleRecords.map(x=><tr key={x.id}>{[x.estimate_number||x.id.slice(0,8),[x.customer_name,x.claim_number].filter(Boolean).join(" / "),<select style={{...input,minWidth:180}} value={x.customer_id||""} disabled={!!x.final_invoice_id} onChange={e=>{const c=customers.find(v=>v.id===e.target.value);updateClaim(x.id,{customer_id:e.target.value||null,customer_name:c?.display_name||x.customer_name,customer_phone:c?.phone||x.customer_phone});}}><option value="">Link billing customer…</option>{customers.map(c=><option key={c.id} value={c.id}>{c.display_name}</option>)}</select>,[x.vehicle_year,x.vehicle_make,x.vehicle_model].filter(Boolean).join(" ")||x.vin||"—",branches.find(b=>b.id===x.branch_id)?.name||"Workspace-wide",<select style={{...input,minWidth:150}} value={x.claim_status||"intake"} onChange={e=>updateClaim(x.id,{claim_status:e.target.value})}>{[["intake","Intake"],["inspection","Inspection"],["estimate_in_progress","Estimate in progress"],["submitted","Submitted"],["supplement_requested","Supplement requested"],["approved","Approved"],["repair_authorized","Repair authorized"],["in_repair","In repair"],["quality_check","Quality check"],["ready_for_delivery","Ready for delivery"],["closed","Closed"],["denied","Denied"],["total_loss","Total loss"]].map(([v,t])=><option key={v} value={v}>{t}</option>)}</select>,<select style={{...input,minWidth:130}} value={x.authorization_status||"pending"} onChange={e=>updateClaim(x.id,{authorization_status:e.target.value})}>{[["pending","Pending"],["requested","Requested"],["authorized","Authorized"],["declined","Declined"],["not_required","Not required"]].map(([v,t])=><option key={v} value={v}>{t}</option>)}</select>,x.estimate_type==="supplement"?<select style={{...input,minWidth:145}} value={x.supplement_status||"draft"} onChange={e=>updateClaim(x.id,{supplement_status:e.target.value})}><option value="draft">Draft</option><option value="submitted">Submitted</option><option value="under_review">Under review</option><option value="needs_information">More info requested</option><option value="partially_approved">Partially approved</option><option value="approved">Approved</option><option value="rejected">Rejected</option></select>:"—",x.insurer_approved_amount==null?"—":money(x.insurer_approved_amount),x.status,x.final_invoice_id?<span style={{color:"#b8e5bd"}}>Invoiced · {x.final_invoice_id.slice(0,8)}</span>:x.estimate_type==="initial"?<button type="button" style={{...button,padding:"8px 10px"}} disabled={saving||!x.customer_id||!["authorized","not_required"].includes(x.authorization_status)||!["approved","repair_authorized","in_repair","quality_check","ready_for_delivery","closed"].includes(x.claim_status)} onClick={()=>createFinalInvoice(x)}>Create final invoice</button>:"Billed with original estimate",(x.line_items||[]).some(line=>line.operation==="part"&&line.inventory_item_id)?<button type="button" style={{...button,padding:"8px 10px",background:"#282318",color:gold,border:"1px solid #65501f"}} onClick={()=>{setPoTarget(x);setPoVendor("");setPoNumber("AUTO-"+new Date().toISOString().slice(0,10).replaceAll("-","")+"-"+x.id.slice(0,6).toUpperCase());setPoExpectedDate("");}}>Prepare draft PO</button>:"—",<button type="button" style={{...button,padding:"8px 10px",background:"#282318",color:gold,border:"1px solid #65501f"}} onClick={()=>printEstimate(x)}>PDF / Print</button>,new Date(x.created_at).toLocaleDateString()].map((v,i)=><td key={i} style={{padding:10,borderBottom:"1px solid #302715",color:"#ddd"}}>{v}</td>)}</tr>)}</tbody></table></div>}
    </div>
    {poTarget&&<div style={panel}><div style={{display:"flex",justifyContent:"space-between",gap:10,alignItems:"center"}}><h3 style={{color:gold,margin:0}}>Prepare parts purchase order</h3><button type="button" style={{...button,background:"#282318",color:gold}} onClick={()=>setPoTarget(null)}>Close</button></div><p style={{color:"#aaa",fontSize:12}}>Estimate {poTarget.estimate_number||poTarget.id.slice(0,8)} · {[(poTarget.vehicle_year||""),poTarget.vehicle_make,poTarget.vehicle_model].filter(Boolean).join(" ")||poTarget.vin||"Vehicle not specified"}. Only inventory-linked part lines are included.</p><div style={{display:"grid",gridTemplateColumns:"repeat(auto-fit,minmax(180px,1fr))",gap:10}}><label style={label}>PO number<input style={input} value={poNumber} onChange={e=>setPoNumber(e.target.value)} required/></label><label style={label}>Supplier / vendor<input style={input} value={poVendor} onChange={e=>setPoVendor(e.target.value)} placeholder="Enter selected supplier" required/></label><label style={label}>Expected delivery date<input style={input} type="date" value={poExpectedDate} onChange={e=>setPoExpectedDate(e.target.value)}/></label></div><div style={{marginTop:10,overflowX:"auto"}}><table style={{width:"100%",borderCollapse:"collapse"}}><thead><tr>{["Part","Qty","Last recorded unit cost","Estimated line cost"].map(t=><th key={t} style={{textAlign:"left",color:gold,padding:7,borderBottom:"1px solid #57451d"}}>{t}</th>)}</tr></thead><tbody>{(poTarget.line_items||[]).filter(line=>line.operation==="part"&&line.inventory_item_id).map((line,i)=>{const item=partsInventory.find(p=>p.id===line.inventory_item_id);return <tr key={line.id||i}><td style={{padding:7}}>{line.description} · {line.part_number||item?.part_number||"No part number"}</td><td style={{padding:7}}>{Number(line.quantity||0)}</td><td style={{padding:7}}>{money(item?.unit_cost||0)}</td><td style={{padding:7}}>{money(Number(line.quantity||0)*Number(item?.unit_cost||0))}</td></tr>;})}</tbody></table></div><p style={{color:"#d8bd70",fontSize:11}}>Vendor entry is manual and costs use the last recorded inventory unit cost. Live supplier quotes and automatic fitment confirmation are not connected yet. This action creates a draft only; an authorized manager must review and approve it before ordering.</p><button type="button" style={button} disabled={poBusy||!poVendor.trim()||!poNumber.trim()} onClick={createPartsPurchaseOrder}>{poBusy?"Preparing…":"Create draft purchase order"}</button></div>}
    {visibleRecords.filter(x=>x.claim_status==="total_loss").map(x=><TotalLossWorksheet key={x.id} record={x} onSave={async(id,changes)=>{const {error:updateError}=await supabase.from("collision_estimates").update(changes).eq("id",id).eq("organization_id",org.id);if(updateError)throw updateError;setRecords(rows=>rows.map(row=>row.id===id?{...row,...changes}:row));}}/>)}
  </section>;
}
