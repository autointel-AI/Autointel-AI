
import React, { useState } from "react";

const features = [
  {
    icon: "🔎",
    title: "VIN Scanner",
    description: "Decode vehicle identification numbers.",
    detail: "Enter a 17-character VIN to retrieve vehicle specifications and available safety recall information.",
  },
  {
    icon: "🧠",
    title: "AI Diagnostics",
    description: "Understand vehicle problems.",
    detail: "AI diagnostic assistance will help interpret trouble codes, symptoms, and possible repair causes.",
  },
  {
    icon: "📋",
    title: "Repair Estimator",
    description: "Prepare repair estimates.",
    detail: "A future estimating workspace for labor, parts, paint, and repair operations.",
  },
  {
    icon: "🚘",
    title: "Damage Analyzer",
    description: "Analyze vehicle damage.",
    detail: "A future damage assessment workspace for vehicle photos and repair planning.",
  },
  {
    icon: "📚",
    title: "Vehicle History",
    description: "Review vehicle history.",
    detail: "A future vehicle history workspace for available title, mileage, and accident records.",
  },
  {
    icon: "🏢",
    title: "Dealer Assistant",
    description: "Tools for automotive dealers.",
    detail: "A future dealer workspace for inventory, vehicle research, and business operations.",
  },
];

export default function App() {
  const [vin, setVin] = useState("");
  const [vinResult, setVinResult] = useState(null);
  const [vinLoading, setVinLoading] = useState(false);
  const [vinError, setVinError] = useState("");

  const [recalls, setRecalls] = useState([]);
  const [recallLoading, setRecallLoading] = useState(false);
  const [recallError, setRecallError] = useState("");
  const [recallsChecked, setRecallsChecked] = useState(false);

  const [activeFeature, setActiveFeature] = useState(null);

  const decodeVIN = async (event) => {
    event.preventDefault();

    const cleanVIN = vin.trim().toUpperCase();

    if (!/^[A-HJ-NPR-Z0-9]{17}$/.test(cleanVIN)) {
      setVinError("Please enter a valid 17-character VIN.");
      setVinResult(null);
      return;
    }

    setVinLoading(true);
    setVinError("");
    setVinResult(null);
    setRecalls([]);
    setRecallError("");
    setRecallsChecked(false);

    try {
      const response = await fetch(
        `https://vpic.nhtsa.dot.gov/api/vehicles/DecodeVinValues/${encodeURIComponent(cleanVIN)}?format=json`
      );

      if (!response.ok) {
        throw new Error("VIN lookup failed. Please try again.");
      }

      const data = await response.json();
      const vehicle = data.Results?.[0];

      if (!vehicle || (!vehicle.Make && !vehicle.Model)) {
        throw new Error("No vehicle information was found for this VIN.");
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
    setRecallsChecked(false);

    try {
      const year = encodeURIComponent(vinResult.ModelYear);
      const make = encodeURIComponent(vinResult.Make);
      const model = encodeURIComponent(vinResult.Model);

      const response = await fetch(
        `https://api.nhtsa.gov/recalls/recallsByVehicle?make=${make}&model=${model}&modelYear=${year}`
      );

      if (!response.ok) {
        throw new Error("Recall lookup failed. Please try again.");
      }

      const data = await response.json();
      setRecalls(data.results || []);
      setRecallsChecked(true);
    } catch (error) {
      setRecallError(error.message || "Unable to check recalls.");
    } finally {
      setRecallLoading(false);
    }
  };

  const resetVIN = () => {
    setVin("");
    setVinResult(null);
    setVinError("");
    setRecalls([]);
    setRecallError("");
    setRecallsChecked(false);
  };

  return (
    <div className="app">
      <style>{`
        * {
          box-sizing: border-box;
        }

        body {
          margin: 0;
          background: #080808;
          color: #f5f5f5;
          font-family: Arial, sans-serif;
        }

        button, input {
          font: inherit;
        }

        .app {
          min-height: 100vh;
          background:
            radial-gradient(ellipse at top, #211b0d 0%, #080808 48%);
          color: #f5f5f5;
        }

        .header {
          min-height: 82px;
          padding: 20px 6%;
          display: flex;
          justify-content: space-between;
          align-items: center;
          gap: 20px;
          border-bottom: 1px solid #403316;
          background: rgba(8,8,8,.94);
        }

        .brand {
          color: #d4af37;
          font-size: 25px;
          font-weight: 900;
          letter-spacing: 2px;
        }

        .brand span {
          color: #fff;
        }

        .header-tag {
          color: #b99b49;
          font-size: 12px;
          letter-spacing: 2px;
        }

        .container {
          width: 100%;
          max-width: 1250px;
          margin: auto;
          padding: 42px 24px 70px;
        }

        .welcome {
          margin-bottom: 32px;
        }

        .welcome h1 {
          margin: 0 0 10px;
          font-size: clamp(29px, 5vw, 43px);
          color: #d4af37;
        }

        .welcome p {
          color: #aaa;
          line-height: 1.6;
          margin: 0;
        }

        .gold-line {
          width: 75px;
          height: 3px;
          background: #d4af37;
          margin-top: 18px;
        }

        .panel {
          background: linear-gradient(145deg, #171717, #101010);
          border: 1px solid #57451d;
          border-radius: 15px;
          padding: 26px;
          margin-bottom: 28px;
          box-shadow: 0 12px 35px rgba(0,0,0,.28);
        }

        .panel h2 {
          color: #d4af37;
          margin: 0 0 12px;
          font-size: 22px;
        }

        .muted {
          color: #999;
          font-size: 14px;
          line-height: 1.6;
        }

        .vin-form {
          display: flex;
          gap: 12px;
          margin-top: 22px;
        }

        .vin-input {
          flex: 1;
          min-width: 0;
          padding: 16px;
          background: #080808;
          border: 1px solid #65501f;
          border-radius: 8px;
          color: white;
          outline: none;
          letter-spacing: 2px;
        }

        .vin-input:focus {
          border-color: #d4af37;
          box-shadow: 0 0 0 2px rgba(212,175,55,.12);
        }

        .gold-button {
          background: linear-gradient(135deg, #f0d477, #b58b24);
          color: #111;
          border: none;
          border-radius: 8px;
          padding: 15px 23px;
          font-weight: 800;
          cursor: pointer;
          transition: .2s;
        }

        .gold-button:hover {
          filter: brightness(1.12);
        }

        .gold-button:disabled {
          opacity: .55;
          cursor: not-allowed;
        }

        .secondary-button {
          background: transparent;
          color: #d4af37;
          border: 1px solid #806627;
          border-radius: 8px;
          padding: 13px 18px;
          cursor: pointer;
        }

        .error {
          color: #ff7777;
          margin-top: 15px;
          font-size: 14px;
        }

        .vehicle-title {
          color: #d4af37;
          font-size: 23px;
          margin: 0 0 20px;
        }

        .vehicle-grid {
          display: grid;
          grid-template-columns: repeat(3, minmax(0, 1fr));
          gap: 13px;
        }

        .vehicle-item {
          padding: 15px;
          background: #0b0b0b;
          border: 1px solid #302817;
          border-radius: 9px;
          min-width: 0;
        }

        .vehicle-item small {
          display: block;
          color: #999;
          margin-bottom: 8px;
          font-size: 12px;
        }

        .vehicle-item strong {
          display: block;
          color: #eee;
          overflow-wrap: anywhere;
          font-size: 15px;
        }

        .recall-box {
          margin-top: 24px;
          padding-top: 22px;
          border-top: 1px solid #403316;
        }

        .recall-card {
          background: #0b0b0b;
          border: 1px solid #57451d;
          border-radius: 9px;
          padding: 17px;
          margin-top: 13px;
        }

        .recall-card h4 {
          color: #e3c15d;
          margin: 0 0 10px;
        }

        .recall-card p {
          color: #ccc;
          font-size: 14px;
          line-height: 1.6;
          overflow-wrap: anywhere;
        }

        .feature-heading {
          color: #d4af37;
          font-size: 23px;
          margin: 42px 0 20px;
        }

        .feature-grid {
          display: grid;
          grid-template-columns: repeat(3, minmax(0, 1fr));
          gap: 18px;
        }

        .feature-card {
          text-align: left;
          color: white;
          background: linear-gradient(145deg, #191919, #0e0e0e);
          border: 1px solid #403316;
          border-radius: 13px;
          padding: 23px;
          cursor: pointer;
          min-height: 165px;
          transition: .2s;
        }

        .feature-card:hover {
          transform: translateY(-3px);
          border-color: #d4af37;
          background: #1d1a12;
        }

        .feature-icon {
          font-size: 28px;
          margin-bottom: 15px;
        }

        .feature-card h3 {
          color: #d4af37;
          margin: 0 0 9px;
          font-size: 17px;
        }

        .feature-card p {
          color: #999;
          font-size: 13px;
          line-height: 1.5;
          margin: 0;
        }

        .feature-detail {
          margin-top: 20px;
        }

        .footer {
          border-top: 1px solid #302817;
          text-align: center;
          padding: 24px;
          color: #777;
          font-size: 12px;
          letter-spacing: 1px;
        }

        @media (max-width: 750px) {
          .feature-grid {
            grid-template-columns: repeat(2, minmax(0, 1fr));
          }

          .vehicle-grid {
            grid-template-columns: repeat(2, minmax(0, 1fr));
          }
        }

        @media (max-width: 520px) {
          .header {
            padding: 18px;
          }

          .brand {
            font-size: 19px;
          }

          .header-tag {
            font-size: 9px;
          }

          .container {
            padding: 30px 16px 50px;
          }

          .panel {
            padding: 19px;
          }

          .vin-form {
            flex-direction: column;
          }

          .vin-form button {
            width: 100%;
          }

          .feature-grid {
            grid-template-columns: 1fr;
          }

          .vehicle-grid {
            grid-template-columns: 1fr 1fr;
          }
        }
      `}</style>

      <header className="header">
        <div className="brand">AUTO<span>INTEL</span> AI</div>
        <div className="header-tag">AUTOMOTIVE INTELLIGENCE</div>
      </header>

      <main className="container">
        <section className="welcome">
          <h1>Welcome to AutoIntel AI</h1>
          <p>
            Your intelligent automotive workspace.
            Vehicle information, diagnostics, estimating, and more.
          </p>
          <div className="gold-line"></div>
        </section>

        <section className="panel">
          <h2>VIN Scanner</h2>
          <p className="muted">
            Enter a vehicle's 17-character VIN to decode its available
            specifications using the official NHTSA vehicle database.
          </p>

          <form className="vin-form" onSubmit={decodeVIN}>
            <input
              className="vin-input"
              type="text"
              value={vin}
              onChange={(event) =>
                setVin(event.target.value.toUpperCase().slice(0, 17))
              }
              placeholder="ENTER 17-CHARACTER VIN"
              maxLength={17}
              autoComplete="off"
              aria-label="Vehicle identification number"
            />
            <button className="gold-button" type="submit" disabled={vinLoading}>
              {vinLoading ? "DECODING..." : "SEARCH VIN"}
            </button>
          </form>

          {vinError && <p className="error">{vinError}</p>}
        </section>

        {vinResult && (
          <section className="panel">
            <h2 className="vehicle-title">Vehicle Information</h2>

            <div className="vehicle-grid">
              {[
                ["Year", vinResult.ModelYear],
                ["Make", vinResult.Make],
                ["Model", vinResult.Model],
                ["Trim", vinResult.Trim],
                ["Engine", vinResult.EngineModel],
                ["Engine Size", vinResult.DisplacementL
                  ? `${vinResult.DisplacementL} L`
                  : ""],
                ["Body Style", vinResult.BodyClass],
                ["Manufacturer", vinResult.Manufacturer],
                ["Fuel Type", vinResult.FuelTypePrimary],
                ["Drive Type", vinResult.DriveType],
                ["Transmission", vinResult.TransmissionStyle],
                ["Plant Country", vinResult.PlantCountry],
              ].map(([label, value]) => (
                <div className="vehicle-item" key={label}>
                  <small>{label}</small>
                  <strong>{value || "Not available"}</strong>
                </div>
              ))}
            </div>

            <div className="recall-box">
              <h2>Safety Recall Checker</h2>
              <p className="muted">
                Search NHTSA recall records matching this vehicle's year,
                make, and model.
              </p>

              <button
                className="gold-button"
                type="button"
                onClick={checkRecalls}
                disabled={recallLoading}
              >
                {recallLoading ? "CHECKING RECALLS..." : "CHECK SAFETY RECALLS"}
              </button>

              {recallError && <p className="error">{recallError}</p>}

              {recallsChecked && recalls.length === 0 && (
                <p className="muted">
                  No matching recalls were returned by this search.
                </p>
              )}

              {recallsChecked && recalls.length > 0 && (
                <div>
                  <h3 style={{ color: "#d4af37", marginTop: 22 }}>
                    {recalls.length} Matching Recall Record(s)
                  </h3>

                  {recalls.map((recall, index) => (
                    <article className="recall-card" key={
                      recall.NHTSACampaignNumber || index
                    }>
                      <h4>
                        {recall.Component || "Safety Recall"}
                      </h4>
                      <p><strong>Campaign:</strong>{" "}
                        {recall.NHTSACampaignNumber || "Not available"}
                      </p>
                      <p><strong>Summary:</strong>{" "}
                        {recall.Summary || "Not available"}
                      </p>
                      <p><strong>Consequence:</strong>{" "}
                        {recall.Consequence || "Not available"}
                      </p>
                      <p><strong>Remedy:</strong>{" "}
                        {recall.Remedy || "Not available"}
                      </p>
                    </article>
                  ))}
                </div>
              )}

              <p className="muted" style={{ marginTop: 17 }}>
                Important: These are year/make/model recall records.
                They do not confirm whether a specific VIN has an open
                or unrepaired recall.
              </p>
            </div>

            <button
              className="secondary-button"
              type="button"
              onClick={resetVIN}
              style={{ marginTop: 22 }}
            >
              SEARCH ANOTHER VIN
            </button>
          </section>
        )}

        <h2 className="feature-heading">AutoIntel AI Tools</h2>

        <section className="feature-grid">
          {features.map((feature) => (
            <button
              className="feature-card"
              key={feature.title}
              type="button"
              onClick={() => setActiveFeature(feature)}
            >
              <div className="feature-icon">{feature.icon}</div>
              <h3>{feature.title}</h3>
              <p>{feature.description}</p>
            </button>
          ))}
        </section>

        {activeFeature && (
          <section className="panel feature-detail">
            <h2>
              {activeFeature.icon} {activeFeature.title}
            </h2>
            <p className="muted">{activeFeature.detail}</p>
            <button
              className="secondary-button"
              type="button"
              onClick={() => setActiveFeature(null)}
            >
              CLOSE
            </button>
          </section>
        )}
      </main>

      <footer className="footer">
        AUTOINTEL AI · AUTOMOTIVE INTELLIGENCE PLATFORM
      </footer>
    </div>
  );
}
