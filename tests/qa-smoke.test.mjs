import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

const read = (path) => readFile(new URL(path, import.meta.url), "utf8");

test("Vercel daily workflow uses the supported cron route format", async () => {
  const config = JSON.parse(await read("../vercel.json"));
  assert.ok(Array.isArray(config.crons), "vercel.json must use a crons array");
  assert.ok(config.crons.some((cron) =>
    cron.path === "/api/cron/daily-workflows" && cron.schedule === "0 13 * * *"
  ), "daily workflow cron must target the API route at 13:00 UTC");
  assert.equal(config.schedules, undefined, "legacy schedules map must not be present");
});

test("daily workflow endpoint rejects requests without CRON_SECRET", async () => {
  const source = await read("../api/cron/daily-workflows.ts");
  assert.match(source, /const cronSecret\s*=\s*process\.env\.CRON_SECRET/);
  assert.match(source, /authorization\s*!==\s*`Bearer \$\{cronSecret\}`/);
  assert.ok(source.indexOf("authorization !==") < source.indexOf("createClient("),
    "authorization must be checked before creating the privileged Supabase client");
});

test("AI assistant authenticates the caller and verifies organization membership", async () => {
  const source = await read("../api/autointel-ai-assistant.ts");
  assert.match(source, /authorization\.startsWith\("Bearer "\)/);
  assert.match(source, /db\.auth\.getUser\(token\)/);
  assert.match(source, /from\("organization_memberships"\)/);
  assert.match(source, /eq\("organization_id",organizationId\)/);
  assert.match(source, /eq\("user_id",user\.id\)/);
});

test("browser Edge Functions handle CORS preflight and validate bearer sessions internally", async () => {
  const config = await read("../supabase/config.toml");
  const employees = await read("../supabase/functions/organization-employees/index.ts");
  const parts = await read("../supabase/functions/parts-inventory/index.ts");
  const assistant = await read("../supabase/functions/autointel-ai-assistant/index.ts");
  const workspace = await read("../supabase/functions/create-workspace-with-trial/index.ts");
  for (const slug of ["organization-employees", "parts-inventory", "autointel-ai-assistant", "create-workspace-with-trial"]) {
    assert.match(config, new RegExp(`\\[functions\\.${slug}\\][\\s\\S]*?verify_jwt = false`));
  }
  for (const source of [employees, parts, assistant, workspace]) {
    assert.match(source, /method === "OPTIONS"/);
    assert.match(source, /auth\.getUser\(token\)/);
    assert.match(source, /autointel-ai-r9ge-/);
  }
  assert.match(employees, /organization_memberships/);
  assert.match(parts, /organization_memberships/);
  assert.match(assistant, /organization_memberships/);
  assert.match(workspace, /create-workspace-with-trial|organization_memberships/);
});

test("multi-company accounts must explicitly select a workspace instead of taking the first membership", async () => {
  const source = await read("../src/App.jsx");
  assert.ok(source.includes("const memberships=(m||[]).filter(x=>x.organizations?.id);"));
  assert.match(source, /if\(memberships\.length>1\)\{setWorkspaceChoices\(memberships\)/);
  assert.match(source, /Choose your company/);
  assert.match(source, /workspaceChoices\.map\(\(membership\)/);
  assert.match(source, /onClick=\{\(\)=>selectWorkspace\(membership\)\}/);
  assert.doesNotMatch(source, /const firstMembership=m\?\.find\(x=>x\.organizations\)/);
  assert.match(source, /Switch company/);
  assert.match(source, /const clearWorkspaceState=\(\)=>/);
  assert.match(source, /clearWorkspaceState\(\);setOrg\(null\)/);
});

test("owner can add isolated company workspaces that share one original 30-day trial", async () => {
  const app = await read("../src/App.jsx");
  const endpoint = await read("../supabase/functions/create-workspace-with-trial/index.ts");
  const migration = await read("../supabase/migrations/20261210010000_share_owner_trial_across_company_workspaces.sql");
  assert.match(app, /\+ Add company workspace/);
  assert.match(app, /availableWorkspaces\.length>1\?availableWorkspaces:\[\]/);
  assert.match(app, /shares the owner account’s original 30-day trial/);
  assert.match(endpoint, /organizations!inner\(created_by,is_founding_owner\)/);
  assert.match(endpoint, /membership\.role === "owner"/);
  assert.match(endpoint, /Array\.isArray\(membership\.organizations\)/);
  assert.match(endpoint, /workspace\?\.created_by === user\.id && workspace\?\.is_founding_owner === true/);
  assert.match(endpoint, /is_founding_owner: isFoundingOwner/);
  const founderMigration = await read("../supabase/migrations/20261210034738_exempt_founding_owner_from_workspace_trial.sql");
  assert.match(founderMigration, /IF v_founding_owner IS TRUE THEN\s+RETURN NEW;/);
  assert.match(endpoint, /Only the owner of all existing company workspaces can add another company/);
  assert.match(migration, /ON CONFLICT \(user_id\) DO NOTHING/);
  assert.match(migration, /make_interval\(days => v_trial_days\)/);
  assert.match(migration, /FOR UPDATE/);
  assert.match(migration, /v_subscription_status := CASE/);
  assert.match(migration, /INSERT INTO public\.organization_plan_subscriptions/);
  assert.match(migration, /INSERT INTO public\.organization_subscriptions/);
  assert.match(migration, /v_started_at, v_ends_at/);
  assert.match(migration, /REVOKE ALL ON FUNCTION public\.start_first_workspace_trial\(\) FROM PUBLIC, anon, authenticated/);
});

test("automotive finance is a supported first-class workspace type", async () => {
  const auth = await read("../src/AuthGate.jsx");
  const onboarding = await read("../src/BusinessOnboarding.jsx");
  const app = await read("../src/App.jsx");
  const dashboard = await read("../src/WorkspaceDashboard.jsx");
  const navigation = await read("../src/WorkspaceNavigation.jsx");
  const endpoint = await read("../supabase/functions/create-workspace-with-trial/index.ts");
  assert.match(auth, /finance_company.*Automotive finance company/);
  assert.match(onboarding, /finance_company.*Automotive Finance/);
  assert.match(app, /"finance_company"/);
  assert.match(dashboard, /finance_company:\s*\[/);
  assert.match(navigation, /finance_company: new Set\(/);
  assert.match(endpoint, /"finance_company"/);
});

test("founding owners bypass subscription expiry for first-party AI modules", async () => {
  const source = await read("../api/autointel-ai-assistant.ts");
  assert.match(source, /const isFoundingOwner=Boolean\(organization\.is_founding_owner\)/);
  assert.match(source, /const subscriptionRequired=Boolean\(organization\.subscription_enforcement_enabled\)&&!isFoundingOwner/);
  assert.match(source, /return !subscriptionRequired\|\|!requiredProduct\|\|subscribedProducts\.includes\(requiredProduct\)/);
});

test("Vehicle Lifecycle is reachable from the main application navigation", async () => {
  const source = await read("../src/App.jsx");
  assert.match(source, /\["vehicle_lifecycle","Vehicle Lifecycle"\]/);
  assert.match(source, /<VehicleLifecycleCenter\s+supabase=\{supabase\}/);
});

test("database migrations required by the expanded workflows are present in source control", async () => {
  const required = [
    "../supabase/migrations/20261202180000_collision_estimate_branch_scope.sql",
    "../supabase/migrations/20261202183000_collision_claim_lifecycle.sql",
    "../supabase/migrations/20261202190000_collision_total_loss_analysis.sql",
    "../supabase/migrations/20261202200000_collision_supplement_review.sql",
    "../supabase/migrations/20261202210000_customer_digital_estimate_authorization.sql",
    "../supabase/migrations/20261202220000_collision_final_repair_invoices.sql",
    "../supabase/migrations/20261202221000_customer_repair_progress_updates.sql",
    "../supabase/migrations/20261202230000_stripe_connect_payment_accounts.sql",
    "../supabase/migrations/20261202231000_customer_email_consent_and_receipts.sql",
    "../supabase/migrations/20261202231100_customer_portal_live_invoice_balances.sql",
    "../supabase/migrations/20261202235000_parts_supplier_quote_comparison.sql",
    "../supabase/migrations/20261204110000_collision_damage_photo_intake.sql",
    "../supabase/migrations/20261204111500_collision_damage_storage_module_gate.sql",
    "../supabase/migrations/20261204113000_collision_damage_tenant_link_guards.sql",
    "../supabase/migrations/20261204114500_collision_damage_storage_branch_scope.sql",
    "../supabase/migrations/20261202241000_supplier_provider_onboarding.sql",
    "../supabase/migrations/20261203040000_collision_estimate_branch_rls_scope.sql",
    "../supabase/migrations/20261203041000_new_feature_fk_indexes_and_policy_cleanup.sql",
    "../supabase/migrations/20261203070000_service_appointments_and_dispatch.sql",
    "../supabase/migrations/20261203071000_service_appointment_security_hardening.sql",
    "../supabase/migrations/20261203072000_service_appointment_branch_link_guard.sql",
    "../supabase/migrations/20261203073000_service_appointment_fk_indexes.sql",
    "../supabase/migrations/20261203080000_inspection_repair_order_branch_scope.sql",
    "../supabase/migrations/20261203081000_inherit_inspection_vehicle_branch_scope.sql",
    "../supabase/migrations/20261203052910_fix_legacy_inspection_update_branch_scope.sql",
    "../supabase/migrations/20261203052949_allow_customer_portal_rental_contract_read.sql",
  ];
  for (const path of required) {
    const content = await read(path);
    assert.ok(content.trim().length > 0, `missing or empty migration: ${path}`);
  }
});


test("collision estimates enforce same-organization branch assignment and branch RLS", async () => {
  const migration = await read("../supabase/migrations/20261202180000_collision_estimate_branch_scope.sql");
  assert.match(migration, /FOREIGN KEY \(branch_id,organization_id\)/);
  assert.match(migration, /REFERENCES public\.organization_branches\(id,organization_id\)/);
  const policies = await read("../supabase/migrations/20261203040000_collision_estimate_branch_rls_scope.sql");
  assert.match(policies, /as restrictive for select/i);
  assert.match(policies, /AS RESTRICTIVE FOR INSERT/);
  assert.match(policies, /AS RESTRICTIVE FOR UPDATE/);
  assert.match(policies, /AS RESTRICTIVE FOR DELETE/);
});

test("customer notification and Stripe Edge Functions enforce their own authentication", async () => {
  const notifications = await read("../supabase/functions/customer-notifications/index.ts");
  assert.match(notifications, /auth\.getUser\(token\)/);
  assert.match(notifications, /organization_memberships/);
  assert.match(notifications, /AUTOMATION_SECRET/);
  const payments = await read("../supabase/functions/stripe-payments/index.ts");
  assert.match(payments, /verifyStripeSignature/);
  assert.match(payments, /auth\.getUser\(token\)/);
  assert.match(payments, /organization_memberships/);
});


test("signup and workspace setup support the platform's distinct automotive business types", async () => {
  const auth = await read("../src/AuthGate.jsx");
  const app = await read("../src/App.jsx");
  const onboarding = await read("../src/BusinessOnboarding.jsx");
  const migration = await read("../supabase/migrations/20261203050000_expand_organization_business_types.sql");
  const financeMigration = await read("../supabase/migrations/20261210020000_add_finance_company_workspace_type.sql");
  const navigation = await read("../src/WorkspaceNavigation.jsx");
  const dashboard = await read("../src/WorkspaceDashboard.jsx");
  const workspaceEndpoint = await read("../supabase/functions/create-workspace-with-trial/index.ts");
  for (const type of ["dealer", "body_shop", "mechanic_shop", "rental_company", "fleet", "towing_company", "finance_company"]) {
    assert.match(auth, new RegExp('value: "' + type + '"'));
    assert.match(onboarding, new RegExp('id:\\s*"' + type + '"'));
    assert.match(type === "finance_company" ? financeMigration : migration, new RegExp("'" + type + "'"));
  }
  assert.match(navigation, /finance_company: new Set/);
  assert.match(dashboard, /finance_company: \[/);
  assert.match(app, /finance_company/);
  assert.match(workspaceEndpoint, /"finance_company"/);
  assert.match(app, /requested_account_type/);
  assert.match(app, /supportedTypes\.includes\(requestedType\)/);
  assert.match(app, /onBusinessTypeChange=\{setOrgType\}/);
});


test("branch managers receive only assigned-branch time access with audited corrections", async () => {
  const source = await read("../src/EmployeeManagement.jsx");
  const migration = await read("../supabase/migrations/20261207182444_branch_manager_scoped_time_access.sql");
  const rpcBoundary = await read("../supabase/migrations/20261207182447_branch_manager_rpc_security_boundary.sql");
  const assignmentAdmin = await read("../supabase/migrations/20261207182450_admin_manage_branch_manager_flags.sql");
  assert.match(source, /is_branch_manager/);
  assert.match(source, /setBranchManager/);
  assert.match(source, /entry\.user_id!==user\?\.id/);
  assert.match(source, /Branch managers only see records for their assigned branch/);
  assert.match(migration, /ADD COLUMN IF NOT EXISTS is_branch_manager boolean NOT NULL DEFAULT false/);
  assert.match(migration, /private\.is_branch_manager\(organization_id, branch_id\)/);
  assert.match(migration, /e\.branch_id IS NOT NULL AND private\.is_branch_manager/);
  assert.match(migration, /v_employee = v_user/);
  assert.match(migration, /manager_correction/);
  assert.match(migration, /REVOKE ALL ON FUNCTION public\.employee_manager_correct_time/);
  assert.match(rpcBoundary, /CREATE OR REPLACE FUNCTION public\.employee_manager_correct_time/);
  assert.match(rpcBoundary, /SECURITY INVOKER/);
  assert.match(rpcBoundary, /private\.employee_manager_correct_time/);
  assert.match(assignmentAdmin, /DROP POLICY IF EXISTS "Admins update branch assignments"/);
  assert.match(assignmentAdmin, /WITH CHECK \(private\.is_org_admin\(organization_id\)\)/);
});

test("organization employee edge function authenticates invitations and scopes membership", async () => {
  const source = await read("../supabase/functions/organization-employees/index.ts");
  const app = await read("../src/App.jsx");
  assert.match(source, /Authorization/);
  assert.match(source, /admin\.auth\.getUser\(token\)/);
  assert.match(source, /organization_memberships/);
  assert.match(source, /organization_employee_invites/);
  assert.match(source, /membership\.role/);
  assert.match(source, /autointel_invitation_id/);
  assert.match(source, /inviteUserByEmail/);
  assert.match(source, /expires_at/);
  assert.match(source, /role === "admin"/);
  assert.match(app, /hasEmployeeInvite/);
  assert.match(app, /organization-employees/);
});


test("service scheduling is branch-scoped, conflict-aware, and connected to the app", async () => {
  const app = await read("../src/App.jsx");
  const component = await read("../src/ServiceSchedulingCenter.jsx");
  const migration = await read("../supabase/migrations/20261203070000_service_appointments_and_dispatch.sql");
  const security = await read("../supabase/migrations/20261203071000_service_appointment_security_hardening.sql");
  const branchGuard = await read("../supabase/migrations/20261203072000_service_appointment_branch_link_guard.sql");
  const indexes = await read("../supabase/migrations/20261203073000_service_appointment_fk_indexes.sql");
  assert.match(app, /\["service_schedule","Service Scheduling"\]/);
  assert.match(app, /const ServiceSchedulingCenter = lazy\(\(\) => import\("\.\/ServiceSchedulingCenter"\)\)/);
  assert.match(app, /<ServiceSchedulingCenter\s+supabase=\{supabase\}/);
  assert.match(app, /service_schedule:\["service_management","mechanical_suite"\]/);
  assert.match(component, /from\("organization_branch_memberships"\)/);
  assert.match(component, /from\("service_appointments"\)/);
  assert.match(component, /Technician and bay conflicts are enforced in the database/);
  assert.match(migration, /FOREIGN KEY \(branch_id, organization_id\)/i);
  assert.match(migration, /assigned_technician_id\)/);
  assert.match(migration, /pg_advisory_xact_lock/);
  assert.match(migration, /overlapping appointment/);
  assert.match(migration, /AS RESTRICTIVE FOR SELECT/i);
  assert.match(migration, /service_appointment_events/);
  assert.match(security, /security definer/i);
  assert.match(security, /Service appointment event branch scope select/);
  assert.match(branchGuard, /belongs to a different branch/);
  assert.match(branchGuard, /Appointments can only be scheduled at an active branch/);
  assert.match(indexes, /service_appointments_technician_branch_fk_idx/);
  assert.match(indexes, /service_appointment_events_appointment_fk_idx/);
});


test("digital inspections link to repair orders and enforce branch-scoped photo access", async () => {
  const component = await read("../src/VehicleInspectionCenter.jsx");
  const migration = await read("../supabase/migrations/20261203080000_inspection_repair_order_branch_scope.sql");
  const inheritedBranch = await read("../supabase/migrations/20261203081000_inherit_inspection_vehicle_branch_scope.sql");
  assert.match(component, /from\("vehicle_inspections"\)/);
  assert.match(component, /repair_order_id/);
  assert.match(component, /branch_id:selectedInspection\?selectedInspection\.branch_id/);
  assert.match(migration, /add column if not exists branch_id uuid/i);
  assert.match(migration, /add column if not exists repair_order_id uuid/i);
  assert.match(migration, /vehicle_inspections_repair_order_org_fk/);
  assert.match(migration, /same vehicle/);
  assert.match(migration, /Vehicle inspection branch scope select/);
  assert.match(migration, /Vehicle inspection photo branch scope select/);
  assert.match(migration, /Vehicle inspection media branch scope select/);
  assert.match(migration, /on storage\.objects as restrictive for select/i);
  assert.match(migration, /grant update \(branch_id, repair_order_id\)/i);
  assert.match(inheritedBranch, /coalesce\(i\.branch_id,v\.branch_id\)/);
  assert.match(inheritedBranch, /Vehicle inspection media branch scope select/);
});


test("Profit Leak Detector uses organization-scoped, read-only, explainable findings", async () => {
  const app = await read("../src/App.jsx");
  const component = await read("../src/ProfitLeakCenter.jsx");
  assert.match(app, /const ProfitLeakCenter = lazy\(\(\) => import\("\.\/ProfitLeakCenter"\)\)/);
  assert.match(app, /\["profit_leaks","Profit Leak Detector"\]/);
  assert.match(app, /<ProfitLeakCenter\s+supabase=\{supabase\}/);
  assert.match(component, /\["owner","admin"\]\.includes\(role\)/);
  assert.match(component, /eq\("organization_id",org\.id\)/);
  assert.match(component, /payment_reversal/);
  assert.match(component, /credit_note/);
  assert.match(component, /overdue customer balances/i);
  assert.match(component, /estimated time extension value/);
  assert.match(component, /not guaranteed savings/);
  assert.doesNotMatch(component, /\.insert\(|\.update\(|\.delete\(|functions\.invoke/);
});


test("Owner Command Center paginates organization-scoped metrics instead of silently truncating totals", async () => {
  const app = await read("../src/App.jsx");
  const component = await read("../src/ExecutiveManager.jsx");
  assert.match(app, /\["executive","Owner Command Center"\]/);
  assert.match(app, /const fetchAll=async table/);
  assert.match(app, /\.range\(offset,offset\+pageSize-1\)/);
  assert.match(component, /AutoIntel AI Owner Command Center/);
  assert.match(component, /const fetchAll=async makeQuery/);
  assert.match(component, /\.range\(offset,offset\+pageSize-1\)/);
  assert.match(component, /offset\+=pageSize/);
  assert.match(component, /eq\("organization_id",org\.id\)/);
  assert.match(component, /business_tasks/);
  assert.match(component, /financial_transactions/);
  assert.match(component, /ar_ap_documents/);
  assert.match(component, /ar_ap_payments/);
  assert.match(component, /ar_ap_adjustments/);
  assert.match(component, /payment_reversal/);
  assert.match(component, /credit_note/);
  assert.match(component, /reversals\.get\(d\.id\)/);
  assert.match(component, /credits\.get\(d\.id\)/);
  assert.match(component, /parts_inventory/);
  assert.match(component, /\.limit\(30\)/, "recent activity remains intentionally limited to the latest 30 events");
});

test("legacy inspection updates enforce the vehicle's inherited branch on both old and new rows", async () => {
  const migration = await read("../supabase/migrations/20261203052910_fix_legacy_inspection_update_branch_scope.sql");
  assert.match(migration, /Vehicle inspection branch scope update/);
  assert.match(migration, /AS RESTRICTIVE FOR UPDATE/i);
  assert.match(migration, /USING\s*\([\s\S]*?coalesce\([\s\S]*?branch_id[\s\S]*?vehicles[\s\S]*?\) is null/i);
  assert.match(migration, /WITH CHECK\s*\([\s\S]*?coalesce\([\s\S]*?branch_id[\s\S]*?vehicles[\s\S]*?\) is null/i);
  assert.match(migration, /bm\.branch_id = coalesce\(/);
});

test("customer portal can read only its own branch-assigned rental contracts", async () => {
  const migration = await read("../supabase/migrations/20261203052949_allow_customer_portal_rental_contract_read.sql");
  assert.match(migration, /Rental department scope select/);
  assert.match(migration, /AS RESTRICTIVE FOR SELECT/i);
  assert.match(migration, /customer_portal_access/);
  assert.match(migration, /a\.customer_id = rental_contracts\.customer_id/);
  assert.match(migration, /a\.user_id = \(select auth\.uid\(\)\)/);
  assert.match(migration, /a\.is_active/);
});


test("daily workflow RPC validates the JWT service-role claim without deprecated auth.role()", async () => {
  const migration = await read("../supabase/migrations/20261203100000_fix_daily_workflow_service_role_claim.sql");
  assert.match(migration, /auth\.jwt\(\)\s*->>\s*'role'/);
  assert.match(migration, /current_setting\('request\.jwt\.claim\.role',\s*true\)/);
  assert.match(migration, /is distinct from 'service_role'/);
  assert.doesNotMatch(migration, /auth\.role\(\)/);
  assert.match(migration, /revoke all on function public\.run_autointel_daily_workflows\(\)/i);
  assert.match(migration, /grant execute on function public\.run_autointel_daily_workflows\(\) to service_role/i);
});


test("daily workflow SECURITY DEFINER function pins a safe search path", async () => {
  const migration = await read("../supabase/migrations/20261203150000_harden_daily_workflow_search_path.sql");
  assert.match(migration, /ALTER FUNCTION public\.run_autointel_daily_workflows\(\)/i);
  assert.match(migration, /SET search_path = pg_catalog, public, pg_temp/i);
});

test("all primary, owner, and shared navigation tabs have rendered sections", async () => {
  const app = await read("../src/App.jsx");
  const navigation = await read("../src/WorkspaceNavigation.jsx");
  const primaryTabs = [
    ["dashboard", "Dashboard"],
    ["opportunities", "Opportunity Engine"],
    ["customers", "Customer Hub"],
    ["vehicle_intel", "Vehicle Intelligence"],
    ["inspections", "Vehicle Inspections"],
    ["service_schedule", "Service Scheduling"],
    ["vehicles", "Vehicles"],
    ["auctions", "Auction Center"],
    ["vehicle_lifecycle", "Vehicle Lifecycle"],
    ["parts", "Parts & Purchasing"],
    ["branch_reports", "Branch Reports"],
    ["time_clock", "Time Clock"],
    ["repairs", "Repair Orders"],
    ["estimates", "Estimates"],
    ["rentals", "Rentals"],
    ["collision", "Collision Suite"],
    ["tow", "Tow Center"],
    ["network", "AutoIntel Network"],
    ["vin", "VIN & Recalls"],
    ["subscriptions", "Subscriptions"],
    ["settings", "Settings"],
  ];
  const additionalTabs = [
    ["executive", "Owner Command Center"],
    ["profit_leaks", "Profit Leak Detector"],
    ["finance", "Financial Intelligence"],
    ["accounts", "Receivables & Payables"],
    ["collections", "Collections & Payments"],
    ["acquisition_sales", "Acquisition & Sales"],
    ["appraisal_pricing", "Appraisal & Pricing"],
    ["team", "Employees"],
    ["data_import", "Data Import"],
    ["ai_studio", "AI Studio"],
    ["tasks", "Tasks"],
    ["visual_repair", "Diagrams & Repair"],
    ["copilot", "AI Copilot"],
    ["platform_admin", "Platform Admin"],
  ];

  assert.equal(primaryTabs.length, 21);
  assert.equal(additionalTabs.length, 14);
  for (const [id, label] of [...primaryTabs, ...additionalTabs]) {
    assert.ok(
      navigation.includes(`["${id}","${label}"]`) || navigation.includes(`["${id}"`),
      `navigation is missing ${label}`
    );
    assert.match(
      app,
      new RegExp(`section\\s*===\\s*["']${id}["']`),
      `${label} has no corresponding render branch`
    );
  }
});


test("Auction Center is available to dealers and requests provider-authorized account connections", async () => {
  const app = await read("../src/App.jsx");
  const component = await read("../src/AuctionCenter.jsx");
  const migration = await read("../supabase/migrations/20261204070000_dealer_auction_center.sql");
  const policyFix = await read("../supabase/migrations/20261204071000_tighten_auction_connection_policies.sql");
  const purchaseLink = await read("../supabase/migrations/20261204072000_auction_purchase_inventory_link.sql");
  const importPolicy = await read("../supabase/migrations/20261204073000_allow_dealer_confirmed_auction_import.sql");
  const hardening = await read("../supabase/migrations/20261209001500_harden_auction_center_writes.sql");
  const importFunction = await read("../supabase/functions/auction-import-purchase/index.ts");
  assert.match(app, /\["auctions","Auction Center"\]/);
  assert.match(app, /<AuctionCenter\s+supabase=\{supabase\}/);
  assert.ok(app.includes("onRefresh={()=>load(org)}"));
  for (const provider of ["manheim", "openlane_adesa", "acv", "americas_auction", "copart", "iaai", "servnet", "xlerate"]) {
    assert.match(component, new RegExp('key:\\s*"' + provider + '"'));
  }
  assert.ok(component.includes('supabase.functions.invoke("auction-import-purchase"'));
  assert.ok(!component.includes('from("vehicles").insert'));
  assert.match(importFunction, /from\("vehicles"\)\.insert/);
  assert.match(importFunction, /organization_memberships/);
  assert.match(importFunction, /\["owner", "admin"\]/);
  assert.match(importFunction, /isValidVin/);
  assert.match(importFunction, /\.eq\("organization_id", organizationId\)/);
  assert.match(hardening, /revoke all privileges on table public\.dealer_auction_connections from anon, authenticated/i);
  assert.match(hardening, /grant insert \(organization_id, auction_key, auction_name, requested_by, account_label\)/i);
  assert.match(hardening, /grant update \(account_label, enabled_for_search, updated_at\)/i);
  assert.match(hardening, /revoke all privileges on table public\.dealer_auction_inventory from anon, authenticated/i);
  assert.match(component, /Connect my account/);
  assert.match(component, /does not ask dealers to paste auction passwords/);
  assert.match(migration, /ENABLE ROW LEVEL SECURITY/i);
  assert.match(migration, /grant select, insert, update on public\.dealer_auction_connections to authenticated/i);
  assert.match(migration, /grant select on public\.dealer_auction_inventory to authenticated/i);
  assert.match(migration, /grant select, insert, update on public\.dealer_auction_inventory to service_role/i);
  assert.match(migration, /Members view own auction inventory/);
  assert.match(policyFix, /for insert to authenticated/i);
  assert.match(policyFix, /for update to authenticated/i);
  assert.ok(purchaseLink.includes("purchase_status in ('listing'"));
  assert.ok(purchaseLink.toLowerCase().includes("foreign key (imported_vehicle_id, organization_id)"));
  assert.ok(importPolicy.toLowerCase().includes("grant update (imported_vehicle_id, purchase_status, purchased_at, updated_at)"));
  assert.match(importPolicy, /Owners link purchased auction vehicles/);
  assert.match(component, /const importPurchasedVehicle=async listing/);
  assert.ok(component.includes('supabase.functions.invoke("auction-import-purchase"'));
  assert.ok(!component.includes('from("vehicles").insert'));
  assert.match(importFunction, /from\("vehicles"\)\.insert/);
  assert.match(importFunction, /organization_memberships/);
  assert.match(importFunction, /\["owner", "admin"\]/);
  assert.match(importFunction, /isValidVin/);
  assert.match(importFunction, /\.eq\("organization_id", organizationId\)/);
  assert.match(hardening, /revoke all privileges on table public\.dealer_auction_connections from anon, authenticated/i);
  assert.match(hardening, /grant insert \(organization_id, auction_key, auction_name, requested_by, account_label\)/i);
  assert.match(hardening, /grant update \(account_label, enabled_for_search, updated_at\)/i);
  assert.match(hardening, /revoke all privileges on table public\.dealer_auction_inventory from anon, authenticated/i);
  assert.match(component, /Confirm & add to inventory/);
});


test("dashboard navigation is grouped, task-first, and role-aware", async () => {
  const app = await read("../src/App.jsx");
  const navigation = await read("../src/WorkspaceNavigation.jsx");
  const dashboard = await read("../src/WorkspaceDashboard.jsx");
  assert.match(app, /<WorkspaceNavigation section=\{section\}/);
  assert.match(app, /<WorkspaceDashboard org=\{org\}/);
  for (const group of ["HOME","VEHICLES","WORK","CUSTOMERS","BUSINESS","COMMAND CENTER"]) {
    assert.ok(navigation.includes(group), "missing navigation group " + group);
  }
  assert.match(navigation, /roleSections/);
  assert.match(navigation, /aria-current/);
  assert.match(dashboard, /COMMAND CENTER/);
  assert.match(dashboard, /Scan a VIN/);
  assert.match(dashboard, /Start collision intake/);
  assert.match(dashboard, /onStartForm/);
});

test("collision damage intake stores private photos, analyzes them, and prepares a reviewable estimate", async () => {
  const intake = await read("../src/CollisionDamageIntake.jsx");
  const suite = await read("../src/CollisionSuite.jsx");
  const edge = await read("../supabase/functions/collision-damage-assessment/index.ts");
  const migration = await read("../supabase/migrations/20261204110000_collision_damage_photo_intake.sql");
  const storageGate = await read("../supabase/migrations/20261204111500_collision_damage_storage_module_gate.sql");
  const tenantGuards = await read("../supabase/migrations/20261204113000_collision_damage_tenant_link_guards.sql");
  const branchStorage = await read("../supabase/migrations/20261204114500_collision_damage_storage_branch_scope.sql");
  assert.match(intake, /storage\.from\("collision-damage"\)\.upload/);
  assert.match(intake, /functions\.invoke\("collision-damage-assessment"/);
  assert.match(intake, /Create estimate from analysis/);
  assert.match(intake, /Preliminary total/);
  assert.match(intake, /No matching shop stock or recorded supplier quote/);
  assert.match(suite, /<CollisionDamageIntake/);
  assert.match(suite, /damage_case_id:form\.damage_case_id/);
  assert.match(suite, /buildFromDamageCase/);
  assert.match(edge, /auth\.getUser\(token\)/);
  assert.match(edge, /from\("organization_memberships"\)/);
  assert.match(edge, /storage\.from\("collision-damage"\)\.download/);
  assert.ok(edge.includes("data:${photo.content_type};base64"));
  assert.match(edge, /meta\/muse-ember/);
  assert.match(edge, /response_format: \{ type: "json_object" \}/);
  assert.match(edge, /AI_GATEWAY_API_KEY/);
  assert.match(migration, /ENABLE ROW LEVEL SECURITY/i);
  assert.match(migration, /values \('collision-damage','collision-damage',false/);
  assert.match(storageGate, /has_org_module_access/);
  assert.match(storageGate, /Collision members upload damage photos/);
  assert.match(branchStorage, /collision_damage_cases c/);
  assert.match(branchStorage, /organization_branch_memberships bm/);
  assert.match(tenantGuards, /collision_damage_cases_vehicle_org_fk/);
  assert.match(tenantGuards, /collision_damage_cases_customer_org_fk/);
  assert.match(tenantGuards, /collision_estimates_damage_case_org_fk/);
  assert.match(intake, /preparePhoto/);
  assert.match(intake, /photoConsent/);
  assert.match(intake, /permission to submit these vehicle photos for AI review/);
  assert.match(intake, /requiredViews=\["Front","Rear","Driver side","Passenger side","Damaged area"\]/);
  assert.match(intake, /view_label:photoLabels\[index\]/);
  assert.match(intake, /Vehicle component map/);
  assert.match(intake, /vehicleComponents\.map/);
  assert.match(intake, /costPreview\.materials/);
  assert.match(edge, /Photo view:/);
  assert.match(suite, /printEstimate = async record/);
  assert.match(suite, /createSignedUrl\(photo\.storage_path,300\)/);
  assert.match(suite, /PRELIMINARY · FOR REVIEW/);
  assert.match(suite, /Print \/ Save as PDF/);
  assert.match(suite, /PDF \/ Print/);
  assert.match(suite, /materials:form\.materials_total/);
  const partsCenter = await read("../src/PartsInventoryCenter.jsx");
  const quoteAlternatives = await read("../supabase/migrations/20261204170000_collision_supplier_quote_alternatives.sql");
  const collisionPartsRead = await read("../supabase/migrations/20261204171000_collision_estimators_read_branch_parts.sql");
  assert.match(suite, /parts_supplier_quotes/);
  assert.match(suite, /supplierQuotes=\{supplierQuotes\}/);
  assert.match(suite, /quoteMatches\?\.\[0\]/);
  assert.match(intake, /quoteMatches/);
  assert.match(intake, /Aftermarket/);
  assert.match(intake, /Recycled/);
  assert.match(partsCenter, /part_type:quoteForm\.part_type/);
  assert.match(partsCenter, /OEM \/ original/);
  assert.match(quoteAlternatives, /has_org_permission\(organization_id,'collision'\)/);
  assert.match(quoteAlternatives, /employee_permission_parts_quotes_select/);
  assert.match(collisionPartsRead, /employee_permission_collision_inventory_select/);
  assert.match(collisionPartsRead, /has_org_branch_access\(organization_id,branch_id,\x27collision\x27\)/);
});


test("employee accounts keep job titles separate from security roles", async () => {
  const employeeUi = await read("../src/EmployeeManagement.jsx");
  const employeeFunction = await read("../supabase/functions/organization-employees/index.ts");
  const migration = await read("../supabase/migrations/20261207182256_employee_job_titles_and_role_profiles.sql");
  const app = await read("../src/App.jsx");
  const dashboard = await read("../src/WorkspaceDashboard.jsx");
  assert.match(employeeUi, /Each person gets their own email login/);
  assert.match(employeeUi, /Job title/);
  assert.match(employeeUi, /System access/);
  assert.match(employeeUi, /inviteRoles/);
  assert.match(employeeUi, /change_title/);
  assert.match(employeeUi, /Branch manager/);
  assert.match(app, /job_title,organizations/);
  assert.match(app, /jobTitle=\{orgJobTitle\}/);
  assert.match(dashboard, /Owner access/);
  assert.match(dashboard, /Company admin access/);
  assert.match(dashboard, /Employee access/);
  assert.match(employeeFunction, /allowedJobTitles/);
  assert.match(employeeFunction, /allowedInviteRoles/);
  assert.match(employeeFunction, /job_title: invite\.job_title/);
  assert.match(employeeFunction, /action === "change_title"/);
  assert.match(employeeFunction, /employee profile does not include team-management access/);
  assert.match(migration, /organization_memberships_job_title_check/);
  assert.match(migration, /organization_employee_invites_job_title_check/);
});


test("employee module permissions are enforced in navigation, database and Edge Functions", async () => {
  const permissionMigration = await read("../supabase/migrations/20261207182258_employee_module_permissions.sql");
  const mediaFinanceMigration = await read("../supabase/migrations/20261204144500_employee_permission_media_and_finance_gates.sql");
  const writeMigration = await read("../supabase/migrations/20261204150000_employee_permission_department_writes.sql");
  const vehicleWriteMigration = await read("../supabase/migrations/20261204151500_employee_vehicle_module_writes.sql");
  const serviceFinancePartsMigration = await read("../supabase/migrations/20261204153000_employee_permission_service_finance_and_parts_gates.sql");
  const branchScopeMigration = await read("../supabase/migrations/20261207182455_employee_branch_scope_enforcement.sql");
  const vehicleBranchMigration = await read("../supabase/migrations/20261207182501_employee_branch_scope_vehicle_children.sql");
  const financeBoundaryMigration = await read("../supabase/migrations/20261204160000_employee_finance_write_boundaries.sql");
  const branchManagerFlagMigration = await read("../supabase/migrations/20261204161000_keep_branch_manager_flag_time_only.sql");
  const partsManagerMigration = await read("../supabase/migrations/20261204163000_parts_manager_purchase_order_requests.sql");
  const poSubmitMigration = await read("../supabase/migrations/20261204164000_parts_purchase_order_submit_for_approval.sql");
  const partsMembershipMigration = await read("../supabase/migrations/20261204165000_require_org_membership_for_parts_actions.sql");
  const partsRpcGrantsMigration = await read("../supabase/migrations/20261204166000_restrict_parts_submit_rpc_grants.sql");
  const partsRpcRemovalMigration = await read("../supabase/migrations/20261204167000_remove_parts_submit_definer_rpc.sql");
  const departmentBranchMigration = await read("../supabase/migrations/20261204162000_branch_department_access_alignment.sql");
  const employeeUi = await read("../src/EmployeeManagement.jsx");
  const employeeFunction = await read("../supabase/functions/organization-employees/index.ts");
  const navigation = await read("../src/WorkspaceNavigation.jsx");
  const app = await read("../src/App.jsx");
  const collisionFunction = await read("../supabase/functions/collision-damage-assessment/index.ts");
  assert.match(permissionMigration, /organization_member_permissions/);
  assert.match(permissionMigration, /private\.has_org_permission/);
  assert.match(permissionMigration, /as restrictive for all/);
  assert.match(mediaFinanceMigration, /employee_module_gate_private_media/);
  assert.match(writeMigration, /employee_permission_collision_cases_insert/);
  assert.match(writeMigration, /employee_permission_parts_inventory_insert/);
  assert.match(writeMigration, /employee_permission_ar_documents_select/);
  assert.match(vehicleWriteMigration, /employee_permission_vehicle_recalls_insert/);
  assert.match(vehicleWriteMigration, /employee_permission_vehicle_reminders_update/);
  assert.match(serviceFinancePartsMigration, /\(\x27service_appointments\x27,\x27service\x27\)/);
  assert.match(serviceFinancePartsMigration, /employee_permission_ar_ap_recurring_bills_update/);
  assert.match(serviceFinancePartsMigration, /employee_permission_purchase_orders_insert/);
  assert.match(serviceFinancePartsMigration, /po.requested_by=\(select auth.uid\(\)\)/);
  assert.doesNotMatch(serviceFinancePartsMigration, /employee_permission_purchase_orders_update/);
  assert.doesNotMatch(serviceFinancePartsMigration, /employee_permission_financial_transactions_update/);
  assert.match(branchScopeMigration, /private\.has_org_branch_access/);
  assert.match(branchScopeMigration, /employee_branch_scope_gate_business_tasks/);
  assert.match(branchScopeMigration, /Workspace members view organization branches/);
  assert.match(branchManagerFlagMigration, /has_org_branch_access/);
  assert.doesNotMatch(branchManagerFlagMigration, /is_branch_manager/);
  assert.match(departmentBranchMigration, /\(\x27repair_orders\x27,\x27service\x27\)/);
  assert.match(departmentBranchMigration, /\(\x27purchase_orders\x27,\x27parts\x27\)/);
  assert.match(departmentBranchMigration, /has_org_branch_access\(v\.organization_id,v\.branch_id,\x27sales\x27\)/);
  assert.match(departmentBranchMigration, /has_org_branch_access\(d\.organization_id,d\.branch_id,\x27finance\x27\)/);
  assert.match(partsManagerMigration, /has_org_permission\(v_org,\x27parts\x27\)/);
  assert.match(partsManagerMigration, /has_org_branch_access\(v_org,p_branch_id,\x27parts\x27\)/);
  assert.match(partsManagerMigration, /employee_permission_parts_inventory_movements_insert/);
  assert.match(partsRpcRemovalMigration, /drop function if exists public\.submit_parts_purchase_order/);
  assert.match(partsMembershipMigration, /Workspace membership required/);
  assert.match(partsMembershipMigration, /not exists\(select 1 from public\.organization_memberships m/);
  assert.match(partsRpcGrantsMigration, /from anon/);
  assert.match(partsRpcGrantsMigration, /to authenticated/);
  assert.match(vehicleBranchMigration, /employee_branch_scope_vehicle_parent_/);
  assert.match(vehicleBranchMigration, /v\.id=%I\.vehicle_id/);
  assert.match(financeBoundaryMigration, /drop policy if exists employee_permission_ar_documents_update/);
  assert.match(financeBoundaryMigration, /member_permission_gate_ar_ap_adjustments/);
  assert.match(financeBoundaryMigration, /member_permission_gate_ar_ap_vendor_approvals/);
  assert.match(employeeUi, /Department & module permissions/);
  assert.match(employeeUi, /savePermissions/);
  assert.match(employeeUi, /canManageTeam/);
  assert.match(employeeFunction, /action === "set_permissions"/);
  assert.match(employeeFunction, /existingProfile\?\.permissions/);
  assert.match(employeeFunction, /ownerOnlyPermissions\.has\(key\)/);
  assert.match(employeeFunction, /defaultPermissionsFor/);
  assert.match(employeeFunction, /actorPermissions\.manage_team/);
  assert.match(employeeFunction, /Only the workspace owner can invite a company admin/);
  assert.match(navigation, /permissions\?\.\[required\]/);
  assert.match(navigation, /permissions\?\.manage_team/);
  assert.match(navigation, /"executive","acquisition_sales","appraisal_pricing"/);
  assert.match(navigation, /permissions\?\.financials !== true/);
  assert.match(app, /\["subscriptions","profit_leaks"\].includes\(id\)&&orgRole!=="owner"/);
  assert.match(app, /\["finance","accounts","profit_leaks"\].includes\(id\)&&orgRole==="admin"/);
  assert.match(app, /profit_leaks:"financials"/);
  assert.match(app, /visual_repair:\["service","collision","parts"\]/);
  assert.match(navigation, /visual_repair:\["service","collision","parts"\]/);
  assert.match(app, /permissions=\{orgPermissions\}/);
  assert.match(app, /<FinancialCenter[^>]*permissions=\{orgPermissions\}/);
  assert.match(app, /<AccountsCenter[^>]*permissions=\{orgPermissions\}/);
  assert.match(app, /<PartsInventoryCenter[^>]*permissions=\{orgPermissions\}/);
  assert.match(navigation, /\["collections","profit_leaks"\].includes\(id\) && !owner/);
  assert.match(collisionFunction, /profile\?\.permissions\?\.collision/);
  assert.match(collisionFunction, /organization_branch_memberships/);
});


test("AutoIntel AI assistant only loads modules granted to the signed-in employee", async () => {
  const assistant = await read("../supabase/functions/autointel-ai-assistant/index.ts");
  const copilot = await read("../src/AICopilot.jsx");
  assert.match(assistant, /organization_member_permissions/);
  assert.match(assistant, /modulePermissionMap/);
  assert.match(assistant, /employeePermissions\.financials = false/);
  assert.match(assistant, /employeePermissions\.collision === true/);
  assert.match(assistant, /employeePermissions\.parts === true/);
  assert.match(assistant, /employeePermissions\.tasks === true/);
  assert.match(copilot, /hasPermission\("financials"\)/);
  assert.match(copilot, /hasPermission\("parts"\)/);
  const app = await read("../src/App.jsx");
  const financeCenter = await read("../src/FinancialCenter.jsx");
  const accountsCenter = await read("../src/AccountsCenter.jsx");
  assert.match(app, /const allowed=key=>memberRole==="owner"\|\|memberRole==="admin"\|\|permissions\?\.\[key\]===true/);
  assert.match(financeCenter, /role==="owner"\|\|\(role!=="admin"&&permissions\.financials===true\)/);
  assert.match(financeCenter, /role==="owner"&&r\.status==="posted"/);
  assert.match(accountsCenter, /branch_id:branchId\|\|null/);
  assert.match(accountsCenter, /role==="owner"&&d\.state==="open"/);
  assert.match(app, /if\(allowed\("tow"\)\)tables.push/);
  assert.match(app, /if\(allowed\("service"\)\)tables.push\(\["repairs","repair_orders"\]\)/);
});


test("parts inventory Edge Function enforces employee parts permissions and branch assignments", async () => {
  const partsFunction = await read("../supabase/functions/parts-inventory/index.ts");
  assert.match(partsFunction, /organization_member_permissions/);
  assert.match(partsFunction, /permissions\?\.parts !== true/);
  assert.match(partsFunction, /organization_branch_memberships/);
  assert.match(partsFunction, /allowedBranchIds\.includes/);
  assert.match(partsFunction, /inventory_item_id.*visibleItemIds/);
  assert.match(partsFunction, /const hasBranches/);
  assert.match(partsFunction, /item\.branch_id \? allowedBranchIds\.includes\(item\.branch_id\) : !hasBranches/);
  const partsUi = await read("../src/PartsInventoryCenter.jsx");
  assert.match(partsUi, /permissions\.parts===true/);
  assert.match(partsUi, /const canPurchase=canManage\|\|canManageStock/);
  assert.match(partsUi, /showPoForm&&canPurchase/);
  assert.match(partsUi, /action:"submit_purchase_order"/);
  assert.match(partsFunction, /action === "submit_purchase_order"/);
  assert.match(partsFunction, /purchaseOrder\.requested_by !== user\.id/);
  assert.match(partsUi, /po\.status==="pending_approval"&&canManage/);
  assert.match(partsUi, /po\.status==="approved"&&canManage/);
  assert.match(partsUi, /Choose a branch assigned to you for parts purchasing/);
});



test("parts sourcing tracks RepairLink partner approval without implying a live API", async () => {
  const partsUi = await read("../src/PartsInventoryCenter.jsx");
  const providerMigration = await read("../supabase/migrations/20261202241000_supplier_provider_onboarding.sql");
  const providerKeyMigration = await read("../supabase/migrations/20261204180000_supplier_provider_keys.sql");
  assert.match(providerMigration, /provider_key in \('partstech','nexpart','other'\)/);
  assert.match(providerKeyMigration, /'repairlink','partstech','nexpart','other'/);
  assert.match(partsUi, /RepairLink \/ OEConnection/);
  assert.match(partsUi, /OEM catalog and dealer network; integration subject to OEC partnership approval/);
  assert.match(partsUi, /PartsTech \+ RepairLink marketplace/);
  assert.match(partsUi, /exclusive parts-catalog\/procurement provider/);
  assert.match(partsUi, /NEXLINK punchout and ACES catalog SDK options/);
  assert.match(partsUi, /providerForm\.provider_key==="repairlink"\?"RepairLink \/ OEConnection"/);
  assert.match(partsUi, /This does not contact the provider or activate an integration/);
});

test("finance module actions require explicit financial permission and branch access", async () => {
  const payments = await read("../supabase/functions/stripe-payments/index.ts");
  const notifications = await read("../supabase/functions/customer-notifications/index.ts");
  assert.match(payments, /organization_member_permissions/);
  assert.match(payments, /hasFinancialPermission/);
  assert.match(payments, /Only a workspace owner or admin can connect the payment provider/);
  assert.match(payments, /organization_branch_memberships/);
  assert.match(notifications, /organization_member_permissions/);
  assert.match(notifications, /Your employee profile does not include financial and payment access/);
  assert.match(notifications, /organization_branch_memberships/);
});


test("parts explorer searches inventory and recorded supplier alternatives across vehicle context", async () => {
  const explorer = await read("../src/VehiclePartsExplorer.jsx");
  const center = await read("../src/PartsInventoryCenter.jsx");
  assert.match(explorer, /supplierQuotes=\[\]/);
  assert.match(explorer, /vendor_part_number/);
  assert.match(explorer, /const quoteMatches=useMemo/);
  assert.match(explorer, /search\?true:groupMatch/);
  assert.match(explorer, /vehicleProfile\.vin/);
  assert.match(explorer, /do not prove vehicle fitment/);
  assert.match(explorer, /not live catalog results/);
  assert.match(explorer, /OEM\/dealer #, SKU, vendor/);
  assert.match(center, /permissions\.collision===true\?supabase\.from\("parts_supplier_quotes"\)/);
  assert.match(center, /const visibleSupplierQuotes=useMemo/);
  assert.match(center, /supplierQuotes=\{visibleSupplierQuotes\}/);
});


test("first-workspace onboarding uses one database-owned 30-day trial", async () => {
  const app = await read("../src/App.jsx");
  const onboarding = await read("../supabase/functions/create-workspace-with-trial/index.ts");
  const trialMigration = await read("../supabase/migrations/20261206020423_align_first_workspace_trial_with_catalog_plan.sql");
  const scalarFix = await read("../supabase/migrations/20261206020439_fix_trial_initializer_scalar_function_calls.sql");

  assert.match(app, /functions\.invoke\("create-workspace-with-trial"/);
  assert.match(app, /setOrgRole\("owner"\)/);
  assert.match(onboarding, /admin\.auth\.getUser\(token\)/);
  assert.match(onboarding, /organization_memberships/);
  assert.match(onboarding, /organization_trial_claims/);
  assert.match(onboarding, /organization_plan_subscriptions/);
  assert.doesNotMatch(onboarding, /from\("organization_plan_subscriptions"\)\.insert/);
  assert.doesNotMatch(onboarding, /from\("organization_subscriptions"\)\.insert/);
  assert.match(trialMigration, /plan_code = 'autointel_30_day_trial'/);
  assert.match(trialMigration, /ON CONFLICT \(user_id\) DO NOTHING/);
  assert.match(trialMigration, /product_type IN \('platform_module', 'service_addon'\)/);
  assert.match(scalarFix, /LEAST\(GREATEST\(v_trial_days, 1\), 30\)/);
});


test("AI Copilot routes through the Vercel OIDC backend with business-aware subscription permissions", async () => {
  const copilot = await read("../src/AICopilot.jsx");
  const api = await read("../api/autointel-ai-assistant.ts");

  assert.match(copilot, /fetch\("\/api\/autointel-ai-assistant"/);
  assert.match(copilot, /Authorization":"Bearer "\+sessionData\.session\.access_token/);
  assert.doesNotMatch(copilot, /functions\.invoke\("autointel-ai-assistant"/);

  assert.match(api, /getVercelOidcToken/);
  assert.match(api, /const model=\(process\.env\.AUTOINTEL_AI_MODEL\|\|"openai\/gpt-4\.1-mini"\)\.trim\(\)/);
  assert.match(api, /Vercel AI Gateway rejected the selected model/);
  assert.match(api, /organization_type/);
  for (const type of ["dealer", "body_shop", "mechanic_shop", "rental_company", "fleet", "towing_company"]) {
    assert.match(api, new RegExp(type + ":"));
  }
  assert.match(api, /organization_member_permissions/);
  assert.match(api, /employeePermissions\.financials=false/);
  assert.match(api, /ai_copilot_advanced/);
  assert.match(api, /transportation_center/);
  assert.match(api, /subscription_enforcement_enabled/);
  assert.match(api, /60 AI requests per 24 hours/);
  assert.match(api, /You have read-only access/);
  assert.match(api, /You cannot send messages/);
});

test("founding owner access is permanent and excludes third-party vendor fees", async () => {
  const app = await read("../src/App.jsx");
  const api = await read("../api/autointel-ai-assistant.ts");
  const subscriptions = await read("../src/SubscriptionCenter.jsx");

  assert.match(app, /subscription_enforcement_enabled,is_founding_owner/);
  assert.ok(app.includes("org?.is_founding_owner"));
  assert.match(api, /subscription_enforcement_enabled,is_founding_owner/);
  assert.ok(api.includes("subscription_enforcement_enabled)&&!isFoundingOwner"));
  assert.match(subscriptions, /Founding owner access/);
  assert.match(subscriptions, /includedForFounder/);
  assert.match(subscriptions, /Third-party software integrations remain subject to vendor agreements and fees/);
});


test("vehicle, appraisal, deal, and report access require branch and module permission guards", async () => {
  const migration = await read("../supabase/migrations/20261207182504_restrict_vehicle_branch_permission_bypass.sql");

  for (const policy of [
    "vehicles_release_select_guard",
    "vehicles_release_insert_guard",
    "vehicles_release_update_guard",
    "vehicles_release_delete_guard",
    "vehicle_appraisals_release_guard",
    "vehicle_deal_records_release_guard",
    "vehicle_reports_release_guard",
  ]) {
    assert.ok(migration.includes(policy), `Missing restrictive RLS policy: ${policy}`);
  }

  assert.equal((migration.match(/as restrictive/gi) || []).length, 7);
  assert.match(migration, /private\.has_org_permission\(organization_id, 'vehicles'\)/);
  assert.match(migration, /private\.has_org_branch_access\(organization_id, branch_id, null\)/);
  assert.match(migration, /customer_portal_access/);
  assert.match(migration, /private\.has_org_permission\(organization_id, 'sales'\)/);
  assert.match(migration, /v\.organization_id = vehicle_appraisals\.organization_id/);
  assert.match(migration, /v\.organization_id = vehicle_deal_records\.organization_id/);
  assert.match(migration, /v\.organization_id = vehicle_reports\.organization_id/);
});


test("all deployed billing and supplier Edge Functions are source-controlled and mode-safe", async () => {
  const checkout = await read("../supabase/functions/billing-checkout/index.ts");
  const portal = await read("../supabase/functions/billing-portal/index.ts");
  const webhook = await read("../supabase/functions/billing-webhook/index.ts");
  const suppliers = await read("../supabase/functions/supplier-provider-connections/index.ts");
  const workflow = await read("../.github/workflows/autointel-build.yml");

  for (const source of [checkout, portal, webhook]) {
    assert.match(source, /STRIPE_MODE/);
    assert.match(source, /sk_live_/);
    assert.match(source, /sk_test_/);
    assert.match(source, /stripeMode.*\|\|.*"test"/);
  }
  assert.match(webhook, /stripe-signature/);
  assert.match(webhook, /verifySignature/);
  assert.match(checkout, /admin\.auth\.getUser/);
  assert.match(portal, /admin\.auth\.getUser/);
  assert.match(suppliers, /admin\.auth\.getUser/);
  for (const slug of ["billing-checkout", "billing-portal", "billing-webhook", "supplier-provider-connections"]) {
    assert.ok(workflow.includes(`supabase/functions/${slug}/index.ts`), `Missing CI type-check for ${slug}`);
  }
});


test("founding owner entitlement is database-backed and client immutable", async () => {
  const migration = await read("../supabase/migrations/20261207193812_add_founding_owner_access.sql");
  assert.match(migration, /is_founding_owner boolean not null default false/);
  assert.match(migration, /guard_founding_owner_flag/);
  assert.match(migration, /auth\.role\(\)/);
  assert.match(migration, /before insert or update of is_founding_owner/i);
  assert.match(migration, /Prestige Auto Finance Inc/);
});

test("mobile VIN scanner uses the native Capacitor camera plugin with a manual-entry fallback", async () => {
  const scanner = await read("../src/MobileVinScanner.jsx");
  const packageJson = JSON.parse(await read("../package.json"));
  assert.ok(packageJson.dependencies["@capacitor/android"], "Android Capacitor platform must be installed");
  assert.equal(packageJson.dependencies["@capacitor/barcode-scanner"], "3.1.5");
  assert.match(scanner, /CapacitorBarcodeScanner\.scanBarcode/);
  assert.match(scanner, /CapacitorBarcodeScannerTypeHint\.ALL/);
  assert.match(scanner, /CapacitorBarcodeScannerAndroidScanningLibrary\.ZXING/);
  assert.match(scanner, /validVin\(found\)/);
  assert.match(scanner, /Enter or scan 17-character VIN/);
  assert.doesNotMatch(scanner, /window\.BarcodeDetector/);
});

test("customer portal initializes every collection in the no-active-link empty state", async () => {
  const portal = await read("../src/CustomerPortal.jsx");
  assert.match(
    portal,
    /else setRecords\(\{customer:null,vehicles:\[\],repairs:\[\],repairUpdates:\[\],estimates:\[\],rentals:\[\],invoices:\[\],payments:\[\],links:\[\],adjustments:\[\],actions:\[\]\}\)/
  );
});

test("VIN history providers are visible on valid VIN entry without claiming unauthorized live data", async () => {
  const app = await read("../src/App.jsx");
  const providers = await read("../src/ProviderAccessPanels.jsx");
  assert.ok(app.includes('/^[A-HJ-NPR-Z0-9]{17}$/'), "history providers must require a valid 17-character VIN");
  assert.ok(app.includes("VehicleHistoryAccess vehicle={{vin:vin.trim().toUpperCase()}}"));
  for (const label of ["CARFAX for Dealers", "AutoCheck", "NMVTIS title reports"]) {
    assert.ok(providers.includes(label), `Missing visible history provider: ${label}`);
  }
  assert.ok(providers.includes("https://vehiclehistory.bja.ojp.gov/nmvtis_vehiclehistory"));
  assert.match(providers, /Each provider uses the dealership's own authorized account/);
  assert.match(providers, /require OEConnection approval/);
});

test("multiple company memberships require an explicit workspace choice and clear prior company data", async () => {
  const app = await read("../src/App.jsx");
  assert.ok(app.includes("if(memberships.length>1){setWorkspaceChoices(memberships);setOrg(null);"));
  assert.ok(app.includes("else if(memberships.length===1){setWorkspaceChoices([]);await selectWorkspace(memberships[0],a.user.id);}"));
  assert.ok(app.includes("if(!org&&workspaceChoices.length)"));
  assert.ok(app.includes("workspaceChoices.map((membership)=>"));
  assert.ok(app.includes("setData({customers:[],vehicles:[],repairs:[],estimates:[],rentals:[],towJobs:[],towDrivers:[],towTrucks:[],towProfiles:[],branches:[]})"));
  assert.ok(app.includes("clearWorkspaceState();setOrg(null);setSection(\"dashboard\")"));
});

test("provider connection requests satisfy authenticated owner/admin database policies", async () => {
  const providers = await read("../src/ProviderAccessPanels.jsx");
  assert.ok(providers.includes('supabase.from("dealer_provider_connections").insert('));
  assert.ok(providers.includes("created_by:currentUser.id,updated_by:currentUser.id"));
  assert.ok(providers.includes("supabase.auth.getUser()"));
  assert.ok(providers.includes('status==="paused"||status==="rejected"'));
  assert.ok(providers.includes('status==="approval_pending"||status==="sandbox_testing"'));
});

test("employee and parts Edge Functions allow the configured preview host and validate bearer sessions", async () => {
  const employeeFn = await read("../supabase/functions/organization-employees/index.ts");
  const partsFn = await read("../supabase/functions/parts-inventory/index.ts");
  for (const source of [employeeFn, partsFn]) {
    assert.ok(source.includes('host.startsWith("autointel-ai-r9ge-") && host.endsWith("-auto-29e4.vercel.app")'));
    assert.ok(source.includes('"Access-Control-Allow-Methods": "POST, OPTIONS"'));
    assert.ok(source.toLowerCase().includes("authorization"));
    assert.ok(source.includes("admin.auth.getUser(token)"));
    assert.ok(!source.includes('"Access-Control-Allow-Origin": "*"'));
  }
});


test("AI Copilot uses the configured OpenAI GPT model through the authenticated Vercel AI Gateway", async () => {
  const source = await read("../api/autointel-ai-assistant.ts");
  assert.match(source, /getVercelOidcToken\(\)/);
  assert.match(source, /const model=\(process\.env\.AUTOINTEL_AI_MODEL\|\|"openai\/gpt-4\.1-mini"\)\.trim\(\)/);
  assert.match(source, /https:\/\/ai-gateway\.vercel\.sh\/v1\/chat\/completions/);
});

test("AI Copilot render failures are isolated from the main application", async () => {
  const app = await read("../src/App.jsx");
  const boundary = await read("../src/CopilotErrorBoundary.jsx");
  assert.match(app, /import CopilotErrorBoundary from "\.\/CopilotErrorBoundary"/);
  assert.match(app, /<CopilotErrorBoundary><AICopilot/);
  assert.match(boundary, /static getDerivedStateFromError/);
  assert.match(boundary, /Copilot could not load/);
});


test("customer progress links use hashed opaque tokens, expiry, revocation, and an explicit public allow-list", async () => {
  const migration = await read("../supabase/migrations/20261210030000_customer_progress_share_links.sql");
  const endpoint = await read("../supabase/functions/customer-progress-share/index.ts");
  const page = await read("../src/CustomerProgressPage.jsx");
  const main = await read("../src/main.jsx");
  const hub = await read("../src/CustomerHub.jsx");
  assert.match(migration, /token_hash text not null unique/);
  assert.match(migration, /enable row level security/);
  assert.match(migration, /force row level security/);
  assert.match(migration, /for update/);
  assert.match(migration, /consume_customer_progress_view/);
  assert.match(migration, /grant execute on function public\.consume_customer_progress_view.*to service_role/s);
  assert.match(migration, /revoke all on public\.customer_progress_links from anon, authenticated/);
  assert.match(endpoint, /crypto\.subtle\.digest\("SHA-256"/);
  assert.match(endpoint, /crypto\.getRandomValues/);
  assert.match(endpoint, /expires_at/);
  assert.match(endpoint, /consume_customer_progress_view/);
  assert.match(endpoint, /baseCandidate = origin && originAllowed/);
  assert.match(endpoint, /auto-29e4/);
  assert.match(endpoint, /revoked_at/);
  assert.match(endpoint, /Only a company owner or admin can manage public progress links/);
  assert.match(endpoint, /customer_repair_updates/);
  assert.match(endpoint, /select\("stage,message,created_at"\)/);
  assert.doesNotMatch(endpoint, /select\("\*"/);
  assert.match(page, /customer-progress-share/);
  assert.match(page, /does not share live driver or vehicle GPS location/);
  assert.match(main, /window\.location\.pathname === "\/customer-progress"/);
  assert.match(hub, /Create secure customer progress link/);
  assert.match(hub, /revokeProgressShareLink/);
});
