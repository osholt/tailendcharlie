import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

const plannerJs = await readFile(new URL("./planner.js", import.meta.url), "utf8");

function extractFunction(source, name) {
  const start = source.indexOf(`function ${name}(`);
  assert.notEqual(start, -1, `missing function ${name}`);
  let i = source.indexOf("(", start);
  let paren = 0;
  for (; i < source.length; i += 1) {
    if (source[i] === "(") paren += 1;
    else if (source[i] === ")") {
      paren -= 1;
      if (paren === 0) {
        i += 1;
        break;
      }
    }
  }
  i = source.indexOf("{", i);
  let depth = 0;
  for (; i < source.length; i += 1) {
    const char = source[i];
    if (char === "{") depth += 1;
    else if (char === "}") {
      depth -= 1;
      if (depth === 0) return source.slice(start, i + 1);
    }
  }
  throw new Error(`unclosed function ${name}`);
}

function extractConst(source, name) {
  const start = source.indexOf(`const ${name} =`);
  assert.notEqual(start, -1, `missing const ${name}`);
  const end = source.indexOf(";", start);
  return source.slice(start, end + 1);
}

const helperSource = [
  "const MAX_STOPS = 50;",
  extractFunction(plannerJs, "isCoordinate"),
  extractFunction(plannerJs, "escapeAttribute"),
  extractFunction(plannerJs, "isDiscoveryTombstone"),
  extractFunction(plannerJs, "mergeDiscoveryFeatures"),
  extractConst(plannerJs, "PROVIDER_LABEL_GENERIC_TYPES"),
  extractConst(plannerJs, "PROVIDER_LABEL_VARIABLE"),
  extractConst(plannerJs, "PROVIDER_LABEL_DIGITS"),
  extractConst(plannerJs, "PROVIDER_LABEL_GATE"),
  extractConst(plannerJs, "PROVIDER_LABEL_GENERIC"),
  extractFunction(plannerJs, "unwrapProviderLabel"),
  extractFunction(plannerJs, "nativeProviderLabel"),
  extractFunction(plannerJs, "applyProviderLabelGuard"),
  extractFunction(plannerJs, "decodeXmlEntities"),
  extractFunction(plannerJs, "gpxAttribute"),
  extractFunction(plannerJs, "parseGpxPoints"),
  extractFunction(plannerJs, "parseImportedGpx"),
  extractConst(plannerJs, "QR_ECC_M"),
  extractConst(plannerJs, "QR_ALIGNMENT"),
  extractConst(plannerJs, "QR_EXP"),
  extractConst(plannerJs, "QR_LOG"),
  plannerJs.slice(
    plannerJs.indexOf("(() => {\n  let value = 1;"),
    plannerJs.indexOf("function qrMul"),
  ),
  extractFunction(plannerJs, "qrMul"),
  extractFunction(plannerJs, "qrGeneratorPoly"),
  extractFunction(plannerJs, "qrReedSolomon"),
  extractFunction(plannerJs, "qrChooseVersion"),
  extractFunction(plannerJs, "qrDataCodewords"),
  extractFunction(plannerJs, "qrInterleave"),
  extractFunction(plannerJs, "qrSize"),
  extractFunction(plannerJs, "qrPlaceFinder"),
  extractFunction(plannerJs, "qrPlaceAlignment"),
  extractFunction(plannerJs, "qrMaskBit"),
  extractFunction(plannerJs, "qrFormatBits"),
  extractFunction(plannerJs, "qrApplyFormat"),
  extractFunction(plannerJs, "qrPenalty"),
  extractFunction(plannerJs, "encodeQrModules"),
  extractFunction(plannerJs, "encodeQrSvg"),
  "return { mergeDiscoveryFeatures, applyProviderLabelGuard, parseImportedGpx, encodeQrModules, encodeQrSvg };",
].join("\n");

const helpers = new Function(helperSource)();

test("remote approved discovery records replace bundled features with the same id", () => {
  const merged = helpers.mergeDiscoveryFeatures(
    [
      { properties: { id: "snake", name: "Bundled Snake" } },
      { properties: { id: "keep", name: "Keep me" } },
    ],
    [{ properties: { id: "snake", name: "Approved Snake", status: "active" } }],
  );
  assert.deepEqual(
    merged.map((feature) => feature.properties.name),
    ["Approved Snake", "Keep me"],
  );
});

test("removed and closed tombstones suppress matching bundled features", () => {
  const merged = helpers.mergeDiscoveryFeatures(
    [
      { properties: { id: "closed-road", name: "Closed road" } },
      { properties: { id: "gone", name: "Removed road" } },
      { properties: { id: "open", name: "Open road" } },
    ],
    [
      { properties: { id: "closed-road", status: "closed" } },
      { properties: { id: "gone", status: "removed" } },
      { properties: { id: "new", name: "New road", status: "active" } },
    ],
  );
  assert.deepEqual(
    merged.map((feature) => feature.properties.id),
    ["open", "new"],
  );
});

test("provider labels with a reference become EV charging", () => {
  const style = {
    layers: [
      {
        id: "poi-label",
        "source-layer": "poi",
        layout: { "text-field": ["get", "name"] },
      },
    ],
  };
  helpers.applyProviderLabelGuard(style);
  const textField = style.layers[0].layout["text-field"];
  assert.equal(textField[0], "let");
  assert.equal(textField[1], "tecPoiLabel");
  assert.match(JSON.stringify(textField), /EV charging/);
});

test("GPX import reads waypoints, route points and track points", () => {
  const waypoints = helpers.parseImportedGpx(`<?xml version="1.0"?>
    <gpx>
      <wpt lat="51.5" lon="-0.12"><name>Start café</name></wpt>
      <wpt lat="51.6" lon="-0.13"><name>Finish</name></wpt>
    </gpx>`);
  assert.equal(waypoints.stops.length, 2);
  assert.equal(waypoints.stops[0].name, "Start café");

  const route = helpers.parseImportedGpx(`<gpx>
    <rte>
      <rtept lat="52.0" lon="-1.0"></rtept>
      <rtept lat="52.1" lon="-1.1"></rtept>
    </rte>
  </gpx>`);
  assert.equal(route.stops[0].name, "Stop 1");
  assert.equal(route.routeCoordinates.length, 2);
  assert.equal(route.hasRoadLine, false);

  const track = helpers.parseImportedGpx(`<gpx>
    <trk><name>Ridge loop</name>
      <trkseg>
        <trkpt lat="53.0" lon="-2.0" />
        <trkpt lat="53.1" lon="-2.1" />
        <trkpt lat="53.2" lon="-2.2" />
      </trkseg>
    </trk>
  </gpx>`);
  assert.equal(track.name, "Ridge loop");
  assert.equal(track.stops[0].name, "Start");
  assert.equal(track.routeCoordinates.length, 3);
  assert.equal(track.hasRoadLine, true);
});

test("GPX import leaves backup fuel notes out of the stops", () => {
  const plan = helpers.parseImportedGpx(`<gpx>
    <wpt lat="51.5" lon="-0.12"><name>Start</name></wpt>
    <wpt lat="51.55" lon="-0.12"><name>Fuel</name><sym>Gas Station</sym></wpt>
    <wpt lat="51.56" lon="-0.12"><name>Backup</name><sym>Gas Station</sym>
      <extensions><tec:alert kind="contingency-fuel" /></extensions></wpt>
    <wpt lat="51.6" lon="-0.13"><name>Finish</name></wpt>
  </gpx>`);
  assert.deepEqual(
    plan.stops.map(({ name, kind }) => [name, kind]),
    [["Start", undefined], ["Fuel", "fuel"], ["Finish", undefined]],
  );
});

test("the inline QR encoder draws finder patterns and a labelled SVG", () => {
  const modules = helpers.encodeQrModules(
    "https://tailendcharlie.app/planner.html?code=7F3K9QRT",
  );
  assert.equal(modules[0][0], 1);
  assert.equal(modules[0][6], 1);
  assert.equal(modules[3][3], 1);
  assert.equal(modules[1][1], 0);
  const svg = helpers.encodeQrSvg("7F3K9QRT", { label: "App code" });
  assert.match(svg, /<svg /);
  assert.match(svg, /aria-label="App code"/);
  assert.match(svg, /<rect /);
});
