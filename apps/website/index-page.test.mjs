import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

const index = await readFile(new URL("./index.html", import.meta.url), "utf8");
const text = index.replace(/<[^>]+>/g, " ").replace(/\s+/g, " ");

test("the home page describes a UK-first open beta rather than a development alpha", () => {
  assert.match(text, /UK-first open beta for iPhone and Android/);
  assert.match(text, /early, UK-first open beta/);
  assert.match(text, /iOS open beta is on TestFlight/);
  assert.match(text, /Android open testing is on Google Play/);
  assert.doesNotMatch(text, /Development alpha/);
  assert.doesNotMatch(text, /TestFlight and Android testing are being prepared/);
  assert.match(index, /href="#open-beta"/);
});

test("the home page keeps the honest safety and offline disclaimers", () => {
  assert.match(text, /not an emergency service/);
  assert.match(text, /cannot call for help/);
  assert.match(text, /Navigation and speed limits are advisory/);
  assert.match(text, /Never handle your phone while riding/);
  assert.match(text, /Nearby Bluetooth sharing has not been verified/);
  assert.match(text, /riders aged 17 or over/);
});
