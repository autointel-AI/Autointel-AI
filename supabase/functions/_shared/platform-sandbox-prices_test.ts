const nodeTest = typeof Deno === "undefined" ? (await import("node:test")).test : undefined;
function test(name: string, fn: () => void): void {
  if (typeof Deno !== "undefined") Deno.test(name, fn);
  else if (nodeTest) nodeTest(name, fn);
  else throw new Error("No test runner available");
}
import { resolveSandboxPlanPrice } from "./platform-sandbox-prices.ts";

test("all six sandbox plan prices resolve", () => {
  const cases = [
    ["starter","monthly",14900,"month"], ["starter","annual",151980,"year"],
    ["professional","monthly",29900,"month"], ["professional","annual",305000,"year"],
    ["business","monthly",59900,"month"], ["business","annual",611000,"year"],
  ] as const;
  const ids = new Set<string>();
  for (const [plan,interval,cents,stripeInterval] of cases) {
    const result = resolveSandboxPlanPrice("test",plan,interval,cents);
    if (!result || result.cents !== cents || result.currency !== "usd" || result.interval !== stripeInterval || !result.priceId.startsWith("price_")) throw new Error("Invalid mapping: "+plan+"/"+interval);
    ids.add(result.priceId);
  }
  if (ids.size !== 6) throw new Error("Duplicate price ID");
});

test("invalid or unsafe checkout inputs fail closed", () => {
  const cases = [
    ["live","starter","monthly",14900], [undefined,"starter","monthly",14900],
    ["test","enterprise","monthly",0], ["test","starter","monthly",1],
    ["test","__proto__","monthly",14900], ["test","constructor","monthly",14900],
    ["test","starter","weekly",14900], ["test","starter","monthly","14900"],
    ["test",null,"monthly",14900], ["test","starter","monthly",NaN],
  ];
  for (const [mode,plan,interval,cents] of cases) {
    if (resolveSandboxPlanPrice(mode,plan,interval,cents) !== null) throw new Error("Unsafe input accepted");
  }
});
