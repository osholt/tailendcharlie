import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

import {
  bikeNotices,
  bikeRoutingPreferences,
  countryBrief,
  createCountryLookup,
  defaultBikeProfile,
  fetchPassReports,
  MOUNTAIN_PASSES,
  mustAvoidMotorways,
  normaliseBikeProfile,
  passesOnRoute,
  passStatus,
  routeCountries,
} from "./planner-bike.mjs";
import {
  buildGpx,
  CLUB_GPX_MAXIMUM_ROUTE_POINTS,
  clubGpxFileName,
  motorcycleCostingOptions,
  requiresMotorcycleCosting,
  standardRoutingFallbackWarning,
} from "./planner-core.mjs";

const readJson = async (path) =>
  JSON.parse(await readFile(new URL(path, import.meta.url), "utf8"));
const { countries: rules } = await readJson("data/country-rules.json");
const lookup = createCountryLookup(await readJson("data/road-jurisdictions.geojson"));
const visit = (...codes) => codes.map((code, index) => ({ code, fromKm: index * 100 }));
const line = (from, to, points = 200) =>
  Array.from({ length: points + 1 }, (_, index) => [
    from[0] + ((to[0] - from[0]) * index) / points,
    from[1] + ((to[1] - from[1]) * index) / points,
  ]);

test("saved bike profiles are validated", () => {
  assert.deepEqual(normaliseBikeProfile(null), defaultBikeProfile());
  assert.deepEqual(
    normaliseBikeProfile({
      displacementClass: "toString",
      emissionBadge: "euro4",
      stationaryNoiseDb: "96",
      roadSuitability: "narrowLanesOk",
      stayOnMainUrbanRoads: true,
    }),
    {
      displacementClass: null,
      emissionBadge: "euro4",
      stationaryNoiseDb: 96,
      roadSuitability: "narrowLanesOk",
      stayOnMainUrbanRoads: true,
    },
  );
  assert.equal(normaliseBikeProfile({ stationaryNoiseDb: 400 }).stationaryNoiseDb, null);
});

test("motorway access follows the bike and the country", () => {
  for (const code of ["GB", "FR", "JP"]) {
    assert.equal(mustAvoidMotorways("moped50", code), true);
    assert.equal(mustAvoidMotorways("light125", code), true);
    assert.equal(mustAvoidMotorways("mid250", code), false);
    assert.equal(mustAvoidMotorways(null, code), false);
  }
  assert.equal(mustAvoidMotorways("large400Plus", "KR"), true);
  assert.equal(mustAvoidMotorways("mid250", "TW"), true);
  assert.equal(mustAvoidMotorways("standard", "TW"), false);
  assert.equal(mustAvoidMotorways("standard", "PH"), true);
  assert.equal(mustAvoidMotorways("large400Plus", "PH"), false);
});

test("the profile reaches the motorcycle router", () => {
  assert.deepEqual(bikeRoutingPreferences(defaultBikeProfile()), {});
  const options = (profile) =>
    motorcycleCostingOptions(bikeRoutingPreferences(normaliseBikeProfile(profile)));
  assert.equal(options({ displacementClass: "standard" }).use_tracks, 0);
  assert.equal(options({ roadSuitability: "narrowLanesOk" }).use_tracks, 0.15);
  const gravel = options({ roadSuitability: "gravelAdventureOk" });
  assert.equal(gravel.exclude_unpaved, false);
  assert.equal(gravel.use_tracks, 0.5);
  assert.equal(gravel.use_trails, 0.35);
  const city = options({ stayOnMainUrbanRoads: true });
  assert.equal(city.use_living_streets, 0);
  assert.equal(city.service_penalty, 45);
  assert.equal(
    motorcycleCostingOptions({ routeStyle: "twisty", roadSuitability: "mainPavedRoads" })
      .use_highways,
    1,
  );
  assert.equal(requiresMotorcycleCosting({ bikeClass: "standard" }), false);
  assert.equal(requiresMotorcycleCosting({ roadSuitability: "narrowLanesOk" }), true);
  assert.equal(requiresMotorcycleCosting({ stayOnMainUrbanRoads: true }), true);
  assert.match(
    standardRoutingFallbackWarning({ stayOnMainUrbanRoads: true }),
    /Stay on main urban roads could not be guaranteed/,
  );
});

test("legal notices appear only where they apply", () => {
  const notices = (profile, ...codes) =>
    bikeNotices({ ...defaultBikeProfile(), ...profile }, codes).join("\n");
  assert.match(notices({ stationaryNoiseDb: 96 }, "AT"), /Tirol noise ban.*96 dB\(A\)/);
  assert.equal(notices({ stationaryNoiseDb: 95 }, "AT"), "");
  assert.equal(notices({ stationaryNoiseDb: 99 }, "DE"), "");
  assert.match(notices({ emissionBadge: "euro3" }, "FR"), /ZFE, ZBE, LEZ or ZTL/);
  assert.equal(notices({ emissionBadge: "euro5Plus" }, "FR"), "");
  assert.match(notices({ displacementClass: "moped50" }, "JP"), /Two-stage turns.*Japan/);
  assert.match(notices({ displacementClass: "mid250" }, "TW"), /Two-stage turns.*Taiwan/);
  assert.match(notices({}, "KR"), /South Korea bans motorcycles from expressways/);
  assert.match(notices({ displacementClass: "standard" }, "PH"), /400 cc/);
});

test("the bundled boundaries place well-known towns", () => {
  for (const [place, coordinate, code] of [
    ["Matlock Bath", [-1.56, 53.12], "GB"],
    ["Douglas", [-4.52, 54.16], "IM"],
    ["Lyon", [4.84, 45.76], "FR"],
    ["Innsbruck", [11.39, 47.27], "AT"],
    ["Andorra la Vella", [1.52, 42.51], "AD"],
    ["Seoul", [126.98, 37.57], "KR"],
  ]) {
    assert.equal(lookup(coordinate), code, place);
  }
  assert.equal(lookup([-20, 45]), null);
});

test("a route lists its countries in riding order and ignores a clipped border", () => {
  const visits = routeCountries(line([11.58, 48.14], [11.35, 46.5]), lookup);
  assert.deepEqual(visits.map(({ code }) => code), ["DE", "AT", "IT"]);
  const clip = ([longitude]) => (longitude > 0.49 && longitude < 0.5 ? "FR" : "BE");
  assert.deepEqual(
    routeCountries(line([0, 50], [1, 50], 400), clip, { sampleKm: 0.1 }).map(({ code }) => code),
    ["BE"],
  );
});

test("the border brief says what changes", () => {
  const { countries } = countryBrief(visit("GB", "FR", "CH"), rules, defaultBikeProfile());
  const [britain, france, switzerland] = countries;
  assert.deepEqual(britain.changes, []);
  assert.deepEqual(france.changes, [
    "Switch to riding on the right",
    "Signs change to km/h",
    "Currency changes to EUR",
  ]);
  assert.deepEqual(switzerland.changes, ["Currency changes to CHF"]);
  const facts = Object.fromEntries(france.facts);
  assert.equal(facts.Emergency, "112");
  assert.match(facts.Cameras, /keeps camera warnings off here\. .*R413-15/);
  assert.match(facts.Petrol, /E10/);
  assert.match(Object.fromEntries(switzerland.facts).Tolls, /vignette/);
});

test("a missing emergency number or country is admitted, never guessed", () => {
  const facts = Object.fromEntries(
    countryBrief(visit("NA"), rules, defaultBikeProfile()).countries[0].facts,
  );
  assert.match(facts.Emergency, /Look up the local number/);
  const [unknown] = countryBrief(visit("GL"), rules, defaultBikeProfile()).countries;
  assert.equal(unknown.known, false);
  assert.equal(unknown.name, "Greenland");
});

test("all 74 countries produce a complete brief", () => {
  const codes = Object.keys(rules);
  assert.equal(codes.length, 74);
  for (const country of countryBrief(visit(...codes), rules, defaultBikeProfile()).countries) {
    assert.ok(country.known);
    assert.ok(country.advisories.length, country.code);
    for (const [label, value] of country.facts) {
      assert.ok(value && !/undefined|null|NaN/.test(value), `${country.code} ${label}`);
    }
  }
});

test("passes near the route are found with their season", () => {
  const [stelvio, ...others] = passesOnRoute(line([10.4, 46.52], [10.5, 46.54]));
  assert.equal(stelvio.name, "Passo dello Stelvio");
  assert.deepEqual(others, []);
  assert.equal(MOUNTAIN_PASSES.length, 38);
  const now = new Date("2026-12-30T12:00:00Z");
  assert.equal(passStatus(stelvio, { month: 12, now }).status, "seasonal_likely_closed");
  assert.equal(passStatus(stelvio, { month: 7, now }).status, "unknown");
});

test("a pass report counts only while fresh and for a ride this month", () => {
  const pass = MOUNTAIN_PASSES.find(({ id }) => id === "stelvio");
  const now = new Date("2026-12-30T12:00:00Z");
  const report = {
    id: "stelvio",
    status: "closed",
    reason: "Snow",
    source: "Province",
    updated_at: "2026-12-30T08:00:00Z",
  };
  const status = (changes = {}, month = 12) =>
    passStatus(pass, { report: { ...report, ...changes }, month, now }).status;
  assert.equal(status(), "closed");
  assert.equal(status({ updated_at: "2026-12-28T08:00:00Z" }), "seasonal_likely_closed");
  assert.equal(status({ source: "seasonal", status: "unknown" }), "seasonal_likely_closed");
  assert.equal(status({}, 7), "unknown");
});

test("the pass request says nothing about the route", async () => {
  const reports = await fetchPassReports({
    apiBase: "https://relay.example",
    fetchImpl: async (url) => {
      assert.equal(String(url), "https://relay.example/api/v1/passes/status");
      return { ok: true, json: async () => ({ passes: [{ id: "stelvio" }] }) };
    },
  });
  assert.equal(reports.get("stelvio").id, "stelvio");
});

const clubPlan = {
  rideName: "Alps tour",
  createdAt: "2026-12-30T12:00:00Z",
  stops: [
    { name: "Start", longitude: 0, latitude: 45 },
    { name: "Fuel & food", longitude: 0.5, latitude: 45, kind: "fuel" },
    { name: "Finish", longitude: 1, latitude: 45 },
  ],
  routeCoordinates: line([0, 45], [1, 45], 500),
  backupFuelStops: [
    { name: "Total", longitude: 0.6, latitude: 45, forStop: "Fuel & food" },
  ],
};

test("Club GPX carries stops, a bounded route and the full track", () => {
  const gpx = buildGpx({ ...clubPlan, club: true });
  assert.equal(clubGpxFileName("Alps tour"), "alps-tour-club.gpx");
  assert.equal(gpx.match(/<trkpt /g).length, 501);
  const routePoints = gpx.match(/<rtept /g).length;
  assert.ok(routePoints > 20 && routePoints <= CLUB_GPX_MAXIMUM_ROUTE_POINTS);
  assert.ok(gpx.indexOf("<wpt ") < gpx.indexOf("<rte>"));
  assert.ok(gpx.indexOf("</rte>") < gpx.indexOf("<trk>"));
  const longitudes = [...gpx.matchAll(/<rtept [^>]*lon="([^"]+)"/g)].map(([, value]) => Number(value));
  assert.deepEqual(longitudes, [...longitudes].sort((first, second) => first - second));
  assert.match(gpx, /<rtept [^>]*><name>Fuel &amp; food<\/name><\/rtept>/);
});

test("a tour with more stops than a sat nav takes is still bounded", () => {
  const stops = Array.from({ length: 45 }, (_, index) => ({
    name: `Stop ${index}`,
    longitude: index / 44,
    latitude: 45,
  }));
  const gpx = buildGpx({ ...clubPlan, stops, club: true });
  assert.equal(gpx.match(/<rtept /g).length, CLUB_GPX_MAXIMUM_ROUTE_POINTS);
  assert.match(gpx, /<name>Stop 0<\/name><\/rtept>/);
  assert.match(gpx, /<name>Stop 44<\/name><\/rtept>/);
});

test("backup fuel is marked so importers show it without routing to it", () => {
  const gpx = buildGpx(clubPlan);
  assert.match(gpx, /<name>Backup fuel: Total<\/name>/);
  assert.match(gpx, /<extensions><tec:alert kind="contingency-fuel" \/><\/extensions>/);
  assert.doesNotMatch(gpx, /<rte>/);
  assert.doesNotMatch(buildGpx({ ...clubPlan, backupFuelStops: [] }), /contingency-fuel/);
});

test("the home page quotes the number of countries the planner knows", async () => {
  const { readFile } = await import("node:fs/promises");
  const read = (name) => readFile(new URL(name, import.meta.url), "utf8");
  const { countries } = JSON.parse(await read("./data/country-rules.json"));
  const count = Array.isArray(countries) ? countries.length : Object.keys(countries).length;
  assert.match(await read("./index.html"), new RegExp(`Road rules for ${count} countries`));
});
