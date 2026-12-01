
import React, { useState } from "react";
import {
  CarFront,
  ScanLine,
  Wrench,
  Calculator,
  ShieldCheck,
  Search,
  Activity,
  Sparkles,
  ArrowUpRight,
  Menu,
  X,
  ChevronRight,
  History,
  FileText
} from "lucide-react";

const tools = [
  {
    name: "VIN Scanner",
    description: "Decode vehicle information using a VIN",
    icon: ScanLine,
    color: "gold"
  },
  {
    name: "AI Diagnostics",
    description: "Identify vehicle problems and possible causes",
    icon: Activity,
    color: "blue"
  },
  {
    name: "Repair Estimator",
    description: "Estimate repair costs and labor",
    icon: Calculator,
    color: "green"
  },
  {
    name: "Damage Analyzer",
    description: "Analyze accident and vehicle damage",
    icon: Wrench,
    color: "orange"
  },
  {
    name: "Vehicle History",
    description: "Review vehicle history information",
    icon: History,
    color: "purple"
  },
  {
    name: "Dealer Assistant",
    description: "Automotive tools for dealerships",
    icon: ShieldCheck,
    color: "gold"
  }
];

export default function App() {
  const [vin, setVin] = useState("");
  const [recalls, setRecalls] = useState([]);
const [recallLoading, setRecallLoading] = useState(false);
const [recallError, setRecallError] = useState("");
  const [activeTool, setActiveTool] = useState("");
  const [menuOpen, setMenuOpen] = useState(false);
const [vinResult, setVinResult] = useState(null);
const [vinLoading, setVinLoading] = useState(false);
const [vinError, setVinError] = useState("");

const decodeVIN = async () => {
  if (vin.length !== 17) {
    setVinError("Please enter a valid 17-character VIN.");
const checkRecalls = async () => {
  if (!vinResult?.ModelYear || !vinResult?.Make || !vinResult?.Model) {
    setRecallError("Decode a VIN first.");
    return;
  }

  setRecallLoading(true);
  setRecallError("");
  setRecalls([]);

  try {
    const year = encodeURIComponent(vinResult.ModelYear);
    const make = encodeURIComponent(vinResult.Make);
    const model = encodeURIComponent(vinResult.Model);

    const response = await fetch(
      `https://api.nhtsa.gov/recalls/recallsByVehicle?make=${make}&model=${model}&modelYear=${year}`
    );

    if (!response.ok) throw new Error("Recall lookup failed.");

    const data = await response.json();
    setRecalls(data.results || []);
  } catch (error) {
    setRecallError(error.message || "Unable to check recalls.");
  } finally {
    setRecallLoading(false);
  }
};

    return;
  }

  setVinLoading(true);
  setVinError("");
  setVinResult(null);

  try {
    const response = await fetch(
      `https://vpic.nhtsa.dot.gov/api/vehicles/DecodeVinValues/${encodeURIComponent(vin)}?format=json`
    );

    if (!response.ok) throw new Error("VIN lookup failed.");

    const data = await response.json();
    const vehicle = data.Results?.[0];

    if (!vehicle || !vehicle.Make) {
      throw new Error("No vehicle information found.");
    }

    setVinResult(vehicle);
  } catch (error) {
    setVinError(error.message || "Unable to decode VIN.");
  } finally {
    setVinLoading(false);
  }
};
  const checkRecalls = async () => {
  if (!vinResult?.ModelYear || !vinResult?.Make || !vinResult?.Model) {
    setRecallError("Decode a VIN first.");
    return;
  }

  setRecallLoading(true);
  setRecallError("");
  setRecalls([]);

  try {
    const year = encodeURIComponent(vinResult.ModelYear);
    const make = encodeURIComponent(vinResult.Make);
    const model = encodeURIComponent(vinResult.Model);

const checkRecalls = async () => {
  if (!vinResult?.ModelYear || !vinResult?.Make || !vinResult?.Model) {
    setRecallError("Decode a VIN first.");
    return;
  }

  setRecallLoading(true);
  setRecallError("");
  setRecalls([]);

  try {
    const year = encodeURIComponent(vinResult.ModelYear);
    const make = encodeURIComponent(vinResult.Make);
    const model = encodeURIComponent(vinResult.Model);

    const response = await fetch(
      `https://api.nhtsa.gov/recalls/recallsByVehicle?make=${make}&model=${model}&modelYear=${year}`
    );

    if (!response.ok) throw new Error("Recall lookup failed.");

    const data = await response.json();
    setRecalls(data.results || []);
  } catch (error) {
    setRecallError(error.message || "Unable to check recalls.");
  } finally {
    setRecallLoading(false);
  }
};
};
  return (
    <div className="app">
      <style>{`
        * { box-sizing: border-box; }
        body { margin: 0; background: #080808; }
        .app {
          min-height: 100vh;
          background: #080808;
          color: #f5f5f5;
          font-family: Arial, sans-serif;
        }
        .topbar {
          height: 76px;
          display: flex;
          align-items: center;
          justify-content: space-between;
          padding: 0 6%;
          border-bottom: 1px solid #292318;
          background: #0c0c0c;
        }
        .brand {
          display: flex;
          align-items: center;
          gap: 12px;
          color: #d4af37;
          font-size: 21px;
          font-weight: 800;
          letter-spacing: 1.5px;
        }
        .brand-icon {
          width: 38px;
          height: 38px;
          display: grid;
          place-items: center;
          border: 1px solid #a9892b;
          border-radius: 10px;
        }
        .top-actions { display: flex; align-items: center; gap: 18px; }
        .status {
          color: #a6a6a6;
          font-size: 12px;
        }
        .status span { color: #48c78e; }
        .menu-button {
          display: none;
          color: #d4af37;
          background: none;
          border: 0;
        }
        .layout {
          max-width: 1250px;
          margin: auto;
          padding: 48px 24px 70px;
        }
        .welcome { margin-bottom: 34px; }
        .eyebrow {
          color: #d4af37;
          font-size: 11px;
          font-weight: bold;
          letter-spacing: 3px;
          text-transform: uppercase;
        }
        h1 {
          font-size: clamp(30px, 5vw, 43px);
          margin: 12px 0;
          color: #fff;
        }
        h1 span { color: #d4af37; }
        .subtitle { color: #999; line-height: 1.6; }
        .search-panel {
          border: 1px solid #51421d;
          background: linear-gradient(120deg, #17140c, #101010 65%);
          border-radius: 16px;
          padding: 24px;
          margin: 30px 0 42px;
        }
        .search-heading {
          display: flex;
          align-items: center;
          gap: 10px;
          color: #e4c65c;
          font-weight: bold;
          margin-bottom: 17px;
        }
        .search-row { display: flex; gap: 12px; }
        .search-row input {
          min-width: 0;
          flex: 1;
          padding: 15px;
          color: white;
          background: #090909;
          border: 1px solid #39332a;
          border-radius: 9px;
          outline: none;
          font-size: 14px;
        }
        .search-row input:focus { border-color: #d4af37; }
        .gold-button {
          background: #d4af37;
          color: #080808;
          border: 0;
          border-radius: 9px;
          padding: 0 22px;
          font-weight: bold;
          cursor: pointer;
        }
        .section-heading {
          display: flex;
          align-items: center;
          justify-content: space-between;
          margin-bottom: 20px;
        }
        .section-heading h2 { font-size: 20px; margin: 0; }
        .section-heading p { color: #888; font-size: 13px; }
        .tool-grid {
          display: grid;
          grid-template-columns: repeat(3, minmax(0, 1fr));
          gap: 16px;
        }
        .tool-card {
          text-align: left;
          min-height: 160px;
          padding: 22px;
          background: #111;
          border: 1px solid #292929;
          border-radius: 14px;
          color: white;
          cursor: pointer;
          transition: .2s;
        }
        .tool-card:hover {
          border-color: #b99732;
          transform: translateY(-3px);
          background: #17150f;
        }
        .tool-icon {
          width: 42px;
          height: 42px;
          display: grid;
          place-items: center;
          border-radius: 10px;
          background: #28210e;
          color: #d4af37;
          margin-bottom: 17px;
        }
        .tool-card h3 { margin: 0 0 8px; font-size: 16px; }
        .tool-card p {
          color: #929292;
          font-size: 12px;
          line-height: 1.5;
          margin: 0;
        }
        .tool-footer {
          display: flex;
          justify-content: space-between;
          align-items: center;
          margin-top: 15px;
          color: #d4af37;
          font-size: 12px;
        }
        .bottom-note {
          margin-top: 38px;
          padding: 22px;
          border: 1px solid #292929;
          border-radius: 14px;
          display: flex;
          align-items: center;
          gap: 16px;
          background: #101010;
        }
        .bottom-note svg { color: #d4af37; flex-shrink: 0; }
        .bottom-note strong { display: block; margin-bottom: 5px; }
        .bottom-note p { color: #888; font-size: 12px; margin: 0; line-height: 1.5; }
        .notice {
          color: #d4af37;
          font-size: 13px;
          margin-top: 14px;
        }
        .footer {
          text-align: center;
          padding: 24px;
          border-top: 1px solid #222;
          color: #666;
          font-size: 11px;
        }
        @media (max-width: 750px) {
          .topbar { padding: 0 18px; }
          .status { display: none; }
          .menu-button { display: block; }
          .layout { padding: 34px 17px 50px; }
          .tool-grid { grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 11px; }
          .tool-card { padding: 16px; min-height: 165px; }
          .search-panel { padding: 17px; }
          .search-row { flex-direction: column; }
          .gold-button { padding: 15px; }
        }
        @media (max-width: 390px) {
          .tool-grid { grid-template-columns: 1fr; }
        }
      `}</style>

      <header className="topbar">
        <div className="brand">
          <div className="brand-icon"><CarFront size={23} /></div>
          AUT0INTEL AI
        </div>
        <div className="top-actions">
          <div className="status"><span>●</span> PLATFORM PREVIEW</div>
          <button className="menu-button" onClick={() => setMenuOpen(!menuOpen)}>
            {menuOpen ? <X /> : <Menu />}
          </button>
        </div>
      </header>

      <main className="layout">
        <section className="welcome">
          <div className="eyebrow">Automotive Intelligence Platform</div>
          <h1>Welcome to <span>AutoIntel AI</span></h1>
          <p className="subtitle">
            Smarter automotive decisions start here.
            Your intelligent automotive workspace.
          </p>
        </section>

        <section className="search-panel">
          <div className="search-heading">
            <Search size={20} /> Vehicle VIN Lookup
          </div>
          <div className="search-row">
            <input
              value={vin}
              onChange={(e) => setVin(e.target.value.toUpperCase())}
              placeholder="Enter 17-character VIN number"
              maxLength={17}
            />
            <button
  className="gold-button"
  onClick={decodeVIN}
  disabled={vinLoading}
>
  {vinLoading ? "Decoding..." : "Search VIN"}
</button>
          </div>
          {vinError && (
  <div className="notice">{vinError}</div>
)}


{vinResult && (
  <div className="search-panel">
    <h2 style={{ color: "#d4af37" }}>Vehicle Information</h2>

    <p>Year: {vinResult.ModelYear || "Not available"}</p>
    <p>Make: {vinResult.Make || "Not available"}</p>
    <p>Model: {vinResult.Model || "Not available"}</p>
    <p>Trim: {vinResult.Trim || "Not available"}</p>
    <p>Engine: {vinResult.EngineModel || "Not available"}</p>
    <p>Body Style: {vinResult.BodyClass || "Not available"}</p>
    <p>Manufacturer: {vinResult.Manufacturer || "Not available"}</p>

    <button
      className="gold-button"
      onClick={checkRecalls}
      disabled={recallLoading}
      style={{ padding: "14px", marginTop: "20px" }}
    >
      {recallLoading ? "Checking..." : "Check Safety Recalls"}
    </button>

    {recallError && (
      <p className="notice">{recallError}</p>
    )}

    {recalls.length > 0 && (
      <div>
        <h3 style={{ color: "#d4af37" }}>
          Safety Recalls ({recalls.length})
        </h3>

        {recalls.map((recall, index) => (
          <div key={index} style={{
            padding: "15px",
            marginTop: "12px",
            background: "#111",
            border: "1px solid #51421d",
            borderRadius: "10px"
          }}>
            <strong>{recall.Component}</strong>
            <p>{recall.Summary}</p>
            <p>{recall.Consequence}</p>
            <p>{recall.Remedy}</p>
            <small>
              Recall number: {recall.NHTSACampaignNumber}
            </small>
          </div>
        ))}
      </div>
    )}

    {recalls.length === 0 && !recallLoading && !recallError && (
      <p style={{ color: "#aaa" }}>
        Tap Check Safety Recalls to search available recalls.
      </p>
    )}
  </div>
)}


<button
  className="gold-button"
  onClick={checkRecalls}
  disabled={recallLoading}
  style={{ marginTop: "20px", padding: "14px" }}
>
  {recallLoading ? "Checking Recalls..." : "Check Safety Recalls"}
</button>

{recallError && (
  <p className="notice">{recallError}</p>
)}

{recalls.length > 0 && (
  <div style={{ marginTop: "20px" }}>
    <h3 style={{ color: "#d4af37" }}>
      Safety Recall Results ({recalls.length})
    </h3>

    {recalls.map((recall, index) => (
      <div
        key={index}
        style={{
          padding: "15px",
          marginTop: "12px",
          background: "#111",
          border: "1px solid #51421d",
          borderRadius: "10px"
        }}
      >
        <strong>{recall.Component || "Vehicle Component"}</strong>
        <p>{recall.Summary || "No summary available."}</p>
        <p>{recall.Consequence || ""}</p>
        <p>{recall.Remedy || ""}</p>
        <small style={{ color: "#d4af37" }}>
          Recall number: {recall.NHTSACampaignNumber || "Unavailable"}
        </small>
      </div>
    ))}
  </div>
)}

{recalls.length === 0 && !recallLoading && !recallError && (
  <p style={{ color: "#aaa" }}>
    Run the recall check to see available results.
  </p>
)}
)}
        </section>

        <section>
          <div className="section-heading">
            <div>
              <h2>AI Automotive Tools</h2>
              <p>Explore your automotive workspace</p>
            </div>
          </div>

          <div className="tool-grid">
            {tools.map((tool) => {
              const Icon = tool.icon;
              return (
                <button
                  className="tool-card"
                  key={tool.name}
                  onClick={() => setActiveTool(tool.name)}
                >
                  <div className="tool-icon"><Icon size={22} /></div>
                  <h3>{tool.name}</h3>
                  <p>{tool.description}</p>
                  <div className="tool-footer">
                    Explore tool <ArrowUpRight size={16} />
                  </div>
                </button>
              );
            })}
          </div>
        </section>

        <section className="bottom-note">
          <Sparkles size={28} />
          <div>
            <strong>Built for the automotive industry</strong>
            <p>
              One intelligent platform for vehicle information,
              diagnostics, repair estimates and dealership workflows.
            </p>
          </div>
        </section>
      </main>

      <footer className="footer">
        AUT0INTEL AI © 2026 · AUTOMOTIVE INTELLIGENCE
      </footer>
    </div>
  );
}
