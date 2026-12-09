import React from "react";

// Keep a Copilot-only render or lazy-chunk failure from taking down the whole workspace.
export default class CopilotErrorBoundary extends React.Component {
  constructor(props) {
    super(props);
    this.state = { hasError: false };
  }

  static getDerivedStateFromError() {
    return { hasError: true };
  }

  componentDidCatch(error) {
    console.error("AutoIntel Copilot failed to render:", error);
  }

  render() {
    if (this.state.hasError) {
      return (
        <section role="alert" style={{ background: "#151515", border: "1px solid #806627", borderRadius: 12, padding: 20, color: "#f5f5f5" }}>
          <h2 style={{ color: "#d4af37", marginTop: 0 }}>Copilot could not load</h2>
          <p style={{ color: "#bbb" }}>The rest of AutoIntel is still available. Please try Copilot again. If the problem continues, contact support with the time of the error.</p>
          <button type="button" onClick={() => window.location.reload()} style={{ background: "linear-gradient(135deg,#f0d477,#b58b24)", color: "#111", border: 0, borderRadius: 8, padding: "10px 14px", fontWeight: 800, cursor: "pointer" }}>Reload AutoIntel</button>
        </section>
      );
    }
    return this.props.children;
  }
}
