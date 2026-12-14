const nodeTest = typeof Deno === "undefined" ? (await import("node:test")).test : undefined;
function test(name: string, fn: () => void): void {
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
