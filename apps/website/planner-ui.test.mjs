import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { readdir, readFile } from "node:fs/promises";
import test from "node:test";

const plannerCss = await readFile(
  new URL("./planner.css", import.meta.url),
  "utf8",
);
const plannerHtml = await readFile(
  new URL("./planner.html", import.meta.url),
  "utf8",
);
const plannerJs = await readFile(
  new URL("./planner.js", import.meta.url),
  "utf8",
);
const plannerCore = await readFile(
  new URL("./planner-core.mjs", import.meta.url),
  "utf8",
);
const globalHeatmap = await readFile(
  new URL("./global-heatmap.mjs", import.meta.url),
  "utf8",
);
const plannerServices = await readFile(
  new URL("./planner-services.mjs", import.meta.url),
  "utf8",
);
const headers = await readFile(new URL("./_headers", import.meta.url), "utf8");

test("the enabled app-code action is visually distinct from disabled actions", () => {
  const enabledRule = plannerCss.match(
    /\.planner-actions \.button-secondary:not\(:disabled\)\s*\{(?<body>[^}]+)\}/,
  );
  const disabledRule = plannerCss.match(
    /\.planner-actions \.button:disabled\s*\{(?<body>[^}]+)\}/,
  );

  assert.ok(enabledRule, "missing enabled secondary-action style");
  assert.ok(disabledRule, "missing disabled action style");
  assert.match(enabledRule.groups.body, /border:/);
  assert.match(enabledRule.groups.body, /background:/);
  assert.notEqual(enabledRule.groups.body.trim(), disabledRule.groups.body.trim());
});

test("planner asset versions match their content so deployed fixes replace cached copies", () => {
  const version = (content) =>
    createHash("sha256").update(content).digest("hex").slice(0, 8);
  assert.match(
    plannerHtml,
    new RegExp(`href="/planner\\.css\\?v=${version(plannerCss)}"`),
  );
  assert.match(
    plannerHtml,
    new RegExp(`src="/planner\\.js\\?v=${version(plannerJs)}"`),
  );
  assert.match(
    plannerJs,
    new RegExp(
      `from "\\./planner-core\\.mjs\\?v=${version(plannerCore)}"`,
    ),
  );
  assert.match(
    plannerJs,
    new RegExp(
      `from "\\./global-heatmap\\.mjs\\?v=${version(globalHeatmap)}"`,
    ),
  );
  assert.match(
    plannerJs,
    new RegExp(
      `from "\\./planner-services\\.mjs\\?v=${version(plannerServices)}"`,
    ),
  );
});

test("every local stylesheet, script and module reference is stamped with its content", async () => {
  const files = (await readdir(new URL(".", import.meta.url))).filter(
    (name) => /\.(?:html|js|mjs)$/.test(name) && !name.endsWith(".test.mjs"),
  );
  for (const name of files) {
    const text = await readFile(new URL(name, import.meta.url), "utf8");
    const references = text.matchAll(
      /(?:(?:from|import)\s*\(?"\.\/|(?:href|src)="\/)([\w-]+\.(?:css|js|mjs))(?:\?v=([0-9a-f]*))?"/g,
    );
    for (const [, target, version] of references) {
      const content = await readFile(new URL(target, import.meta.url));
      const expected = createHash("sha256").update(content).digest("hex").slice(0, 8);
      assert.equal(version, expected, `${name} loads an old ${target}`);
    }
  }
});

test("clearing local data removes everything the planner keeps", () => {
  const clear = plannerJs.slice(plannerJs.indexOf("function clearSavedPlannerData"));
  for (const key of [
    "PLANNER_DRAFT_KEY",
    "SEARCH_CACHE_KEY",
    "BIKE_PROFILE_KEY",
    "FUEL_SETTINGS_KEY",
    "CUSTOM_PLACES_KEY",
  ]) {
    assert.ok(clear.slice(0, 1_200).includes(key), `${key} survives Clear local data`);
  }
});

test("the planner may reach a self-hosted routing service on the project domain", () => {
  // The relay advertises the routing host (#917); the policy must already
  // allow it, or the browser silently blocks every route and search.
  assert.match(headers, /connect-src[^\n]+https:\/\/\*\.tailendcharlie\.app/);
  // And no planner request is hard-wired to a public demo server any more.
  assert.doesNotMatch(plannerJs, /router\.project-osrm\.org|valhalla1\.openstreetmap\.de|nominatim\.openstreetmap\.org/);
});

test("email route is a visible route action rather than a hidden result", () => {
  assert.match(
    plannerHtml,
    /<button class="button button-secondary" id="email-plan" disabled>/,
  );
  assert.match(plannerHtml, /Email route/);
});

test("circular and day ride generation is available in the editable planner", () => {
  assert.match(plannerHtml, /id="circular-direction"/);
  assert.match(plannerHtml, /id="circular-distance"/);
  assert.match(plannerHtml, /id="circular-fuel-frequency"/);
  assert.match(plannerHtml, /id="circular-comfort-frequency"/);
  assert.match(plannerHtml, /id="circular-meal-time"/);
  assert.match(plannerHtml, /id="circular-heatmap-preference"/);
  assert.match(plannerHtml, /id="generate-circular-another"/);
  assert.match(plannerJs, /circularRideShapingCoordinates/);
  assert.match(plannerJs, /Suggested \$\{needs\}/);
  assert.match(plannerJs, /routeStops\(true\)/);
});

test("an unavailable motorcycle router falls back once instead of hanging", () => {
  assert.match(plannerJs, /const ROUTING_TIMEOUT_MS = 8_000/);
  assert.match(plannerJs, /motorcycleRoutingUnavailable = true/);
  assert.match(plannerJs, /standardRoutingFallbackPreferences/);
  assert.match(plannerJs, /standardRoutingFallbackWarning/);
  assert.match(plannerJs, /await fetchStandardRoadRoute\(controls, signal\)/);
});

test("route editing previews use fast standard routing while preferences refine", () => {
  assert.match(plannerJs, /onStandardRoute:/);
  assert.match(plannerJs, /Refining your motorcycle preferences/);
  assert.match(
    plannerJs,
    /const route = await fetchStandardRoadRoute\(\s*controls,\s*previewRouteRequest\.signal/,
  );
  assert.match(plannerJs, /marker\.on\("drag", \(\) => \{/);
  assert.match(plannerJs, /queueRoutePreview\(routingControls\(\)\)/);
});

test("global rides stay below the editable route and do not capture gestures", () => {
  const heatmapLayer = plannerJs.indexOf('id: "global-rides-heatmap"');
  const routeLayer = plannerJs.indexOf('id: "road-route-casing"');
  assert.ok(heatmapLayer >= 0 && heatmapLayer < routeLayer);
  assert.doesNotMatch(
    plannerJs,
    /map\.on\([^\n]+"global-rides-heatmap"/,
  );
  assert.match(plannerJs, /canvas\.addEventListener\("pointerdown"/);
  assert.match(headers, /connect-src[^\n]+https:\/\/relay\.tailendcharlie\.app/);
});

test("global viewing is opt-in and never exposes a private mobile endpoint", () => {
  assert.match(plannerHtml, /id="layer-global-rides" type="checkbox"/);
  assert.match(plannerHtml, /Viewing never contributes your rides/);
  assert.doesNotMatch(
    `${plannerJs}\n${globalHeatmap}`,
    /completed.?rides|ride.?archive|contributors\/current/i,
  );
});

test("marker review is keyboard-accessible and explains its advisory status", () => {
  assert.match(plannerHtml, /id="marker-review"/);
  assert.match(plannerHtml, /id="marker-candidate"/);
  assert.match(plannerHtml, /Yellow dots are suggested turn-marker positions/);
  assert.match(plannerJs, /dataset\.markerAction/);
  assert.match(plannerJs, /"safety-review"/);
});

test("discovery source confidence is surfaced in the road details", () => {
  assert.match(plannerJs, /"Source confidence"/);
  assert.match(plannerJs, /facts\.sourceVerificationLabel/);
  assert.match(plannerJs, /facts\.sourceVerificationDetail/);
});

test("approved remote discovery records override bundled IDs and tombstones hide them", () => {
  assert.match(plannerJs, /include_removals: "true"/);
  assert.match(plannerJs, /mergeDiscoveryFeatures\(local\.features, publicFeatures\.features\)/);
  assert.match(plannerJs, /status === "removed" \|\| status === "closed"/);
});

test("the Liberty basemap hides provider POI labels that carry a reference", () => {
  assert.match(plannerJs, /applyProviderLabelGuardToMap\(map\)/);
  assert.match(plannerJs, /charging_station: "EV charging"/);
  assert.match(plannerJs, /tecPoiLabel/);
});

test("the planner can import a GPX file and show a QR for the app code", () => {
  assert.match(plannerHtml, /id="import-gpx"/);
  assert.match(plannerHtml, /id="plan-code-qr"/);
  assert.match(plannerJs, /parseImportedGpx/);
  assert.match(plannerJs, /encodeQrSvg\(planUrl/);
  assert.doesNotMatch(plannerHtml, /cdn\.jsdelivr|unpkg.com\/qrcode|googleapis\.com\/qr/);
});

