import test from "node:test";
import assert from "node:assert/strict";
import {
  applyLocaleToDocument,
  formatCurrency,
  getInitialLocale,
  getLocaleDirection,
  normalizeLocale,
  readUserLocale,
  saveUserLocale,
  USER_LOCALE_STORAGE_KEY,
} from "../src/i18n/locale.mjs";

test("normalizes supported language tags and safely falls back", () => {
  assert.equal(normalizeLocale("es-MX"), "es");
  assert.equal(normalizeLocale("AR"), "ar");
  assert.equal(normalizeLocale("xx-ZZ"), "en");
  assert.equal(normalizeLocale(null), "en");
});

test("uses saved user language before browser language", () => {
  assert.equal(getInitialLocale({ savedLocale: "fr-CA", browserLanguage: "es-MX" }), "fr");
  assert.equal(getInitialLocale({ browserLanguage: "es-MX" }), "es");
});

test("Arabic is right-to-left and other initial languages are left-to-right", () => {
  assert.equal(getLocaleDirection("ar"), "rtl");
  assert.equal(getLocaleDirection("en"), "ltr");
});

test("persists an individual locale using the user preference key", () => {
  const values = new Map();
  const storage = {
    setItem: (key, value) => values.set(key, value),
    getItem: key => values.get(key),
  };
  assert.equal(saveUserLocale("pt-BR", storage), "pt");
  assert.equal(readUserLocale(storage), "pt");
  assert.equal(readUserLocale({ getItem: () => null }), null);
  assert.equal(values.has(USER_LOCALE_STORAGE_KEY), true);
});

test("sets document language and text direction", () => {
  const documentObject = { documentElement: {} };
  applyLocaleToDocument("ar", documentObject);
  assert.equal(documentObject.documentElement.lang, "ar");
  assert.equal(documentObject.documentElement.dir, "rtl");
});

test("formats currency using the selected interface locale and company currency", () => {
  assert.match(formatCurrency(1234.5, "USD", "en"), /1,234\.50/);
  assert.match(formatCurrency(1234.5, "EUR", "de"), /1\.234,50/);
});
