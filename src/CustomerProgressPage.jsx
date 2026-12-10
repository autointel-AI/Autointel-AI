import React, { useEffect, useState } from "react";
import { supabase } from "./lib/supabase";

const gold = "#d4af37";
export default function CustomerProgressPage() {
  const [data, setData] = useState(null);
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(true);
  useEffect(() => {
    let active = true;
    const token = new URLSearchParams(window.location.search).get("token") || "";
    if (!token) { setError("This progress link is invalid or expired."); setLoading(false); return () => { active = false; }; }
    supabase.functions.invoke("customer-progress-share", { body: { action: "view", token } })
      .then(({ data: result, error: invokeError }) => {
        if (!active) return;
        if (invokeError || result?.error) setError(result?.error || "Progress is temporarily unavailable.");
        else setData(result);
      })
      .catch(() => { if (active) setError("Progress is temporarily unavailable."); })
      .finally(() => { if (active) setLoading(false); });
    return () => { active = false; };
  }, []);
  const date = value => value ? new Date(value).toLocaleString() : "Not updated yet";
  return <main style={{ minHeight: "100vh", background: "radial-gradient(ellipse at top,#211b0d,#080808 60%)", color: "#fff", fontFamily: "Arial,sans-serif", padding: "28px 16px" }}>
    <section style={{ maxWidth: 760, margin: "0 auto" }}>
      <div style={{ color: gold, fontWeight: 900, letterSpacing: 2, fontSize: 20 }}>AUTOINTEL AI</div>
      {loading ? <p style={{ color: "#aaa", marginTop: 30 }}>Loading your vehicle progress…</p> : error ? <div style={{ marginTop: 24, padding: 22, background: "#151515", border: "1px solid #57451d", borderRadius: 12 }}><h1 style={{ color: gold, fontSize: 22 }}>Progress unavailable</h1><p style={{ color: "#bbb" }}>{error}</p><p style={{ color: "#888", fontSize: 12 }}>For your privacy, invalid, expired and revoked links show the same message.</p></div> : data && <>
        <p style={{ color: "#aaa", marginTop: 24 }}>{data.companyName}</p>
        <h1 style={{ color: gold, fontSize: 26 }}>Your vehicle progress</h1>
        <section style={{ padding: 18, background: "#151515", border: "1px solid #57451d", borderRadius: 12 }}>
          <div style={{ color: "#aaa", fontSize: 12 }}>REPAIR ORDER</div><strong style={{ fontSize: 19 }}>{data.repairOrder.number || "In service"}</strong>
          {data.repairOrder.vehicle && <p style={{ color: "#ddd" }}>{[data.repairOrder.vehicle.year, data.repairOrder.vehicle.make, data.repairOrder.vehicle.model].filter(Boolean).join(" ")}</p>}
          <p style={{ color: gold, textTransform: "capitalize" }}>{String(data.repairOrder.status).replaceAll("_", " ")}</p>
          <p style={{ color: "#888", fontSize: 12 }}>Last customer update: {date(data.lastUpdatedAt)}</p>
        </section>
        <section style={{ marginTop: 16, padding: 18, background: "#151515", border: "1px solid #57451d", borderRadius: 12 }}>
          <h2 style={{ color: gold, fontSize: 17, marginTop: 0 }}>Updates from the shop</h2>
          {data.updates.length ? data.updates.map((item, index) => <article key={index} style={{ borderTop: "1px solid #403316", padding: "12px 0" }}><strong style={{ textTransform: "capitalize" }}>{item.stage.replaceAll("_", " ")}</strong><p style={{ color: "#ddd", lineHeight: 1.6 }}>{item.message}</p><time style={{ color: "#888", fontSize: 12 }}>{date(item.createdAt)}</time></article>) : <p style={{ color: "#888" }}>The shop has not published an update yet.</p>}
        </section>
        <p style={{ color: "#777", fontSize: 11, marginTop: 16 }}>This page shows only updates the business has explicitly published for this repair order. It does not share live driver or vehicle GPS location.</p>
      </>}
    </section>
  </main>;
}
