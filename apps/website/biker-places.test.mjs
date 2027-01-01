import assert from "node:assert/strict";
import test from "node:test";

import {
  BIKER_PLACES,
  ARCHIVE_2026,
  visiblePlaces,
  bikerPlaceKey,
  bikerPlacesGeoJson,
  distanceBetweenPlaces,
  normalizePlaceQuery,
  searchBikerPlaces,
  sortBikerPlaces,
} from "./biker-places.mjs";

test("place normalisation tolerates apostrophes and ampersands", () => {
  assert.equal(normalizePlaceQuery("King's Oak"), normalizePlaceQuery("Kings Oak"));
  assert.equal(normalizePlaceQuery("Leather & Lace"), normalizePlaceQuery("Leather and Lace"));
});

test("catalogue finds biker stops using common name variants", () => {
  assert.equal(searchBikerPlaces("Chopper's Cafe")[0].name, "Choppers Cafe");
  assert.equal(
    searchBikerPlaces("Leather and Lace near Taunton")[0].name,
    "Leather & Lace Bar and Grill",
  );
  assert.equal(searchBikerPlaces("Kings Oak")[0].name, "King's Oak Academy car park");
});

test("every catalogue entry has a directly mappable location", () => {
  assert.ok(BIKER_PLACES.every((place) => !place.archived && !place.source));
  assert.equal(ARCHIVE_2026.length, 291);
  assert.ok(ARCHIVE_2026.every((place) => place.archived));
  assert.deepEqual(visiblePlaces(true, false), BIKER_PLACES);
  assert.deepEqual(visiblePlaces(false, true), ARCHIVE_2026);
  assert.equal(visiblePlaces(false, false).length, 0);
  assert.equal(searchBikerPlaces("Allscott").length, 0);
  const combined = visiblePlaces(true, true);
  assert.equal(combined.length, 294);
  assert.equal(combined.length, new Set(combined.map(bikerPlaceKey)).size);
  assert.equal(combined.filter((p) => p.sourceId === 2667).length, 1);
  for (const withdrawnName of [
    "Blackham Station Cafe",
    "Garw Cafe",
    "Highway 39 Cafe and Lounge",
    "The View Coffee Shop",
  ]) {
    assert.ok(
      !combined.some((place) => place.name === withdrawnName),
      `${withdrawnName} should stay excluded while absent from the current event map`,
    );
  }
  assert.ok(
    !combined.some((place) => place.latitude === 51.07752 && place.longitude === -1.48757),
    "The withdrawn Hampshire Crown Inn location should stay excluded",
  );
  const coordinateKeys = new Set();
  for (const place of combined) {
    assert.ok(Number.isFinite(place.latitude), `${place.name} needs a latitude`);
    assert.ok(Number.isFinite(place.longitude), `${place.name} needs a longitude`);
    assert.ok(place.latitude >= -90 && place.latitude <= 90);
    assert.ok(place.longitude >= -180 && place.longitude <= 180);
    const coordinateKey = `${place.latitude},${place.longitude}`;
    assert.ok(!coordinateKeys.has(coordinateKey), `${place.name} duplicates another map point`);
    coordinateKeys.add(coordinateKey);
    if (place.source) {
      assert.match(place.sourceUrl, /^https:\/\/ukbikercafes\.co\.uk\//);
      assert.match(place.googleMapUrl, /^https:\/\/www\.google\.com\/maps\/d\//);
    }
  }

  const geoJson = bikerPlacesGeoJson();
  assert.equal(geoJson.features.length, BIKER_PLACES.length);
  assert.deepEqual(geoJson.features[0].geometry.coordinates, [
    BIKER_PLACES[0].longitude,
    BIKER_PLACES[0].latitude,
  ]);
});

test("catalogue browsing sorts by name, distance, or road time", () => {
  const places = [
    { sourceId: 2, name: "Zulu", latitude: 51.5, longitude: -2.5 },
    { sourceId: 1, name: "Alpha", latitude: 51.51, longitude: -2.5 },
  ];
  const start = { latitude: 51.5005, longitude: -2.5 };

  assert.deepEqual(
    sortBikerPlaces(places).map((place) => place.name),
    ["Alpha", "Zulu"],
  );
  assert.deepEqual(
    sortBikerPlaces(places, "distance", start).map((place) => place.name),
    ["Zulu", "Alpha"],
  );
  assert.ok(distanceBetweenPlaces(start, places[0]) < distanceBetweenPlaces(start, places[1]));
  assert.deepEqual(
    sortBikerPlaces(
      places,
      "duration",
      start,
      new Map([
        [bikerPlaceKey(places[0]), 900],
        [bikerPlaceKey(places[1]), 600],
      ]),
    ).map((place) => place.name),
    ["Alpha", "Zulu"],
  );
});
