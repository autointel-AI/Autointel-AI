import test from "node:test";
import assert from "node:assert/strict";
import { translateNavigation } from "../src/i18n/navigation.mjs";

test("translates primary workspace navigation labels", () => {
  assert.equal(translateNavigation("es", "Dashboard"), "Panel");
  assert.equal(translateNavigation("ar", "Vehicle Inventory"), "مخزون المركبات");
  assert.equal(translateNavigation("fr", "Repair Orders"), "Ordres de réparation");
  assert.equal(translateNavigation("de", "Settings"), "Einstellungen");
  assert.equal(translateNavigation("pt", "Employees"), "Funcionários");
});

test("keeps English labels for English and unknown labels", () => {
  assert.equal(translateNavigation("en", "Dashboard"), "Dashboard");
  assert.equal(translateNavigation("xx", "Dashboard"), "Dashboard");
  assert.equal(translateNavigation("es", "Unknown label"), "Unknown label");
});
