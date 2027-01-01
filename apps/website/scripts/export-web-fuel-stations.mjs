// Mirrors the app's bundled OpenStreetMap station catalogue for the web planner.
//   node scripts/export-web-fuel-stations.mjs          write data/fuel-stations.json
//   node scripts/export-web-fuel-stations.mjs --check  fail if the copy is stale
import { mirror } from "./mirror.mjs";

await mirror({
  source: new URL("../../mobile/assets/fuel_stations.json", import.meta.url),
  target: new URL("../data/fuel-stations.json", import.meta.url),
  describe: (text) => {
    const { schemaVersion, fuel, charging } = JSON.parse(text);
    if (schemaVersion !== 1 || !fuel?.length || !charging?.length) {
      throw new Error("Unsupported fuel station catalogue.");
    }
    return `${fuel.length} fuel stations and ${charging.length} chargers`;
  },
});
