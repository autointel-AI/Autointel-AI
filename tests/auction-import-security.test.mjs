import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

const read = (path) => readFile(new URL(path, import.meta.url), "utf8");

test("auction import requires owner/admin, purchased listing, and an active enabled provider connection", async () => {
  const fn = await read("../supabase/functions/auction-import-purchase/index.ts");
  const ui = await read("../src/AuctionCenter.jsx");
  const config = await read("../supabase/config.toml");

  assert.match(fn, /admin\.auth\.getUser\(authorization\.slice\(7\)\)/);
  assert.match(fn, /organization_memberships/);
  assert.match(fn, /\["owner", "admin"\]/);
  assert.match(fn, /listing\.purchase_status !== "purchased"/);
  assert.match(fn, /dealer_auction_connections/);
  assert.match(fn, /connection\.status !== "connected"/);
  assert.match(fn, /connection\.enabled_for_search !== true/);
  assert.match(fn, /\.eq\("organization_id", organizationId\)/);
  assert.match(fn, /\.eq\("auction_key", listing\.auction_key\)/);
  assert.match(fn, /isValidVin\(listing\.vin\)/);
  assert.match(ui, /v\.purchase_status==="purchased"/);
  assert.match(ui, /connectionMap\[v\.auction_key\]\?\.status==="connected"/);
  assert.match(ui, /connectionMap\[v\.auction_key\]\?\.enabled_for_search/);
  assert.match(config, /\[functions\.auction-import-purchase\][\s\S]*?verify_jwt = false/);
});
