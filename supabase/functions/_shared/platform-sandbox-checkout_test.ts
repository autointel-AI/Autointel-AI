const nodeTest = typeof Deno === "undefined" ? (await import("node:test")).test : undefined;
function test(name: string, fn: () => void | Promise<void>): void {
  if (typeof Deno !== "undefined") Deno.test(name, fn);
  else if (nodeTest) nodeTest(name, fn);
  else throw new Error("No test runner available");
}
import { initialPlatformCheckoutKey } from "./platform-checkout-idempotency.ts";
import { resolveOriginalTrialEnd } from "./platform-trial-expiry.ts";
import { buildSandboxCheckout } from "./platform-sandbox-checkout.ts";

test("checkout preserves original claim and stable workspace key",()=>{
 const id="abcdefab-1234-1234-1234-123456789abc";
 const now=1797214698;
 const expiry=now+864000;
 const end=resolveOriginalTrialEnd(new Date(expiry*1000).toISOString(),new Date((expiry+86400)*1000).toISOString());
 if(end!==expiry) throw new Error("Trial extended");
 const input={mode:"test",role:"owner",founder:false,enforcement:true,organizationId:id,plan:"starter",interval:"monthly",cents:14900,active:true,pricingStatus:"configured",trialEndSeconds:end,nowSeconds:now};
 const fields=buildSandboxCheckout(input);
 if(fields?.get("subscription_data[trial_end]")!==String(expiry)) throw new Error("Wrong trial end");
 if(buildSandboxCheckout({...input,founder:true})!==null) throw new Error("Founder billed");
 if(buildSandboxCheckout({...input,role:"employee"})!==null) throw new Error("Employee allowed");
 if(buildSandboxCheckout({...input,trialEndSeconds:now+1})!==null) throw new Error("Early charge");
 if(initialPlatformCheckoutKey("test",id)!==initialPlatformCheckoutKey("test",id.toUpperCase())) throw new Error("Unstable key");
 if(initialPlatformCheckoutKey("live",id)!==null) throw new Error("Live key allowed");
});

import { executeReservedCheckout } from "./platform-checkout-execution.ts";

test("reserved checkout fails closed on ambiguous provider and persistence outcomes", async () => {
 const org = "abcdefab-1234-1234-1234-123456789abc";
 const session = {id:"cs_test_abc123",livemode:false,mode:"subscription",status:"open",url:"https://checkout.stripe.com/c/pay/cs_test_abc123",metadata:{autointel_organization_id:org,autointel_plan:"business",autointel_interval:"monthly"}};
 let creates=0, retrieves=0, persists=0;
 const deps = {
   reserve: async () => ({inserted:true,state:"reserved",sessionId:null as string | null}),
   create: async () => {creates++; return session;},
   retrieve: async () => {retrieves++; return session;},
   persist: async () => {persists++; return true;}
 };
 const run = (overrides: Partial<typeof deps> = {}) => executeReservedCheckout(org,new URLSearchParams({"metadata[autointel_plan]":"business","metadata[autointel_interval]":"monthly"}),"test-key",{...deps,...overrides});
 const expect = (actual: unknown, expected: unknown) => {if(actual!==expected) throw new Error("Unexpected checkout result: "+actual+" expected "+expected);};
 expect((await run()).status,"ready");
 expect(creates,1); expect(persists,1);
 expect((await run({reserve:async()=>{throw new Error("reservation unavailable");}})).status,"reconcile");
 expect(creates,1); expect(persists,1);
 expect((await run({reserve:async()=>({inserted:false,state:"reserved",sessionId:null})})).status,"reconcile");
 expect(creates,1);
 expect((await run({reserve:async()=>({inserted:false,state:"session_created",sessionId:session.id})})).status,"ready");
 expect(retrieves,1); expect(creates,1); expect(persists,1);
 expect((await run({reserve:async()=>({inserted:false,state:"completed",sessionId:session.id})})).status,"already_subscribed");
 expect((await run({create:async()=>{throw new Error("ambiguous timeout");}})).status,"reconcile");
 expect((await run({persist:async()=>false})).status,"reconcile");
 expect((await run({create:async()=>({...session,livemode:true})})).status,"reconcile");
 expect((await run({create:async()=>({...session,metadata:{...session.metadata,autointel_organization_id:"other"}})})).status,"reconcile");
 expect((await run({create:async()=>({...session,url:"https://checkout.stripe.com.evil.example/pay"})})).status,"reconcile");
 expect((await run({create:async()=>({...session,url:"https://checkout.stripe.com/c/pay/cs_test_other"})})).status,"reconcile");
 expect((await run({create:async()=>({...session,url:session.url+"#fidkdWxOYHwn"})})).status,"ready");
 persists--;
 expect((await run({reserve:async()=>({inserted:false,state:"session_created",sessionId:"cs_test_other"})})).status,"reconcile");
 expect((await run({create:async()=>({...session,metadata:{...session.metadata,autointel_interval:"annual"}})})).status,"reconcile");
 expect((await run({create:async()=>({...session,metadata:{...session.metadata,autointel_plan:"starter"}})})).status,"reconcile");
 expect(persists,1);
});

import { resolveSandboxQaOrigin } from "./platform-sandbox-checkout.ts";
test("sandbox origin rejects unsafe or ambiguous redirect configuration", () => {
 const valid = "https://autointel-qa.example.com";
 if (resolveSandboxQaOrigin(valid) !== valid) throw new Error("Valid origin rejected");
 for (const bad of [undefined,"","*","null","http://autointel-qa.example.com",valid+"/",valid+"/checkout",valid+"?x=1",valid+"#x","https://user:pass@autointel-qa.example.com","https://*.example.com"," https://autointel-qa.example.com"]) {
   if (resolveSandboxQaOrigin(bad) !== undefined) throw new Error("Unsafe origin accepted: "+bad);
 }
});
