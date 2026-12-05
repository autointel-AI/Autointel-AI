const test = require("node:test");
const assert = require("node:assert/strict");
const { existsSync, readFileSync } = require("node:fs");
const { resolve } = require("node:path");

const root = resolve(__dirname, "..");
const read = (path) => readFileSync(resolve(root, path), "utf8");
const app = read("src/App.jsx");
const navigation = read("src/WorkspaceNavigation.jsx");

test("every lazy-loaded workspace module exists", () => {
  const imports = [...app.matchAll(/lazy\(\(\)\s*=>\s*import\(["']\.\/([^"']+)["']\)\)/g)];
  assert.ok(imports.length > 0, "expected lazy-loaded workspace imports");
  const missing = imports.map(([, name]) => name).filter((name) =>
    ![".jsx", ".js", ".tsx", ".ts"].some((ext) => existsSync(resolve(root, "src", name + ext)))
  );
  assert.deepEqual(missing, [], "lazy-loaded workspace modules must resolve to source files");
});

test("workspace navigation IDs are unique and have permission rules", () => {
  const groupsMatch = navigation.match(/const groups = \[([\s\S]*?)\n\];/);
  const permissionMatch = navigation.match(/const permissionFor = \{([\s\S]*?)\};/);
  assert.ok(groupsMatch, "navigation groups declaration must exist");
  assert.ok(permissionMatch, "navigation permission map must exist");

  const ids = [...groupsMatch[1].matchAll(/\["([a-z0-9_]+)","[^"]+"\]/g)].map((match) => match[1]);
  assert.ok(ids.length >= 25, "expected broad workspace navigation coverage");
  assert.equal(new Set(ids).size, ids.length, "navigation IDs must not be duplicated");

  const permissionIds = new Set([...permissionMatch[1].matchAll(/([a-z0-9_]+)\s*:/g)].map((match) => match[1]));
  const exempt = new Set(["platform_admin", "network"]); // shared network discovery is intentionally available without a module permission.
  const missing = ids.filter((id) => !permissionIds.has(id) && !exempt.has(id));
  assert.deepEqual(missing, [], "every navigation item must have an explicit permission mapping");
});

test("each supported business type has a role-based navigation policy", () => {
  const supported = ["dealer", "body_shop", "mechanic_shop", "rental_company", "fleet", "towing_company"];
  const roleMatch = navigation.match(/const roleSections = \{([\s\S]*?)\n\};/);
  assert.ok(roleMatch, "roleSections policy must exist");
  for (const type of supported) {
    assert.match(roleMatch[1], new RegExp("\\b" + type + "\\s*:"), `missing navigation policy for ${type}`);
  }
});

test("every visible navigation destination has an explicit workspace renderer", () => {
  const groupsMatch = navigation.match(/const groups = \[([\s\S]*?)\n\];/);
  assert.ok(groupsMatch, "navigation groups declaration must exist");
  const ids = [...groupsMatch[1].matchAll(/\["([a-z0-9_]+)","[^"]+"\]/g)].map((match) => match[1]);
  const missing = ids.filter((id) =>
    !app.includes(`section==="${id}"`) && !app.includes(`section === "${id}"`)
  );
  assert.deepEqual(
    missing,
    [],
    "every item shown in workspace navigation must have a matching App.jsx content route",
  );
});

test("sensitive workspace routes retain explicit role and platform-admin guards", () => {
  const accessMatch = app.match(/const canAccessSection\s*=\s*id\s*=>\s*\{([\s\S]*?)\n\s*\};/);
  assert.ok(accessMatch, "central canAccessSection guard must exist");
  const access = accessMatch[1];

  assert.match(access, /if\(orgRole===\"owner\"\)return true/, "owners retain full organization access");
  assert.match(access, /\[\"subscriptions\",\"collections\",\"profit_leaks\"\]\.includes\(id\)&&orgRole!==\"owner\"/, "subscriptions, collections and profit analysis remain owner-only");
  assert.match(access, /\[\"finance\",\"accounts\",\"collections\",\"profit_leaks\"\]\.includes\(id\)&&orgRole===\"admin\"/, "admins cannot access owner-only financial controls");
  assert.match(access, /if\(id===\"platform_admin\"\)return isPlatformAdmin/, "platform administration requires the platform-admin flag");

  assert.match(
    app,
    /if\(section===\"platform_admin\"\)return isPlatformAdmin\?\s*<PlatformAdmin/,
    "the platform-admin workspace must independently enforce its authorization check",
  );
  assert.match(
    app,
    /if\(!canAccessSection\(section\)\)return/,
    "workspace content must be blocked before rendering when section access is denied",
  );
});
