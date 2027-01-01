import {
  countryBrief,
  createCountryLookup,
  fetchPassReports,
  normaliseBikeProfile,
  passesOnRoute,
  passStatus,
  routeCountries,
} from "./planner-bike.mjs?v=fe571e9e";
import { el, lazyJson, parseJson, readStored, writeStored } from "./planner-panel-kit.mjs?v=e1cbd55b";
import { BIKE_PROFILE_KEY } from "./planner-storage.mjs?v=591a50f0";

/// The bike profile, and the country and pass notes for the current route.
export function createBikePanel({ apiBase, formatAlong, onProfileChange }) {
  const find = (id) => document.getElementById(id);
  const ui = {
    bikeClass: find("bike-class"),
    emissions: find("bike-emissions"),
    noise: find("bike-noise"),
    roads: find("bike-roads"),
    urban: find("bike-urban"),
    brief: find("route-brief"),
    count: find("brief-count"),
    notices: find("bike-notices"),
    countries: find("country-list"),
    passSection: find("pass-section"),
    passes: find("pass-list"),
    month: find("ride-month"),
  };
  const loadRules = lazyJson("/data/country-rules.json");
  const loadAreas = lazyJson("/data/road-jurisdictions.geojson");
  let profile = readStored(BIKE_PROFILE_KEY, (text) => normaliseBikeProfile(parseJson(text)));
  let lookup = null;
  let current = { coordinates: [], visits: [], passes: [] };
  let reports = new Map();
  let reportsRequested = false;

  ui.month.append(
    ...Array.from({ length: 12 }, (_, month) =>
      el("option", {
        value: String(month + 1),
        textContent: new Intl.DateTimeFormat("en-GB", { month: "long" }).format(
          new Date(2026, month, 15),
        ),
      }),
    ),
  );
  ui.month.value = String(new Date().getMonth() + 1);
  ui.bikeClass.value = profile.displacementClass ?? "";
  ui.emissions.value = profile.emissionBadge ?? "";
  ui.noise.value = profile.stationaryNoiseDb ?? "";
  ui.roads.value = profile.roadSuitability;
  ui.urban.checked = profile.stayOnMainUrbanRoads;

  for (const field of [ui.bikeClass, ui.emissions, ui.noise, ui.roads, ui.urban]) {
    field.addEventListener("change", () => {
      const previous = profile;
      ui.noise.ariaInvalid = String(!ui.noise.checkValidity());
      profile = normaliseBikeProfile({
        displacementClass: ui.bikeClass.value,
        emissionBadge: ui.emissions.value,
        stationaryNoiseDb: ui.noise.value,
        roadSuitability: ui.roads.value,
        stayOnMainUrbanRoads: ui.urban.checked,
      });
      writeStored(BIKE_PROFILE_KEY, profile);
      void render();
      onProfileChange({
        routingChanged: ["displacementClass", "roadSuitability", "stayOnMainUrbanRoads"].some(
          (key) => previous[key] !== profile[key],
        ),
      });
    });
  }
  ui.month.addEventListener("change", renderPasses);

  async function countriesOn(coordinates) {
    if (coordinates.length < 2) return [];
    if (coordinates === current.coordinates) return current.visits;
    const [{ countries }, areas] = await Promise.all([loadRules(), loadAreas()]);
    lookup ??= createCountryLookup(areas);
    return routeCountries(coordinates, lookup).map((visit) => ({
      ...visit,
      name: countries[visit.code]?.name ?? visit.code,
    }));
  }

  async function showRoute(coordinates) {
    const visits = await countriesOn(coordinates);
    current = { coordinates, visits, passes: passesOnRoute(coordinates) };
    await render();
    return visits.map(({ code }) => code);
  }

  async function render() {
    const { visits, passes } = current;
    ui.brief.hidden = !visits.length && !passes.length;
    if (ui.brief.hidden) return;
    const { countries: rules } = await loadRules();
    const { countries, notices } = countryBrief(visits, rules, profile);
    ui.count.textContent = [
      countries.length > 1 ? `${countries.length} countries` : countries[0]?.name,
      passes.length ? `${passes.length} ${passes.length === 1 ? "pass" : "passes"}` : null,
    ]
      .filter(Boolean)
      .join(", ");
    ui.notices.replaceChildren(
      ...notices.map((notice) => el("li", { className: "notice", textContent: notice })),
    );
    ui.countries.replaceChildren(
      ...countries.map((country, index) =>
        el(
          "li",
          {},
          el("h3", {
            textContent: index
              ? `${country.name}, from ${formatAlong(country.fromKm)}`
              : country.name,
          }),
          ...country.changes.map((change) =>
            el("p", { className: "border-change", textContent: change }),
          ),
          country.known
            ? el(
                "dl",
                {},
                ...country.facts.map(([label, value]) =>
                  el(
                    "div",
                    {},
                    el("dt", { textContent: label }),
                    el("dd", { textContent: value }),
                  ),
                ),
              )
            : el("p", {
                className: "notice",
                textContent: "This country is not on our list. Look up its road rules before you go.",
              }),
          country.advisories?.length &&
            el(
              "ul",
              {},
              ...country.advisories.map((advisory) => el("li", { textContent: advisory })),
            ),
        ),
      ),
    );
    renderPasses();
    if (passes.length && apiBase && !reportsRequested) {
      reportsRequested = true;
      fetchPassReports({ apiBase }).then(
        (latest) => {
          reports = latest;
          renderPasses();
        },
        () => {
          // The usual season is already on screen, so try again next time.
          reportsRequested = false;
        },
      );
    }
  }

  function renderPasses() {
    ui.passSection.hidden = !current.passes.length;
    const month = Number(ui.month.value);
    ui.passes.replaceChildren(
      ...current.passes.map((pass) => {
        const status = passStatus(pass, { report: reports.get(pass.id), month });
        const closed = ["closed", "seasonal_likely_closed"].includes(status.status);
        return el(
          "li",
          {},
          el("strong", {
            textContent: `${pass.name}, ${pass.elevation.toLocaleString("en-GB")} m, at ${formatAlong(pass.alongKm)}`,
          }),
          el("p", {
            className: `pass-status${closed ? " is-closed" : ""}`,
            textContent: `${status.label}. ${status.detail}`,
          }),
          status.source && el("p", { textContent: `Source: ${status.source}` }),
        );
      }),
    );
  }

  return { profile: () => profile, countriesOn, showRoute };
}
