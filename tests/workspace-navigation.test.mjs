import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

const read = (path) => readFile(new URL(path, import.meta.url), "utf8");

test("workspace navigation keeps primary actions reachable on mobile", async () => {
  const navigation = await read("../src/WorkspaceNavigation.jsx");
  const styles = await read("../src/style.css");

  assert.match(navigation, /className="workspace-nav"/);
  assert.match(navigation, /className="workspace-nav-primary"/);
  assert.match(navigation, /className="workspace-nav-tools-toggle"/);
  assert.match(navigation, /aria-expanded=\{showAll\}/);
  assert.match(navigation, /type="search"/);
  assert.match(styles, /\.workspace-nav-primary\s*\{[^}]*overflow-x:\s*auto/s);
  assert.match(styles, /@media\s*\(max-width:\s*720px\)/);
  assert.match(styles, /\.workspace-nav-groups\s*\{[^}]*grid-template-columns:\s*minmax\(0,\s*1fr\)/s);
  assert.match(styles, /min-height:\s*40px/);
  assert.match(styles, /#workspace-tool-search\s*\{[^}]*min-height:\s*44px/s);
});

test("workspace navigation keeps business workspaces and sensitive tools role-gated", async () => {
  const navigation = await read("../src/WorkspaceNavigation.jsx");
  for (const businessType of ["dealer", "body_shop", "mechanic_shop", "rental_company", "fleet", "towing_company"]) {
    assert.match(navigation, new RegExp("\\b" + businessType + "\\s*:"));
  }
  assert.match(navigation, /if \(\["settings","ai_studio","executive","acquisition_sales","appraisal_pricing"\]\.includes\(id\) && !ownerOrAdmin\)/);
  assert.match(navigation, /if \(\["collections","profit_leaks"\]\.includes\(id\) && !owner\)/);
  assert.match(navigation, /if \(\["finance","accounts"\]\.includes\(id\) && !owner && permissions\?\.financials !== true\)/);
  assert.match(navigation, /if \(role === "admin" && \["finance","accounts","collections","profit_leaks","subscriptions"\]\.includes\(id\)\)/);
  assert.match(navigation, /if \(isPlatformAdmin\) filtered\.push/);
});

test("workspace navigation search is limited to visible, permission-filtered tools", async () => {
  const navigation = await read("../src/WorkspaceNavigation.jsx");
  assert.match(navigation, /const allItems = visibleGroups\.flatMap/);
  assert.match(navigation, /allItems\.filter\(item =>/);
  assert.match(navigation, /\.slice\(0,12\)/);
  assert.match(navigation, /onNavigate\(item\.id\)/);
});


test("main dashboard provides camera and manual VIN scanning and opens vehicle history", async () => {
  const dashboard = await read("../src/WorkspaceDashboard.jsx");
  const app = await read("../src/App.jsx");
  const scanner = await read("../src/MobileVinScanner.jsx");
  assert.match(dashboard, /import MobileVinScanner from "\.\/MobileVinScanner"/);
  assert.match(dashboard, /<MobileVinScanner onScan=\{onVinScan\} \/>/);
  assert.match(app, /onVinScan=\{async scannedVin=>\{await handleInventoryVinScan\(scannedVin\);setSection\("vehicles"\);\}\}/);
  assert.match(scanner, /Open camera scanner/);
  assert.match(scanner, /Enter or scan 17-character VIN/);
  assert.match(scanner, /Find vehicle & history/);
  assert.match(scanner, /BarcodeDetector/);
});
