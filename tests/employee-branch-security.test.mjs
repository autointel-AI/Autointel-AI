import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

const root = new URL("../", import.meta.url);
const read = (path) => readFile(new URL(path, root), "utf8");

const branchMigration = await read("supabase/migrations/20261204154500_employee_branch_scope_enforcement.sql");
const branchDepartmentMigration = await read("supabase/migrations/20261204162000_branch_department_access_alignment.sql");
const financeChildMigration = await read("supabase/migrations/20261204193000_finance_child_branch_scope.sql");
const invoiceBranchVisibilityMigration = await read("supabase/migrations/20261204200000_fix_ar_ap_branch_visibility.sql");
const permissionMigration = await read("supabase/migrations/20261204143000_employee_module_permissions.sql");
const branchManagerHelper = await read("supabase/migrations/20261204161000_keep_branch_manager_flag_time_only.sql");

test("branch scope helper requires an assigned branch for employees when branches exist", () => {
  assert.match(branchMigration, /when p_branch_id is null then not exists \([\s\S]*organization_branches/);
  assert.match(branchMigration, /bm\.branch_id=p_branch_id/);
  assert.match(branchMigration, /bm\.user_id=\(select auth\.uid\(\)\)/);
});

test("branch manager flag does not bypass department scope for operational records", () => {
  assert.doesNotMatch(branchManagerHelper, /coalesce\(bm\.is_branch_manager,false\)/);
  assert.match(branchDepartmentMigration, /private\.has_org_branch_access\(organization_id,branch_id,%L\)/);
});

test("finance child records inherit branch scope from their parent invoice", () => {
  for (const table of ["ar_ap_adjustments", "ar_ap_vendor_approvals", "ar_ap_reminder_events"]) {
    assert.match(financeChildMigration, new RegExp(table));
  }
  assert.match(financeChildMigration, /d\.id = %I\.document_id/);
  assert.match(financeChildMigration, /d\.organization_id = %I\.organization_id/);
  assert.match(financeChildMigration, /private\.has_org_branch_access\(d\.organization_id, d\.branch_id, null\)/);
  assert.match(financeChildMigration, /with check \([\s\S]*has_org_branch_access/);
});

test("sensitive finance child rows require finance module permission", () => {
  assert.match(financeChildMigration, /private\.has_org_permission\(organization_id, %L\)/);
  assert.match(permissionMigration, /financials/);
});

test("branch-scoped updates validate both the old and new row scope", () => {
  assert.match(branchMigration, /for all to authenticated using \(private\.has_org_branch_access\(organization_id,branch_id,null\)\) with check \(private\.has_org_branch_access\(organization_id,branch_id,null\)\)/);
});


const employeeFunction = await read("supabase/functions/organization-employees/index.ts");

test("employee invitation redirects are limited to AutoIntel-owned hosts", () => {
  assert.match(employeeFunction, /host === "autointel-ai\.online"/);
  assert.match(employeeFunction, /host === "www\.autointel-ai\.online"/);
  assert.match(employeeFunction, /host === "autointel-ai-r9ge\.vercel\.app"/);
  assert.match(employeeFunction, /host\.startsWith\("autointel-ai-git-"\)/);
  assert.match(employeeFunction, /host\.endsWith\("-auto-29e4\.vercel\.app"\)/);
  assert.doesNotMatch(employeeFunction, /host\.endsWith\("\.vercel\.app"\)/);
});


test("AR AP invoice SELECT permits assigned branch employees without widening tenant access", () => {
  assert.ok(invoiceBranchVisibilityMigration.includes("as restrictive"));
  assert.ok(invoiceBranchVisibilityMigration.includes("for select"));
  assert.ok(invoiceBranchVisibilityMigration.includes("to authenticated"));
  assert.ok(invoiceBranchVisibilityMigration.includes("bm.organization_id = ar_ap_documents.organization_id"));
  assert.ok(invoiceBranchVisibilityMigration.includes("bm.branch_id = ar_ap_documents.branch_id"));
  assert.ok(invoiceBranchVisibilityMigration.includes("bm.user_id = (select auth.uid())"));
  assert.match(invoiceBranchVisibilityMigration, /general.*finance.*management/);
  assert.ok(invoiceBranchVisibilityMigration.includes("customer_portal_access"));
});
