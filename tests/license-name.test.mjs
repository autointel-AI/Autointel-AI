import test from "node:test";
import assert from "node:assert/strict";
import {parseLicenseName} from "../src/licenseName.mjs";
test("reads synthetic AAMVA name",()=>assert.equal(parseLicenseName("@\nANSI 000000\nDCSExample\nDACAlex\nDADNONE"),"Alex Example"));
test("retains middle name",()=>assert.equal(parseLicenseName("@\rANSI 000000\rDLDCSExample\rDACAlex\rDADJordan"),"Alex Jordan Example"));
test("rejects unrelated barcode",()=>assert.equal(parseLicenseName("DACAlex\nDCSExample"),""));
test("rejects incomplete name",()=>assert.equal(parseLicenseName("@\nANSI 000000\nDACAlex"),""));
test("does not return other fields",()=>assert.equal(parseLicenseName("@\nANSI 000000\nDACAlex\nDCSExample\nDAQSYNTHETIC\nDBB01011990"),"Alex Example"));
