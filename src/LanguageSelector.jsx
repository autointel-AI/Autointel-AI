import React, { useEffect, useState } from "react";
import { supabase } from "./lib/supabase";
import {
  applyLocaleToDocument,
  getInitialLocale,
  normalizeLocale,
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
  const [syncState, setSyncState] = useState("loading");

  const notifyLocaleChange = (nextLocale) => {
    if (typeof window !== "undefined" && typeof window.dispatchEvent === "function") {
      window.dispatchEvent(new CustomEvent("autointel-locale-change", { detail: nextLocale }));
    }
  };

  useEffect(() => {
    let active = true;
    applyLocaleToDocument(locale);

    const loadPreference = async () => {
      try {
        const { data: { user }, error: authError } = await supabase.auth.getUser();
        if (authError) throw authError;
        if (!user) {
          if (active) setSyncState("local");
          return;
        }

        const { data, error } = await supabase
          .from("user_preferences")
          .select("preferred_locale")
          .eq("user_id", user.id)
          .maybeSingle();
        if (error) throw error;

        if (data?.preferred_locale) {
          const saved = normalizeLocale(data.preferred_locale);
          saveUserLocale(saved);
          if (active) {
            setLocale(saved);
            applyLocaleToDocument(saved);
            notifyLocaleChange(saved);
          }
        } else {
          const initial = locale;
          const { error: saveError } = await supabase
            .from("user_preferences")
            .upsert(
              { user_id: user.id, preferred_locale: initial, updated_at: new Date().toISOString() },
              { onConflict: "user_id" }
            );
          if (saveError) throw saveError;
          notifyLocaleChange(initial);
        }
        if (active) setSyncState("synced");
      } catch {
        if (active) setSyncState("local");
      }
    };

    loadPreference();
    return () => { active = false; };
  }, []);

  const changeLocale = async (nextLocale) => {
    const saved = saveUserLocale(nextLocale);
    setLocale(saved);
    applyLocaleToDocument(saved);
    notifyLocaleChange(saved);
    setSyncState("saving");

    try {
      const { data: { user }, error: authError } = await supabase.auth.getUser();
      if (authError) throw authError;
      if (!user) throw new Error("No signed-in user");
      const { error } = await supabase
        .from("user_preferences")
        .upsert(
          { user_id: user.id, preferred_locale: saved, updated_at: new Date().toISOString() },
          { onConflict: "user_id" }
        );
      if (error) throw error;
      setSyncState("synced");
    } catch {
      setSyncState("local");
    }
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
      <span role="status" aria-live="polite" style={{ color: "#999", fontSize: 10 }}>
        {syncState === "synced" ? "Synced" : syncState === "saving" ? "Saving…" : syncState === "loading" ? "Loading…" : "Device only"}
      </span>
    </label>
  );
}
