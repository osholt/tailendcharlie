import assert from "node:assert/strict";
import test from "node:test";
import {
  bikerPlaceKey,
  bikerPlacesGeoJson,
  ARCHIVE_2026,
  BIKER_PLACES,
  visiblePlaces,
} from "./biker-places.mjs";
import {
  candidates,
  catalogue,
  lastVisit,
  progress,
  readPreferences,
  today,
  visitIndex,
} from "./ride-passports.mjs";

const cafe = BIKER_PLACES.find((p) => p.category === "cafe");
const id = bikerPlaceKey(cafe);

test("visits use calendar days, and one venue contributes once per eligible season", () => {
  assert.equal(today(new Date(2026, 3, 1, 0, 1)), "2026-04-01");
  const list = { start: "2026-04-01", end: "2026-09-30", stops: [cafe] };
  const outside = [
    [id, "2026-03-31"],
    [id, "2026-10-01"],
  ];
  assert.equal(progress(visitIndex(outside), list).label, "0/1 · 0%");
  const visits = visitIndex([...outside, [id, "2026-04-01"], [id, "2026-09-30"]]);
  assert.equal(lastVisit(visits, cafe, list), "2026-09-30");
  assert.equal(lastVisit(visits, cafe), "2026-10-01");
  assert.equal(progress(visits, list).label, "1/1 · 100%");
  assert.equal(progress(visits, { stops: [] }).label, "0/0 · 0%");
});

test("the archive is independent, starts disabled and never contributes a ride", () => {
  const preferences = readPreferences(null);
  assert.equal(preferences.archive, false);
  assert.equal(preferences.suggest, false);
  assert.equal(visiblePlaces(false, true).length, 291);
  const { lists, available } = catalogue(preferences, []);
  const archive = lists.find((l) => l.archive);
  const archiveOnly = archive.stops.find((p) => !available.has(bikerPlaceKey(p)));
  assert.ok(archiveOnly);
  assert.equal(lists.find((l) => l.id === "passes").stops.length, 37);
  assert.equal(
    progress(visitIndex([[bikerPlaceKey(archiveOnly), "2026-05-01"]]), archive).label,
    "1/291 · <1%",
  );
  const place = visiblePlaces(true, true).find((p) => bikerPlaceKey(p) === id);
  assert.equal(place.archived, undefined);
  const pin = bikerPlacesGeoJson([place], () => "2026-07-05").features[0];
  assert.equal(pin.properties.key, id);
  assert.equal(pin.properties.visited, "2026-07-05");
  assert.equal(pin.properties.archived, false);
  const sharedId = ARCHIVE_2026.find((p) => bikerPlaceKey(p) === id);
  assert.ok(sharedId);
  const prefs = { ...preferences, suggest: true, archive: true, joined: [archive.id, "bad"] };
  const start = { latitude: 51.45, longitude: -2.6 };
  assert.deepEqual(
    candidates({
      preferences: prefs,
      start,
      lists: [archive, { id: "bad", stops: [archiveOnly] }],
      visits: new Map(),
      day: "2026-04-10",
    }),
    [],
  );
});

test("personal stops keep their own ID after a move, and deleted stops leave no coordinates", () => {
  const place = { id: "abc", name: "Coffee", latitude: 51, longitude: -2, own: true };
  const key = bikerPlaceKey(place);
  const preferences = readPreferences(
    JSON.stringify({ lists: [{ id: "local:r", name: "Ride", keys: [key, key, "deleted"] }] }),
  );
  const { lists } = catalogue(preferences, [{ ...place, latitude: 50 }]);
  assert.equal(lists[0].stops.length, 1);
  assert.equal(lists[0].stops[0].latitude, 50);
  assert.equal(progress(visitIndex([[key, "2026-05-01"]]), lists[0]).label, "1/1 · 100%");
  assert.equal(catalogue(preferences, []).lists[0].stops.length, 0);
});

test("opt-in suggestions select only joined, active, outstanding stops by distance", () => {
  const start = { latitude: 51, longitude: -2 };
  const stops = [0.0001, 0.1, 0.04, 0.01, 0.02].map((d, i) => ({
    ...start,
    sourceId: i,
    latitude: 51 + d,
  }));
  const first = { id: "a", start: "2027-06-01", end: "2027-08-31", stops };
  const lists = [first, { id: "b", stops: [stops[2]] }, { id: "c", stops: [stops[3]] }];
  const preferences = {
    ...readPreferences(null),
    joined: ["a", "b"],
    skipped: [bikerPlaceKey(stops[3])],
  };
  const visits = visitIndex([
    [bikerPlaceKey(stops[4]), "2027-06-01"],
    [bikerPlaceKey(stops[1]), "2026-06-01"],
  ]);
  const choices = (day) =>
    candidates({ start, lists, visits, preferences, day }).map((p) => p.place.sourceId);
  assert.deepEqual(choices("2027-06-01"), []);
  preferences.suggest = true;
  assert.deepEqual(choices("2027-06-01"), [2, 1]);
  assert.deepEqual(choices("2027-08-31"), [2, 1]);
  assert.deepEqual(choices("2027-09-01"), [2]);
  assert.deepEqual(choices("2027-05-31"), [2]);
  assert.deepEqual(candidates({ lists, preferences, visits }), []);
});
