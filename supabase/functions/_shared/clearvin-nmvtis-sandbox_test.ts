import { fetchNmvtisSandbox } from "./clearvin-nmvtis-sandbox.ts";
const vin = "55SWF4JB3GU099875";
function check(value: unknown) { if (!value) throw new Error("Assertion failed"); }
async function rejects(fn: () => Promise<unknown>, message: string) {
  try { await fn(); } catch (error) { check(error instanceof Error && error.message === message); return; }
  throw new Error("Expected rejection");
}
Deno.test("approved VIN normalized and bearer sent only to fixed provider", async () => {
  const mock: typeof fetch = async (input, init) => {
    const url = new URL(String(input));
    check(url.origin === "https://www.clearvin.com");
    check(url.pathname === "/rest/vendor/report");
    check(url.searchParams.get("vin") === vin);
    check(new Headers(init?.headers).get("Authorization") === "Bearer fake-test-token");
    check(init?.redirect === "error");
    return Response.json({status:"ok",result:{report:{brandsRecordCount:0}}});
  };
  const result = await fetchNmvtisSandbox(" "+vin.toLowerCase()+" ", "fake-test-token", mock);
  check(result.mode === "sandbox" && result.vin === vin && result.report.brandsRecordCount === 0);
});
Deno.test("unapproved VIN and missing token never call provider", async () => {
  const mock: typeof fetch = async () => { throw new Error("Unexpected network"); };
  await rejects(() => fetchNmvtisSandbox("INVALID", "fake", mock), "VIN not approved for sandbox testing");
  await rejects(() => fetchNmvtisSandbox(vin, " ", mock), "Sandbox credentials unavailable");
});
Deno.test("HTTP and provider errors fail closed", async () => {
  await rejects(() => fetchNmvtisSandbox(vin, "fake", async () => new Response("private", {status:403})), "Sandbox provider request failed");
  await rejects(() => fetchNmvtisSandbox(vin, "fake", async () => Response.json({status:"error",message:"private"})), "Sandbox report unavailable");
  await rejects(() => fetchNmvtisSandbox(vin, "fake", async () => Response.json({status:"ok",result:{}})), "Sandbox report unavailable");
});
