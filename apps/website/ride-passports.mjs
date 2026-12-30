import {
  ARCHIVE_2026,
  BIKER_PLACES,
  bikerPlaceKey,
  distanceBetweenPlaces,
} from "./biker-places.mjs?v=677b35c8";

import { PASSES } from "./passport-passes.mjs?v=3de92ef9";

export const PASSPORT_KEY = "tec.ride-passports.v1";

export function today(date = new Date()) {
  const local = new Date(date.getTime() - date.getTimezoneOffset() * 60000);
  return local.toISOString().slice(0, 10);
}

export function readPreferences(text) {
  let saved;
  try {
    saved = JSON.parse(text);
  } catch {
    /* New or unreadable storage. */
  }
  const strings = (value) =>
    Array.isArray(value) ? value.filter((v) => typeof v === "string") : [];
  const validRange = ({ start, end }) =>
    (!start && !end) ||
    (typeof start === "string" &&
      typeof end === "string" &&
      start <= end &&
      [start, end].every(
        (day) => /^\d{4}-\d{2}-\d{2}$/.test(day) && Number.isFinite(Date.parse(day)),
      ));
  return {
    archive: saved?.archive === true,
    suggest: saved?.suggest === true,
    joined: strings(saved?.joined),
    skipped: strings(saved?.skipped),
    lists: Array.isArray(saved?.lists)
      ? saved.lists.filter(
          (p) =>
            typeof p?.id === "string" &&
            p.id.startsWith("local:") &&
            typeof p.name === "string" &&
            Array.isArray(p.keys) &&
            validRange(p),
        )
      : [],
  };
}

export function catalogue(preferences, saved) {
  const cafes = BIKER_PLACES.filter((p) => p.category === "cafe");
  const mine = saved.map((p) => ({ ...p, category: "personal" }));
  const passes = PASSES.map((p) => ({ ...p, category: "pass", address: "Mountain pass" }));
  const available = new Map(
    [...BIKER_PLACES, ...mine, ...passes].map((p) => [bikerPlaceKey(p), p]),
  );
  const lists = [
    ...preferences.lists.map((p) => ({
      ...p,
      custom: true,
      stops: [...new Set(p.keys)].map((k) => available.get(k)).filter(Boolean),
    })),
    { id: "cafes", name: "Café stops", stops: cafes },
    { id: "passes", name: "Mountain passes", stops: passes },
    { id: "saved", name: "My places", stops: mine },
    {
      id: "summer-27",
      name: "TEC summer café challenge",
      start: "2027-06-01",
      end: "2027-08-31",
      stops: cafes,
    },
    {
      id: "brew-26",
      name: "Bike + Brew 2026",
      start: "2026-04-01",
      end: "2026-09-30",
      archive: true,
      stops: ARCHIVE_2026,
    },
  ];
  return { available, lists };
}

export const within = (list, day) =>
  (!list?.start || list.start <= day) && (!list?.end || day <= list.end);

export function visitIndex(keys) {
  const visits = new Map();
  for (const [key, day] of keys) {
    if (!visits.has(key)) visits.set(key, []);
    visits.get(key).push(day);
  }
  for (const days of visits.values()) days.sort().reverse();
  return visits;
}

export function lastVisit(visits, place, list) {
  return visits.get(bikerPlaceKey(place))?.find((day) => within(list, day)) ?? "";
}

export function progress(visits, list) {
  const total = list.stops.length;
  const count = list.stops.filter((p) => lastVisit(visits, p, list)).length;
  const ratio = total ? (100 * count) / total : 0;
  const percent =
    ratio > 0 && ratio < 1 ? "<1" : ratio > 99 && ratio < 100 ? ">99" : Math.round(ratio);
  return { count, total, label: `${count}/${total} · ${percent}%` };
}

export function candidates({ start, lists, visits, preferences, day = today() }) {
  const results = new Map();
  if (!start || !preferences.suggest) return [];
  for (const list of lists) {
    if (list.archive || !preferences.joined.includes(list.id) || !within(list, day)) continue;
    for (const place of list.stops) {
      const key = bikerPlaceKey(place);
      if (
        place.archived ||
        results.has(key) ||
        preferences.skipped.includes(key) ||
        lastVisit(visits, place, list)
      )
        continue;
      const distance = distanceBetweenPlaces(start, place);
      if (distance >= 250) results.set(key, { place, distance, list });
    }
  }
  return [...results.values()].sort((a, b) => a.distance - b.distance);
}

// Primary keys alone drive the map and completion counts. Read photo blobs
// only when opening a single visit. Changing the day is one atomic write.
export function createJournal() {
  let opening;
  async function database() {
    if (!opening) {
      opening = new Promise((resolve, reject) => {
        const request = indexedDB.open(PASSPORT_KEY, 1);
        request.onupgradeneeded = () => request.result.createObjectStore("visits");
        request.onerror = () => reject(request.error);
        request.onsuccess = () => {
          const db = request.result;
          db.onversionchange = () => {
            db.close();
            opening = null;
          };
          resolve(db);
        };
      });
      opening.catch(() => {
        opening = null;
      });
    }
    return opening;
  }
  async function run(mode, operation) {
    const db = await database();
    return new Promise((resolve, reject) => {
      const tx = db.transaction("visits", mode);
      tx.onabort = () => reject(tx.error);
      const request = operation(tx.objectStore("visits"));
      tx.oncomplete = () => resolve(request.result);
    });
  }
  return {
    index: async () => visitIndex(await run("readonly", (table) => table.getAllKeys())),
    entry: (key, day) => run("readonly", (table) => table.get([key, day])),
    save(key, day, record, original) {
      if (!day || day > today()) throw new Error("Choose today or an earlier day.");
      return run("readwrite", (table) => {
        if (original === day) return table.put(record, [key, day]);
        if (original) table.delete([key, original]);
        return table.add(record, [key, day]);
      });
    },
    remove: (key, day) => run("readwrite", (table) => table.delete([key, day])),
    clear: () => run("readwrite", (table) => table.clear()),
  };
}
