import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

const source = await readFile(new URL("../src/ProviderAccessPanels.jsx", import.meta.url), "utf8");

test("RepairLink connection status uses the secure supplier provider endpoint", () => {
  assert.ok(source.includes('supabase.functions.invoke("supplier-provider-connections"'));
  assert.ok(source.includes('body:{action:"list",organization_id:org.id}'));
  assert.ok(source.includes('body:{action:"request",organization_id:org.id,provider_key:provider,connection_label:"Primary supplier account"}'));
});

test("RepairLink requests do not submit or collect provider credentials", () => {
  assert.ok(source.includes('const supplierProvider=["repairlink","partstech","nexpart"].includes(provider)'));
  assert.ok(source.includes("if(supplierProvider){"));
  assert.ok(source.includes("AutoIntel does not collect RepairLink passwords."));
  assert.ok(!/type=["']password["']/i.test(source), "the UI must not render a provider password field");
  assert.ok(!/(?:api[_ -]?key|access[_ -]?token|refresh[_ -]?token)\s*:/i.test(source),
    "the UI must not send provider credential properties");
});
