import test from "node:test";
import assert from "node:assert/strict";
import {normalizeTraccarPosition,positionFreshness} from "../src/gpsPosition.mjs";
const sample={deviceId:42,valid:true,latitude:41.5,longitude:-87.5,fixTime:"2026-12-01T12:00:00Z",speed:10,attributes:{ignition:true}};
test("normalizes authorized synthetic position",()=>{const p=normalizeTraccarPosition(sample,42);assert.equal(p.latitude,41.5);assert.ok(Math.abs(p.speedKph-18.52)<0.001);assert.equal(p.ignition,true);});
test("rejects wrong device and missing mapping",()=>{assert.equal(normalizeTraccarPosition(sample,43),null);assert.equal(normalizeTraccarPosition(sample,null),null);});
test("rejects invalid fixes and coordinates",()=>{assert.equal(normalizeTraccarPosition({...sample,valid:false},42),null);assert.equal(normalizeTraccarPosition({...sample,latitude:91},42),null);});
test("rejects invalid timestamps",()=>assert.equal(normalizeTraccarPosition({...sample,fixTime:"invalid"},42),null));
test("distinguishes stale and recent fixes",()=>{const now=Date.parse("2026-12-01T12:10:00Z");assert.equal(positionFreshness(sample.fixTime,now),"stale");assert.equal(positionFreshness(sample.fixTime,now-480000),"recent");assert.equal(positionFreshness(sample.fixTime,now-900000),"unknown");});
