// Derives the planner's country data from the app's offline catalogue.
//   node scripts/export-web-country-rules.mjs [--check]
//
// The Dart registry is the reviewed source. This reads the plain literal
// entries and fails loudly if their shape changes, so nothing is guessed.
import { readFile } from "node:fs/promises";

import { emit, mirror } from "./mirror.mjs";

const source = await readFile(
  new URL("../../mobile/lib/services/country_road_rules.dart", import.meta.url),
  "utf8",
);
const constants = new Map(
  [...source.matchAll(/static const (\w+) =\s*((?:'(?:[^'\\]|\\.)*'\s*)+);/g)].map(
    ([, name, value]) => [name, joinStrings(value)],
  ),
);

const entries = [
  ...source.matchAll(/^ {4}'([A-Z]{2})': CountryRoadProfile\(\n([\s\S]*?)^ {4}\),/gm),
];
const countries = Object.fromEntries(
  entries.map(([, code, body]) => {
    const limits = body.match(
      /defaultMotorcycleLimits: (?:const )?CountryDefaultSpeedLimits\(([\s\S]*?)\n {6}\),/,
    )?.[1] ?? "";
    const top = body.replace(limits, "");
    const advisories = top.match(/motorcycleAdvisories: \[([\s\S]*?)\n? *\],/)?.[1];
    const name = text(top, "name");
    const currency = text(top, "currencyCode");
    if (!name || !currency || !advisories?.trim() || text(top, "countryCode") !== code) {
      throw new Error(`Could not read the ${code} profile.`);
    }
    return [
      code,
      {
        name,
        drivingSide: enumValue(top, "drivingSide", "right"),
        distanceUnit: enumValue(top, "distanceUnit", "kilometres") === "miles" ? "mi" : "km",
        speedUnit: enumValue(top, "speedUnit", "kilometresPerHour") === "milesPerHour"
          ? "mph"
          : "km/h",
        limits: Object.fromEntries(
          ["motorway", "expressway", "rural", "urban"]
            .map((key) => [key, number(limits, key)])
            .filter(([, value]) => value != null),
        ),
        limitsNote: text(limits, "legalNotes"),
        cameraWarnings: enumValue(top, "enforcementPolicy", "prohibited"),
        cameraNote: text(top, "enforcementLegalNote"),
        tolls: enumValue(top, "tollSystem", "unknown"),
        currency,
        petrolGrade: text(top, "standardPetrolGrade") || null,
        motorwaysProhibited: /motorwaysProhibitedForMotorcycles: true/.test(top),
        motorwayMinimumCc: number(top, "motorwayMinimumCc"),
        advisories: strings(advisories.trim()),
        liveFuelPrices: /supportsLiveFuelPrices: true/.test(top),
      },
    ];
  }),
);

const declared = (source.match(/^ {4}'[A-Z]{2}': CountryRoadProfile\(/gm) ?? []).length;
if (entries.length !== declared || declared < 74) {
  throw new Error(`Read ${entries.length} of ${declared} country profiles.`);
}

await emit({
  target: new URL("../data/country-rules.json", import.meta.url),
  text: `${JSON.stringify({ schemaVersion: 1, countries }, null, 1)}\n`,
  summary: `${entries.length} countries`,
});
await mirror({
  source: new URL("../../mobile/assets/road_jurisdictions.geojson", import.meta.url),
  target: new URL("../data/road-jurisdictions.geojson", import.meta.url),
  describe: (value) => `${JSON.parse(value).features.length} boundaries`,
});

function joinStrings(value) {
  return [...value.matchAll(/'((?:[^'\\]|\\.)*)'/g)]
    .map(([, part]) => part.replace(/\\(.)/g, "$1"))
    .join("");
}

function resolve(expression) {
  const value = expression.trim();
  if (value.startsWith("'")) return joinStrings(value);
  const constant = constants.get(value.split(".").pop());
  if (constant == null) throw new Error(`Unknown constant ${value}`);
  return constant;
}

function text(body, key) {
  const match = body.match(
    new RegExp(`(?:^|\\s)${key}:\\s*((?:'(?:[^'\\\\]|\\\\.)*'\\s*)+|[\\w.]+),`),
  );
  return match ? resolve(match[1]) : null;
}

function enumValue(body, key, fallback) {
  return body.match(new RegExp(`(?:^|\\s)${key}:\\s*\\w+\\.(\\w+)`))?.[1] ?? fallback;
}

function number(body, key) {
  const match = body.match(new RegExp(`(?:^|\\s)${key}:\\s*(\\d+)`));
  return match ? Number(match[1]) : null;
}

function strings(body) {
  return [...body.matchAll(/((?:'(?:[^'\\]|\\.)*'\s*)+|[A-Z]\w+\.\w+)\s*(?:,|$)/g)].map(([, value]) =>
    resolve(value),
  );
}
