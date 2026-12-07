import React, { useEffect, useState } from "react";
import {
  applyLocaleToDocument,
  getInitialLocale,
  readUserLocale,
  saveUserLocale,
  SUPPORTED_LOCALES,
} from "./i18n/locale.mjs";

export default function LanguageSelector() {
  const [locale, setLocale] = useState(() =>
    getInitialLocale({
      savedLocale: readUserLocale(),
      browserLanguage: typeof navigator !== "undefined" ? navigator.language : "en",
    })
  );

  useEffect(() => {
    applyLocaleToDocument(locale);
  }, [locale]);

  const changeLocale = (nextLocale) => {
    const saved = saveUserLocale(nextLocale);
    setLocale(saved);
    applyLocaleToDocument(saved);
  };

  return (
    <label style={{ display: "flex", alignItems: "center", gap: 7, color: "#d4af37", fontSize: 12 }}>
      <span>Language</span>
      <select
        aria-label="Interface language"
        value={locale}
        onChange={(event) => changeLocale(event.target.value)}
        style={{ background: "#111", color: "#fff", border: "1px solid #65501f", borderRadius: 7, padding: "8px 9px", maxWidth: 145 }}
      >
        {Object.entries(SUPPORTED_LOCALES).map(([code, language]) => (
          <option key={code} value={code}>{language.label}</option>
        ))}
      </select>
    </label>
  );
}
