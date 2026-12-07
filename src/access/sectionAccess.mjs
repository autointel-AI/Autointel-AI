const SECTION_PERMISSIONS = Object.freeze({
  dashboard: "dashboard",
  tasks: "tasks",
  opportunities: "sales",
  copilot: "dashboard",
  dealer_tools: "sales",
  auctions: "sales",
  acquisition_sales: "sales",
  appraisal_pricing: "sales",
  vehicles: "vehicles",
  vin: "vehicles",
  vehicle_intel: "vehicles",
  vehicle_lifecycle: "vehicles",
  inspections: "vehicles",
  data_import: "vehicles",
  customers: "customers",
  service_schedule: "service",
  repairs: "service",
  estimates: ["service", "collision"],
  collision: "collision",
  visual_repair: ["service", "collision", "parts"],
  parts: "parts",
  rentals: "rentals",
  tow: "tow",
  network: "tow",
  branch_reports: "reports",
  executive: "reports",
  profit_leaks: "financials",
  team: "manage_team",
  settings: "manage_team",
  time_clock: "tasks",
  finance: "financials",
  accounts: "financials",
  collections: "financials",
  subscriptions: "subscriptions",
});

export function canAccessWorkspaceSection({
  section,
  role = "",
  permissions = {},
  isPlatformAdmin = false,
} = {}) {
  if (role === "owner") return true;
  if (section === "integrations") return true;
  if (section === "platform_admin") return isPlatformAdmin;

  if (["ai_studio", "settings", "executive", "acquisition_sales", "appraisal_pricing"].includes(section)) {
    return ["owner", "admin"].includes(role);
  }
  if (["subscriptions", "profit_leaks"].includes(section) && role !== "owner") return false;
  if (["finance", "accounts", "profit_leaks"].includes(section) && role === "admin") return false;

  const required = SECTION_PERMISSIONS[section];
  if (!required) return false;
  return Array.isArray(required)
    ? required.some((key) => permissions?.[key] === true)
    : permissions?.[required] === true;
}
