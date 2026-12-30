import {
  CHARGE_KWH_PER_STOP,
  describeBackup,
  fetchRoutePrices,
  formatRange,
  formatSaving,
  formatUnitPrice,
  FUEL_LITRES_PER_STOP,
  FUEL_STRATEGIES,
  fromUnit,
  mergeStationReports,
  normaliseFuelSettings,
  planFuelStops,
  resolveFuelRange,
  routeLengthKm,
  sameSite,
  routePriceTiles,
  stationsForGrade,
  toUnit,
} from "./planner-fuel.mjs?v=37eb0dfc";
import { el, lazyJson, parseJson, readStored, writeStored } from "./planner-panel-kit.mjs?v=e1cbd55b";
import { FUEL_SETTINGS_KEY } from "./planner-storage.mjs?v=591a50f0";

const NO_ROUTE = "Add a route first, then plan its fuel stops.";
const STATION_LIST_COUNTRIES = new Set(["GB", "IE", "IM", "JE", "GG"]);

/// The fuel stops section of the planner. The route itself belongs to
/// planner.js, which passes it in and receives the stops to add.
export function createFuelPanel({
  map,
  apiBase,
  getRoute,
  getSignature,
  getCountries,
  isOnRoute,
  addToRoute,
}) {
  const find = (id) => document.getElementById(id);
  const ui = {
    solo: find("fuel-solo"),
    group: find("fuel-group"),
    range: find("fuel-range"),
    bikes: find("fuel-bikes"),
    addBike: find("fuel-add-bike"),
    unit: find("fuel-unit"),
    reserve: find("fuel-reserve"),
    grade: find("fuel-grade"),
    connector: find("fuel-connector"),
    connectorField: find("fuel-connector-field"),
    strategy: find("fuel-strategy"),
    button: find("plan-fuel"),
    status: find("fuel-status"),
    plan: find("fuel-plan"),
    summary: find("fuel-summary"),
    legs: find("fuel-legs"),
    warning: find("fuel-warning"),
    longer: find("fuel-longer"),
    addAll: find("fuel-add-all"),
    backups: find("fuel-gpx-backups"),
    assumptions: find("fuel-assumptions"),
    attribution: find("fuel-attribution"),
    modes: [...document.querySelectorAll('input[name="fuel-mode"]')],
  };
  const loadCatalogue = lazyJson("/data/fuel-stations.json");
  let settings = readStored(FUEL_SETTINGS_KEY, (text) => normaliseFuelSettings(parseJson(text)));
  let plan = null;
  let plannedFor = null;
  let request = null;
  let pins = [];

  showSettings();

  for (const mode of ui.modes) {
    mode.addEventListener("change", () => {
      settings.mode = ui.modes.find(({ checked }) => checked).value;
      if (settings.mode === "group" && !settings.bikes.length) {
        settings.bikes = [
          { name: "", rangeKm: null },
          { name: "", rangeKm: null },
        ];
      }
      settingsChanged(true);
    });
  }
  ui.unit.addEventListener("change", () => {
    readFields();
    settings.unit = ui.unit.value;
    settingsChanged(true);
  });
  for (const field of [ui.range, ui.reserve, ui.connector, ui.strategy]) {
    field.addEventListener("change", () => {
      readFields();
      settingsChanged();
    });
  }
  ui.grade.addEventListener("change", () => {
    readFields();
    settingsChanged(true);
  });
  ui.bikes.addEventListener("change", () => {
    readFields();
    settingsChanged();
  });
  ui.bikes.addEventListener("click", (event) => {
    const index = event.target.closest("[data-remove-bike]")?.dataset.removeBike;
    if (index == null) return;
    readFields();
    settings.bikes.splice(Number(index), 1);
    settingsChanged(true);
  });
  ui.addBike.addEventListener("click", () => {
    readFields();
    settings.bikes.push({ name: "", rangeKm: null });
    settingsChanged(true);
    ui.bikes.querySelector(".bike-row:last-child input")?.focus();
  });
  ui.backups.addEventListener("change", () => {
    settings.includeBackupsInGpx = ui.backups.checked;
    writeStored(FUEL_SETTINGS_KEY, settings);
  });
  ui.button.addEventListener("click", () => void makePlan());
  ui.addAll.addEventListener("click", () => {
    if (!plan) return;
    addToRoute(plan.legs.map(asStop), { replace: true });
  });
  ui.legs.addEventListener("click", (event) => {
    const button = event.target.closest("[data-fuel-action]");
    const leg = plan?.legs[Number(button?.dataset.leg)];
    if (!leg) return;
    if (button.dataset.fuelAction === "add") addToRoute([asStop(leg)], { replace: false });
    else showOnMap(leg);
  });

  function showSettings() {
    const { unit } = settings;
    for (const mode of ui.modes) mode.checked = mode.value === settings.mode;
    ui.solo.hidden = settings.mode !== "solo";
    ui.group.hidden = settings.mode !== "group";
    ui.unit.value = unit;
    ui.range.value = shown(settings.soloRangeKm);
    ui.range.min = unit === "km" ? 30 : 19;
    ui.range.max = unit === "km" ? 1000 : 620;
    ui.reserve.value = shown(settings.reserveKm);
    ui.grade.value = settings.grade;
    ui.connector.value = settings.connector;
    ui.connectorField.hidden = settings.grade !== "electric";
    ui.strategy.value = settings.strategy;
    ui.backups.checked = settings.includeBackupsInGpx;
    ui.bikes.replaceChildren(
      ...settings.bikes.map((bike, index) =>
        el(
          "div",
          { className: "bike-row" },
          labelled(`Bike ${index + 1} name`, {
            value: bike.name,
            placeholder: `Bike ${index + 1}`,
            maxLength: 40,
            autocomplete: "off",
            dataset: { bikeName: "" },
          }),
          labelled(`Bike ${index + 1} range in ${unit === "km" ? "kilometres" : "miles"}`, {
            type: "number",
            inputMode: "decimal",
            value: shown(bike.rangeKm),
            placeholder: unit,
            min: ui.range.min,
            max: ui.range.max,
            dataset: { bikeRange: "" },
          }),
          el("button", {
            className: "text-button",
            type: "button",
            textContent: "Remove",
            ariaLabel: `Remove bike ${index + 1}`,
            dataset: { removeBike: String(index) },
          }),
        ),
      ),
    );
  }

  function shown(km) {
    return km == null ? "" : String(Math.round(toUnit(km, settings.unit)));
  }

  function labelled(label, properties) {
    return el("input", { ...properties, ariaLabel: label });
  }

  function readFields() {
    const read = (input) =>
      input.value.trim() === "" ? null : fromUnit(Number(input.value), settings.unit);
    settings = normaliseFuelSettings({
      ...settings,
      soloRangeKm: read(ui.range),
      reserveKm: read(ui.reserve),
      grade: ui.grade.value,
      connector: ui.connector.value,
      strategy: ui.strategy.value,
      bikes: [...ui.bikes.querySelectorAll(".bike-row")].map((row) => ({
        name: row.querySelector("[data-bike-name]").value,
        rangeKm: read(row.querySelector("[data-bike-range]")),
      })),
    });
    for (const input of [ui.range, ...ui.bikes.querySelectorAll("[data-bike-range]")]) {
      input.ariaInvalid = String(input.value !== "" && !input.checkValidity());
    }
  }

  function settingsChanged(redraw = false) {
    if (redraw) showSettings();
    writeStored(FUEL_SETTINGS_KEY, settings);
    if (plan) clearPlan("Settings changed. Plan the fuel stops again.");
  }

  function setStatus(message, isError = false) {
    ui.status.textContent = message;
    ui.status.classList.toggle("is-error", isError);
  }

  function clearPlan(message = "") {
    request?.abort();
    request = null;
    plan = null;
    plannedFor = null;
    ui.plan.hidden = true;
    for (const pin of pins) pin.remove();
    pins = [];
    setStatus(message);
    updateButton();
  }

  function isPlanned(stop) {
    return Boolean(plan?.legs.some(({ primary }) => sameSite(primary.station, stop)));
  }

  function updateButton() {
    ui.button.disabled = Boolean(request) || getRoute().length < 2;
  }

  async function makePlan() {
    readFields();
    let range;
    try {
      range = resolveFuelRange(settings);
    } catch (error) {
      setStatus(error.message, true);
      return;
    }
    const coordinates = getRoute();
    clearPlan();
    const controller = new AbortController();
    request = controller;
    updateButton();
    setStatus("Looking for fuel along the route…");
    try {
      const { grade, connector, strategy } = settings;
      const [catalogue, countries, live] = await Promise.all([
        loadCatalogue(),
        getCountries().catch(() => []),
        apiBase
          ? fetchRoutePrices({
              apiBase,
              tiles: routePriceTiles(
                coordinates,
                FUEL_STRATEGIES[strategy].corridorKm,
              ),
              grade,
              connector,
              signal: controller.signal,
            })
          : { reports: [], sources: [], complete: false },
      ]);
      if (request !== controller) return;
      plan = planFuelStops({
        coordinates,
        stations: mergeStationReports(
          stationsForGrade(catalogue, { grade, connector }),
          live.reports,
        ),
        range,
        strategy,
        grade,
      });
      plannedFor = getSignature(isPlanned);
      showPlan({ live, countries, catalogue });
    } catch (error) {
      if (request !== controller || error.name === "AbortError") return;
      setStatus(
        "The station list could not be loaded. Check your connection and try again.",
        true,
      );
    } finally {
      if (request === controller) request = null;
      updateButton();
    }
  }

  function showPlan({ live, countries, catalogue }) {
    const { unit } = settings;
    const { range } = plan;
    const priced = live.reports.some(({ price }) => price);
    const uncovered = countries.filter(({ code }) => !STATION_LIST_COUNTRIES.has(code));
    setStatus(
      [
        priced ? "" : "Live prices unavailable. Stops are placed by range and detour.",
        priced && !live.complete ? "Some live prices did not load." : "",
        uncovered.length
          ? `The built-in station list does not cover ${listOf(uncovered.map(({ name }) => name))}. Stations there appear only when live prices load.`
          : "",
      ]
        .filter(Boolean)
        .join(" "),
    );
    ui.summary.textContent = plan.needed
      ? `${range.limitedBy ? `${range.limitedBy} has the shortest range, ${formatRange(range.limitingKm, unit)}. ` : ""}Stops are planned within ${formatRange(range.safeKm, unit)}, which keeps ${formatRange(range.reserveKm, unit)} in reserve.`
      : `This route is ${formatRange(plan.routeKm, unit)}. It fits inside one tank with ${formatRange(range.reserveKm, unit)} in reserve, so no fuel stop is needed.`;
    ui.warning.hidden = !plan.warning;
    if (plan.warning) {
      ui.warning.textContent = `After ${formatRange(plan.warning.fromKm, unit)}: ${plan.warning.text}`;
    }
    ui.assumptions.textContent = [
      "The plan assumes every tank is full at the start.",
      plan.legs.some(({ saving }) => saving)
        ? `Savings are a guide. They compare ${plan.electric ? `${CHARGE_KWH_PER_STOP} kWh` : `${FUEL_LITRES_PER_STOP} litres`} per bike with the dearest current price in reach, before any extra miles.`
        : "",
      plan.electric
        ? "Check that each charger is working and suits your bike before you rely on it."
        : "Opening hours are not checked, so ring ahead for a late or remote stop.",
    ]
      .filter(Boolean)
      .join(" ");
    ui.attribution.replaceChildren(
      `Stations: ${catalogue.attribution}, checked ${catalogue.extractDate}.`,
      ...live.sources.flatMap((source) => [
        ` Prices: ${source.attribution}.`,
        ...(source.reportErrorUrl
          ? [
              " ",
              el("a", {
                href: source.reportErrorUrl,
                target: "_blank",
                rel: "noreferrer",
                textContent: "Report a wrong price",
              }),
            ]
          : []),
      ]),
    );
    ui.plan.hidden = false;
    ui.longer.hidden = true;
    showLegs();
  }

  function showLegs() {
    const { unit } = settings;
    ui.legs.hidden = !plan.legs.length;
    ui.addAll.hidden = !plan.legs.length;
    ui.backups.closest("label").hidden = !plan.legs.some(({ backup }) => backup);
    ui.addAll.disabled = plan.legs.every(({ primary }) => isOnRoute(primary.station));
    ui.addAll.textContent = ui.addAll.disabled
      ? "Fuel stops are on the route"
      : "Add fuel stops to route";
    ui.legs.replaceChildren(
      ...plan.legs.map((leg, index) => {
        const { station, detourKm } = leg.primary;
        const added = isOnRoute(station);
        const [distance, distanceUnit] = formatRange(leg.primary.alongKm, unit).split(" ");
        return el(
          "li",
          {},
          el("p", { className: "fuel-distance" }, distance, el("small", { textContent: distanceUnit })),
          el(
            "div",
            { className: "fuel-leg-body" },
            el("h3", { textContent: station.name }),
            el("p", {
              textContent: `${formatRange(leg.legKm, unit)} since the last fill. ${
                detourKm < 0.4 ? "Beside the route." : `About ${formatRange(detourKm, unit)} of detour.`
              }`,
            }),
            el("p", {
              textContent: station.price
                ? `${formatUnitPrice(station.price, plan.electric)}, ${priceAge(station.price)}.`
                : "No current price.",
            }),
            leg.saving &&
              el("p", {
                className: "fuel-saving",
                textContent: `Saves about ${formatSaving(leg.saving)} a bike against the dearest in reach.`,
              }),
            !station.gradeRecorded &&
              el("p", {
                textContent: plan.electric
                  ? "Connector not recorded. Check before you rely on it."
                  : "Grade not recorded. Check that it sells yours.",
              }),
            leg.usesReserve &&
              el("p", { className: "notice", textContent: "Reaching this stop uses the reserve." }),
            leg.backup
              ? el("p", {
                  textContent: `Backup: ${leg.backup.station.name}, ${describeBackup(leg.backup, unit)}.`,
                })
              : el("p", {
                  className: "notice",
                  textContent:
                    "No backup station in range. Fill up early, or check this one is open before you go.",
                }),
            el(
              "div",
              { className: "row-actions" },
              el("button", {
                className: "text-button",
                type: "button",
                disabled: added,
                textContent: added ? "On the route" : "Add to route",
                dataset: { fuelAction: "add", leg: String(index) },
              }),
              el("button", {
                className: "text-button",
                type: "button",
                textContent: "Show on map",
                dataset: { fuelAction: "show", leg: String(index) },
              }),
            ),
          ),
        );
      }),
    );
    showPins();
  }

  function showPins() {
    for (const pin of pins) pin.remove();
    pins = plan.legs.flatMap((leg, index) => [
      ...(leg.backup ? [pin(leg, leg.backup, index, true)] : []),
      ...(isOnRoute(leg.primary.station) ? [] : [pin(leg, leg.primary, index, false)]),
    ]);
  }

  function pin(leg, { station }, index, isBackup) {
    const label = isBackup
      ? `Backup for fuel stop ${index + 1}: ${station.name}`
      : `Fuel stop ${index + 1}: ${station.name}`;
    const element = el("button", {
      className: `fuel-pin${isBackup ? " is-backup" : ""}`,
      type: "button",
      textContent: isBackup ? "B" : "F",
      title: label,
      ariaLabel: label,
    });
    element.addEventListener("click", (event) => {
      event.stopPropagation();
      ui.legs.children[index]?.scrollIntoView({ block: "center" });
      ui.legs.children[index]?.querySelector("button:not(:disabled)")?.focus();
    });
    return new maplibregl.Marker({ element, anchor: "center" })
      .setLngLat([station.longitude, station.latitude])
      .addTo(map);
  }

  function showOnMap({ primary, backup }) {
    const bounds = new maplibregl.LngLatBounds();
    for (const stop of [primary, backup]) {
      if (stop) bounds.extend([stop.station.longitude, stop.station.latitude]);
    }
    map.fitBounds(bounds, { padding: 90, maxZoom: 14 });
  }

  function asStop({ primary }) {
    const { name, longitude, latitude } = primary.station;
    return { name, longitude, latitude, alongKm: primary.alongKm };
  }

  return {
    /// Keeps the plan while only its own fuel stops were added to the route.
    routeChanged() {
      const hasRoute = getRoute().length > 1;
      if (request || (plan && getSignature(isPlanned) !== plannedFor)) {
        clearPlan("The route changed. Plan the fuel stops again.");
      } else if (plan) {
        showLegs();
        const extraKm = hasRoute ? routeLengthKm(getRoute()) - plan.routeKm : 0;
        ui.longer.hidden = extraKm < 3;
        ui.longer.textContent = `These stops make the route about ${formatRange(extraKm, settings.unit)} longer, so the distances above have changed. Plan again to check every gap.`;
      } else if (!hasRoute) {
        setStatus(NO_ROUTE);
      } else if (ui.status.textContent.trim() === NO_ROUTE) {
        setStatus("");
      }
      updateButton();
    },
    /// Backups travel only with the fuel stop they stand in for.
    gpxBackups() {
      if (!plan || !settings.includeBackupsInGpx) return [];
      return plan.legs
        .filter(({ primary, backup }) => backup && isOnRoute(primary.station))
        .map(({ primary, backup }) => ({
          name: backup.station.name,
          longitude: backup.station.longitude,
          latitude: backup.station.latitude,
          forStop: primary.station.name,
        }));
    },
  };
}

function priceAge({ reportedAt }) {
  const hours = Math.floor((Date.now() - reportedAt) / 3_600_000);
  if (hours < 1) return "reported in the last hour";
  if (hours < 24) return `reported ${hours} ${hours === 1 ? "hour" : "hours"} ago`;
  const days = Math.floor(hours / 24);
  return `reported ${days} ${days === 1 ? "day" : "days"} ago`;
}

function listOf(names) {
  return new Intl.ListFormat("en-GB", { type: "disjunction" }).format(names);
}
