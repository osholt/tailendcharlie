import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

import {
  defaultFuelSettings,
  describeBackup,
  fetchRoutePrices,
  formatRange,
  formatSaving,
  formatUnitPrice,
  mergeStationReports,
  normaliseFuelSettings,
  parseChargers,
  parseFuelPrices,
  planFuelStops,
  resolveFuelRange,
  routePriceTiles,
  stationsForGrade,
} from "./planner-fuel.mjs";

const NOW = Date.parse("2026-12-30T12:00:00Z");
const KM = 1 / 111.195; // degrees of latitude

// A straight road due north, so a station's latitude is its place on the route.
function road(totalKm, stepKm = 2) {
  return Array.from({ length: totalKm / stepKm + 1 }, (_, index) => [
    -2,
    51 + index * stepKm * KM,
  ]);
}

function station(id, alongKm, { offKm = 0.1, price, currency = "GBP", ...rest } = {}) {
  const latitude = 51 + alongKm * KM;
  return {
    id,
    name: id,
    latitude,
    longitude: -2 + (offKm * KM) / Math.cos((latitude * Math.PI) / 180),
    gradeRecorded: true,
    price: price == null ? null : { amount: price, currency, reportedAt: NOW },
    ...rest,
  };
}

const range = (limitingKm, reserveKm = limitingKm * 0.15) => ({
  limitingKm,
  reserveKm,
  safeKm: limitingKm - reserveKm,
});
const ids = (plan) => plan.legs.map(({ primary }) => primary.station.id);

test("a group plans around its shortest tank, less a 15% reserve", () => {
  const resolved = resolveFuelRange(
    normaliseFuelSettings({
      mode: "group",
      bikes: [
        { name: "Tourer", rangeKm: 340 },
        { name: "Sportster", rangeKm: 200 },
        { name: "No range yet" },
      ],
    }),
  );
  assert.equal(resolved.limitingKm, 200);
  assert.equal(resolved.reserveKm, 30);
  assert.equal(resolved.safeKm, 170);
  assert.equal(resolved.limitedBy, "Sportster");
  assert.equal(resolved.bikeCount, 2);
});

test("an explicit reserve is honoured and an impossible one is refused", () => {
  const settings = { ...defaultFuelSettings(), soloRangeKm: 200, reserveKm: 50 };
  assert.equal(resolveFuelRange(settings).safeKm, 150);
  assert.throws(() => resolveFuelRange({ ...settings, reserveKm: 180 }), /reserve is too large/);
  assert.throws(() => resolveFuelRange(defaultFuelSettings()), /tank range/);
  assert.throws(
    () => resolveFuelRange({ ...defaultFuelSettings(), mode: "group" }),
    /at least one bike/,
  );
});

test("saved settings are bounded before use", () => {
  const settings = normaliseFuelSettings({
    soloRangeKm: 99_999,
    reserveKm: -4,
    grade: "rocket",
    strategy: "constructor",
    bikes: [{ name: "x".repeat(200), rangeKm: "180" }],
  });
  assert.equal(settings.soloRangeKm, null);
  assert.equal(settings.reserveKm, null);
  assert.equal(settings.grade, "e10");
  assert.equal(settings.strategy, "balanced");
  assert.equal(settings.bikes[0].name.length, 40);
  assert.equal(settings.bikes[0].rangeKm, 180);
  assert.deepEqual(normaliseFuelSettings("junk"), defaultFuelSettings());
});

test("a route inside one safe tank needs no stop", () => {
  const plan = planFuelStops({
    coordinates: road(150),
    stations: [station("a", 70)],
    range: range(200),
  });
  assert.equal(plan.needed, false);
  assert.deepEqual(plan.legs, []);
});

test("no leg goes past the safe range when stations allow it", () => {
  const plan = planFuelStops({
    coordinates: road(600),
    stations: [40, 90, 150, 165, 230, 300, 330, 410, 480, 495, 560].map((km) =>
      station(`s${km}`, km),
    ),
    range: range(200),
  });
  assert.ok(plan.legs.length >= 3);
  for (const leg of plan.legs) {
    assert.ok(leg.legKm <= plan.range.safeKm);
    assert.equal(leg.usesReserve, false);
  }
  assert.ok(plan.finalLegKm <= plan.range.safeKm);
  assert.equal(plan.warning, null);
});

test("every primary has a different, reachable backup", () => {
  const plan = planFuelStops({
    coordinates: road(600),
    stations: [140, 150, 160, 290, 300, 310, 440, 450, 460, 550].map((km) =>
      station(`s${km}`, km),
    ),
    range: range(200),
  });
  const primaries = new Set(ids(plan));
  for (const leg of plan.legs) {
    assert.ok(leg.backup, `${leg.primary.station.id} has a backup`);
    assert.ok(!primaries.has(leg.backup.station.id));
    assert.ok(leg.backup.inboundKm - leg.startKm <= plan.range.limitingKm);
  }
});

test("a second record for the same forecourt is not a backup", () => {
  const plan = planFuelStops({
    coordinates: road(250),
    stations: [station("a", 150), station("a-again", 150.05)],
    range: range(200),
  });
  assert.equal(plan.legs.length, 1);
  assert.equal(plan.legs[0].backup, null);
});

test("a backup out of reach once the primary is found shut says so", () => {
  const plan = planFuelStops({
    coordinates: road(260),
    stations: [station("early", 60), station("late", 165)],
    range: range(200),
    strategy: "detour",
  });
  assert.deepEqual(ids(plan), ["late"]);
  assert.equal(plan.legs[0].backup.station.id, "early");
  assert.equal(plan.legs[0].backup.relation, "decide-early");
  assert.match(describeBackup(plan.legs[0].backup, "mi"), /Fill up here if you doubt/);
});

test("saving on fuel passes the dear motorway pump for a cheaper one in range", () => {
  const stations = [
    station("Moto services", 160, { price: 171.9 }),
    station("Village garage", 140, { offKm: 1.2, price: 142.9 }),
  ];
  const options = { coordinates: road(260), stations, range: range(200) };
  const plan = planFuelStops({ ...options, strategy: "save" });
  assert.deepEqual(ids(plan), ["Village garage"]);
  const { saving, highestPrice } = plan.legs[0];
  assert.equal(highestPrice, 171.9);
  assert.equal(Math.round(saving.minor), 406); // 14 litres at 29p
  assert.equal(formatSaving(saving), "£4.06");
  assert.deepEqual(ids(planFuelStops({ ...options, strategy: "detour" })), ["Moto services"]);
});

test("without prices a named motorway services gives way to an ordinary forecourt", () => {
  const plan = planFuelStops({
    coordinates: road(260),
    stations: [station("Moto", 160), station("Shell", 150)],
    range: range(200),
  });
  assert.deepEqual(ids(plan), ["Shell"]);
  assert.equal(plan.usedLivePrices, false);
  assert.equal(plan.legs[0].saving, null);
});

test("savings never compare two currencies", () => {
  const plan = planFuelStops({
    coordinates: road(260),
    stations: [
      station("gb", 150, { price: 140 }),
      station("fr", 155, { price: 190, currency: "EUR" }),
    ],
    range: range(200),
    strategy: "save",
  });
  assert.equal(plan.legs[0].saving, null);
});

test("a closed station is never used", () => {
  const plan = planFuelStops({
    coordinates: road(260),
    stations: [station("shut", 160, { closed: true }), station("open", 120)],
    range: range(200),
  });
  assert.deepEqual(ids(plan), ["open"]);
  assert.equal(plan.legs[0].backup, null);
});

test("a stretch with no fuel is reported, never papered over", () => {
  const reserve = planFuelStops({
    coordinates: road(260),
    stations: [station("only", 185)],
    range: range(200),
  });
  assert.equal(reserve.legs[0].usesReserve, true);

  const gap = planFuelStops({
    coordinates: road(600),
    stations: [station("near", 100)],
    range: range(200),
  });
  assert.deepEqual(ids(gap), ["near"]);
  assert.equal(gap.warning.kind, "gap");
  assert.ok(Math.abs(gap.warning.fromKm - 100) < 1);
  assert.equal(planFuelStops({ coordinates: road(600), stations: [], range: range(200) }).warning.kind, "gap");
});

test("an out-and-back route can refuel at the same place twice", () => {
  const out = road(200);
  const plan = planFuelStops({
    coordinates: [...out, ...out.slice(0, -1).reverse()],
    stations: [station("a", 140), station("b", 100)],
    range: range(200),
  });
  assert.equal(plan.warning, null);
  assert.ok(plan.legs.length >= 2);
  assert.ok(plan.legs.every((leg) => leg.legKm <= plan.range.safeKm));
});

test("price boxes are shared grid squares, within the relay's limits", () => {
  const tiles = routePriceTiles(road(120));
  assert.ok(tiles.length > 1);
  for (const tile of tiles) {
    assert.equal(tile.north - tile.south, 0.5);
    assert.equal(tile.east - tile.west, 0.75);
    assert.equal(Number.isInteger(tile.south / 0.5), true);
    assert.equal(Number.isInteger(tile.west / 0.75), true);
  }
});

const pricePayload = (overrides = {}, source = {}) => ({
  schemaVersion: 1,
  sources: [
    {
      id: "uk",
      attribution: "Fuel Finder",
      currency: "GBP",
      checkedAt: "2026-12-30T11:45:00Z",
      reportErrorUrl: "https://example.org/report",
      ...source,
    },
  ],
  stations: [
    {
      id: "1",
      source: "uk",
      lat: 51,
      lon: -2,
      brand: "Shell",
      prices: { e10: { minorPerLitre: 142.9, reportedAt: "2026-12-29T09:00:00Z", ...overrides } },
    },
  ],
});

test("only current, dated prices are used", () => {
  const read = (...args) => parseFuelPrices(pricePayload(...args), "e10", NOW).reports[0].price;
  assert.equal(read().amount, 142.9);
  assert.equal(read({}, { checkedAt: "2026-12-30T10:00:00Z" }), null);
  assert.equal(read({ reportedAt: "2026-10-01T09:00:00Z" }), null);
  assert.equal(read({ effectiveAt: "2026-12-31T09:00:00Z" }), null);
  assert.equal(read({ minorPerLitre: 0 }), null);
  assert.equal(parseFuelPrices(pricePayload(), "diesel", NOW).reports[0].price, null);
  assert.throws(() => parseFuelPrices({ schemaVersion: 2 }, "e10", NOW), /Unsupported/);
});

test("chargers need a matching connector and a fresh fault before being ruled out", () => {
  const payload = (connector, checkedAt = NOW / 1000 - 60) => ({
    schemaVersion: 1,
    sources: [{ id: "op", attribution: "Operator" }],
    locations: [
      {
        id: "1",
        source: "op",
        lat: 51,
        lon: -2,
        checkedAt,
        connectors: [
          {
            type: 1,
            status: "AVAILABLE",
            kilowatts: 7,
            pencePerKwh: 45,
            priceCheckedAt: NOW / 1000 - 3600,
            ...connector,
          },
        ],
      },
    ],
  });
  const [open] = parseChargers(payload({}), "type2", NOW).reports;
  assert.equal(open.available, true);
  assert.equal(open.price.amount, 45);
  assert.deepEqual(parseChargers(payload({}), "ccs", NOW).reports, []);
  assert.equal(parseChargers(payload({ status: "OUTOFORDER" }), "type2", NOW).reports[0].closed, true);
  const stale = parseChargers(payload({ status: "OUTOFORDER" }, NOW / 1000 - 900), "type2", NOW);
  assert.equal(stale.reports[0].closed, false);
});

test("a price joins the bundled station beside it and otherwise adds a station", () => {
  const bundled = [station("osm", 10)];
  const nearby = { ...station("price:1", 10.03, { price: 140 }), closed: false };
  const elsewhere = { ...station("price:2", 50, { price: 150 }), closed: false };
  const merged = mergeStationReports(bundled, [nearby, elsewhere]);
  assert.equal(merged.length, 2);
  assert.equal(merged[0].id, "osm");
  assert.equal(merged[0].price.amount, 140);
  assert.equal(merged[1].id, "price:2");
  assert.equal(bundled[0].price, null);
});

test("an unavailable price service costs one request and never throws", async () => {
  let requests = 0;
  const result = await fetchRoutePrices({
    apiBase: "https://relay.example",
    tiles: routePriceTiles(road(300)),
    grade: "e10",
    fetchImpl: async () => {
      requests += 1;
      return { ok: false, status: 503 };
    },
  });
  assert.equal(requests, 1);
  assert.deepEqual(result.reports, []);
  assert.equal(result.complete, false);
});

test("price requests carry only a grid box", async () => {
  const urls = [];
  const result = await fetchRoutePrices({
    apiBase: "https://relay.example",
    tiles: routePriceTiles(road(120)),
    grade: "e10",
    now: () => NOW,
    fetchImpl: async (url) => {
      urls.push(url);
      return { ok: true, json: async () => pricePayload() };
    },
  });
  assert.equal(result.complete, true);
  assert.equal(result.reports.length, 1);
  assert.equal(result.sources[0].attribution, "Fuel Finder");
  for (const url of urls) {
    assert.equal(url.pathname, "/api/v1/fuel/prices");
    assert.deepEqual([...url.searchParams.keys()], ["west", "south", "east", "north"]);
  }
});

test("the bundled catalogue loads and leaves out stations known not to sell the grade", async () => {
  const catalogue = JSON.parse(
    await readFile(new URL("data/fuel-stations.json", import.meta.url), "utf8"),
  );
  assert.match(catalogue.attribution, /OpenStreetMap/);
  const e5 = stationsForGrade(catalogue, { grade: "e5" });
  assert.ok(e5.length > 5_000);
  assert.ok(e5.every(({ latitude }) => latitude > 48 && latitude < 62));
  assert.ok(stationsForGrade(catalogue, { grade: "electric", connector: "ccs" }).length > 500);
  const small = {
    schemaVersion: 1,
    fuel: [
      [5100000, -200000, "Sells it", 1, 0],
      [5100000, -200100, "Does not", 0, 1],
      [5100000, -200200, "", 0, 0],
    ],
  };
  assert.deepEqual(
    stationsForGrade(small, { grade: "e10" }).map(({ name, gradeRecorded }) => [name, gradeRecorded]),
    [
      ["Sells it", true],
      ["Fuel station", false],
    ],
  );
});

test("distances and prices read the way a rider expects", () => {
  assert.equal(formatRange(160.9344, "mi"), "100 mi");
  assert.equal(formatRange(5, "km"), "5 km");
  assert.equal(formatUnitPrice({ amount: 142.9, currency: "GBP" }), "142.9p a litre");
  assert.equal(formatUnitPrice({ amount: 179.9, currency: "EUR" }), "€1.799 a litre");
  assert.equal(formatUnitPrice({ amount: 45, currency: "GBP" }, true), "45.0p a kWh");
});
