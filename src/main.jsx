import React, { useEffect } from "react";
import ReactDOM from "react-dom/client";
import App from "./App.jsx";
import AuthGate from "./AuthGate.jsx";
import CustomerProgressPage from "./CustomerProgressPage.jsx";
import "./style.css";

class AppErrorBoundary extends React.Component {
  constructor(props) {
    super(props);
    this.state = { hasError: false };
  }

  static getDerivedStateFromError() {
    return { hasError: true };
  }

  componentDidCatch(error) {
    console.error("AutoIntel failed to render:", error);
  }

  render() {
    if (this.state.hasError) {
      return (
        <main style={{ minHeight: "100vh", display: "grid", placeItems: "center", padding: 24, background: "#080808", color: "#f5f5f5", fontFamily: "Arial,sans-serif" }}>
          <section style={{ maxWidth: 440, padding: 28, border: "1px solid #806627", borderRadius: 14, background: "#111", textAlign: "center" }}>
            <h1 style={{ color: "#d4af37" }}>AutoIntel AI</h1>
            <p>We hit a problem loading the app. Please refresh this page. If it continues, contact support with this message.</p>
          </section>
        </main>
      );
    }
    return this.props.children;
  }
}

function StartupCleanup() {
  useEffect(() => {
    document.getElementById("boot-status")?.remove();
  }, []);
  return null;
}

ReactDOM.createRoot(document.getElementById("root")).render(
  <React.StrictMode>
    <AppErrorBoundary>
      <StartupCleanup />
      {window.location.pathname === "/customer-progress" ? <CustomerProgressPage /> : <AuthGate><App /></AuthGate>}
    </AppErrorBoundary>
  </React.StrictMode>
);
