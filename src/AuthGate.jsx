import React, { useEffect, useState } from "react";
import { supabase } from "./lib/supabase";

// Never send production users to a developer's local machine after email verification.
const getAuthRedirectUrl = () => {
  const { origin, hostname } = window.location;
  return hostname === "localhost" || hostname === "127.0.0.1"
    ? "https://autointel-ai.online"
    : origin;
};

const accountTypes = [
  { value: "dealer", label: "Car dealership" },
  { value: "body_shop", label: "Collision / body shop" },
  { value: "mechanic_shop", label: "Mechanical repair shop" },
  { value: "rental_company", label: "Vehicle rental company" },
  { value: "fleet", label: "Fleet management company" },
  { value: "towing_company", label: "Towing / transportation company" },
  { value: "finance_company", label: "Automotive finance company" },
];

export default function AuthGate({ children }) {
  const [session, setSession] = useState(null);
  const [ready, setReady] = useState(false);
  const [mode, setMode] = useState("login");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [fullName, setFullName] = useState("");
  const [company, setCompany] = useState("");
  const [accountType, setAccountType] = useState("dealer");
  const [message, setMessage] = useState("");
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);
  const [recovery, setRecovery] = useState(false);
  const [newPassword, setNewPassword] = useState("");

  useEffect(() => {
    let mounted = true;
    supabase.auth.getSession()
      .then(({ data, error: sessionError }) => {
        if (!mounted) return;
        if (sessionError) setError(sessionError.message);
        setSession(data?.session ?? null);
        setReady(true);
      })
      .catch((sessionError) => {
        if (!mounted) return;
        setSession(null);
        setError(sessionError?.message || "Unable to initialize secure sign-in. Please refresh the page.");
        setReady(true);
      });
    const { data: listener } = supabase.auth.onAuthStateChange((event, nextSession) => {
      if (!mounted) return;
      setSession(nextSession);
      if (event === "PASSWORD_RECOVERY") {
        setRecovery(true);
        setMode("reset");
      }
    });
    return () => {
      mounted = false;
      listener.subscription.unsubscribe();
    };
  }, []);

  const clearNotices = () => { setError(""); setMessage(""); };

  const submit = async (event) => {
    event.preventDefault();
    clearNotices();
    setBusy(true);
    try {
      if (mode === "signup") {
        const { error: authError } = await supabase.auth.signUp({
          email: email.trim(),
          password,
          options: {
            emailRedirectTo: getAuthRedirectUrl(),
            data: {
              full_name: fullName.trim(),
              company_name: company.trim(),
              requested_account_type: accountType,
            },
          },
        });
        if (authError) throw authError;
        setMessage("Your account request was received. Check your email for the confirmation link before signing in.");
      } else if (mode === "login") {
        const { error: authError } = await supabase.auth.signInWithPassword({
          email: email.trim(),
          password,
        });
        if (authError) throw authError;
      } else if (mode === "forgot") {
        const { error: authError } = await supabase.auth.resetPasswordForEmail(email.trim(), {
          redirectTo: getAuthRedirectUrl(),
        });
        if (authError) throw authError;
        setMessage("If this email belongs to an account, a password-reset link will be sent.");
      } else if (mode === "reset") {
        const { error: authError } = await supabase.auth.updateUser({ password: newPassword });
        if (authError) throw authError;
        setRecovery(false);
        setNewPassword("");
        setMessage("Password updated. You can now continue to AutoIntel.");
      }
    } catch (err) {
      setError(err?.message || "Something went wrong. Please try again.");
    } finally {
      setBusy(false);
    }
  };

  const resendConfirmation = async () => {
    clearNotices();
    if (!email.trim()) {
      setError("Enter your email address first.");
      return;
    }
    setBusy(true);
    const { error: resendError } = await supabase.auth.resend({
      type: "signup",
      email: email.trim(),
      options: { emailRedirectTo: getAuthRedirectUrl() },
    });
    setBusy(false);
    if (resendError) setError(resendError.message);
    else setMessage("If confirmation is still required, a new link has been requested.");
  };

  const signOut = async () => {
    await supabase.auth.signOut();
    setSession(null);
    setMode("login");
  };

  if (!ready) return <div style={styles.loading}>Loading AutoIntel securely…</div>;
  if (session && !recovery) {
    return <>{children}<button onClick={signOut} style={styles.signOut}>Sign out</button></>;
  }

  const heading = mode === "signup" ? "Create your account" : mode === "forgot" ? "Reset your password" : mode === "reset" ? "Choose a new password" : "Welcome back";
  const submitLabel = mode === "signup" ? "Create account" : mode === "forgot" ? "Send reset link" : mode === "reset" ? "Update password" : "Sign in";

  return (
    <main style={styles.page}>
      <section style={styles.panel}>
        <div style={styles.logo}><div style={{display:"flex",alignItems:"center",justifyContent:"center",gap:8,maxWidth:"100%",flexWrap:"wrap"}}><img src="/ato365-logo.svg" alt="" style={{width:156,height:156,objectFit:"contain",display:"block",flexShrink:0}}/><div style={{textAlign:"center",minWidth:0}}><div style={{color:"#d4af37",fontSize:22,fontWeight:800,letterSpacing:1,lineHeight:1.2}}>ATO365 TECHNOLOGIES</div><div style={{color:"#c4c8cf",fontSize:11,letterSpacing:0.6,marginTop:5}}>One Platform. Every Day.</div></div></div></div>
        <p style={styles.eyebrow}>AUTOMOTIVE BUSINESS PLATFORM</p>
        <h1 style={styles.heading}>{heading}</h1>
        <p style={styles.subheading}>Secure access for dealerships, rental companies, mechanical and body shops, towing, and fleet businesses.</p>
        <form onSubmit={submit} style={styles.form}>
          {mode === "signup" && <>
            <label style={styles.label}>Your name</label>
            <input style={styles.input} value={fullName} onChange={e => setFullName(e.target.value)} autoComplete="name" required placeholder="Full name" />
            <label style={styles.label}>Company name</label>
            <input style={styles.input} value={company} onChange={e => setCompany(e.target.value)} required placeholder="Business name" />
            <label style={styles.label}>Business type</label>
            <select style={styles.input} value={accountType} onChange={e => setAccountType(e.target.value)}>
              {accountTypes.map(item => <option key={item.value} value={item.value}>{item.label}</option>)}
            </select>
          </>}
          {mode !== "reset" && <>
            <label style={styles.label}>Email address</label>
            <input style={styles.input} type="email" value={email} onChange={e => setEmail(e.target.value)} autoComplete="email" required placeholder="you@company.com" />
          </>}
          {(mode === "login" || mode === "signup") && <>
            <label style={styles.label}>Password</label>
            <input style={styles.input} type="password" value={password} onChange={e => setPassword(e.target.value)} autoComplete={mode === "signup" ? "new-password" : "current-password"} minLength={8} required placeholder="At least 8 characters" />
          </>}
          {mode === "reset" && <>
            <label style={styles.label}>New password</label>
            <input style={styles.input} type="password" value={newPassword} onChange={e => setNewPassword(e.target.value)} autoComplete="new-password" minLength={8} required placeholder="At least 8 characters" />
          </>}
          {error && <div role="alert" style={styles.error}>{error}</div>}
          {message && <div role="status" style={styles.message}>{message}</div>}
          <button disabled={busy} type="submit" style={{...styles.submit, opacity: busy ? .65 : 1}}>{busy ? "Please wait…" : submitLabel}</button>
        </form>
        {mode === "login" && <div style={styles.links}><button style={styles.link} onClick={() => { clearNotices(); setMode("forgot"); }}>Forgot password?</button><button style={styles.link} onClick={() => { clearNotices(); setMode("signup"); }}>Create an account</button></div>}
        {mode === "signup" && <div style={styles.links}><button style={styles.link} onClick={resendConfirmation} disabled={busy}>Resend confirmation email</button><button style={styles.link} onClick={() => { clearNotices(); setMode("login"); }}>Already have an account? Sign in</button></div>}
        {(mode === "forgot" || mode === "reset") && <div style={styles.links}><button style={styles.link} onClick={() => { clearNotices(); setMode("login"); setRecovery(false); }}>Back to sign in</button></div>}
        <p style={styles.footnote}>Your account is protected by Supabase authentication. Company permissions are assigned separately and are never trusted from signup form selections.</p>
      </section>
    </main>
  );
}

const styles = {
  page: { minHeight: "100vh", display: "grid", placeItems: "center", padding: 24, background: "radial-gradient(ellipse at top, #2a210d 0%, #080808 58%)", color: "#f5f5f5", fontFamily: "Arial,sans-serif" },
  panel: { width: "min(100%, 460px)", padding: "38px 34px", border: "1px solid #5a4820", borderRadius: 18, background: "rgba(12,12,12,.96)", boxShadow: "0 24px 80px rgba(0,0,0,.55)" },
  logo: { color: "#d4af37", fontSize: 27, fontWeight: 900, letterSpacing: 3, textAlign: "center" },
  logoSpan: {},
  eyebrow: { color: "#b79a4b", textAlign: "center", fontSize: 10, letterSpacing: 2.5, margin: "10px 0 24px" },
  heading: { fontSize: 27, textAlign: "center", margin: "0 0 8px" },
  subheading: { color: "#aaa", fontSize: 13, lineHeight: 1.5, textAlign: "center", margin: "0 0 26px" },
  form: { display: "grid", gap: 10 },
  label: { color: "#d8c58d", fontSize: 12, fontWeight: 700, marginTop: 5 },
  input: { width: "100%", padding: "13px 14px", borderRadius: 8, border: "1px solid #514321", background: "#171717", color: "#fff", outlineColor: "#d4af37" },
  submit: { marginTop: 12, border: 0, borderRadius: 8, padding: 14, background: "linear-gradient(135deg,#e4c45d,#a98222)", color: "#100e08", fontWeight: 900, cursor: "pointer" },
  links: { display: "flex", flexWrap: "wrap", justifyContent: "space-between", gap: 12, marginTop: 18 },
  link: { border: 0, background: "transparent", color: "#d8bd68", cursor: "pointer", padding: 0, fontSize: 12 },
  error: { background: "#351b1b", border: "1px solid #7c3a3a", color: "#ffbaba", padding: 11, borderRadius: 7, fontSize: 12, lineHeight: 1.4 },
  message: { background: "#172719", border: "1px solid #355d3b", color: "#c4f0c9", padding: 11, borderRadius: 7, fontSize: 12, lineHeight: 1.4 },
  footnote: { color: "#777", fontSize: 10, lineHeight: 1.5, textAlign: "center", margin: "24px 0 0" },
  loading: { minHeight: "100vh", display: "grid", placeItems: "center", background: "#080808", color: "#d4af37", fontFamily: "Arial,sans-serif" },
  signOut: { position: "fixed", top: 16, right: 18, zIndex: 1000, border: "1px solid #806a2e", borderRadius: 7, background: "#111", color: "#d4af37", padding: "9px 13px", cursor: "pointer" },
};
