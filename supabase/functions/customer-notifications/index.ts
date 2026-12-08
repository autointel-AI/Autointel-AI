import { createClient } from "https://esm.sh/@supabase/supabase-js@2.57.4";

const allowedOrigins=new Set(["https://autointel-ai.online","https://www.autointel-ai.online"]);
const isAllowedOrigin = (origin: string | null) => {
  if (!origin) return false;
  try {
    const parsed = new URL(origin);
    const host = parsed.hostname.toLowerCase();
    return parsed.protocol === "https:" && (
      allowedOrigins.has(parsed.origin) ||
      (host === "autointel-ai-r9ge.vercel.app" ||
      (host.startsWith("autointel-ai-mgqr-") && host.endsWith("-auto-29e4.vercel.app")) ||
      (host.startsWith("autointel-ai-r9ge-") && host.endsWith("-auto-29e4.vercel.app")))
    );
  } catch {
    return false;
  }
};
const cors=(origin:string|null)=>({
  "Access-Control-Allow-Origin":isAllowedOrigin(origin)?origin!:"https://autointel-ai.online",
  "Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods":"POST, OPTIONS",
  "Vary":"Origin","Content-Type":"application/json",
});
const reply=(body:unknown,status=200,origin:string|null=null)=>new Response(JSON.stringify(body),{status,headers:cors(origin)});
const uuid=(v:unknown)=>typeof v==="string"&&/^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(v);
const esc=(v:unknown)=>String(v??"").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]!));
const money=(v:unknown)=>Number(v||0).toLocaleString("en-US",{style:"currency",currency:"USD"});
const sendEmail=async(to:string,subject:string,html:string)=>{
  const key=Deno.env.get("RESEND_API_KEY");
  if(!key) throw new Error("RESEND_API_KEY is not configured.");
  const from=Deno.env.get("RESEND_FROM_EMAIL")||"AutoIntel Billing <billing@autointel-ai.online>";
  const res=await fetch("https://api.resend.com/emails",{
    method:"POST",headers:{"Authorization":"Bearer "+key,"Content-Type":"application/json"},
    body:JSON.stringify({from,to:[to],subject,html}),
    signal:AbortSignal.timeout(20000),
  });
  const data=await res.json().catch(()=>({}));
  if(!res.ok) throw new Error(data?.message||"Email provider rejected the message.");
  return data;
};
const getBalance=async(admin:any,doc:any)=>{
  const [{data:p,error:pe},{data:a,error:ae}]=await Promise.all([
    admin.from("ar_ap_payments").select("amount").eq("document_id",doc.id),
    admin.from("ar_ap_adjustments").select("amount,adjustment_type").eq("document_id",doc.id).eq("status","applied"),
  ]);
  if(pe||ae) throw new Error("Could not calculate invoice balance.");
  const paid=(p||[]).reduce((s:any,x:any)=>s+Number(x.amount),0);
  const adj=(a||[]).reduce((s:any,x:any)=>s+(x.adjustment_type==="credit_note"?-Number(x.amount):Number(x.amount)),0);
  return Math.max(0,Number(doc.total_amount)-paid+adj);
};

Deno.serve(async request=>{
  const origin=request.headers.get("origin");
  if(request.method==="OPTIONS") return new Response("ok",{headers:cors(origin)});
  if(request.method!=="POST") return reply({error:"Method not allowed"},405,origin);
  try {
    if(origin&&!isAllowedOrigin(origin)) return reply({error:"Origin not allowed"},403,origin);
    const url=Deno.env.get("SUPABASE_URL"),service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if(!url||!service) return reply({error:"Notification service configuration is incomplete."},503,origin);
    const admin=createClient(url,service,{auth:{persistSession:false,autoRefreshToken:false}});
    const body=await request.json().catch(()=>({}));
    const action=String(body.action||"");
    const automationSecret=Deno.env.get("AUTOMATION_SECRET")||"";
    const suppliedSecret=request.headers.get("x-automation-secret")||"";
    const isAutomation=!!automationSecret&&suppliedSecret.length===automationSecret.length&&
      [...suppliedSecret].reduce((diff,ch,i)=>diff|(ch.charCodeAt(i)^automationSecret.charCodeAt(i)),0)===0;
    if(isAutomation&&action==="process_due_reminders") {
      const today=new Date().toISOString().slice(0,10);
      const cutoff=new Date(Date.now()-7*86400000).toISOString();
      const {data:invoices,error:invoiceError}=await admin.from("ar_ap_documents")
        .select("id,organization_id,customer_id,party_name,document_number,total_amount,due_date,direction,document_status")
        .eq("direction","receivable").eq("document_status","open").not("customer_id","is",null).lte("due_date",today).limit(1000);
      if(invoiceError) throw invoiceError;
      let queued=0,sent=0,skipped=0,failed=0;
      for(const doc of invoices||[]) {
        try {
          const {data:customer,error:customerError}=await admin.from("customers")
            .select("display_name,email,email_notifications_enabled,status")
            .eq("id",doc.customer_id).eq("organization_id",doc.organization_id).maybeSingle();
          if(customerError) throw customerError;
          if(!customer||customer.status!=="active"||!customer.email||!customer.email_notifications_enabled){skipped++;continue;}
          const balance=await getBalance(admin,doc);
          if(balance<=0){skipped++;continue;}
          const lateDays=Math.floor((new Date(today+"T00:00:00").getTime()-new Date(doc.due_date+"T00:00:00").getTime())/86400000);
          const stage=lateDays===0?"due_today":lateDays<=30?"1_30_days":lateDays<=60?"31_60_days":lateDays<=90?"61_90_days":"90_plus";
          const {data:recent,error:recentError}=await admin.from("ar_ap_reminder_events").select("id,status")
            .eq("organization_id",doc.organization_id).eq("document_id",doc.id).eq("channel","email").eq("reminder_stage",stage)
            .gte("created_at",cutoff).in("status",["queued","sent"]).limit(1);
          if(recentError) throw recentError;
          if(recent?.length){skipped++;continue;}
          const {data:owner,error:ownerError}=await admin.from("organization_memberships").select("user_id")
            .eq("organization_id",doc.organization_id).in("role",["owner","admin"]).limit(1).maybeSingle();
          if(ownerError||!owner?.user_id){skipped++;continue;}
          const {data:reminder,error:insertError}=await admin.from("ar_ap_reminder_events").insert({
            organization_id:doc.organization_id,document_id:doc.id,channel:"email",reminder_stage:stage,
            scheduled_for:new Date().toISOString(),status:"queued",recipient:customer.email,
            message_preview:"Automated overdue invoice reminder",created_by:owner.user_id,
          }).select("id").single();
          if(insertError||!reminder) throw insertError||new Error("Reminder could not be queued.");
          queued++;
          const base=(Deno.env.get("APP_BASE_URL")||"https://autointel-ai.online").replace(/\/+$/,"");
          const html=`<div style="font-family:Arial,sans-serif;color:#222;max-width:620px;margin:auto"><h2 style="color:#9b771d">Payment reminder</h2><p>Hello ${esc(customer.display_name)},</p><p>Invoice <strong>${esc(doc.document_number||doc.id.slice(0,8))}</strong> has an outstanding balance of <strong>${money(balance)}</strong>.</p><p>Due date: ${esc(doc.due_date)}</p><p>Please use your secure payment link or contact the business if you have questions.</p><p><a href="${base}/customer-portal" style="display:inline-block;background:#d4af37;color:#111;padding:12px 18px;text-decoration:none;border-radius:6px">Open AutoIntel Customer Portal</a></p><p style="color:#777;font-size:12px">Transactional billing email sent because you or your business authorized email billing notifications. Contact the business to change this preference.</p></div>`;
          try {
            const result=await sendEmail(customer.email,"Payment reminder · "+(doc.document_number||"AutoIntel invoice"),html);
            const {error:updateError}=await admin.from("ar_ap_reminder_events").update({status:"sent",provider_reference:result.id||null,sent_at:new Date().toISOString()}).eq("id",reminder.id);
            if(updateError) throw updateError;
            sent++;
          } catch(sendError) {
            await admin.from("ar_ap_reminder_events").update({status:"failed",error_message:String(sendError instanceof Error?sendError.message:"Email failed").slice(0,500)}).eq("id",reminder.id);
            failed++;
          }
        } catch(itemError) {
          failed++;
          console.error("Automated reminder failed",doc.id,itemError instanceof Error?itemError.message:"unknown");
        }
      }
      return reply({processed:(invoices||[]).length,queued,sent,skipped,failed});
    }
    const token=(request.headers.get("authorization")||"").replace(/^Bearer\s+/i,"");
    if(!token) return reply({error:"Authentication required."},401,origin);
    const {data:auth,error:authError}=await admin.auth.getUser(token);
    if(authError||!auth?.user) return reply({error:"Invalid or expired session."},401,origin);
    const user=auth.user;
    const orgId=String(body.organization_id||"");
    if(!uuid(orgId)) return reply({error:"A valid organization is required."},400,origin);
    const {data:member,error:memberError}=await admin.from("organization_memberships").select("role").eq("organization_id",orgId).eq("user_id",user.id).maybeSingle();
    if(memberError) throw memberError;
    if(!member) return reply({error:"Workspace membership required."},403,origin);
    const isOwnerAdmin=["owner","admin"].includes(member.role);
    let hasFinancialPermission=member.role==="owner";
    if(member.role!=="owner"){
      const {data:permissionProfile,error:permissionError}=await admin.from("organization_member_permissions").select("permissions").eq("organization_id",orgId).eq("user_id",user.id).maybeSingle();
      if(permissionError) throw permissionError;
      hasFinancialPermission=member.role!=="admin"&&permissionProfile?.permissions?.financials===true;
    }

    if(action==="set_email_consent") {
      if(!isOwnerAdmin) return reply({error:"Only a workspace owner or admin can change customer billing-email consent."},403,origin);
      const customerId=String(body.customer_id||"");
      if(!uuid(customerId)||typeof body.enabled!=="boolean") return reply({error:"Choose a customer and consent setting."},400,origin);
      const source=String(body.source||"");
      const {error}=await admin.rpc("record_customer_email_consent",{
        p_organization_id:orgId,p_customer_id:customerId,p_enabled:body.enabled,
        p_source:source,p_notes:String(body.notes||""),p_actor_user_id:user.id,
      });
      if(error) throw error;
      return reply({saved:true,enabled:body.enabled});
    }

    if(action==="send_reminder") {
      if(!hasFinancialPermission) return reply({error:"Your employee profile does not include financial and payment access."},403,origin);
      const reminderId=String(body.reminder_id||"");
      if(!uuid(reminderId)) return reply({error:"A valid reminder is required."},400,origin);
      const {data:rem,error:remError}=await admin.from("ar_ap_reminder_events").select("*").eq("id",reminderId).eq("organization_id",orgId).maybeSingle();
      if(remError||!rem) return reply({error:"Reminder not found."},404,origin);
      if(rem.status!=="queued"||rem.channel!=="email") return reply({error:"Only queued email reminders can be sent."},409,origin);
      const {data:doc,error:docError}=await admin.from("ar_ap_documents").select("id,customer_id,party_name,document_number,total_amount,due_date,organization_id,branch_id").eq("id",rem.document_id).eq("organization_id",orgId).maybeSingle();
      if(docError||!doc||!doc.customer_id) return reply({error:"Invoice must be linked to a customer profile."},409,origin);
      if(doc.branch_id && !isOwnerAdmin) {
        const {data:branchAccess,error:branchError}=await admin.from("organization_branch_memberships")
          .select("id,department").eq("organization_id",orgId).eq("branch_id",doc.branch_id).eq("user_id",user.id).maybeSingle();
        if(branchError||!branchAccess||!["general","finance","management"].includes(String(branchAccess.department||"general"))) {
          return reply({error:"This invoice belongs to a branch you are not assigned to."},403,origin);
        }
      }
      const {data:customer,error:customerError}=await admin.from("customers").select("display_name,email,email_notifications_enabled,status").eq("id",doc.customer_id).eq("organization_id",orgId).maybeSingle();
      if(customerError||!customer||customer.status!=="active"||!customer.email||!customer.email_notifications_enabled) return reply({error:"Customer has not opted in to billing emails or has no valid email address."},409,origin);
      const balance=await getBalance(admin,doc);
      if(balance<=0) return reply({error:"This invoice has no remaining balance."},409,origin);
      const base=(Deno.env.get("APP_BASE_URL")||"https://autointel-ai.online").replace(/\/+$/,"");
      const html=`<div style="font-family:Arial,sans-serif;color:#222;max-width:620px;margin:auto"><h2 style="color:#9b771d">Payment reminder</h2><p>Hello ${esc(customer.display_name)},</p><p>This is a friendly reminder that invoice <strong>${esc(doc.document_number||doc.id.slice(0,8))}</strong> has an outstanding balance of <strong>${money(balance)}</strong>.</p><p>Due date: ${esc(doc.due_date||"Please contact us")}</p><p>Please use the secure payment link previously provided, or contact the business if you have questions.</p><p><a href="${base}/customer-portal" style="display:inline-block;background:#d4af37;color:#111;padding:12px 18px;text-decoration:none;border-radius:6px">Open AutoIntel Customer Portal</a></p><p style="color:#777;font-size:12px">You are receiving this transactional billing email because you or your business authorized email billing notifications. Contact the business to change this preference.</p></div>`;
      try {
        const sent=await sendEmail(customer.email,"Payment reminder · "+(doc.document_number||"AutoIntel invoice"),html);
        const {error:updateError}=await admin.from("ar_ap_reminder_events").update({status:"sent",recipient:customer.email,provider_reference:sent.id||null,sent_at:new Date().toISOString(),error_message:null}).eq("id",reminderId).eq("organization_id",orgId).eq("status","queued");
        if(updateError) throw updateError;
        return reply({sent:true,provider_reference:sent.id||null});
      } catch(e) {
        await admin.from("ar_ap_reminder_events").update({status:"failed",recipient:customer.email,error_message:String(e instanceof Error?e.message:"Email delivery failed").slice(0,500)}).eq("id",reminderId).eq("organization_id",orgId).eq("status","queued");
        throw e;
      }
    }
    return reply({error:"Unsupported notification action."},400,origin);
  } catch(error) {
    console.error("Customer notification request failed",error instanceof Error?error.message:"unknown error");
    return reply({error:error instanceof Error?error.message:"Notification could not be completed."},500,origin);
  }
});
