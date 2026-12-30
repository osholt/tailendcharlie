/// Bike profile, country brief and mountain passes for the browser planner.
///
/// Rule data comes from data/country-rules.json, generated from the app's own
/// registry by scripts/export-web-country-rules.mjs. Class, emissions and
/// suitability names match apps/mobile/lib/domain/bike_profile.dart.
import { lineKm } from "./planner-fuel.mjs?v=37eb0dfc";

export const BIKE_CLASSES = Object.freeze({
  moped50: "50 cc or less",
  light125: "51 to 125 cc",
  mid250: "126 to 250 cc",
  standard: "Over 250 cc",
  large400Plus: "400 cc or more",
});

export const EMISSIONS = Object.freeze({
  zeroEmission: "Zero emission",
  euro5Plus: "Euro 5+",
  euro4: "Euro 4",
  euro3: "Euro 3",
  preEuro3: "Pre-Euro 3",
});

export const ROAD_SUITABILITY = Object.freeze({
  mainPavedRoads: "Main paved roads",
  twistyBRoads: "Twisty B-roads",
  narrowLanesOk: "Narrow lanes OK",
  gravelAdventureOk: "Gravel OK",
});

const NOISE_LIMIT_TIROL = 95;
const LOW_EMISSION_COUNTRIES = new Set(["FR", "ES", "IT", "BE"]);

export function defaultBikeProfile() {
  return {
    displacementClass: null,
    emissionBadge: null,
    stationaryNoiseDb: null,
    roadSuitability: "twistyBRoads",
    stayOnMainUrbanRoads: false,
  };
}

export function normaliseBikeProfile(raw) {
  const defaults = defaultBikeProfile();
  if (!raw || typeof raw !== "object") return defaults;
  const noise = raw.stationaryNoiseDb == null || raw.stationaryNoiseDb === ""
    ? null
    : Math.round(Number(raw.stationaryNoiseDb));
  return {
    displacementClass: Object.hasOwn(BIKE_CLASSES, raw.displacementClass)
      ? raw.displacementClass
      : null,
    emissionBadge: Object.hasOwn(EMISSIONS, raw.emissionBadge) ? raw.emissionBadge : null,
    stationaryNoiseDb: noise >= 60 && noise <= 130 ? noise : null,
    roadSuitability: Object.hasOwn(ROAD_SUITABILITY, raw.roadSuitability)
      ? raw.roadSuitability
      : defaults.roadSuitability,
    stayOnMainUrbanRoads: raw.stayOnMainUrbanRoads === true,
  };
}

/// Bikes of 125 cc or less stay off motorways everywhere. That is stricter
/// than the law in some countries, and the planner says so.
export function mustAvoidMotorways(displacementClass, countryCode) {
  if (countryCode === "KR") return true;
  if (displacementClass === "moped50" || displacementClass === "light125") return true;
  if (displacementClass === "mid250") return countryCode === "TW" || countryCode === "PH";
  return displacementClass === "standard" && countryCode === "PH";
}

function needsTwoStageTurns(displacementClass, countryCode) {
  if (countryCode === "JP") return displacementClass === "moped50";
  return (
    countryCode === "TW" && ["moped50", "light125", "mid250"].includes(displacementClass)
  );
}

/// The part of the profile that changes routing.
export function bikeRoutingPreferences(profile) {
  return {
    ...(profile.displacementClass ? { bikeClass: profile.displacementClass } : {}),
    ...(profile.roadSuitability !== "twistyBRoads"
      ? { roadSuitability: profile.roadSuitability }
      : {}),
    ...(profile.stayOnMainUrbanRoads ? { stayOnMainUrbanRoads: true } : {}),
  };
}

export function bikeNotices(profile, countryCodes) {
  const visits = new Set(countryCodes);
  const notices = [];
  if (visits.has("AT") && profile.stationaryNoiseDb > NOISE_LIMIT_TIROL) {
    notices.push(
      `Tirol noise ban: your bike is listed at ${profile.stationaryNoiseDb} dB(A). From 15 April to 31 October, some Tirol roads ban motorcycles above ${NOISE_LIMIT_TIROL} dB(A). Check the restricted valleys before you go.`,
    );
  }
  const zones = [...visits].filter((code) => LOW_EMISSION_COUNTRIES.has(code));
  if (zones.length && ["euro3", "preEuro3"].includes(profile.emissionBadge)) {
    notices.push(
      `Low-emission zones: a ${EMISSIONS[profile.emissionBadge]} bike may be kept out of some cities on this route. Look up the ZFE, ZBE, LEZ or ZTL rules for each city you ride into.`,
    );
  }
  for (const [code, name] of [["JP", "Japan"], ["TW", "Taiwan"]]) {
    if (visits.has(code) && needsTwoStageTurns(profile.displacementClass, code)) {
      notices.push(
        `Two-stage turns may apply to your bike class in ${name}. Follow the turn boxes and signs.`,
      );
    }
  }
  if (visits.has("KR")) {
    notices.push("South Korea bans motorcycles from expressways, so this route avoids motorways.");
  }
  if (visits.has("PH") && mustAvoidMotorways(profile.displacementClass, "PH")) {
    notices.push("Philippine expressways need a 400 cc bike or larger. This route avoids motorways.");
  }
  if (visits.has("TW") && profile.displacementClass === "mid250") {
    notices.push("Taiwan keeps bikes of 250 cc or less off freeways. This route avoids motorways.");
  }
  if (["moped50", "light125"].includes(profile.displacementClass)) {
    notices.push(
      "Motorways are avoided for bikes of 125 cc or less. Some countries do allow them, so this is a cautious default.",
    );
  }
  return notices;
}

// -------------------------------------------------------- country lookup

const SMALL_COUNTRIES = new Set(["AD", "GI", "GG", "HK", "IM", "JE", "LI", "MC", "MT", "SG", "SM"]);

/// Point-in-polygon lookup over the app's low-resolution boundaries. Small
/// jurisdictions carry a priority so they win over the country around them.
export function createCountryLookup(geojson) {
  const areas = geojson.features
    .flatMap((feature) => {
      const polygons =
        feature.geometry.type === "Polygon"
          ? [feature.geometry.coordinates]
          : feature.geometry.coordinates;
      return polygons.map((rings) => ({
        code: feature.properties.countryCode,
        priority: feature.properties.priority ?? 0,
        rings,
        box: ringBox(rings[0]),
      }));
    })
    .sort((first, second) => second.priority - first.priority);
  return ([longitude, latitude]) =>
    areas.find(
      ({ box, rings }) =>
        longitude >= box[0] &&
        longitude <= box[2] &&
        latitude >= box[1] &&
        latitude <= box[3] &&
        insideRing(rings[0], longitude, latitude) &&
        !rings.slice(1).some((ring) => insideRing(ring, longitude, latitude)),
    )?.code ?? null;
}

function ringBox(ring) {
  return ring.reduce(
    (box, [x, y]) => [
      Math.min(box[0], x),
      Math.min(box[1], y),
      Math.max(box[2], x),
      Math.max(box[3], y),
    ],
    [Infinity, Infinity, -Infinity, -Infinity],
  );
}

function insideRing(ring, x, y) {
  let inside = false;
  for (let i = 0, j = ring.length - 1; i < ring.length; j = i, i += 1) {
    const [xi, yi] = ring[i];
    const [xj, yj] = ring[j];
    if (yi > y !== yj > y && x < ((xj - xi) * (y - yi)) / (yj - yi) + xi) inside = !inside;
  }
  return inside;
}

/// Countries in riding order. The boundaries are coarse, so a brief clip of a
/// neighbour along a border road is ignored unless that neighbour is tiny.
export function routeCountries(coordinates, lookup, { sampleKm = 1.5, clipKm = 3 } = {}) {
  const visits = [];
  let alongKm = 0;
  let sinceKm = Infinity;
  coordinates.forEach((coordinate, index) => {
    if (index) {
      const step = lineKm(coordinates[index - 1], coordinate);
      alongKm += step;
      sinceKm += step;
    }
    if (sinceKm < sampleKm && index < coordinates.length - 1) return;
    sinceKm = 0;
    const code = lookup(coordinate);
    if (!code) return;
    const last = visits.at(-1);
    if (last?.code === code) last.toKm = alongKm;
    else visits.push({ code, fromKm: alongKm, toKm: alongKm });
  });
  const kept = visits.filter(
    (visit, index) =>
      SMALL_COUNTRIES.has(visit.code) ||
      visit.toKm - visit.fromKm >= clipKm ||
      index === 0 ||
      index === visits.length - 1,
  );
  return kept.reduce((merged, visit) => {
    const last = merged.at(-1);
    if (last?.code === visit.code) last.toKm = visit.toKm;
    else merged.push({ ...visit });
    return merged;
  }, []);
}

// --------------------------------------------------------- country brief

const EU = [
  "AT", "BE", "BG", "CY", "CZ", "DE", "DK", "EE", "ES", "FI", "FR", "GR", "HR", "HU",
  "IE", "IT", "LT", "LU", "LV", "MT", "NL", "PL", "PT", "RO", "SE", "SI", "SK",
];

/// Voice numbers for a serious crash. 112 across the EU is confirmed by the
/// European Commission. A country is left out where sources disagreed or the
/// number varies by region, and the brief then tells the rider to look it up.
const EMERGENCY_NUMBERS = Object.freeze({
  ...Object.fromEntries(EU.map((code) => [code, "112"])),
  GB: "999 or 112",
  IM: "999 or 112",
  JE: "999 or 112",
  GG: "999 or 112",
  CH: "112, or 144 for an ambulance",
  LI: "112, or 144 for an ambulance",
  NO: "113 for an ambulance, 112 for police",
  IS: "112",
  TR: "112",
  US: "911",
  CA: "911",
  MX: "911",
  CR: "911",
  AU: "000",
  NZ: "111",
  JP: "119 for an ambulance, 110 for police",
  KR: "119 for an ambulance, 112 for police",
  TW: "119 for an ambulance, 110 for police",
  SG: "995 for an ambulance, 999 for police",
  HK: "999",
  MY: "999",
  IN: "112",
  TH: "1669 for an ambulance, 191 for police",
  VN: "115 for an ambulance, 113 for police",
  AE: "998 for an ambulance, 999 for police",
  BR: "192 for an ambulance, 190 for police",
  CL: "131 for an ambulance, 133 for police",
});

const TOLLS = Object.freeze({
  none: "No general motorcycle toll or vignette listed.",
  barrierOrElectronic: "Some roads charge a toll, at barriers or electronically.",
  vignette: "Uses a vignette. Check whether your bike needs one before the border.",
  mixed: "Toll arrangements vary by road. Check your route before the border.",
  unknown: "Toll rules not checked. Look them up before you go.",
});

const UNREVIEWED_CAMERAS = "Enforcement alerts disabled pending local review.";

export function countryBrief(visits, rules, profile) {
  const seen = new Set();
  const countries = [];
  for (const { code, fromKm } of visits) {
    if (seen.has(code)) continue;
    seen.add(code);
    const rule = rules[code];
    if (!rule) {
      countries.push({ code, name: countryName(code), fromKm, known: false, changes: [], facts: [] });
      continue;
    }
    const previous = rules[countries.at(-1)?.code];
    countries.push({
      code,
      name: rule.name,
      fromKm,
      known: true,
      changes: previous ? borderChanges(previous, rule) : [],
      facts: [
        ["Ride on", `the ${rule.drivingSide}`],
        ["Limits in", limitsText(rule)],
        ["Tolls", TOLLS[rule.tolls]],
        ["Petrol", petrolText(rule)],
        ["Cameras", cameraText(rule)],
        [
          "Emergency",
          EMERGENCY_NUMBERS[code] ?? "Not on our list. Look up the local number before you go.",
        ],
      ],
      advisories: rule.advisories,
    });
  }
  return { countries, notices: bikeNotices(profile, [...seen]) };
}

function borderChanges(from, to) {
  return [
    ...(from.drivingSide !== to.drivingSide ? [`Switch to riding on the ${to.drivingSide}`] : []),
    ...(from.speedUnit !== to.speedUnit ? [`Signs change to ${to.speedUnit}`] : []),
    ...(from.currency !== to.currency ? [`Currency changes to ${to.currency}`] : []),
  ];
}

function limitsText({ speedUnit, limits, limitsNote }) {
  const known = [
    ["motorway", "motorway"],
    ["expressway", "expressway"],
    ["rural", "rural"],
    ["urban", "town"],
  ].flatMap(([key, label]) => (limits[key] ? [`${label} ${limits[key]}`] : []));
  return [
    `${speedUnit}${known.length ? `. Usual limits: ${known.join(", ")}.` : "."}`,
    ...(limitsNote ? [limitsNote] : []),
    "Follow the signs.",
  ].join(" ");
}

function petrolText({ petrolGrade, currency }) {
  const grade = petrolGrade
    ? `${petrolGrade.toUpperCase()} is the usual pump grade.`
    : "Usual pump grade not listed. Check what your bike takes.";
  return `${grade} Priced in ${currency}.`;
}

function cameraText({ cameraWarnings, cameraNote }) {
  if (cameraWarnings === "allowed") {
    return ["The app may warn you about cameras here.", cameraNote].filter(Boolean).join(" ");
  }
  if (cameraWarnings === "fixedCamerasOnly") {
    return ["The app shows fixed cameras only.", cameraNote].filter(Boolean).join(" ");
  }
  return cameraNote && cameraNote !== UNREVIEWED_CAMERAS
    ? `The app keeps camera warnings off here. ${cameraNote}`
    : "The app keeps camera warnings off here because local law has not been reviewed.";
}

function countryName(code) {
  try {
    return new Intl.DisplayNames("en-GB", { type: "region" }).of(code) ?? code;
  } catch {
    return code;
  }
}

// -------------------------------------------------------- mountain passes

/// Mirrors apps/server/src/ride_relay_server/passes.py so passes still show
/// with no signal: id, name, country, lat, lon, metres, first and last month.
export const MOUNTAIN_PASSES = Object.freeze([
  ["galibier", "Col du Galibier", "FR", 45.0641, 6.4078, 2642, 6, 10],
  ["iseran", "Col de l'Iseran", "FR", 45.4173, 7.0308, 2764, 6, 10],
  ["izoard", "Col d'Izoard", "FR", 44.8197, 6.7353, 2360, 5, 10],
  ["bonette", "Col de la Bonette", "FR", 44.3264, 6.8077, 2715, 6, 10],
  ["vars", "Col de Vars", "FR", 44.5386, 6.7028, 2108, 1, 12],
  ["croix-de-fer", "Col de la Croix de Fer", "FR", 45.2273, 6.2037, 2067, 5, 10],
  ["glandon", "Col du Glandon", "FR", 45.2395, 6.1754, 1924, 5, 10],
  ["allos", "Col d'Allos", "FR", 44.2974, 6.5942, 2247, 5, 10],
  ["cayolle", "Col de la Cayolle", "FR", 44.2591, 6.7444, 2326, 5, 10],
  ["madeleine", "Col de la Madeleine", "FR", 45.4356, 6.3751, 1993, 5, 10],
  ["petit-saint-bernard", "Col du Petit-Saint-Bernard", "FR", 45.6804, 6.8835, 2188, 5, 10],
  ["furka", "Furka Pass", "CH", 46.5725, 8.4151, 2429, 6, 10],
  ["grimsel", "Grimsel Pass", "CH", 46.5613, 8.3362, 2164, 5, 10],
  ["susten", "Susten Pass", "CH", 46.7295, 8.4497, 2224, 6, 10],
  ["nufenen", "Nufenen Pass", "CH", 46.4776, 8.3874, 2478, 6, 10],
  ["gotthard", "Gotthard Pass", "CH", 46.5589, 8.5611, 2106, 5, 11],
  ["klausen", "Klausen Pass", "CH", 46.8681, 8.8553, 1948, 5, 10],
  ["great-st-bernard", "Great St Bernard Pass", "CH", 45.8691, 7.1709, 2469, 6, 10],
  ["albula", "Albula Pass", "CH", 46.5824, 9.8379, 2312, 5, 11],
  ["stelvio", "Passo dello Stelvio", "IT", 46.5286, 10.4531, 2757, 5, 10],
  ["gavia", "Passo di Gavia", "IT", 46.3436, 10.4875, 2621, 6, 10],
  ["rombo", "Passo del Rombo (Timmelsjoch)", "AT", 46.9056, 11.0974, 2474, 5, 10],
  ["staller-sattel", "Staller Sattel", "AT", 46.8881, 12.2, 2052, 5, 10],
  ["grossglockner", "Grossglockner (Hochtor)", "AT", 47.0816, 12.8425, 2504, 5, 11],
  ["silvretta", "Silvretta (Bielerhöhe)", "AT", 46.9183, 10.0953, 2032, 6, 10],
  ["agnello", "Colle dell'Agnello", "IT", 44.6847, 6.9797, 2744, 6, 10],
  ["tourmalet", "Col du Tourmalet", "FR", 42.9089, 0.1453, 2115, 5, 11],
  ["aubisque", "Col d'Aubisque", "FR", 42.9764, -0.3396, 1709, 5, 11],
  ["bonaigua", "Port de la Bonaigua", "ES", 42.6639, 0.9819, 2072, 1, 12],
  ["envalira", "Port d'Envalira", "AD", 42.54, 1.721, 2408, 1, 12],
  ["san-glorio", "Puerto de San Glorio", "ES", 43.0669, -4.7659, 1609, 1, 12],
  ["trollstigen", "Trollstigen", "NO", 62.4536, 7.6649, 858, 5, 11],
  ["sognefjellet", "Sognefjellet", "NO", 61.5646, 8.0168, 1434, 4, 11],
  ["independence", "Independence Pass", "US", 39.1083, -106.564, 3687, 5, 10],
  ["beartooth", "Beartooth Pass", "US", 44.969, -109.4713, 3337, 5, 10],
  ["trail-ridge", "Trail Ridge Road", "US", 40.4284, -105.759, 3713, 5, 10],
  ["tioga", "Tioga Pass", "US", 37.9108, -119.2578, 3031, 5, 11],
  ["bealach-na-ba", "Bealach na Bà", "GB", 57.4114, -5.7016, 626, 1, 12],
].map(([id, name, countryCode, latitude, longitude, elevation, openMonth, closeMonth]) =>
  Object.freeze({
    id, name, countryCode, latitude, longitude, elevation, openMonth, closeMonth,
  }),
));

const PASS_LABELS = Object.freeze({
  open: "Reported open",
  closed: "Reported closed",
  caution: "Take care",
  seasonal_likely_closed: "Likely closed for the season",
  unknown: "No current report",
});

export function passesOnRoute(coordinates, corridorKm = 1.5) {
  if (coordinates.length < 2) return [];
  const along = [0];
  for (let index = 1; index < coordinates.length; index += 1) {
    along.push(along[index - 1] + lineKm(coordinates[index - 1], coordinates[index]));
  }
  return MOUNTAIN_PASSES.flatMap((pass) => {
    let nearest = null;
    for (let index = 0; index < coordinates.length - 1; index += 1) {
      const hit = segmentDistance(pass, coordinates[index], coordinates[index + 1]);
      if (hit.km <= corridorKm && (!nearest || hit.km < nearest.km)) {
        nearest = {
          km: hit.km,
          alongKm: along[index] + (along[index + 1] - along[index]) * hit.fraction,
        };
      }
    }
    return nearest ? [{ ...pass, alongKm: nearest.alongKm }] : [];
  }).sort((first, second) => first.alongKm - second.alongKm);
}

function segmentDistance({ latitude, longitude }, start, end) {
  const x = 111.32 * Math.cos((latitude * Math.PI) / 180);
  const ax = (start[0] - longitude) * x;
  const ay = (start[1] - latitude) * 110.57;
  const dx = (end[0] - start[0]) * x;
  const dy = (end[1] - start[1]) * 110.57;
  const length = dx * dx + dy * dy;
  const fraction = length ? Math.min(1, Math.max(0, -(ax * dx + ay * dy) / length)) : 0;
  return { fraction, km: Math.hypot(ax + dx * fraction, ay + dy * fraction) };
}

/// A dated report counts for a ride this month and for 24 hours. Anything
/// else falls back to the usual season.
export function passStatus(pass, { report = null, month, now = new Date() }) {
  const age = now - Date.parse(report?.updated_at ?? "");
  if (
    report &&
    report.source !== "seasonal" &&
    Object.hasOwn(PASS_LABELS, report.status) &&
    report.status !== "seasonal_likely_closed" &&
    month === now.getMonth() + 1 &&
    age >= 0 &&
    age < 24 * 60 * 60 * 1000
  ) {
    return {
      status: report.status,
      label: PASS_LABELS[report.status],
      detail: String(report.reason ?? "").slice(0, 300),
      source: String(report.source ?? "").slice(0, 120),
    };
  }
  const outside = month < pass.openMonth || month > pass.closeMonth;
  const status = outside ? "seasonal_likely_closed" : "unknown";
  return {
    status,
    label: PASS_LABELS[status],
    detail: "Check local road notices.",
    source: null,
  };
}

/// Asks for the whole list, so the request says nothing about the route.
export async function fetchPassReports({ apiBase, signal, fetchImpl = globalThis.fetch }) {
  const timeout = AbortSignal.timeout(6_000);
  const response = await fetchImpl(new URL("/api/v1/passes/status", apiBase), {
    credentials: "omit",
    referrerPolicy: "no-referrer",
    headers: { Accept: "application/json" },
    signal: signal ? AbortSignal.any([signal, timeout]) : timeout,
  });
  if (!response.ok) throw new Error(`Pass status returned ${response.status}`);
  const payload = await response.json();
  if (!Array.isArray(payload?.passes)) throw new Error("Unsupported pass status response.");
  return new Map(payload.passes.map((report) => [report.id, report]));
}
