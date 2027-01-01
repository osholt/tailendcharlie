import assert from "node:assert/strict";
import test from "node:test";

import {
  decodeCustomPlaces,
  decodePlannerDraft,
  encodePlannerDraft,
  MAXIMUM_CUSTOM_PLACES,
  PLANNER_DRAFT_MAX_AGE,
  upsertCustomPlace,
} from "./planner-storage.mjs";

const now = Date.UTC(2026, 6, 22, 12);
const validDraft = {
  rideName: "Sunday loop",
  stops: [
    { id: 1, name: "Start", longitude: -2.5, latitude: 51.5 },
    { id: 2, name: "Garage", longitude: -2.2, latitude: 51.7, kind: "fuel" },
  ],
  shapingPoints: [
    { id: 1, segmentStartId: 1, longitude: -2.35, latitude: 51.6 },
  ],
  markerReview: {
    rejected: [
      {
        id: "maneuver-3",
        longitude: -2.35,
        latitude: 51.6,
        label: "Turn left marker",
      },
    ],
    added: [
      {
        id: "geometry-2",
        longitude: -2.34,
        latitude: 51.61,
        label: "Added junction",
      },
    ],
  },
  routeCoordinates: [
    [-2.5, 51.5],
    [-2.2, 51.7],
  ],
  routeDistance: 24_000,
  routeDuration: 1_800,
  routeBendScore: 28.4,
  routeStyle: "twisty",
  avoidMotorways: true,
  avoidMajorRoads: false,
  avoidTolls: true,
  avoidFerries: false,
  avoidUnsurfacedByways: false,
  bikerLayerVisible: false,
  twistyLayerVisible: true,
  mountainPassLayerVisible: false,
  goodRoadLayerVisible: true,
};

test("planner drafts round-trip all locally saved route work", () => {
  assert.deepEqual(
    decodePlannerDraft(encodePlannerDraft(validDraft, now), { now }),
    { savedAt: now, ...validDraft },
  );
});

test("planner drafts reject expired or malformed browser data", () => {
  assert.equal(
    decodePlannerDraft(
      encodePlannerDraft(validDraft, now - PLANNER_DRAFT_MAX_AGE - 1),
      { now },
    ),
    null,
  );
  assert.equal(
    decodePlannerDraft(
      encodePlannerDraft(
        {
          ...validDraft,
          stops: [{ id: 1, name: "Bad", longitude: 500, latitude: 0 }],
        },
        now,
      ),
      { now },
    ),
    null,
  );
  assert.equal(decodePlannerDraft("not json", { now }), null);
});

test("drafts saved before byways were remembered keep them avoided", () => {
  const { avoidUnsurfacedByways: _, ...older } = validDraft;
  assert.equal(
    decodePlannerDraft(encodePlannerDraft(older, now), { now }).avoidUnsurfacedByways,
    true,
  );
});

test("custom places can be added, edited and safely read back", () => {
  const place = { id: "a", name: " Dave's garage ", note: "Has a lathe", longitude: -2, latitude: 51 };
  const added = upsertCustomPlace([], place);
  assert.equal(added[0].name, "Dave's garage");
  const edited = upsertCustomPlace(added, { ...place, name: "Dave's" });
  assert.equal(edited.length, 1);
  assert.equal(edited[0].name, "Dave's");
  assert.deepEqual(decodeCustomPlaces(JSON.stringify(edited)), edited);
  assert.throws(() => upsertCustomPlace([], { ...place, name: " " }), /name/);
  const full = Array.from({ length: MAXIMUM_CUSTOM_PLACES }, (_, index) => ({
    ...place,
    id: String(index),
  }));
  assert.throws(() => upsertCustomPlace(full, place), /up to 200/);
});

test("damaged custom places are dropped without losing the good ones", () => {
  assert.deepEqual(decodeCustomPlaces("not json"), []);
  assert.deepEqual(decodeCustomPlaces(null), []);
  const good = { id: "a", name: "Cafe", note: "", longitude: -2, latitude: 51 };
  assert.deepEqual(
    decodeCustomPlaces(
      JSON.stringify([good, { ...good }, { id: "b", name: "Nowhere" }, { ...good, id: "c", latitude: 200 }]),
    ),
    [good],
  );
});
