/// Fuel stop planning for the browser planner.
///
/// Pure apart from `fetchRoutePrices`, which takes its `fetchImpl`. The
/// ordering rules match apps/mobile/lib/services/planned_fuel_stops.dart: get
/// to the finish, stay out of the reserve, make the fewest stops, avoid short
/// legs, and only then compare price with detour.
export const KM_PER_MILE = 1.609344;
export const FUEL_LITRES_PER_STOP = 14;
export const CHARGE_KWH_PER_STOP = 12;
export const DEFAULT_RESERVE_FRACTION = 0.15;
export const MINIMUM_RANGE_KM = 30;
export const MAXIMUM_RANGE_KM = 1_000;
export const MAXIMUM_PRICE_TILES = 40;

export const FUEL_STRATEGIES = Object.freeze({
  save: Object.freeze({ label: "Save on fuel", corridorKm: 5, detourCost: 0.1 }),
  balanced: Object.freeze({ label: "Balanced", corridorKm: 3, detourCost: 0.4 }),
  detour: Object.freeze({ label: "Minimum detour", corridorKm: 2, detourCost: null }),
});

export const FUEL_GRADES = Object.freeze({
  e10: Object.freeze({ label: "E10", bit: 1 }),
  e5: Object.freeze({ label: "E5", bit: 2 }),
  diesel: Object.freeze({ label: "Diesel", bit: 4 }),
  electric: Object.freeze({ label: "Electric" }),
});

export const CHARGE_CONNECTORS = Object.freeze({
  type2: Object.freeze({ label: "Type 2", bit: 1 }),
  ccs: Object.freeze({ label: "CCS", bit: 2 }),
  chademo: Object.freeze({ label: "CHAdeMO", bit: 4 }),
});

const ROAD_FACTOR = 1.3;
const MATCH_KM = 0.075;
const SAME_SITE_KM = 0.15;
const MINIMUM_LEG_FRACTION = 0.45;
const HOUR = 60 * 60 * 1000;
const UNUSABLE = new Set(["INOPERATIVE", "OUTOFORDER", "BLOCKED"]);
// Only used where no price is known: these sites are usually dearer.
const MOTORWAY_SERVICES =
  /\b(moto|welcome break|roadchef|motorway services?|autogrill|aire de|raststätte|area di servizio)\b/i;

// ---------------------------------------------------------------- settings

export function defaultFuelSettings() {
  return {
    mode: "solo",
    soloRangeKm: null,
    bikes: [],
    reserveKm: null,
    unit: "mi",
    grade: "e10",
    connector: "type2",
    strategy: "balanced",
    includeBackupsInGpx: false,
  };
}

/// Accepts anything read from local storage and returns usable settings.
export function normaliseFuelSettings(raw) {
  const defaults = defaultFuelSettings();
  if (!raw || typeof raw !== "object") return defaults;
  return {
    mode: raw.mode === "group" ? "group" : "solo",
    soloRangeKm: validRange(raw.soloRangeKm),
    bikes: (Array.isArray(raw.bikes) ? raw.bikes : []).slice(0, 40).map((bike) => ({
      name: String(bike?.name ?? "").trim().slice(0, 40),
      rangeKm: validRange(bike?.rangeKm),
    })),
    reserveKm:
      raw.reserveKm != null && Number.isFinite(Number(raw.reserveKm)) && Number(raw.reserveKm) >= 0
        ? Number(raw.reserveKm)
        : null,
    unit: raw.unit === "km" ? "km" : "mi",
    grade: Object.hasOwn(FUEL_GRADES, raw.grade) ? raw.grade : defaults.grade,
    connector: Object.hasOwn(CHARGE_CONNECTORS, raw.connector)
      ? raw.connector
      : defaults.connector,
    strategy: Object.hasOwn(FUEL_STRATEGIES, raw.strategy) ? raw.strategy : defaults.strategy,
    includeBackupsInGpx: Boolean(raw.includeBackupsInGpx),
  };
}

function validRange(value) {
  if (value == null || value === "") return null;
  const range = Number(value);
  return Number.isFinite(range) && range >= MINIMUM_RANGE_KM && range <= MAXIMUM_RANGE_KM
    ? range
    : null;
}

/// The shortest tank decides where everyone stops.
export function resolveFuelRange(settings) {
  const bikes = settings.bikes.filter((bike) => bike.rangeKm != null);
  if (settings.mode === "group" && !bikes.length) {
    throw new Error("Add at least one bike and its tank range.");
  }
  if (settings.mode !== "group" && settings.soloRangeKm == null) {
    throw new Error(
      settings.unit === "km"
        ? "Enter your tank range, between 30 and 1,000 km."
        : "Enter your tank range, between 19 and 620 miles.",
    );
  }
  const shortest =
    settings.mode === "group"
      ? bikes.reduce((least, bike) => (bike.rangeKm < least.rangeKm ? bike : least))
      : null;
  const limitingKm = shortest?.rangeKm ?? settings.soloRangeKm;
  const reserveKm = settings.reserveKm ?? limitingKm * DEFAULT_RESERVE_FRACTION;
  if (reserveKm > limitingKm * 0.6) {
    throw new Error("The reserve is too large for that tank range. Lower it and try again.");
  }
  return {
    limitingKm,
    reserveKm,
    safeKm: limitingKm - reserveKm,
    limitedBy: shortest ? shortest.name || "The shortest-range bike" : null,
    bikeCount: settings.mode === "group" ? bikes.length : 1,
  };
}

// ---------------------------------------------------------------- stations

/// Turns the bundled catalogue into station records for one fuel. Stations
/// known not to sell it are dropped; stations with nothing recorded are kept
/// and labelled.
export function stationsForGrade(catalogue, { grade, connector = "type2" }) {
  if (catalogue?.schemaVersion !== 1) throw new Error("The station list could not be read.");
  const electric = grade === "electric";
  const bit = electric ? CHARGE_CONNECTORS[connector].bit : FUEL_GRADES[grade].bit;
  const rows = electric ? catalogue.charging : catalogue.fuel;
  const stations = [];
  for (const [latitude, longitude, label, sells, extra] of rows) {
    if (electric ? sells && !(sells & bit) : extra & bit) continue;
    stations.push({
      id: `osm:${latitude}:${longitude}`,
      name: label || (electric ? "Charger" : "Fuel station"),
      latitude: latitude / 1e5,
      longitude: longitude / 1e5,
      gradeRecorded: Boolean(sells & bit),
      ...(electric && extra ? { kilowatts: extra } : {}),
    });
  }
  return stations;
}

/// Adds relay observations to the bundled stations. A priced station with no
/// match on the bundled list becomes a station in its own right, which is what
/// makes the planner useful where the bundled list has no coverage.
export function mergeStationReports(stations, reports) {
  const merged = stations.map((station) => ({ ...station }));
  const grid = new Map();
  merged.forEach((station, index) => {
    const key = cell(station.latitude, station.longitude);
    grid.set(key, [...(grid.get(key) ?? []), index]);
  });
  const distances = new Map();
  for (const report of reports) {
    let nearest = null;
    let nearestKm = MATCH_KM;
    for (let row = -1; row <= 1; row += 1) {
      for (let column = -1; column <= 1; column += 1) {
        const key = cell(report.latitude + row * 0.01, report.longitude + column * 0.01);
        for (const index of grid.get(key) ?? []) {
          const km = distanceKm(report, merged[index]);
          if (km <= nearestKm) {
            nearest = index;
            nearestKm = km;
          }
        }
      }
    }
    if (nearest == null) {
      merged.push({ ...report, gradeRecorded: Boolean(report.gradeRecorded) });
      continue;
    }
    if (distances.has(nearest) && distances.get(nearest) <= nearestKm) continue;
    distances.set(nearest, nearestKm);
    const station = merged[nearest];
    merged[nearest] = {
      ...station,
      closed: report.closed,
      price: report.price,
      available: report.available,
      gradeRecorded: station.gradeRecorded || report.gradeRecorded,
      kilowatts: report.kilowatts ?? station.kilowatts,
    };
  }
  return merged;
}

function cell(latitude, longitude) {
  return `${Math.floor(latitude * 100)}:${Math.floor(longitude * 100)}`;
}

// ------------------------------------------------------------- live prices

/// Fixed grid boxes along the route. The relay sees coarse shared boxes, never
/// the route itself.
export function routePriceTiles(coordinates, marginKm = 5) {
  const tiles = new Map();
  let since = Infinity;
  coordinates.forEach((coordinate, index) => {
    if (index) since += lineKm(coordinates[index - 1], coordinate);
    if (since < 2 && index < coordinates.length - 1) return;
    since = 0;
    const latitudeMargin = marginKm / 111;
    const longitudeMargin = marginKm / (111 * Math.max(0.2, Math.cos(radians(coordinate[1]))));
    for (const longitude of [-longitudeMargin, 0, longitudeMargin]) {
      for (const latitude of [-latitudeMargin, 0, latitudeMargin]) {
        const row = Math.floor((coordinate[1] + latitude) / 0.5);
        const column = Math.floor((coordinate[0] + longitude) / 0.75);
        const key = `${row}:${column}`;
        if (tiles.has(key)) continue;
        tiles.set(key, {
          west: column * 0.75,
          south: row * 0.5,
          east: (column + 1) * 0.75,
          north: (row + 1) * 0.5,
        });
      }
    }
  });
  return [...tiles.values()];
}

/// Reads current prices for the boxes along a route. Never throws for a
/// provider problem: fuel planning carries on with range and detour alone.
export async function fetchRoutePrices({
  apiBase,
  tiles,
  grade,
  connector = "type2",
  signal,
  now = Date.now,
  fetchImpl = globalThis.fetch,
}) {
  const requested = tiles.slice(0, MAXIMUM_PRICE_TILES);
  const result = { reports: [], sources: [], complete: tiles.length <= requested.length };
  if (!requested.length) return { ...result, complete: false };
  const electric = grade === "electric";
  const path = electric ? "/api/v1/charging/locations" : "/api/v1/fuel/prices";
  const seen = new Set();
  const read = async (tile) => {
    const url = new URL(path, apiBase);
    for (const side of ["west", "south", "east", "north"]) {
      url.searchParams.set(side, String(tile[side]));
    }
    const timeout = AbortSignal.timeout(8_000);
    const response = await fetchImpl(url, {
      credentials: "omit",
      referrerPolicy: "no-referrer",
      headers: { Accept: "application/json" },
      signal: signal ? AbortSignal.any([signal, timeout]) : timeout,
    });
    if (!response.ok) throw new Error(`Prices returned ${response.status}`);
    const payload = await response.json();
    const parsed = electric
      ? parseChargers(payload, connector, now())
      : parseFuelPrices(payload, grade, now());
    if (payload.truncated) result.complete = false;
    for (const report of parsed.reports) {
      if (seen.has(report.id)) continue;
      seen.add(report.id);
      result.reports.push(report);
    }
    for (const source of parsed.sources) {
      if (!result.sources.some(({ id }) => id === source.id)) result.sources.push(source);
    }
  };
  // One box first. If the service is off, that is the only request made.
  try {
    await read(requested[0]);
  } catch (error) {
    if (signal?.aborted) throw error;
    return { ...result, complete: false };
  }
  let next = 1;
  let failures = 0;
  await Promise.all(
    Array.from({ length: 4 }, async () => {
      while (next < requested.length && failures < 3) {
        const tile = requested[next];
        next += 1;
        try {
          await read(tile);
        } catch (error) {
          if (signal?.aborted) throw error;
          failures += 1;
          result.complete = false;
        }
      }
    }),
  );
  return result;
}

export function parseFuelPrices(payload, grade, now) {
  if (payload?.schemaVersion !== 1 || !Array.isArray(payload.stations)) {
    throw new Error("Unsupported fuel price response.");
  }
  const sources = new Map(
    (Array.isArray(payload.sources) ? payload.sources : []).map((source) => [source.id, source]),
  );
  const reports = [];
  for (const station of payload.stations) {
    const source = sources.get(station?.source);
    if (!source || !validPoint(station.lat, station.lon)) continue;
    const quote = station.prices?.[grade];
    const checkedAt = Date.parse(source.checkedAt);
    const reportedAt = Date.parse(quote?.reportedAt ?? quote?.effectiveAt ?? "");
    const effectiveAt = Date.parse(quote?.effectiveAt ?? "");
    const current =
      Number.isFinite(quote?.minorPerLitre) &&
      quote.minorPerLitre > 0 &&
      /^[A-Z]{3}$/.test(source.currency ?? "") &&
      now - checkedAt >= -60_000 &&
      now - checkedAt <= HOUR &&
      !(reportedAt > now + 60_000) &&
      !(effectiveAt > now + 60_000) &&
      !(checkedAt - reportedAt > 30 * 24 * HOUR);
    reports.push({
      id: `price:${station.source}:${station.id}`,
      name: String(station.brand || station.name || "Fuel station").slice(0, 80),
      latitude: station.lat,
      longitude: station.lon,
      closed: Boolean(station.closed),
      gradeRecorded: Boolean(quote),
      price: current
        ? {
            amount: quote.minorPerLitre,
            currency: source.currency,
            reportedAt: Number.isFinite(reportedAt) ? reportedAt : checkedAt,
          }
        : null,
    });
  }
  return { reports, sources: publicSources(sources) };
}

export function parseChargers(payload, connector, now) {
  if (payload?.schemaVersion !== 1 || !Array.isArray(payload.locations)) {
    throw new Error("Unsupported charging response.");
  }
  const sources = new Map(
    (Array.isArray(payload.sources) ? payload.sources : []).map((source) => [source.id, source]),
  );
  const bit = CHARGE_CONNECTORS[connector].bit;
  const reports = [];
  for (const location of payload.locations) {
    if (!sources.has(location?.source) || !validPoint(location.lat, location.lon)) continue;
    const sockets = (Array.isArray(location.connectors) ? location.connectors : []).filter(
      (socket) => socket?.type & bit,
    );
    if (!sockets.length) continue;
    const age = now - location.checkedAt * 1000;
    const fresh = age >= -60_000 && age <= 2 * 60_000;
    const open = sockets.filter((socket) => !(fresh && UNUSABLE.has(socket.status)));
    const tariffs = open
      .filter(
        (socket) =>
          Number.isFinite(socket.pencePerKwh) &&
          socket.pencePerKwh >= 0 &&
          now - socket.priceCheckedAt * 1000 >= -60_000 &&
          now - socket.priceCheckedAt * 1000 <= 24 * HOUR,
      )
      .sort((first, second) => first.pencePerKwh - second.pencePerKwh);
    const kilowatts = Math.max(0, ...sockets.map((socket) => Number(socket.kilowatts) || 0));
    reports.push({
      id: `charger:${location.source}:${location.id}`,
      name: String(location.name || "Charger").slice(0, 80),
      latitude: location.lat,
      longitude: location.lon,
      closed: open.length === 0,
      gradeRecorded: true,
      available: fresh && sockets.some((socket) => socket.status === "AVAILABLE"),
      ...(kilowatts ? { kilowatts } : {}),
      price: tariffs.length
        ? {
            amount: tariffs[0].pencePerKwh,
            currency: "GBP",
            reportedAt: tariffs[0].priceCheckedAt * 1000,
          }
        : null,
    });
  }
  return { reports, sources: publicSources(sources) };
}

function publicSources(sources) {
  return [...sources.values()].map(({ id, attribution, reportErrorUrl }) => ({
    id,
    attribution: String(attribution ?? ""),
    reportErrorUrl: /^https:\/\//.test(reportErrorUrl ?? "") ? reportErrorUrl : null,
  }));
}

// ------------------------------------------------------------ the planner

export function planFuelStops({
  coordinates,
  stations,
  range,
  strategy = "balanced",
  grade = "e10",
}) {
  const electric = grade === "electric";
  const { corridorKm } = FUEL_STRATEGIES[strategy];
  const units = electric ? CHARGE_KWH_PER_STOP : FUEL_LITRES_PER_STOP;
  const route = measureRoute(coordinates);
  const { limitingKm, safeKm } = range;
  const base = { range, strategy, electric, routeKm: route.totalKm };
  if (route.totalKm <= safeKm) {
    return { ...base, needed: false, legs: [], finalLegKm: route.totalKm, warning: null };
  }

  const candidates = projectStations(route, stations, corridorKm)
    .filter(({ station }) => !station.closed)
    .sort((first, second) => first.alongKm - second.alongKm || compare(first.id, second.id));
  const primaries = solve(candidates, route.totalKm, range, strategy, units, grade);
  const legs = [];
  let start = 0;
  primaries.forEach((primary) => {
    legs.push(describeLeg({ primary, primaries, candidates, start, range, units }));
    start = primary.outboundKm;
  });
  const finalLegKm = route.totalKm - start;
  return {
    ...base,
    needed: true,
    legs,
    finalLegKm,
    usedLivePrices: legs.some((leg) => leg.primary.station.price),
    warning:
      finalLegKm > limitingKm
        ? {
            kind: "gap",
            fromKm: start,
            text: "No station on our list is in range after this point. Change the route or arrange fuel.",
          }
        : finalLegKm > safeKm
          ? { kind: "reserve", fromKm: start, text: "Reaching the finish uses the reserve." }
          : null,
  };
}

function describeLeg({ primary, primaries, candidates, start, range, units }) {
  const { limitingKm, safeKm } = range;
  const legKm = primary.inboundKm - start;
  const usesReserve = legKm > safeKm;
  const reachable = candidates.filter(
    (stop) => stop.alongKm > start && stop.inboundKm - start <= limitingKm,
  );
  const taken = new Set(primaries.map(({ station }) => station.id));

  let backup = null;
  let best = Infinity;
  for (const stop of reachable) {
    if (taken.has(stop.station.id)) continue;
    if (sameSite(stop.station, primary.station)) continue;
    const beyondKm = stop.alongKm - primary.alongKm;
    // Riding to the primary, finding it shut, then riding on or turning back.
    const afterVisitKm =
      legKm + primary.detourKm / 2 + Math.abs(beyondKm) + stop.detourKm / 2;
    const relation =
      afterVisitKm <= limitingKm
        ? beyondKm < 0
          ? "turn-back"
          : afterVisitKm > safeKm
            ? "ahead-on-reserve"
            : "ahead"
        : beyondKm < 0
          ? "decide-early"
          : null;
    if (!relation) continue;
    const score =
      Math.abs(beyondKm) + stop.detourKm + (relation === "decide-early" ? safeKm : 0);
    if (score < best) {
      best = score;
      backup = { ...stop, relation, distanceFromPrimaryKm: Math.abs(beyondKm) };
    }
  }

  const price = primary.station.price;
  const quotes = price
    ? [
        ...new Map(
          reachable
            .filter(
              (stop) =>
                stop.inboundKm - start <= Math.max(safeKm, legKm) &&
                stop.station.price?.currency === price.currency,
            )
            .map((stop) => [stop.station.id, stop.station.price.amount]),
        ).values(),
      ]
    : [];
  const highest = quotes.length > 1 ? Math.max(...quotes) : null;
  return {
    startKm: start,
    legKm,
    usesReserve,
    primary,
    backup,
    highestPrice: highest,
    saving:
      highest > price?.amount
        ? { minor: (highest - price.amount) * units, currency: price.currency, units }
        : null,
  };
}

/// Backward dynamic programming over stations. Each state is a tank filled at
/// one station and looks only at the next tankful of stations.
function solve(stops, totalKm, { limitingKm, safeKm }, strategy, units, grade) {
  const paths = new Array(stops.length + 1);
  for (let index = stops.length; index >= 0; index -= 1) {
    const previous = index ? stops[index - 1] : null;
    const start = previous?.outboundKm ?? 0;
    const passed = previous?.alongKm ?? 0;
    const remaining = totalKm - start;
    if (remaining <= safeKm) {
      paths[index] = node(totalKm);
      continue;
    }
    // Prices are compared within a currency as a share of its dearest quote,
    // so a border crossing needs no exchange rate.
    const highs = new Map();
    let end = index;
    for (; end < stops.length && stops[end].alongKm - start <= limitingKm; end += 1) {
      const price = stops[end].station.price;
      if (!price || stops[end].alongKm <= passed || stops[end].inboundKm - start > safeKm) continue;
      highs.set(price.currency, Math.max(highs.get(price.currency) ?? 0, price.amount));
    }
    let best = null;
    for (let next = index; next < end; next += 1) {
      const stop = stops[next];
      const legKm = stop.inboundKm - start;
      if (stop.alongKm <= passed || legKm > limitingKm) continue;
      const tail = paths[next + 1];
      const usesReserve = legKm > safeKm;
      const candidate = {
        reach: tail.reach,
        reserves: tail.reserves + (usesReserve ? 1 : 0),
        count: tail.count + 1,
        shortLegs: tail.shortLegs + (legKm < safeKm * MINIMUM_LEG_FRACTION ? 1 : 0),
        cost:
          tail.cost + stopCost(stop, { highs, usesReserve, strategy, units, grade, limitingKm }),
        stop,
        next: tail,
      };
      if (!best || better(candidate, best)) best = candidate;
    }
    paths[index] = best ?? {
      ...node(Math.min(totalKm, start + limitingKm)),
      reserves: 1,
    };
  }
  const primaries = [];
  for (let path = paths[0]; path.next; path = path.next) primaries.push(path.stop);
  return primaries;
}

function node(reach) {
  return { reach, reserves: 0, count: 0, shortLegs: 0, cost: 0, stop: null, next: null };
}

function stopCost(stop, { highs, usesReserve, strategy, units, grade, limitingKm }) {
  const { station, detourKm } = stop;
  const electric = grade === "electric";
  // Most forecourts sell E10 and diesel, so only a missing E5 record matters.
  const uncertainty =
    electric && !station.available
      ? units
      : !station.gradeRecorded && (electric || grade === "e5")
        ? 1
        : 0;
  if (strategy === "detour") return detourKm + uncertainty;
  const high = station.price ? highs.get(station.price.currency) : null;
  const ratio = !high || usesReserve ? 1 : station.price.amount / high;
  const services = !station.price && MOTORWAY_SERVICES.test(station.name) ? units * 0.15 : 0;
  return (
    detourKm * FUEL_STRATEGIES[strategy].detourCost +
    (detourKm * units * ratio) / limitingKm -
    units * (1 - ratio) +
    services +
    uncertainty
  );
}

function better(first, second) {
  if (first.reach !== second.reach) return first.reach > second.reach;
  for (const key of ["reserves", "count", "shortLegs"]) {
    if (first[key] !== second[key]) return first[key] < second[key];
  }
  if (Math.abs(first.cost - second.cost) > 1e-9) return first.cost < second.cost;
  return first.stop.alongKm > second.stop.alongKm;
}

// ---------------------------------------------------------------- geometry

function measureRoute(coordinates) {
  const along = [0];
  for (let index = 1; index < coordinates.length; index += 1) {
    along.push(along[index - 1] + lineKm(coordinates[index - 1], coordinates[index]));
  }
  return { coordinates, along, totalKm: along.at(-1) ?? 0 };
}

/// Every pass of the route within the corridor of each station. An out-and-back
/// route passes the same forecourt twice, and the two passes are different
/// places to refuel.
function projectStations(route, stations, corridorKm) {
  const cells = new Map();
  const size = 0.1;
  const { coordinates, along } = route;
  for (let index = 0; index < coordinates.length - 1; index += 1) {
    const [a, b] = [coordinates[index], coordinates[index + 1]];
    const latitudeMargin = corridorKm / 111;
    const longitudeMargin =
      corridorKm / (111 * Math.max(0.05, Math.cos(radians(Math.max(Math.abs(a[1]), Math.abs(b[1]))))));
    const minimumColumn = Math.floor((Math.min(a[0], b[0]) - longitudeMargin) / size);
    const maximumColumn = Math.floor((Math.max(a[0], b[0]) + longitudeMargin) / size);
    const minimumRow = Math.floor((Math.min(a[1], b[1]) - latitudeMargin) / size);
    const maximumRow = Math.floor((Math.max(a[1], b[1]) + latitudeMargin) / size);
    for (let row = minimumRow; row <= maximumRow; row += 1) {
      for (let column = minimumColumn; column <= maximumColumn; column += 1) {
        const key = `${row}:${column}`;
        const list = cells.get(key);
        if (list) list.push(index);
        else cells.set(key, [index]);
      }
    }
  }
  const passes = [];
  for (const station of stations) {
    const key = `${Math.floor(station.latitude / size)}:${Math.floor(station.longitude / size)}`;
    let open = null;
    const close = () => {
      if (!open) return;
      const detourKm = open.offKm * 2 * ROAD_FACTOR;
      passes.push({
        id: station.id,
        station,
        alongKm: open.alongKm,
        offKm: open.offKm,
        detourKm,
        inboundKm: open.alongKm + detourKm / 2,
        outboundKm: open.alongKm - detourKm / 2,
      });
      open = null;
    };
    for (const index of cells.get(key) ?? []) {
      const hit = projectOnSegment(station, coordinates[index], coordinates[index + 1]);
      if (hit.km > corridorKm) continue;
      const alongKm = along[index] + (along[index + 1] - along[index]) * hit.fraction;
      // A bend can leave the corridor for a moment without being a new pass.
      if (open && alongKm - open.lastKm > Math.max(3, corridorKm * 2)) close();
      if (!open) open = { alongKm, offKm: hit.km, lastKm: alongKm };
      else {
        open.lastKm = alongKm;
        if (hit.km < open.offKm) Object.assign(open, { alongKm, offKm: hit.km });
      }
    }
    close();
  }
  return passes.filter((pass) => pass.alongKm > 0 && pass.alongKm < route.totalKm);
}

function projectOnSegment(point, start, end) {
  const x = 111.32 * Math.cos(radians(point.latitude));
  const y = 110.57;
  const ax = (start[0] - point.longitude) * x;
  const ay = (start[1] - point.latitude) * y;
  const dx = (end[0] - start[0]) * x;
  const dy = (end[1] - start[1]) * y;
  const length = dx * dx + dy * dy;
  const fraction = length ? Math.min(1, Math.max(0, -(ax * dx + ay * dy) / length)) : 0;
  return { fraction, km: Math.hypot(ax + dx * fraction, ay + dy * fraction) };
}

export function routeLengthKm(coordinates) {
  return coordinates.reduce(
    (total, coordinate, index) =>
      index ? total + lineKm(coordinates[index - 1], coordinate) : 0,
    0,
  );
}

export function lineKm(first, second) {
  const latitude1 = radians(first[1]);
  const latitude2 = radians(second[1]);
  const half =
    Math.sin((latitude2 - latitude1) / 2) ** 2 +
    Math.cos(latitude1) *
      Math.cos(latitude2) *
      Math.sin(radians(second[0] - first[0]) / 2) ** 2;
  return 12742 * Math.asin(Math.min(1, Math.sqrt(half)));
}

function distanceKm(first, second) {
  return lineKm([first.longitude, first.latitude], [second.longitude, second.latitude]);
}

/// Two records this close together are the same forecourt.
export function sameSite(first, second) {
  return distanceKm(first, second) < SAME_SITE_KM;
}

function radians(degrees) {
  return (degrees * Math.PI) / 180;
}

function validPoint(latitude, longitude) {
  return (
    Number.isFinite(latitude) &&
    Number.isFinite(longitude) &&
    Math.abs(latitude) <= 90 &&
    Math.abs(longitude) <= 180
  );
}

function compare(first, second) {
  return first < second ? -1 : first > second ? 1 : 0;
}

// ------------------------------------------------------------- formatting

export function formatRange(km, unit) {
  const value = unit === "km" ? km : km / KM_PER_MILE;
  return `${value < 10 ? Math.round(value * 10) / 10 : Math.round(value)} ${unit}`;
}

export function toUnit(km, unit) {
  return km == null ? null : unit === "km" ? km : km / KM_PER_MILE;
}

export function fromUnit(value, unit) {
  return unit === "km" ? value : value * KM_PER_MILE;
}

export function formatUnitPrice({ amount, currency }, electric = false) {
  const unit = electric ? "kWh" : "litre";
  if (currency === "GBP") return `${amount.toFixed(1)}p a ${unit}`;
  return `${money(amount / 100, currency, 3)} a ${unit}`;
}

export function formatSaving({ minor, currency }) {
  return money(minor / 100, currency, 2);
}

function money(value, currency, digits) {
  return new Intl.NumberFormat("en-GB", {
    style: "currency",
    currency,
    minimumFractionDigits: digits,
    maximumFractionDigits: digits,
  }).format(value);
}

export function describeBackup(backup, unit) {
  const distance = formatRange(backup.distanceFromPrimaryKm, unit);
  return {
    ahead: `${distance} further on`,
    "ahead-on-reserve": `${distance} further on, using the reserve`,
    "turn-back": `${distance} before it. Turn back if the first is shut`,
    "decide-early": `${distance} before it. Fill up here if you doubt the next one`,
  }[backup.relation];
}
