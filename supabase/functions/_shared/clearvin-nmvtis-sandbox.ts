// Sandbox-only transport. Never expose the token or raw provider errors to clients.
// Not a public endpoint: caller must enforce tenant authorization and licensing.
const TEST_VINS = new Set(["55SWF4JB3GU099875","1GC1KWEY3JF116856","2C4RDGCG7CR359109","JTEES41AX82061852","YV4902DZ5C2251209"]);
export async function fetchNmvtisSandbox(vin: string, testToken: string, fetcher: typeof fetch = fetch) {
  const normalized = vin.trim().toUpperCase();
  if (!TEST_VINS.has(normalized)) throw new Error("VIN not approved for sandbox testing");
  if (!testToken.trim()) throw new Error("Sandbox credentials unavailable");
  const url = new URL("https://www.clearvin.com/rest/vendor/report");
  url.searchParams.set("vin", normalized);
  const response = await fetcher(url, { headers: { Authorization: "Bearer " + testToken, Accept: "application/json" }, redirect: "error", signal: AbortSignal.timeout(15000) });
  if (!response.ok) throw new Error("Sandbox provider request failed");
  const body = await response.json();
  if (body?.status !== "ok" || !body?.result?.report || typeof body.result.report !== "object") throw new Error("Sandbox report unavailable");
  return { provider: "clearvin", mode: "sandbox", vin: normalized, report: body.result.report };
}
