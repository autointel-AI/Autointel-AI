export const SUPPORTED_LOCALES = Object.freeze({
  en: { label: "English", direction: "ltr" },
  es: { label: "Español", direction: "ltr" },
  ar: { label: "العربية", direction: "rtl" },
  fr: { label: "Français", direction: "ltr" },
  de: { label: "Deutsch", direction: "ltr" },
  pt: { label: "Português", direction: "ltr" },
});

export const DEFAULT_LOCALE = "en";
export const USER_LOCALE_STORAGE_KEY = "autointel.user-locale";

export function normalizeLocale(value) {
  if (typeof value !== "string") return DEFAULT_LOCALE;
  const base = value.trim().toLowerCase().split(/[-_]/)[0];
  return Object.hasOwn(SUPPORTED_LOCALES, base) ? base : DEFAULT_LOCALE;
}

export function getLocaleDirection(locale) {
  return SUPPORTED_LOCALES[normalizeLocale(locale)].direction;
}

export function getInitialLocale({ savedLocale, browserLanguage } = {}) {
  if (savedLocale) return normalizeLocale(savedLocale);
  return normalizeLocale(browserLanguage);
}

export function saveUserLocale(locale, storage = globalThis.localStorage) {
  const normalized = normalizeLocale(locale);
  storage?.setItem(USER_LOCALE_STORAGE_KEY, normalized);
  return normalized;
}

export function readUserLocale(storage = globalThis.localStorage) {
  const saved = storage?.getItem(USER_LOCALE_STORAGE_KEY);
  return saved ? normalizeLocale(saved) : null;
}

export function applyLocaleToDocument(locale, documentObject = globalThis.document) {
  const normalized = normalizeLocale(locale);
  if (documentObject?.documentElement) {
    documentObject.documentElement.lang = normalized;
    documentObject.documentElement.dir = getLocaleDirection(normalized);
  }
  return normalized;
}

export function formatCurrency(amount, currency, locale = DEFAULT_LOCALE) {
  const normalized = normalizeLocale(locale);
  const currencyCode = typeof currency === "string" && /^[A-Z]{3}$/.test(currency)
    ? currency
    : "USD";
  return new Intl.NumberFormat(normalized, {
    style: "currency",
    currency: currencyCode,
  }).format(Number.isFinite(Number(amount)) ? Number(amount) : 0);
}
