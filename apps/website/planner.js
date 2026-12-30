import {
  buildGpx,
  clubGpxFileName,
  controlBefore,
  biasCircularRideCoordinates,
  buildRouteMarkerPlan,
  chooseRoadRoute,
  circularRideShapingCoordinates,
  circularRideItinerary,
  circularRideDistanceWithinTolerance,
  circularRouteHasUTurn,
  circularHeatmapBiasAvailable,
  decodePolyline,
  dayRideDistanceMetres,
  formatDistance,
  formatDuration,
  formatRouteBendScore,
  gpxFileName,
  motorcycleCostingOptions,
  requiresMotorcycleCosting,
  resolveProgressiveRoadRoute,
  routeBendScore,
  routeManeuvers,
  routeSelfCrossingArrows,
  standardRoutingFallbackPreferences,
  standardRoutingFallbackWarning,
  StateHistory,
} from "./planner-core.mjs?v=cc190644";
import {
  BIKER_PLACES,
  bikerPlaceKey,
  bikerPlacesGeoJson,
  distanceBetweenPlaces,
  normalizePlaceQuery,
  searchBikerPlaces,
  sortBikerPlaces,
} from "./biker-places.mjs?v=677b35c8";
import { bikeRoutingPreferences, mustAvoidMotorways } from "./planner-bike.mjs?v=fe571e9e";
import { createBikePanel } from "./planner-bike-panel.mjs?v=6a02a304";
import { sameSite } from "./planner-fuel.mjs?v=37eb0dfc";
import { createFuelPanel } from "./planner-fuel-panel.mjs?v=7883d1f6";
import { createPassports } from "./planner-passports.mjs?v=8f05089e";
import { createPlacesPanel } from "./planner-places-panel.mjs?v=5104652f";
import {
  BIKE_PROFILE_KEY,
  CUSTOM_PLACES_KEY,
  decodePlannerDraft,
  encodePlannerDraft,
  FUEL_SETTINGS_KEY,
  PLANNER_DRAFT_KEY,
} from "./planner-storage.mjs?v=591a50f0";
import {
  buildPlanEmailHref,
  buildPlannerPlanUrl,
  createRoutePlan,
  fetchRoutePlan,
  normalizePlanCode,
} from "./planner-plan.mjs?v=6d0e2056";
import {
  DISCOVERY_CATALOGUE_URL,
  DISCOVERY_CATEGORIES,
  discoveryFeatureAnchor,
  discoveryRoadFacts,
  discoveryRouteStop,
  emptyFeatureCollection,
  filterDiscoveryFeatures,
  nearbyDiscoveryFeatures,
} from "./discovery-catalogue.mjs?v=ddf1a08d";
import {
  createSuggestionDraft,
  decodeSuggestionQueue,
  DISCOVERY_SUGGESTION_QUEUE_KEY,
  encodeSuggestionQueue,
  submissionPayload,
} from "./discovery-suggestions.mjs?v=b188a7f2";
import {
  GLOBAL_HEATMAP_INTENSITY,
  GLOBAL_HEATMAP_LAYER_OPACITY,
  GLOBAL_HEATMAP_VISIBLE_KEY,
  GlobalHeatmapLoader,
  globalHeatmapColorExpression,
} from "./global-heatmap.mjs?v=7de93f5d";
import {
  loadRoutingServices,
  placeSearchResults,
  placeSearchUrl,
  resolveRoutingServices,
} from "./planner-services.mjs?v=c45a35ab";

const MAP_STYLE_URL = "https://tiles.openfreemap.org/styles/liberty";
const ROUTING_TIMEOUT_MS = 8_000;
const MAX_STOPS = 50;
const TEC_GPX_NAMESPACE = "https://tailendcharlie.app/gpx/1";
const SEARCH_CACHE_KEY = "tec-planner-search-v1";
const SEARCH_CACHE_MAX_AGE = 7 * 24 * 60 * 60 * 1000;
const CATALOG_TABLE_BATCH_SIZE = 75;
const RELAY_API_URL = document
  .querySelector('meta[name="tec-discovery-api"]')
  ?.content?.replace(/\/$/, "");
const DISCOVERY_API_URL = RELAY_API_URL;

// Where routing and place search go (#917): the services the relay advertises,
// else the public ones. Requests wait for the answer, which gives up after a
// few seconds rather than holding the planner.
let routingServices = resolveRoutingServices(null);
const routingServicesReady = loadRoutingServices({ relayApiUrl: RELAY_API_URL }).then(
  (services) => {
    routingServices = services;
  },
);

const elements = {
  clearRoute: document.querySelector("#clear-route"),
  circularFuelFrequency: document.querySelector("#circular-fuel-frequency"),
  circularComfortFrequency: document.querySelector("#circular-comfort-frequency"),
  circularMealTime: document.querySelector("#circular-meal-time"),
  circularHeatmapPreference: document.querySelector("#circular-heatmap-preference"),
  circularDirection: document.querySelector("#circular-direction"),
  circularDistance: document.querySelector("#circular-distance"),
  circularGeneratorStatus: document.querySelector("#circular-generator-status"),
  circularLength: document.querySelector("#circular-length"),
  generateCircular: document.querySelector("#generate-circular"),
  generateCircularAnother: document.querySelector("#generate-circular-another"),
  avoidFerries: document.querySelector("#avoid-ferries"),
  avoidMajorRoads: document.querySelector("#avoid-major-roads"),
  avoidMotorways: document.querySelector("#avoid-motorways"),
  avoidTolls: document.querySelector("#avoid-tolls"),
  avoidUnsurfacedByways: document.querySelector("#avoid-unsurfaced-byways"),
  bikerBrowser: document.querySelector("#biker-browser"),
  bikerCatalogResults: document.querySelector("#biker-catalog-results"),
  bikerCatalogStatus: document.querySelector("#biker-catalog-status"),
  bikerFilter: document.querySelector("#biker-place-filter"),
  bikerLayerVisible: document.querySelector("#biker-layer-visible"),
  bikerLayerVisibleMenu: document.querySelector("#biker-layer-visible-menu"),
  bikerSort: document.querySelector("#biker-place-sort"),
  browseBikerStops: document.querySelector("#browse-biker-stops"),
  clearSavedDraft: document.querySelector("#clear-saved-draft"),
  copyPlanCode: document.querySelector("#copy-plan-code"),
  createPlanCode: document.querySelector("#create-plan-code"),
  distance: document.querySelector("#route-distance"),
  download: document.querySelector("#download-gpx"),
  downloadClub: document.querySelector("#download-club-gpx"),
  duration: document.querySelector("#route-duration"),
  draftSaveStatus: document.querySelector("#draft-save-status"),
  editPlan: document.querySelector("#edit-plan"),
  emptyStops: document.querySelector("#empty-stops"),
  expand: document.querySelector("#map-expand"),
  expandLabel: document.querySelector(".map-expand-label"),
  mapInstructions: document.querySelector("#map-instructions"),
  mapShell: document.querySelector("#map-shell"),
  emailPlan: document.querySelector("#email-plan"),
  importGpx: document.querySelector("#import-gpx"),
  planCode: document.querySelector("#plan-code"),
  planCodeQr: document.querySelector("#plan-code-qr"),
  planExpiry: document.querySelector("#plan-expiry"),
  planShareResult: document.querySelector("#plan-share-result"),
  discoveryLayerStatus: document.querySelector("#discovery-layer-status"),
  layerGoodRoad: document.querySelector("#layer-good-road"),
  layerMountainPass: document.querySelector("#layer-mountain-pass"),
  layerTwisty: document.querySelector("#layer-twisty"),
  layerGlobalRides: document.querySelector("#layer-global-rides"),
  globalHeatmapStatus: document.querySelector("#global-heatmap-status"),
  markerCandidate: document.querySelector("#marker-candidate"),
  markerReview: document.querySelector("#marker-review"),
  markerReviewList: document.querySelector("#marker-review-list"),
  markerReviewSummary: document.querySelector("#marker-review-summary"),
  markerRejectedList: document.querySelector("#marker-rejected-list"),
  markerRejectedSection: document.querySelector("#marker-rejected-section"),
  addMarkerCandidate: document.querySelector("#add-marker-candidate"),
  placeQuery: document.querySelector("#place-query"),
  placeSearch: document.querySelector("#place-search"),
  rideName: document.querySelector("#ride-name"),
  routeStyle: document.querySelector("#route-style"),
  resetAdjustments: document.querySelector("#reset-adjustments"),
  redoRoute: document.querySelector("#redo-route"),
  searchResults: document.querySelector("#search-results"),
  status: document.querySelector("#route-status"),
  stopList: document.querySelector("#stop-list"),
  suggestDiscovery: document.querySelector("#suggest-discovery"),
  suggestionAction: document.querySelector("#suggestion-action"),
  suggestionCategory: document.querySelector("#suggestion-category"),
  suggestionDialog: document.querySelector("#suggestion-dialog"),
  suggestionEvidence: document.querySelector("#suggestion-evidence"),
  suggestionForm: document.querySelector("#suggestion-form"),
  suggestionLocation: document.querySelector("#suggestion-location"),
  suggestionName: document.querySelector("#suggestion-name"),
  suggestionNearby: document.querySelector("#suggestion-nearby"),
  suggestionReason: document.querySelector("#suggestion-reason"),
  pickSuggestionLocation: document.querySelector("#pick-suggestion-location"),
  sendSuggestionQueue: document.querySelector("#send-suggestion-queue"),
  twistiness: document.querySelector("#route-twistiness"),
  undoRoute: document.querySelector("#undo-route"),
};

let stops = [];
let shapingPoints = [];
let routeCoordinates = [];
let routeLegGeometries = [];
let routeManeuverList = [];
let markerReview = { rejected: [], added: [] };
let routedControls = [];
let routeAppliedPreferences = null;
let motorcycleRoutingUnavailable = false;
let routeDistance = null;
let routeDuration = null;
let routeBendScoreValue = null;
let crossingArrowRoute = null;
let routeRequest = null;
let routeRequestSequence = 0;
let searchRequest = null;
let lastSearchAt = 0;
let stopSequence = 0;
let shapeSequence = 0;
let listDrag = null;
let routeDrag = null;
let suppressNextMapClick = false;
let bikerPlacePopup = null;
let routeAdjustmentPopup = null;
let previewRouteRequest = null;
let previewRouteTimer = null;
let pendingPreviewControls = null;
let previewRouteSequence = 0;
let lastPreviewRouteAt = 0;
let catalogTravelTimeRequest = null;
let catalogTravelTimeSequence = 0;
let catalogTravelTimes = { startKey: "", durations: new Map() };
let draftSaveTimer = null;
let restoringDraft = false;
let draftLoaded = false;
let creatingPlanCode = false;
let latestPlanShare = null;
let discoveryCatalogue = emptyFeatureCollection();
let visibleDiscoveryCatalogue = emptyFeatureCollection();
let discoveryLoadRequest = null;
let discoveryPopup = null;
// Which candidate the popup is describing, and whether it was opened by hover
// rather than by a deliberate click. A hovered popup gets out of the way; a
// clicked one stays put.
let discoveryPopupFeatureId = null;
let discoveryPopupIsHover = false;
let circularRouteVariant = 0;
let pendingCircularDistanceMetres = null;
let suggestionCoordinate = null;
let suggestionGeometry = null;
let suggestionSegmentStart = null;
let suggestionPickMode = false;
let placePick = null;
// Stops for which the law keeps this bike off motorways, found from the
// countries the route crosses. Cleared by comparing with the current stops.
let motorwayBanFor = null;
let routeChangeTimer = null;
const plannedFuelStopIds = new Set();
let suggestionTargetFeatureId = null;
let suggestionQueue = loadSuggestionQueue();
const routeHistory = new StateHistory(50);
const routePreferenceElements = [
  elements.routeStyle,
  elements.avoidMotorways,
  elements.avoidMajorRoads,
  elements.avoidTolls,
  elements.avoidFerries,
  elements.avoidUnsurfacedByways,
];
const discoveryLayerElements = [
  elements.layerTwisty,
  elements.layerMountainPass,
  elements.layerGoodRoad,
];

elements.browseBikerStops.textContent =
  `${BIKER_PLACES.length} biker cafés and meeting points`;
pruneSearchCache();
updateSuggestionQueueStatus();
try {
  elements.layerGlobalRides.checked =
    localStorage.getItem(GLOBAL_HEATMAP_VISIBLE_KEY) === "true";
} catch {
  elements.layerGlobalRides.checked = false;
}

const map = new maplibregl.Map({
  container: "map",
  style: MAP_STYLE_URL,
  center: [-2.5, 54.4],
  zoom: 5.1,
  attributionControl: false,
});

const bikePanel = createBikePanel({
  apiBase: RELAY_API_URL,
  formatAlong: (km) => formatDistance(km * 1000),
  onProfileChange: ({ routingChanged }) => {
    if (!routingChanged) return;
    motorwayBanFor = null;
    if (stops.length > 1) void routeStops(false);
  },
});
const fuelPanel = createFuelPanel({
  map,
  apiBase: RELAY_API_URL,
  getRoute: () => routeCoordinates,
  getSignature: fuelRouteSignature,
  getCountries: () => bikePanel.countriesOn(routeCoordinates),
  isOnRoute: (station) => Boolean(fuelStopAt(station)),
  addToRoute: addFuelStops,
});
const placesPanel = createPlacesPanel({
  map,
  pickOnMap,
  onAdd: (place) => {
    addStop(place);
    setStatus(`${place.name} added to the route.`);
  },
  onChange: () => passports.refresh(),
});

const passports = createPassports({
  personal: () => placesPanel.search(""),
  refreshMap: updatePassportPins,
  fit: fitBikerPlaces,
  start: () => stops[0],
  add: (place) => {
    const before = stops.length;
    addStop(place);
    if (stops.length > before) setStatus(`${place.name} added to the route.`);
  },
  estimate: async (from, to, signal) => {
    await routingServicesReady;
    const points = [from, to].map(p => `${p.longitude.toFixed(6)},${p.latitude.toFixed(6)}`).join(";");
    const url = new URL(`${routingServices.osrmBaseUrl}/table/v1/driving/${points}`);
    url.search = "sources=0&destinations=1&annotations=distance,duration";
    const response = await fetch(url, { signal: AbortSignal.any([signal, AbortSignal.timeout(10000)]) });
    if (!response.ok) throw new Error("No road estimate");
    const data = await response.json();
    const distance = data.distances?.[0]?.[0];
    const duration = data.durations?.[0]?.[0];
    if (!Number.isFinite(distance) || !Number.isFinite(duration) || distance <= 0 || duration <= 0) {
      throw new Error("No road estimate");
    }
    return { distance, duration };
  },
});

const globalHeatmapLoader = new GlobalHeatmapLoader({
  apiBase: RELAY_API_URL,
  onSnapshot: (snapshot) => {
    map.getSource("global-rides")?.setData(snapshot);
    updateHeatmapPreferenceAvailability();
  },
  onStatus: (status) => {
    elements.globalHeatmapStatus.textContent = status;
  },
});

map.addControl(
  new maplibregl.NavigationControl({ showCompass: false }),
  "bottom-left",
);
map.addControl(
  new maplibregl.AttributionControl({ compact: true }),
  "bottom-left",
);

map.on("style.load", () => {
  applyProviderLabelGuardToMap(map);
});

map.on("load", () => {
  map.addSource("global-rides", {
    type: "geojson",
    data: { type: "FeatureCollection", features: [] },
  });
  map.addLayer({
    id: "global-rides-heatmap",
    type: "heatmap",
    source: "global-rides",
    paint: {
      "heatmap-weight": ["get", "weight"],
      "heatmap-intensity": GLOBAL_HEATMAP_INTENSITY,
      "heatmap-radius": ["interpolate", ["linear"], ["zoom"], 5, 4, 12, 10, 17, 18],
      "heatmap-color": globalHeatmapColorExpression(),
      "heatmap-opacity": GLOBAL_HEATMAP_LAYER_OPACITY,
    },
    layout: {
      visibility: elements.layerGlobalRides.checked ? "visible" : "none",
    },
  });
  map.addImage("route-direction-arrow", createRouteArrowImage("#ffffff"), {
    pixelRatio: 2,
  });
  map.addImage("route-crossing-arrow", createRouteArrowImage("#f7c52b"), {
    pixelRatio: 2,
  });
  map.addSource("route-draft", emptyLineSource());
  map.addLayer({
    id: "route-draft-line",
    type: "line",
    source: "route-draft",
    layout: { "line-cap": "round", "line-join": "round" },
    paint: {
      "line-color": "#14231f",
      "line-width": 3,
      "line-dasharray": [1.5, 2],
      "line-opacity": 0.8,
    },
  });
  map.addSource("road-route", emptyLineSource());
  map.addLayer({
    id: "road-route-casing",
    type: "line",
    source: "road-route",
    layout: { "line-cap": "round", "line-join": "round" },
    paint: {
      "line-color": "#ffffff",
      "line-width": 9,
      "line-opacity": 0.86,
    },
  });
  map.addLayer({
    id: "road-route-line",
    type: "line",
    source: "road-route",
    layout: { "line-cap": "round", "line-join": "round" },
    paint: {
      "line-color": "#0b4f3c",
      "line-width": 6,
    },
  });
  map.addLayer({
    id: "road-route-arrows",
    type: "symbol",
    source: "road-route",
    layout: {
      "symbol-placement": "line",
      "symbol-spacing": 105,
      "icon-image": "route-direction-arrow",
      "icon-size": 0.38,
      "icon-rotation-alignment": "map",
      "icon-pitch-alignment": "map",
      "icon-keep-upright": false,
      "icon-allow-overlap": true,
    },
    paint: { "icon-opacity": 0.96 },
  });
  map.addSource("route-crossing-arrows", {
    type: "geojson",
    data: pointData([]),
  });
  map.addLayer({
    id: "road-route-crossing-arrows",
    type: "symbol",
    source: "route-crossing-arrows",
    layout: {
      "icon-image": "route-crossing-arrow",
      "icon-size": 0.5,
      "icon-rotate": ["-", ["get", "bearing"], 90],
      "icon-rotation-alignment": "map",
      "icon-pitch-alignment": "map",
      "icon-allow-overlap": true,
      "icon-ignore-placement": true,
    },
  });
  map.addLayer({
    id: "road-route-hit",
    type: "line",
    source: "road-route",
    layout: { "line-cap": "round", "line-join": "round" },
    paint: {
      "line-color": "#0b4f3c",
      "line-width": 24,
      "line-opacity": 0.01,
    },
  });
  map.addSource("route-marker-plan", {
    type: "geojson",
    data: pointData([]),
  });
  map.addLayer({
    id: "route-marker-dots",
    type: "circle",
    source: "route-marker-plan",
    paint: {
      "circle-color": [
        "match",
        ["get", "kind"],
        "safety-review",
        "#b3231a",
        "muster-point",
        "#2f9e6e",
        "#f7c52b",
      ],
      "circle-radius": ["case", ["==", ["get", "source"], "manual"], 8, 6],
      "circle-stroke-color": "#14231f",
      "circle-stroke-width": 2,
    },
  });
  map.addSource("biker-places", {
    type: "geojson",
    data: bikerPlacesGeoJson(passports.pins(elements.bikerLayerVisible.checked), passports.latest),
    cluster: true,
    clusterMaxZoom: 9,
    clusterRadius: 42,
  });
  map.addLayer({
    id: "biker-place-clusters",
    type: "circle",
    source: "biker-places",
    filter: ["has", "point_count"],
    paint: {
      "circle-color": "#7b4a1e",
      "circle-radius": ["step", ["get", "point_count"], 15, 6, 19, 12, 23],
      "circle-stroke-color": "#ffffff",
      "circle-stroke-width": 3,
    },
  });
  map.addLayer({
    id: "biker-place-cluster-count",
    type: "symbol",
    source: "biker-places",
    filter: ["has", "point_count"],
    layout: {
      "text-field": ["get", "point_count_abbreviated"],
      "text-font": ["Noto Sans Bold"],
      "text-size": 11,
      "text-allow-overlap": true,
    },
    paint: { "text-color": "#ffffff" },
  });
  map.addLayer({
    id: "biker-place-dots",
    type: "circle",
    source: "biker-places",
    filter: ["!", ["has", "point_count"]],
    paint: {
      "circle-color": [
        "case",
        ["!=", ["get", "visited"], ""], "#00764d",
        ["==", ["get", "archived"], true], "#606c76",
        "#7b4a1e",
      ],
      "circle-radius": ["case", ["!=", ["get", "visited"], ""], 10, 7],
      "circle-stroke-color": "#ffffff",
      "circle-stroke-width": 2,
    },
  });
  map.addSource("own-places", { type: "geojson", data: placesPanel.geoJson(passports.latest) });
  map.addLayer({
    id: "own-place-dots",
    type: "circle",
    source: "own-places",
    paint: {
      "circle-color": ["case", ["!=", ["get", "visited"], ""], "#00764d", "#ffffff"],
      "circle-radius": 7,
      "circle-stroke-color": "#7b4a1e",
      "circle-stroke-width": 5,
    },
  });
  for (const layerId of ["biker-place-clusters", "biker-place-dots", "own-place-dots"]) {
    map.on("mouseenter", layerId, () => {
      map.getCanvas().style.cursor = "pointer";
    });
    map.on("mouseleave", layerId, () => {
      map.getCanvas().style.cursor = "";
    });
  }
  installDiscoveryLayers();
  updateBikerLayerVisibility();
  updateMapLines();
  installRouteDragging();
  globalHeatmapLoader.setEnabled(elements.layerGlobalRides.checked);
  scheduleGlobalHeatmap(true);
  if (new URLSearchParams(window.location.search).has("code")) {
    void loadPlanFromUrl();
  } else {
    restorePlannerDraft();
  }
});

map.on("click", async (event) => {
  if (suppressNextMapClick) {
    suppressNextMapClick = false;
    return;
  }
  if (event.originalEvent.target?.closest?.(".maplibregl-marker, .maplibregl-ctrl")) {
    return;
  }
  if (suggestionPickMode) {
    await selectSuggestionMapLocation(event.lngLat);
    return;
  }
  if (placePick) {
    finishPlacePick({ longitude: event.lngLat.lng, latitude: event.lngLat.lat });
    return;
  }
  const ownPlace = map.getLayer("own-place-dots")
    ? map.queryRenderedFeatures(event.point, { layers: ["own-place-dots"] })[0]
    : null;
  if (ownPlace) {
    const place = placesPanel.find(ownPlace.properties.id);
    if (place) {
      showPlacePopup({ ...place, own: true, address: place.note }, "Your place", [
        place.longitude,
        place.latitude,
      ]);
    }
    return;
  }
  const cluster = map.getLayer("biker-place-clusters")
    ? map.queryRenderedFeatures(event.point, { layers: ["biker-place-clusters"] })[0]
    : null;
  if (cluster) {
    const source = map.getSource("biker-places");
    const zoom = await source.getClusterExpansionZoom(cluster.properties.cluster_id);
    map.easeTo({ center: cluster.geometry.coordinates, zoom });
    return;
  }
  const bikerPlace = map.getLayer("biker-place-dots")
    ? map.queryRenderedFeatures(event.point, { layers: ["biker-place-dots"] })[0]
    : null;
  if (bikerPlace) {
    showBikerPlacePopup(bikerPlace);
    return;
  }
  const discoveryCluster = map.getLayer("discovery-pass-clusters")
    ? map.queryRenderedFeatures(event.point, {
        layers: ["discovery-pass-clusters"],
      })[0]
    : null;
  if (discoveryCluster) {
    const source = map.getSource("discovery-passes");
    const zoom = await source.getClusterExpansionZoom(
      discoveryCluster.properties.cluster_id,
    );
    map.easeTo({ center: discoveryCluster.geometry.coordinates, zoom });
    return;
  }
  const discoveryFeature = queryDiscoveryFeature(event.point);
  if (discoveryFeature) {
    showDiscoveryPopup(discoveryFeature, event.lngLat);
    return;
  }
  if (routeCoordinates.length > 1 && closestRouteLeg(event.lngLat, 20) >= 0) {
    insertStopOnRoute(event.lngLat);
    return;
  }
  addStop({
    longitude: event.lngLat.lng,
    latitude: event.lngLat.lat,
    name: `Stop ${stops.length + 1}`,
  });
});

map.on("error", (event) => {
  if (event?.error) {
    setStatus("The map tiles could not be loaded. Check your connection and try again.", true);
  }
});
map.on("moveend", () => {
  updateDiscoveryViewport();
  scheduleGlobalHeatmap();
});

// Hover is the natural interaction for these facts on a desktop (#160). It shows
// the same content the click popup shows, so the two cannot disagree, and it
// never replaces a popup the rider has deliberately opened by clicking.
map.on("mousemove", (event) => {
  if (routeDrag) return;
  const feature = queryDiscoveryFeature(event.point);
  map.getCanvas().style.cursor = feature ? "pointer" : "";
  if (!feature) {
    if (discoveryPopupIsHover) closeDiscoveryPopup();
    return;
  }
  if (discoveryPopupFeatureId === feature.properties?.id) return;
  if (discoveryPopup && !discoveryPopupIsHover) return;
  showDiscoveryPopup(feature, event.lngLat, { hover: true });
});
map.on("mouseout", () => {
  if (discoveryPopupIsHover) closeDiscoveryPopup();
});

elements.placeSearch.addEventListener("submit", searchPlaces);
elements.bikerBrowser.addEventListener("toggle", toggleBikerBrowser);
elements.bikerFilter.addEventListener("input", renderBikerCatalog);
elements.bikerFilter.addEventListener("keydown", (event) => {
  if (event.key === "Enter") event.preventDefault();
});
elements.bikerSort.addEventListener("change", changeBikerSort);
elements.bikerLayerVisible.addEventListener("change", changeBikerLayerVisibility);
elements.bikerLayerVisibleMenu.addEventListener("change", changeBikerLayerVisibility);
elements.layerGlobalRides.addEventListener("change", changeGlobalHeatmapVisibility);
elements.stopList.addEventListener("input", editStop);
elements.stopList.addEventListener("change", commitCoordinateEdit);
elements.stopList.addEventListener("click", handleStopAction);
elements.stopList.addEventListener("pointerdown", beginListDrag);
elements.clearRoute.addEventListener("click", clearRoute);
elements.circularLength.addEventListener("change", changeCircularLength);
elements.generateCircular.addEventListener("click", () => generateCircularRide(false));
elements.generateCircularAnother.addEventListener("click", () => generateCircularRide(true));
elements.resetAdjustments.addEventListener("click", resetRouteAdjustments);
elements.undoRoute.addEventListener("click", undoRouteChange);
elements.redoRoute.addEventListener("click", redoRouteChange);
elements.markerReviewList.addEventListener("click", handleMarkerReviewAction);
elements.markerRejectedList.addEventListener("click", handleMarkerReviewAction);
elements.addMarkerCandidate.addEventListener("click", addSelectedMarkerCandidate);
elements.clearSavedDraft.addEventListener("click", clearSavedPlannerData);
elements.download.addEventListener("click", () => downloadGpx());
elements.downloadClub.addEventListener("click", () => downloadGpx({ club: true }));
elements.importGpx?.addEventListener("change", () => void importGpxFile());
elements.createPlanCode.addEventListener("click", () => void createPlanCode());
elements.emailPlan.addEventListener("click", () => void emailRoute());
elements.copyPlanCode.addEventListener("click", copyPlanCode);
elements.expand.addEventListener("click", toggleExpandedMap);
for (const layerToggle of discoveryLayerElements) {
  layerToggle.addEventListener("change", changeDiscoveryLayers);
}
elements.suggestDiscovery.addEventListener("click", openSuggestionDialog);
elements.pickSuggestionLocation.addEventListener("click", pickSuggestionLocation);
elements.suggestionForm.addEventListener("submit", queueSuggestion);
elements.sendSuggestionQueue.addEventListener("click", confirmSendSuggestionQueue);
elements.suggestionAction.addEventListener("change", updateSuggestionNearby);
elements.suggestionCategory.addEventListener("change", changeSuggestionCategory);
window.addEventListener("online", updateSuggestionQueueStatus);
elements.rideName.addEventListener("input", () => {
  updateDownloadState();
  scheduleDraftSave();
});
for (const preference of routePreferenceElements) {
  preference.addEventListener("focus", rememberPreferenceValue);
  preference.addEventListener("change", changeRoutePreference);
  rememberPreferenceValue({ target: preference });
}
document.addEventListener("fullscreenchange", syncExpandedMapState);
window.addEventListener("pagehide", savePlannerDraft);
document.addEventListener("keydown", (event) => {
  if (event.key === "Escape" && placePick) {
    finishPlacePick(null);
    return;
  }
  if (event.key === "Escape" && suggestionPickMode) {
    suggestionPickMode = false;
    suggestionSegmentStart = null;
    suggestionCoordinate = null;
    suggestionGeometry = null;
    showMapInstructions();
    elements.suggestionDialog.showModal();
    updateSuggestionLocation();
    return;
  }
  if (
    (event.metaKey || event.ctrlKey) &&
    !event.altKey &&
    !event.target.closest?.("input, textarea, select")
  ) {
    const key = event.key.toLowerCase();
    if (key === "z") {
      event.preventDefault();
      if (event.shiftKey) redoRouteChange();
      else undoRouteChange();
      return;
    }
    if (key === "y") {
      event.preventDefault();
      redoRouteChange();
      return;
    }
  }
  if (event.key === "Escape" && elements.mapShell.classList.contains("is-expanded")) {
    setExpandedMap(false);
  }
});

function changeGlobalHeatmapVisibility() {
  const visible = elements.layerGlobalRides.checked;
  try {
    localStorage.setItem(GLOBAL_HEATMAP_VISIBLE_KEY, String(visible));
  } catch {
    // The layer still works for this page when storage is unavailable.
  }
  globalHeatmapLoader.setEnabled(visible);
  if (map.getLayer("global-rides-heatmap")) {
    map.setLayoutProperty(
      "global-rides-heatmap",
      "visibility",
      visible ? "visible" : "none",
    );
  }
  if (visible) scheduleGlobalHeatmap(true);
}

function scheduleGlobalHeatmap(immediate = false) {
  if (!map.loaded()) return;
  const bounds = map.getBounds();
  globalHeatmapLoader.schedule(
    {
      west: bounds.getWest(),
      south: bounds.getSouth(),
      east: bounds.getEast(),
      north: bounds.getNorth(),
      zoom: map.getZoom(),
    },
    { immediate },
  );
}

function globalHeatmapCells() {
  return (globalHeatmapLoader.lastSnapshot?.features || [])
    .map((feature) => ({
      coordinate: feature?.geometry?.coordinates,
      weight: Number(feature?.properties?.weight),
    }))
    .filter(
      (cell) =>
        Array.isArray(cell.coordinate) &&
        cell.coordinate.length === 2 &&
        Number.isFinite(cell.coordinate[0]) &&
        Number.isFinite(cell.coordinate[1]) &&
        Number.isFinite(cell.weight),
    );
}

function updateHeatmapPreferenceAvailability() {
  const option = elements.circularHeatmapPreference.querySelector(
    'option[value="global"]',
  );
  const start = stops.length
    ? [stops[0].longitude, stops[0].latitude]
    : null;
  const available = circularHeatmapBiasAvailable(globalHeatmapCells(), start);
  option.disabled = !available;
  option.textContent = available
    ? "Prefer popular public roads"
    : "Popular public roads (not enough coverage)";
  if (!available && elements.circularHeatmapPreference.value === "global") {
    elements.circularHeatmapPreference.value = "none";
  }
}

function addStop(
  { id: requestedId, longitude, latitude, name, kind },
  insertIndex = stops.length,
  shouldRoute = true,
  shouldRecord = true,
) {
  if (stops.length >= MAX_STOPS) {
    setStatus(`A route can contain up to ${MAX_STOPS} stops.`, true);
    return;
  }
  if (!isCoordinate(longitude, latitude)) {
    setStatus("That place does not have a valid map position.", true);
    return;
  }

  if (shouldRecord) recordRouteChange();
  const id = Number.isInteger(requestedId) ? requestedId : ++stopSequence;
  stopSequence = Math.max(stopSequence, id);
  const markerElement = document.createElement("button");
  markerElement.className = "route-marker";
  markerElement.type = "button";
  markerElement.setAttribute("aria-label", `Edit ${name}`);
  markerElement.addEventListener("click", (event) => {
    event.stopPropagation();
    focusStop(id);
  });
  const marker = new maplibregl.Marker({
    element: markerElement,
    draggable: true,
    anchor: "center",
  })
    .setLngLat([longitude, latitude])
    .addTo(map);
  marker.on("dragstart", () => recordRouteChange());
  marker.on("drag", () => {
    const stop = stops.find((item) => item.id === id);
    if (!stop) return;
    const position = marker.getLngLat();
    stop.longitude = position.lng;
    stop.latitude = position.lat;
    queueRoutePreview(routingControls());
  });
  marker.on("dragend", () => {
    const stop = stops.find((item) => item.id === id);
    if (!stop) return;
    const position = marker.getLngLat();
    stop.longitude = position.lng;
    stop.latitude = position.lat;
    renderStops();
    routeStops(false);
  });

  stops.splice(insertIndex, 0, {
    id,
    longitude,
    latitude,
    name: cleanPlaceName(name),
    ...(kind === "fuel" ? { kind } : {}),
    marker,
  });
  updateHeatmapPreferenceAvailability();
  renderStops();
  if (shouldRoute) routeStops();
  if (shouldRoute && stops.length === 1) {
    map.flyTo({ center: [longitude, latitude], zoom: 11 });
  }
}

function showMapInstructions() {
  elements.mapInstructions.textContent = stops.length
    ? "Tap the route to insert a stop. Drag it to change the road."
    : "Tap the map to add a stop";
}

/// Hands the next map tap to a form in the panel instead of adding a stop.
function pickOnMap(instruction, onPick) {
  placePick = onPick;
  elements.mapInstructions.textContent = instruction;
  elements.mapShell.scrollIntoView({ block: "nearest" });
}

function finishPlacePick(position) {
  const onPick = placePick;
  placePick = null;
  showMapInstructions();
  onPick?.(position);
}

function renderStops() {
  passports.suggest();
  elements.stopList.replaceChildren();
  elements.emptyStops.hidden = stops.length > 0;
  elements.clearRoute.disabled = stops.length === 0;
  elements.resetAdjustments.hidden = shapingPoints.length === 0;
  if (!placePick) showMapInstructions();

  stops.forEach((stop, index) => {
    stop.marker.getElement().textContent = String(index + 1);
    stop.marker.getElement().classList.toggle("is-fuel", stop.kind === "fuel");
    stop.marker
      .getElement()
      .setAttribute("aria-label", `Edit ${stop.name || `stop ${index + 1}`}`);

    const item = document.createElement("li");
    item.className = `stop-card${stop.kind === "fuel" ? " is-fuel" : ""}`;
    item.dataset.stopId = String(stop.id);
    item.innerHTML = `
      <button class="stop-number stop-drag-handle" type="button" data-drag-handle aria-label="Drag stop ${index + 1} to reorder" title="Drag to reorder">${index + 1}</button>
      <div class="stop-fields">
        <div class="stop-name-field">
          <label for="stop-name-${stop.id}">Stop ${index + 1} name</label>
          <input id="stop-name-${stop.id}" data-field="name" maxlength="100" value="${escapeAttribute(stop.name)}" />
        </div>
        <div class="coordinate-row">
          <div class="coordinate-field">
            <label for="stop-lat-${stop.id}">Latitude</label>
            <input id="stop-lat-${stop.id}" data-field="latitude" inputmode="decimal" value="${stop.latitude.toFixed(6)}" aria-label="Stop ${index + 1} latitude" />
          </div>
          <div class="coordinate-field">
            <label for="stop-lon-${stop.id}">Longitude</label>
            <input id="stop-lon-${stop.id}" data-field="longitude" inputmode="decimal" value="${stop.longitude.toFixed(6)}" aria-label="Stop ${index + 1} longitude" />
          </div>
        </div>
        <div class="stop-actions">
          <button class="stop-action" type="button" data-action="up" aria-label="Move stop ${index + 1} up" ${index === 0 ? "disabled" : ""}>Up</button>
          <button class="stop-action" type="button" data-action="down" aria-label="Move stop ${index + 1} down" ${index === stops.length - 1 ? "disabled" : ""}>Down</button>
          <button class="stop-action" type="button" data-action="locate" aria-label="Show stop ${index + 1} on the map">Show</button>
          <button class="stop-action" type="button" data-action="save" aria-label="Save stop ${index + 1} to your places">Save</button>
          <button class="stop-action" type="button" data-action="remove" aria-label="Remove stop ${index + 1}">Remove</button>
        </div>
      </div>`;
    elements.stopList.append(item);
  });
  updateMapLines();
  updateDownloadState();
  updateHistoryButtons();
  updateBikerSortAvailability();
  if (elements.bikerBrowser.open) {
    renderBikerCatalog();
    if (stops.length > 0 && elements.bikerSort.value === "duration") {
      void loadCatalogTravelTimes(stops[0]);
    }
  }
  scheduleDraftSave();
}

function editStop(event) {
  const item = event.target.closest("[data-stop-id]");
  const field = event.target.dataset.field;
  if (!item || field !== "name") return;
  const stop = findStop(item);
  if (!stop) return;
  if (event.target.dataset.historyRecorded !== "true") {
    recordRouteChange();
    event.target.dataset.historyRecorded = "true";
  }
  stop.name = event.target.value;
  stop.marker
    .getElement()
    .setAttribute("aria-label", `Edit ${stop.name || "unnamed stop"}`);
  scheduleDraftSave();
}

function commitCoordinateEdit(event) {
  const item = event.target.closest("[data-stop-id]");
  const field = event.target.dataset.field;
  if (!item) return;
  if (field === "name") {
    delete event.target.dataset.historyRecorded;
    return;
  }
  if (!["latitude", "longitude"].includes(field)) return;
  const stop = findStop(item);
  if (!stop) return;
  const value = Number(event.target.value);
  const longitude = field === "longitude" ? value : stop.longitude;
  const latitude = field === "latitude" ? value : stop.latitude;
  if (!isCoordinate(longitude, latitude)) {
    event.target.value = stop[field].toFixed(6);
    setStatus("Latitude must be -90 to 90 and longitude -180 to 180.", true);
    return;
  }
  if (value === stop[field]) return;
  recordRouteChange();
  stop[field] = value;
  stop.marker.setLngLat([stop.longitude, stop.latitude]);
  routeStops(false);
}

function handleStopAction(event) {
  const button = event.target.closest("[data-action]");
  const item = event.target.closest("[data-stop-id]");
  if (!button || !item) return;
  const index = stops.findIndex((stop) => stop.id === Number(item.dataset.stopId));
  if (index === -1) return;

  switch (button.dataset.action) {
    case "up":
      if (index === 0) return;
      recordRouteChange();
      clearShapingPoints();
      [stops[index - 1], stops[index]] = [stops[index], stops[index - 1]];
      break;
    case "down":
      if (index === stops.length - 1) return;
      recordRouteChange();
      clearShapingPoints();
      [stops[index], stops[index + 1]] = [stops[index + 1], stops[index]];
      break;
    case "locate":
      map.flyTo({ center: [stops[index].longitude, stops[index].latitude], zoom: 14 });
      focusStop(stops[index].id);
      return;
    case "save": {
      const { name, longitude, latitude } = stops[index];
      placesPanel.startFrom({ name, longitude, latitude });
      return;
    }
    case "remove":
      recordRouteChange();
      clearShapingPoints();
      stops[index].marker.remove();
      stops.splice(index, 1);
      break;
    default:
      return;
  }
  renderStops();
  routeStops(false);
}

function beginListDrag(event) {
  const handle = event.target.closest("[data-drag-handle]");
  const card = event.target.closest("[data-stop-id]");
  if (!handle || !card || event.button > 0) return;
  event.preventDefault();
  listDrag = {
    pointerId: event.pointerId,
    stopId: Number(card.dataset.stopId),
    targetId: Number(card.dataset.stopId),
    after: false,
    handle,
  };
  handle.setPointerCapture?.(event.pointerId);
  card.classList.add("is-dragging");
  document.body.classList.add("is-reordering-stops");
  window.addEventListener("pointermove", updateListDrag);
  window.addEventListener("pointerup", finishListDrag, { once: true });
  window.addEventListener("pointercancel", cancelListDrag, { once: true });
}

function updateListDrag(event) {
  if (!listDrag || event.pointerId !== listDrag.pointerId) return;
  const target = document.elementFromPoint(event.clientX, event.clientY)?.closest("[data-stop-id]");
  document.querySelectorAll(".stop-card.is-drag-target").forEach((card) => {
    card.classList.remove("is-drag-target", "drop-after");
  });
  if (!target) return;
  const bounds = target.getBoundingClientRect();
  listDrag.targetId = Number(target.dataset.stopId);
  listDrag.after = event.clientY > bounds.top + bounds.height / 2;
  target.classList.add("is-drag-target");
  target.classList.toggle("drop-after", listDrag.after);
}

function finishListDrag(event) {
  if (!listDrag || event.pointerId !== listDrag.pointerId) return;
  const { stopId, targetId, after } = listDrag;
  cleanupListDrag();
  if (stopId === targetId) return;
  const fromIndex = stops.findIndex((stop) => stop.id === stopId);
  let targetIndex = stops.findIndex((stop) => stop.id === targetId);
  if (fromIndex === -1 || targetIndex === -1) return;
  recordRouteChange();
  const [moved] = stops.splice(fromIndex, 1);
  targetIndex = stops.findIndex((stop) => stop.id === targetId);
  stops.splice(targetIndex + (after ? 1 : 0), 0, moved);
  clearShapingPoints();
  renderStops();
  routeStops(false);
}

function cancelListDrag() {
  cleanupListDrag();
}

function cleanupListDrag() {
  listDrag?.handle.releasePointerCapture?.(listDrag.pointerId);
  listDrag = null;
  window.removeEventListener("pointermove", updateListDrag);
  window.removeEventListener("pointerup", finishListDrag);
  window.removeEventListener("pointercancel", cancelListDrag);
  document.body.classList.remove("is-reordering-stops");
  document.querySelectorAll(".stop-card.is-dragging, .stop-card.is-drag-target").forEach((card) => {
    card.classList.remove("is-dragging", "is-drag-target", "drop-after");
  });
}

function clearRoute() {
  if (stops.length === 0) return;
  if (!window.confirm("Remove every stop from this route?")) return;
  recordRouteChange();
  routeRequest?.abort();
  stops.forEach((stop) => stop.marker.remove());
  stops = [];
  clearShapingPoints();
  routeCoordinates = [];
  routeLegGeometries = [];
  routedControls = [];
  routeManeuverList = [];
  markerReview = { rejected: [], added: [] };
  renderStops();
  setSummary();
  setStatus("Add at least two stops to generate a route.");
}

function changeCircularLength() {
  const preset = elements.circularLength.value;
  if (preset === "custom") return;
  elements.circularDistance.value = String(
    Math.round(dayRideDistanceMetres(preset) / 1609.344),
  );
}

function generateCircularRide(alternative) {
  if (stops.length === 0) {
    setCircularGeneratorStatus(
      "Add or search for the start point first, then generate the loop.",
      true,
    );
    return;
  }
  const distanceMiles = Number(elements.circularDistance.value);
  const distanceMetres = distanceMiles * 1609.344;
  const start = stops[0];
  try {
    if (alternative) circularRouteVariant += 1;
    else circularRouteVariant = 0;
    const baseShapeCoordinates = circularRideShapingCoordinates({
      start: [start.longitude, start.latitude],
      distanceMetres,
      style: elements.routeStyle.value,
      direction: elements.circularDirection.value,
      variant: circularRouteVariant,
    });
    const shapeCoordinates = biasCircularRideCoordinates({
      controls: baseShapeCoordinates,
      start: [start.longitude, start.latitude],
      cells: globalHeatmapCells(),
      enabled: elements.circularHeatmapPreference.value === "global",
      searchRadiusMetres: (distanceMetres / 5) * 0.75,
    });
    replaceWithCircularRide({
      start,
      shapeCoordinates,
      distanceMiles,
      direction: elements.circularDirection.value,
      dayLength: elements.circularLength.value,
      fuelMinutes: Number(elements.circularFuelFrequency.value),
      comfortMinutes: Number(elements.circularComfortFrequency.value),
      mealMinutes: Number(elements.circularMealTime.value),
      heatmapPreference: elements.circularHeatmapPreference.value,
    });
    elements.generateCircularAnother.disabled = false;
  } catch (error) {
    setCircularGeneratorStatus(error.message || "The circular ride could not be generated.", true);
  }
}

function replaceWithCircularRide({
  start,
  shapeCoordinates,
  distanceMiles,
  direction,
  dayLength,
  fuelMinutes,
  comfortMinutes,
  mealMinutes,
  heatmapPreference,
}) {
  recordRouteChange();
  routeRequest?.abort();
  cancelRoutePreview();
  stops.forEach((stop) => stop.marker.remove());
  stops = [];
  clearShapingPoints();
  routeCoordinates = [];
  routeLegGeometries = [];
  routedControls = [];
  routeManeuverList = [];
  markerReview = { rejected: [], added: [] };
  pendingCircularDistanceMetres = distanceMiles * 1609.344;

  addStop(
    {
      longitude: start.longitude,
      latitude: start.latitude,
      name: start.name || "Start",
    },
    0,
    false,
    false,
  );
  let segmentStartId = stops[0].id;
  const controls = shapeCoordinates.map((coordinate, index) => ({
    kind: "shape",
    fraction: (index + 1) / (shapeCoordinates.length + 1),
    coordinate,
  }));
  const dayHours = { "half-day": 4, day: 8 }[dayLength] || 0;
  const itinerary = circularRideItinerary({
    dayLength,
    fuelMinutes,
    comfortMinutes,
    mealMinutes,
  });
  const usedCafes = new Set();
  for (const scheduled of itinerary) {
    const fraction = scheduled.afterMinutes / (dayHours * 60);
    const target =
      shapeCoordinates[
        Math.min(
          shapeCoordinates.length - 1,
          Math.floor(fraction * shapeCoordinates.length),
        )
      ];
    const needsMeal = scheduled.kinds.includes("meal");
    let cafe = needsMeal ? nearestUnusedBikerCafe(target, usedCafes) : null;
    if (
      cafe &&
      distanceBetweenPlaces(
        { longitude: target[0], latitude: target[1] },
        cafe,
      ) > 50000
    ) {
      cafe = null;
    }
    if (cafe) usedCafes.add(bikerPlaceKey(cafe));
    const needs = scheduled.kinds.join(" + ");
    controls.push({
      kind: "stop",
      fraction,
      stop: cafe
        ? {
            longitude: cafe.longitude,
            latitude: cafe.latitude,
            name: `Suggested ${needs}: ${cafe.name}`,
          }
        : {
            longitude: target[0],
            latitude: target[1],
            name: `Suggested ${needs} stop area (check facilities)`,
          },
    });
  }
  controls.sort((left, right) => left.fraction - right.fraction || (left.kind === "stop" ? -1 : 1));
  for (const control of controls) {
    if (control.kind === "stop") {
      addStop(control.stop, stops.length, false, false);
      segmentStartId = stops.at(-1).id;
      continue;
    }
    createShapingPoint(
      {
        segmentStartId,
        longitude: control.coordinate[0],
        latitude: control.coordinate[1],
      },
      shapingPoints.length,
    );
  }
  addStop(
    {
      longitude: start.longitude,
      latitude: start.latitude,
      name: "Finish",
    },
    stops.length,
    false,
    false,
  );
  if (!elements.rideName.value.trim() || elements.rideName.value === "Sunday group ride") {
    elements.rideName.value = `${Math.round(distanceMiles)} mi ${direction} loop`;
  }
  renderStops();
  scheduleDraftSave();
  const breaks = itinerary.length;
  setCircularGeneratorStatus(
    `Generating a ${Math.round(distanceMiles)} mile ${direction} loop` +
      (dayHours ? ` with ${breaks} editable fuel, comfort or meal stop${breaks === 1 ? "" : "s"}.` : ".") +
      (heatmapPreference === "global" &&
      circularHeatmapBiasAvailable(globalHeatmapCells(), [start.longitude, start.latitude])
        ? " Popular public roads gently influenced the loop."
        : ""),
  );
  routeStops(true);
}

function nearestUnusedBikerCafe(coordinate, usedCafes) {
  const target = { longitude: coordinate[0], latitude: coordinate[1] };
  let nearest = null;
  let nearestDistance = Number.POSITIVE_INFINITY;
  for (const place of BIKER_PLACES) {
    if (place.category !== "cafe" || usedCafes.has(bikerPlaceKey(place))) continue;
    const distance = distanceBetweenPlaces(target, place);
    if (distance < nearestDistance) {
      nearest = place;
      nearestDistance = distance;
    }
  }
  return nearest;
}

function setCircularGeneratorStatus(message, error = false) {
  elements.circularGeneratorStatus.textContent = message;
  elements.circularGeneratorStatus.classList.toggle("is-error", error);
}

function resetRouteAdjustments() {
  if (shapingPoints.length === 0) return;
  recordRouteChange();
  clearShapingPoints();
  renderStops();
  routeStops(false);
}

function routeStateSnapshot() {
  return {
    stops: stops.map(({ id, longitude, latitude, name, kind }) => ({
      id,
      longitude,
      latitude,
      name,
      ...(kind ? { kind } : {}),
    })),
    shapingPoints: shapingPoints.map(
      ({ id, segmentStartId, longitude, latitude }) => ({
        id,
        segmentStartId,
        longitude,
        latitude,
      }),
    ),
    routeStyle: elements.routeStyle.value,
    avoidMotorways: elements.avoidMotorways.checked,
    avoidMajorRoads: elements.avoidMajorRoads.checked,
    avoidTolls: elements.avoidTolls.checked,
    avoidFerries: elements.avoidFerries.checked,
    avoidUnsurfacedByways: elements.avoidUnsurfacedByways.checked,
  };
}

function recordRouteChange(snapshot = routeStateSnapshot()) {
  routeHistory.push(snapshot);
  updateHistoryButtons();
}

function undoRouteChange() {
  const state = routeHistory.undo(routeStateSnapshot());
  if (!state) return;
  applyRouteState(state);
}

function redoRouteChange() {
  const state = routeHistory.redo(routeStateSnapshot());
  if (!state) return;
  applyRouteState(state);
}

function applyRouteState(state) {
  if (routeDrag) cleanupRouteDrag();
  if (listDrag) cleanupListDrag();
  routeRequest?.abort();
  cancelRoutePreview();
  stops.forEach((stop) => stop.marker.remove());
  stops = [];
  clearShapingPoints();
  elements.routeStyle.value = state.routeStyle || "quickest";
  elements.avoidMotorways.checked = Boolean(state.avoidMotorways);
  elements.avoidMajorRoads.checked = Boolean(state.avoidMajorRoads);
  elements.avoidTolls.checked = Boolean(state.avoidTolls);
  elements.avoidFerries.checked = Boolean(state.avoidFerries);
  // A stored draft that predates the byway preference gets the documented
  // default rather than silently allowing green lanes.
  elements.avoidUnsurfacedByways.checked =
    state.avoidUnsurfacedByways === undefined
      ? true
      : Boolean(state.avoidUnsurfacedByways);
  for (const preference of routePreferenceElements) {
    rememberPreferenceValue({ target: preference });
  }
  for (const stop of state.stops || []) {
    addStop(stop, stops.length, false, false);
  }
  for (const shape of state.shapingPoints || []) {
    createShapingPoint(shape, shapingPoints.length);
  }
  renderStops();
  routeStops(false);
  updateHistoryButtons();
}

function updateHistoryButtons() {
  elements.undoRoute.disabled = !routeHistory.canUndo;
  elements.redoRoute.disabled = !routeHistory.canRedo;
}

function clearShapingPoints() {
  routeAdjustmentPopup?.remove();
  routeAdjustmentPopup = null;
  for (const shape of shapingPoints) shape.marker?.remove();
  shapingPoints = [];
}

function rememberPreferenceValue(event) {
  event.target.dataset.previousValue =
    event.target.type === "checkbox"
      ? String(event.target.checked)
      : event.target.value;
}

function changeRoutePreference(event) {
  const previousState = routeStateSnapshot();
  const stateKey = routePreferenceStateKey(event.target);
  previousState[stateKey] =
    event.target.type === "checkbox"
      ? event.target.dataset.previousValue === "true"
      : event.target.dataset.previousValue || "quickest";
  recordRouteChange(previousState);
  rememberPreferenceValue(event);
  scheduleDraftSave();
  routeStops(false);
}

function routePreferenceStateKey(preference) {
  return {
    "route-style": "routeStyle",
    "avoid-motorways": "avoidMotorways",
    "avoid-major-roads": "avoidMajorRoads",
    "avoid-tolls": "avoidTolls",
    "avoid-ferries": "avoidFerries",
    "avoid-unsurfaced-byways": "avoidUnsurfacedByways",
  }[preference.id];
}

async function routeStops(shouldFit = true, preserveExistingRoute = false) {
  cancelRoutePreview();
  routeRequest?.abort();
  routeRequestSequence += 1;
  const requestSequence = routeRequestSequence;
  if (!preserveExistingRoute) {
    routeCoordinates = [];
    routeLegGeometries = [];
    routedControls = [];
    routeAppliedPreferences = null;
    routeManeuverList = [];
    setSummary();
    updateMapLines();
    updateDownloadState();
  }

  if (stops.length < 2) {
    setStatus("Add at least two stops to generate a route.");
    return;
  }

  routeRequest = new AbortController();
  setStatus("Joining your stops by road…");
  const controls = routingControls();
  const circularDistanceMetres = pendingCircularDistanceMetres;
  pendingCircularDistanceMetres = null;
  let fittedStandardRoute = false;

  try {
    const route = await requestRoadRoute(controls, routeRequest.signal, {
      onStandardRoute:
        circularDistanceMetres === null
          ? (standardRoute) => {
              if (requestSequence !== routeRequestSequence) return;
              applyRoadRoute(standardRoute, controls);
              setStatus(
                "Road route ready using standard routing. Refining your motorcycle preferences…",
              );
              if (shouldFit) {
                fitRoute();
                fittedStandardRoute = true;
              }
            }
          : null,
    });
    if (requestSequence !== routeRequestSequence) return;
    const maneuvers = routeManeuvers(route);
    if (circularDistanceMetres !== null) {
      if (!circularRideDistanceWithinTolerance(circularDistanceMetres, Number(route.distance))) {
        throw new Error(
          "The road network could not make a loop close enough to that distance. Generate another route or adjust the distance.",
        );
      }
      if (circularRouteHasUTurn(maneuvers)) {
        throw new Error(
          "That loop contains a U-turn. Generate another route or move a shaping point.",
        );
      }
    }
    applyRoadRoute(route, controls, maneuvers);
    setStatus(routeReadyStatus(route));
    if (shouldFit && !fittedStandardRoute) fitRoute();
  } catch (error) {
    if (error.name === "AbortError") return;
    if (preserveExistingRoute && routeCoordinates.length > 1) {
      setStatus("Your saved route is restored. It could not be refreshed from the road router yet.");
    } else {
      setStatus(
        error.message ||
          "The road route could not be generated. Move a stop nearer a road or turn off one of the avoidances and try again.",
        true,
      );
    }
  }
}

function applyRoadRoute(route, controls, maneuvers = routeManeuvers(route)) {
  routeCoordinates = route.geometry.coordinates;
  routeManeuverList = maneuvers;
  routedControls = controls;
  routeAppliedPreferences = route.appliedPreferences;
  routeLegGeometries =
    route.legGeometries ||
    (Array.isArray(route.legs) ? route.legs.map(legGeometry) : []);
  setSummary(route.distance, route.duration, routeBendScore(route));
  updateMapLines();
  updateDownloadState();
}

function routeReadyStatus(route) {
  if (route.standardRoutingFallback) return route.fallbackWarning;
  const preferenceNotes = [];
  const curvePreference = {
    balanced: "Flowing-road bias",
    twisty: "Twisty-road bias",
    "very-twisty": "Very-twisty-road bias",
  }[elements.routeStyle.value];
  if (curvePreference) preferenceNotes.push(curvePreference);
  if (bikeMustAvoidMotorways()) preferenceNotes.push("motorways excluded for your bike");
  else if (elements.avoidMotorways.checked) preferenceNotes.push("motorways excluded");
  if (elements.avoidMajorRoads.checked) preferenceNotes.push("major roads avoided");
  if (elements.avoidTolls.checked) preferenceNotes.push("tolls excluded");
  if (elements.avoidFerries.checked) preferenceNotes.push("ferries excluded");
  const { roadSuitability, stayOnMainUrbanRoads } = bikePanel.profile();
  preferenceNotes.push(
    roadSuitability === "gravelAdventureOk" ||
      (roadSuitability !== "mainPavedRoads" && !elements.avoidUnsurfacedByways.checked)
      ? "unsurfaced byways allowed"
      : "unsurfaced byways avoided",
  );
  if (stayOnMainUrbanRoads) preferenceNotes.push("side streets avoided in towns");
  const preferenceNote = preferenceNotes.length
    ? ` ${preferenceNotes.join(", ").replace(/^./, (letter) => letter.toUpperCase())} applied.`
    : "";
  return `Road route ready.${preferenceNote} Keep editing, or send it to the app.`;
}

/// The route character the rider has asked for.
///
/// One object shared by the engine choice, the costing options and the status
/// line, and the same shape `RoutePreferences` carries in the mobile app so the
/// two surfaces cannot drift apart.
function routePreferences() {
  return {
    routeStyle: elements.routeStyle.value,
    avoidMotorways: elements.avoidMotorways.checked || bikeMustAvoidMotorways(),
    avoidMajorRoads: elements.avoidMajorRoads.checked,
    avoidTolls: elements.avoidTolls.checked,
    avoidFerries: elements.avoidFerries.checked,
    avoidUnsurfacedByways: elements.avoidUnsurfacedByways.checked,
    ...bikeRoutingPreferences(bikePanel.profile()),
  };
}

function bikeMustAvoidMotorways() {
  return (
    mustAvoidMotorways(bikePanel.profile().displacementClass, null) ||
    motorwayBanFor === stopSignature()
  );
}

function stopSignature() {
  return stops.map(({ longitude, latitude }) => `${longitude},${latitude}`).join(";");
}

/// The route as the rider drew it, leaving out the fuel stops a plan put
/// there. Adding those must not throw away the plan they came from.
function fuelRouteSignature(isPlanned) {
  return JSON.stringify([
    stops
      .filter((stop) => stop.kind !== "fuel" || !isPlanned(stop))
      .map(({ longitude, latitude }) => [longitude, latitude]),
    shapingPoints.map(({ longitude, latitude }) => [longitude, latitude]),
    routePreferenceElements.map((element) =>
      element.type === "checkbox" ? element.checked : element.value,
    ),
    bikeRoutingPreferences(bikePanel.profile()),
  ]);
}

/// Runs shortly after the line on the map settles, however it changed.
function routeGeometryChanged() {
  window.clearTimeout(routeChangeTimer);
  routeChangeTimer = window.setTimeout(() => {
    fuelPanel.routeChanged();
    void updateRouteBrief();
  }, 350);
}

async function updateRouteBrief() {
  const coordinates = routeCoordinates;
  if (coordinates.length < 2 && stops.length > 1) return; // Still routing.
  let countries;
  try {
    countries = await bikePanel.showRoute(coordinates);
  } catch {
    return; // Planning still works without the country notes.
  }
  if (coordinates !== routeCoordinates || !routeAppliedPreferences) return;
  const { displacementClass } = bikePanel.profile();
  if (
    !routePreferences().avoidMotorways &&
    countries.some((code) => mustAvoidMotorways(displacementClass, code))
  ) {
    motorwayBanFor = stopSignature();
    void routeStops(false, true);
  }
}

function fuelStopAt(station) {
  return stops.find((stop) => stop.kind === "fuel" && sameSite(stop, station));
}

/// Puts planned fuel stops where they fall along the route. The furthest goes
/// in first, so the positions of the earlier ones stay valid.
function addFuelStops(planned, { replace }) {
  // Only stops an earlier plan added are replaced. A rider's own stay put.
  const outdated = replace
    ? stops.filter(
        (stop, index) =>
          index > 0 &&
          index < stops.length - 1 &&
          plannedFuelStopIds.has(stop.id) &&
          !planned.some((station) => sameSite(stop, station)),
      )
    : [];
  const missing = planned.filter((station) => !fuelStopAt(station));
  if (!missing.length && !outdated.length) return;
  if (stops.length - outdated.length + missing.length > MAX_STOPS) {
    setStatus(`A route can contain up to ${MAX_STOPS} stops. Remove some first.`, true);
    return;
  }
  recordRouteChange();
  const controls = routingControls();
  const placed = missing
    .map((station) => ({
      station,
      control: controls[controlBefore(controls, routeCoordinates, station.alongKm * 1000)],
    }))
    .sort((first, second) => second.station.alongKm - first.station.alongKm);
  for (const { station, control } of placed) {
    const segmentStartId = control.kind === "stop" ? control.id : control.segmentStartId;
    const index = stops.findIndex((stop) => stop.id === segmentStartId) + 1;
    const following = shapesAfterControl(segmentStartId, control);
    addStop({ ...station, kind: "fuel" }, index, false, false);
    plannedFuelStopIds.add(stops[index].id);
    for (const shape of following) shape.segmentStartId = stops[index].id;
  }
  for (const stop of outdated) {
    const index = stops.indexOf(stop);
    for (const shape of shapingPoints) {
      if (shape.segmentStartId === stop.id) shape.segmentStartId = stops[index - 1].id;
    }
    stop.marker.remove();
    stops.splice(index, 1);
  }
  renderStops();
  void routeStops(false);
}

async function requestRoadRoute(controls, signal, { onStandardRoute } = {}) {
  const requestedPreferences = routePreferences();
  if (!requiresMotorcycleCosting(requestedPreferences)) {
    const route = await fetchStandardRoadRoute(controls, signal);
    return { ...route, appliedPreferences: requestedPreferences };
  }
  if (motorcycleRoutingUnavailable) {
    return fetchStandardRoutingFallback(controls, signal, requestedPreferences);
  }
  const result = await resolveProgressiveRoadRoute({
    standardRoutePromise: fetchStandardRoadRoute(controls, signal),
    motorcycleRoutePromise: fetchMotorcycleRoute(
      controls,
      signal,
      requestedPreferences,
    ),
    onStandardRoute: (route) =>
      onStandardRoute?.(standardRoutingFallbackRoute(route, requestedPreferences)),
  });
  if (!result.usedStandardFallback) {
    return { ...result.route, appliedPreferences: requestedPreferences };
  }
  const error = result.motorcycleError;
  if (signal.aborted || error.name === "AbortError") throw error;
  if (error.routingUnavailable || error instanceof TypeError) {
    motorcycleRoutingUnavailable = true;
  }
  return standardRoutingFallbackRoute(result.route, requestedPreferences);
}

async function fetchStandardRoadRoute(controls, signal) {
  await routingServicesReady;
  const coordinates = controls
    .map((control) => `${control.longitude.toFixed(6)},${control.latitude.toFixed(6)}`)
    .join(";");
  const url = new URL(`${routingServices.osrmBaseUrl}/route/v1/driving/${coordinates}`);
  url.searchParams.set("overview", "full");
  url.searchParams.set("geometries", "geojson");
  url.searchParams.set("steps", "true");
  if (elements.routeStyle.value !== "quickest") {
    url.searchParams.set("alternatives", "3");
  }
  return fetchOsrmRoute(url, signal);
}

async function fetchStandardRoutingFallback(
  controls,
  signal,
  requestedPreferences,
) {
  const route = await fetchStandardRoadRoute(controls, signal);
  return standardRoutingFallbackRoute(route, requestedPreferences);
}

function standardRoutingFallbackRoute(route, requestedPreferences) {
  return {
    ...route,
    appliedPreferences: standardRoutingFallbackPreferences(requestedPreferences),
    standardRoutingFallback: true,
    fallbackWarning: standardRoutingFallbackWarning(requestedPreferences),
  };
}

async function fetchOsrmRoute(url, signal) {
  const response = await fetchRoutingResponse(url, signal);
  if (!response.ok) throw new Error(`Routing failed (${response.status}).`);
  const data = await response.json();
  const route = chooseRoadRoute(data?.routes, elements.routeStyle.value);
  if (data?.code !== "Ok" || !Array.isArray(route?.geometry?.coordinates)) {
    throw new Error(data?.message || "No road route was found for those stops.");
  }
  return route;
}

async function fetchMotorcycleRoute(controls, signal, preferences) {
  const costingOptions = motorcycleCostingOptions(preferences);
  const routingRequest = {
    locations: controls.map((control) => ({
      lat: control.latitude,
      lon: control.longitude,
      type: "break",
    })),
    costing: "motorcycle",
    costing_options: { motorcycle: costingOptions },
    units: "kilometers",
    directions_options: { units: "kilometers" },
  };
  await routingServicesReady;
  const url = new URL(routingServices.valhallaRouteUrl);
  url.searchParams.set("json", JSON.stringify(routingRequest));
  const response = await fetchRoutingResponse(url, signal);
  if (!response.ok) {
    const error = new Error(`Routing failed (${response.status}).`);
    error.routingUnavailable = response.status === 429 || response.status >= 500;
    throw error;
  }
  const data = await response.json();
  const trip = data?.trip;
  const legGeometries = (trip?.legs || []).map((leg) => decodePolyline(leg.shape));
  const coordinates = legGeometries.flatMap((leg, index) =>
    index === 0 ? leg : leg.slice(1),
  );
  if (coordinates.length < 2) {
    throw new Error(data?.error || "No road route was found for those stops.");
  }
  return {
    geometry: { coordinates },
    legGeometries,
    distance: Number(trip?.summary?.length) * 1000,
    duration: Number(trip?.summary?.time),
  };
}

async function fetchRoutingResponse(url, signal) {
  const controller = new AbortController();
  let timedOut = false;
  const forwardAbort = () => controller.abort();
  if (signal.aborted) forwardAbort();
  else signal.addEventListener("abort", forwardAbort, { once: true });
  const timeout = window.setTimeout(() => {
    timedOut = true;
    controller.abort();
  }, ROUTING_TIMEOUT_MS);
  try {
    return await fetch(url, {
      headers: { Accept: "application/json" },
      signal: controller.signal,
    });
  } catch (error) {
    if (!timedOut) throw error;
    const timeoutError = new Error("The routing service timed out.");
    timeoutError.name = "TimeoutError";
    timeoutError.routingUnavailable = true;
    throw timeoutError;
  } finally {
    window.clearTimeout(timeout);
    signal.removeEventListener("abort", forwardAbort);
  }
}

function updateMapLines(draftControls) {
  if (!map.getSource("route-draft") || !map.getSource("road-route")) return;
  // The dashed line stands in until there is a road route, and while dragging.
  const isPreview = draftControls !== undefined;
  const draft =
    isPreview || routeCoordinates.length < 2
      ? (draftControls ?? routingControls()).map((control) => [
          control.longitude,
          control.latitude,
        ])
      : [];
  map.getSource("route-draft")?.setData(lineData(draft));
  map.getSource("road-route")?.setData(lineData(routeCoordinates));
  if (routeCoordinates !== crossingArrowRoute) {
    crossingArrowRoute = routeCoordinates;
    routeGeometryChanged();
    const crossingArrows = routeSelfCrossingArrows(routeCoordinates).map(
      (arrow) => ({
        coordinate: arrow.coordinate,
        properties: { bearing: arrow.bearing },
      }),
    );
    map.getSource("route-crossing-arrows")?.setData(pointData(crossingArrows));
  }
  updateMarkerReview();
}

function updateMarkerReview() {
  const plan = buildRouteMarkerPlan({
    routeCoordinates,
    maneuvers: routeManeuverList,
    stops,
    review: markerReview,
  });
  map
    .getSource("route-marker-plan")
    ?.setData(
      pointData(
        plan.points.map((point) => ({
          coordinate: point.position,
          properties: {
            id: point.id,
            kind: point.kind,
            source: point.source,
            label: point.label,
          },
        })),
      ),
    );

  elements.markerReview.hidden = routeCoordinates.length < 2;
  const suggestions = plan.points.filter(
    (point) => point.kind !== "muster-point",
  );
  elements.markerReviewSummary.textContent = `Review marker positions (${suggestions.length})`;
  elements.markerReviewList.replaceChildren(
    ...plan.points.map((point) =>
      markerReviewListItem(point, {
        action: point.source === "manual" ? "remove" : "reject",
        actionLabel: point.source === "manual" ? "Remove" : "Reject",
      }),
    ),
  );

  elements.markerRejectedSection.hidden = plan.rejectedPoints.length === 0;
  elements.markerRejectedList.replaceChildren(
    ...plan.rejectedPoints.map((point) =>
      markerReviewListItem(point, {
        action: "restore",
        actionLabel: "Restore",
      }),
    ),
  );

  const selectedCandidate = elements.markerCandidate.value;
  elements.markerCandidate.replaceChildren(
    ...[
      ["", plan.candidates.length ? "Choose a passed junction" : "No other junctions detected"],
      ...plan.candidates.map((candidate) => [candidate.id, candidate.label]),
    ].map(([value, label]) => {
      const option = document.createElement("option");
      option.value = value;
      option.textContent = label;
      return option;
    }),
  );
  if (plan.candidates.some((candidate) => candidate.id === selectedCandidate)) {
    elements.markerCandidate.value = selectedCandidate;
  }
  elements.markerCandidate.disabled = plan.candidates.length === 0;
  elements.addMarkerCandidate.disabled =
    plan.candidates.length === 0 || !elements.markerCandidate.value;
  elements.markerCandidate.onchange = () => {
    elements.addMarkerCandidate.disabled = !elements.markerCandidate.value;
  };
  elements.markerCandidate.dataset.candidates = JSON.stringify(plan.candidates);
}

function markerReviewListItem(point, { action, actionLabel }) {
  const item = document.createElement("li");
  const dot = document.createElement("span");
  dot.className = `marker-review-dot ${point.kind}`;
  dot.setAttribute("aria-hidden", "true");
  const label = document.createElement("span");
  const category = {
    "safety-review": "Safety review",
    "muster-point": "Muster point",
  }[point.kind] || (point.source === "manual" ? "Added marker" : "Turn marker");
  label.textContent = `${category}: ${point.label}`;
  const button = document.createElement("button");
  button.type = "button";
  button.dataset.markerAction = action;
  button.dataset.markerId = point.id;
  button.dataset.markerLongitude = String(point.position[0]);
  button.dataset.markerLatitude = String(point.position[1]);
  button.dataset.markerLabel = point.label;
  button.textContent = actionLabel;
  item.append(dot, label, button);
  return item;
}

function handleMarkerReviewAction(event) {
  const button = event.target.closest("[data-marker-action]");
  if (!button) return;
  const action = button.dataset.markerAction;
  const id = button.dataset.markerId;
  if (action === "restore" || action === "remove") {
    markerReview = {
      rejected: markerReview.rejected.filter((point) => point.id !== id),
      added: markerReview.added.filter((point) => point.id !== id),
    };
  } else if (action === "reject") {
    markerReview = {
      rejected: [
        ...markerReview.rejected.filter((point) => point.id !== id),
        {
          id,
          longitude: Number(button.dataset.markerLongitude),
          latitude: Number(button.dataset.markerLatitude),
          label: button.dataset.markerLabel,
        },
      ],
      added: markerReview.added.filter((point) => point.id !== id),
    };
  }
  updateMarkerReview();
  scheduleDraftSave();
}

function addSelectedMarkerCandidate() {
  const id = elements.markerCandidate.value;
  if (!id) return;
  const candidates = JSON.parse(elements.markerCandidate.dataset.candidates || "[]");
  const candidate = candidates.find((item) => item.id === id);
  if (!candidate) return;
  markerReview = {
    rejected: markerReview.rejected.filter((point) => point.id !== id),
    added: [
      ...markerReview.added.filter((point) => point.id !== id),
      {
        id,
        longitude: candidate.position[0],
        latitude: candidate.position[1],
        label: candidate.label,
      },
    ],
  };
  updateMarkerReview();
  scheduleDraftSave();
}

function setSummary(distance, duration, bendScore) {
  routeDistance = Number.isFinite(distance) && distance >= 0 ? distance : null;
  routeDuration = Number.isFinite(duration) && duration >= 0 ? duration : null;
  routeBendScoreValue =
    Number.isFinite(bendScore) && bendScore >= 0 ? bendScore : null;
  elements.distance.textContent = formatDistance(distance);
  elements.duration.textContent = formatDuration(duration);
  elements.twistiness.textContent = formatRouteBendScore(bendScore);
  scheduleDraftSave();
}

function setStatus(message, isError = false) {
  elements.status.textContent = message;
  elements.status.classList.toggle("is-error", isError);
}

function updateDownloadState() {
  const routeIsReady =
    Boolean(elements.rideName.value.trim()) &&
    stops.length >= 2 &&
    routeCoordinates.length >= 2;
  elements.download.disabled = !routeIsReady;
  elements.downloadClub.disabled = !routeIsReady;
  elements.createPlanCode.disabled =
    !routeIsReady || creatingPlanCode || !RELAY_API_URL;
  elements.emailPlan.disabled =
    !routeIsReady || creatingPlanCode || !RELAY_API_URL;
}

function downloadGpx({ club = false } = {}) {
  try {
    const rideName = elements.rideName.value.trim();
    const gpx = buildGpx({
      rideName,
      stops,
      routeCoordinates,
      createdAt: new Date(),
      preferences: routeAppliedPreferences,
      markerReview,
      backupFuelStops: fuelPanel.gpxBackups(),
      club,
    });
    const blob = new Blob([gpx], { type: "application/gpx+xml;charset=utf-8" });
    const url = URL.createObjectURL(blob);
    const link = document.createElement("a");
    link.href = url;
    link.download = club ? clubGpxFileName(rideName) : gpxFileName(rideName);
    document.body.append(link);
    link.click();
    link.remove();
    URL.revokeObjectURL(url);
    setStatus(`${link.download} downloaded.`);
  } catch (error) {
    setStatus(error.message || "The GPX file could not be created.", true);
  }
}

async function createPlanCode() {
  if (latestPlanShare && !elements.planShareResult.hidden) {
    return latestPlanShare;
  }
  if (creatingPlanCode) return null;
  creatingPlanCode = true;
  updateDownloadState();
  setStatus("Creating a private route code…");
  try {
    const rideName = elements.rideName.value.trim();
    const gpx = buildGpx({
      rideName,
      stops,
      routeCoordinates,
      createdAt: new Date(),
      preferences: routeAppliedPreferences,
      markerReview,
    });
    const plan = await createRoutePlan({
      apiBase: RELAY_API_URL,
      name: rideName,
      gpx,
    });
    const share = showPlanShareResult({
      ...plan,
      name: rideName,
    });
    setStatus(
      `Route code ${plan.code} is ready. Load it in the app or email the editable link.`,
    );
    return share;
  } catch (error) {
    setStatus(error.message || "The route code could not be created.", true);
    return null;
  } finally {
    creatingPlanCode = false;
    updateDownloadState();
  }
}

async function emailRoute() {
  const share = latestPlanShare || (await createPlanCode());
  if (!share) return;
  window.location.href = share.emailHref;
}

async function copyPlanCode() {
  const code = elements.planCode.textContent.trim();
  if (!code) return;
  try {
    await navigator.clipboard.writeText(code);
    setStatus(`Route code ${code} copied.`);
  } catch {
    setStatus(`Copy this route code into the app: ${code}`);
  }
}

async function loadPlanFromUrl() {
  const codeValue = new URLSearchParams(window.location.search).get("code");
  try {
    const code = normalizePlanCode(codeValue);
    setStatus(`Loading shared route ${code}…`);
    const plan = await fetchRoutePlan({
      apiBase: RELAY_API_URL,
      code,
    });
    const parsed = parsePlanGpx(plan.gpx, plan.name);
    replaceRouteWithPlan(parsed);
    draftLoaded = true;
    fitRoute();
    await routeStops(false, true);
    showPlanShareResult({
      code: plan.code,
      expiresAt: plan.expiresAt,
      name: parsed.name,
    });
    setStatus(
      `Shared route ${plan.code} is ready to edit. Its code can also be entered in the app.`,
    );
  } catch (error) {
    setStatus(error.message || "The shared route could not be loaded.", true);
    restorePlannerDraft();
  }
}

function parsePlanGpx(gpx, fallbackName) {
  const documentNode = new DOMParser().parseFromString(gpx, "application/xml");
  if (documentNode.querySelector("parsererror")) {
    throw new Error("The shared route contains invalid GPX data.");
  }
  const root = documentNode.documentElement;
  if (root?.localName !== "gpx") {
    throw new Error("The shared route contains invalid GPX data.");
  }

  const pointElements = (localName) =>
    Array.from(documentNode.getElementsByTagNameNS("*", localName));
  const coordinateFrom = (node) => {
    const longitude = Number(node.getAttribute("lon"));
    const latitude = Number(node.getAttribute("lat"));
    if (!isCoordinate(longitude, latitude)) {
      throw new Error("The shared route contains an invalid map position.");
    }
    return [longitude, latitude];
  };
  const childText = (node, localName) =>
    Array.from(node.children).find((child) => child.localName === localName)
      ?.textContent?.trim() || "";

  const routePointElements = pointElements("trkpt");
  if (routePointElements.length < 2) {
    routePointElements.push(...pointElements("rtept"));
  }
  const parsedRoute = routePointElements.map(coordinateFrom);
  if (parsedRoute.length < 2) {
    throw new Error("The shared route does not contain enough route points.");
  }

  const parsedStops = pointElements("wpt")
    .filter((node) => !node.getElementsByTagNameNS(TEC_GPX_NAMESPACE, "alert").length)
    .slice(0, MAX_STOPS)
    .map((node, index) => {
      const [longitude, latitude] = coordinateFrom(node);
      return {
        longitude,
        latitude,
        name: childText(node, "name") || `Stop ${index + 1}`,
        ...(childText(node, "sym") === "Gas Station" ? { kind: "fuel" } : {}),
      };
    });
  if (parsedStops.length < 2) {
    const first = parsedRoute[0];
    const last = parsedRoute.at(-1);
    parsedStops.splice(
      0,
      parsedStops.length,
      {
        longitude: first[0],
        latitude: first[1],
        name: "Start",
      },
      {
        longitude: last[0],
        latitude: last[1],
        name: "Finish",
      },
    );
  }

  const metadata = pointElements("metadata")[0];
  const track = pointElements("trk")[0];
  const name =
    String(fallbackName || "").trim() ||
    childText(metadata, "name") ||
    childText(track, "name") ||
    "Shared ride";
  const markerReviewElement = pointElements("marker-review")[0];
  const reviewPoints = (kind) => {
    const children = markerReviewElement
      ? Array.from(markerReviewElement.children).filter(
          (child) => child.localName === kind,
        )
      : [];
    if (children.length > 500) {
      throw new Error("The shared route contains too many marker review positions.");
    }
    return children.map((child) => {
            const id = child.getAttribute("id")?.trim();
            const longitude = Number(child.getAttribute("lon"));
            const latitude = Number(child.getAttribute("lat"));
            if (!id || id.length > 120 || !isCoordinate(longitude, latitude)) {
              throw new Error(
                "The shared route contains an invalid marker review position.",
              );
            }
            const label = child.getAttribute("label")?.trim();
            return {
              id,
              longitude,
              latitude,
              ...(label ? { label: label.slice(0, 160) } : {}),
            };
          });
  };
  return {
    name: cleanPlaceName(name),
    stops: parsedStops,
    routeCoordinates: parsedRoute,
    markerReview: {
      rejected: reviewPoints("rejected"),
      added: reviewPoints("added"),
    },
  };
}

function replaceRouteWithPlan(plan) {
  routeRequest?.abort();
  cancelRoutePreview();
  stops.forEach((stop) => stop.marker.remove());
  stops = [];
  clearShapingPoints();
  routeCoordinates = plan.routeCoordinates;
  routeAppliedPreferences = null;
  routeLegGeometries = [];
  routeManeuverList = [];
  markerReview = plan.markerReview || { rejected: [], added: [] };
  routedControls = [];
  restoringDraft = true;
  elements.rideName.value = plan.name;
  for (const stop of plan.stops) {
    addStop(stop, stops.length, false, false);
  }
  restoringDraft = false;
  routedControls = routingControls();
  setSummary(
    null,
    null,
    routeBendScore({
      geometry: { coordinates: routeCoordinates },
      distance: null,
    }),
  );
  updateMapLines();
  updateDownloadState();
  updateHistoryButtons();
  scheduleDraftSave();
}

function showPlanShareResult({ code, expiresAt, name }) {
  const planUrl = buildPlannerPlanUrl(code, window.location.href);
  const emailHref = buildPlanEmailHref({
    name,
    code,
    planUrl,
    expiresAt,
    routeSummary: currentRouteSummary(),
  });
  const expiry = new Date(expiresAt);
  elements.planCode.textContent = normalizePlanCode(code);
  elements.planExpiry.textContent = Number.isNaN(expiry.getTime())
    ? "This shared copy is temporary."
    : `This shared copy expires ${new Intl.DateTimeFormat("en-GB", {
        dateStyle: "long",
      }).format(expiry)}.`;
  elements.editPlan.href = planUrl;
  renderPlanCodeQr(planUrl, normalizePlanCode(code));
  elements.planShareResult.hidden = false;
  latestPlanShare = { code: normalizePlanCode(code), emailHref, planUrl };
  return latestPlanShare;
}

function currentRouteSummary() {
  return [
    routeDistance === null ? null : `Distance: ${formatDistance(routeDistance)}`,
    routeDuration === null
      ? null
      : `Estimated time: ${formatDuration(routeDuration)}`,
    routeBendScoreValue === null
      ? null
      : `Bend score: ${formatRouteBendScore(routeBendScoreValue)}`,
    stops.length
      ? `Stops: ${stops.map((stop) => cleanPlaceName(stop.name)).join(", then ")}`
      : null,
  ]
    .filter(Boolean)
    .join("\n");
}

async function searchPlaces(event) {
  event.preventDefault();
  const query = elements.placeQuery.value.trim();
  if (query.length < 2) {
    renderSearchMessage("Enter at least two characters.");
    return;
  }

  const catalogResults = [...placesPanel.search(query), ...searchBikerPlaces(query)];
  if (catalogResults.length > 0) {
    renderSearchResults(catalogResults);
    return;
  }

  const normalisedQuery = normalizePlaceQuery(query);

  const cached = getCachedSearch(normalisedQuery);
  if (cached) {
    renderSearchResults(cached);
    return;
  }
  if (Date.now() - lastSearchAt < 1000) {
    renderSearchMessage("Please wait a moment before searching again.");
    return;
  }

  searchRequest?.abort();
  searchRequest = new AbortController();
  lastSearchAt = Date.now();
  renderSearchMessage("Searching…");
  await routingServicesReady;
  const geocoder = routingServices.geocoder;
  const url = placeSearchUrl(geocoder, query, {
    language: document.documentElement.lang || "en-GB",
  });

  try {
    const response = await fetch(url, {
      headers: { Accept: "application/json" },
      signal: searchRequest.signal,
    });
    if (!response.ok) throw new Error("Search is unavailable.");
    const results = placeSearchResults(geocoder, await response.json());
    cacheSearch(normalisedQuery, results);
    renderSearchResults(results);
  } catch (error) {
    if (error.name === "AbortError") return;
    renderSearchMessage("Place search is unavailable. You can still tap the map.");
  }
}

function renderSearchResults(results) {
  elements.searchResults.replaceChildren();
  if (results.length === 0) {
    renderSearchMessage("No places found. Try a town, postcode or landmark.");
    return;
  }
  for (const result of results) {
    elements.searchResults.append(createPlaceResultButton(result));
  }
  const attribution = document.createElement("div");
  attribution.className = "search-attribution";
  attribution.innerHTML =
    'General search uses <a href="https://www.openstreetmap.org/copyright" target="_blank" rel="noreferrer">OpenStreetMap</a>. Check opening hours before riding to a café.';
  elements.searchResults.append(attribution);
}

function createPlaceResultButton(result, metric = "") {
  const button = document.createElement("button");
  button.className = "search-result";
  button.type = "button";
  const title = document.createElement("strong");
  title.textContent = result.name;
  const address = document.createElement("span");
  address.textContent = result.address || "";
  button.append(title, address);
  if (result.catalog) {
    const badge = document.createElement("small");
    badge.textContent = result.own ? "Your place" : bikerPlaceLabel(result);
    button.prepend(badge);
  }
  if (metric) {
    const metricElement = document.createElement("span");
    metricElement.className = "catalog-result-metric";
    metricElement.textContent = metric;
    button.append(metricElement);
  }
  button.addEventListener("click", async () => {
    button.disabled = true;
    try {
      await selectSearchResult(result);
    } finally {
      button.disabled = false;
    }
  });
  return button;
}

function toggleBikerBrowser() {
  if (!elements.bikerBrowser.open) return;
  updateBikerSortAvailability();
  renderBikerCatalog();
  if (stops.length === 0) fitBikerPlaces();
}

function updateBikerSortAvailability() {
  const hasStart = stops.length > 0;
  for (const option of elements.bikerSort.options) {
    if (["distance", "duration"].includes(option.value)) option.disabled = !hasStart;
  }
  if (!hasStart && elements.bikerSort.value !== "alphabetical") {
    elements.bikerSort.value = "alphabetical";
  }
}

function renderBikerCatalog() {
  const query = elements.bikerFilter.value.trim();
  const start = stops[0] || null;
  const mode = start ? elements.bikerSort.value : "alphabetical";
  const matches = searchBikerPlaces(query, BIKER_PLACES.length);
  const startKey = start
    ? `${start.longitude.toFixed(5)},${start.latitude.toFixed(5)}`
    : "";
  const durations = catalogTravelTimes.startKey === startKey
    ? catalogTravelTimes.durations
    : new Map();
  const sorted = sortBikerPlaces(
    matches,
    mode,
    start,
    durations,
  );
  elements.bikerCatalogResults.replaceChildren();

  for (const place of sorted) {
    let metric = "";
    if (mode === "distance") {
      metric = `${formatDistance(distanceBetweenPlaces(start, place))} from start`;
    } else if (mode === "duration") {
      const duration = durations.get(bikerPlaceKey(place));
      metric = Number.isFinite(duration)
        ? `${formatDuration(duration)} from start by road`
        : "Road time unavailable";
    }
    elements.bikerCatalogResults.append(
      createPlaceResultButton({ ...place, catalog: true }, metric),
    );
  }

  const placeWord = sorted.length === 1 ? "place" : "places";
  const startHelp = start
    ? mode === "duration"
      ? " Times use the quickest standard road route."
      : ""
    : " Add a start point to enable distance and ride-time sorting.";
  elements.bikerCatalogStatus.textContent = `${sorted.length} ${placeWord}.${startHelp}`;
}

async function changeBikerSort() {
  renderBikerCatalog();
  if (elements.bikerSort.value !== "duration" || stops.length === 0) return;
  await loadCatalogTravelTimes(stops[0]);
}

async function loadCatalogTravelTimes(start) {
  const startKey = `${start.longitude.toFixed(5)},${start.latitude.toFixed(5)}`;
  if (catalogTravelTimes.startKey === startKey) {
    renderBikerCatalog();
    return;
  }

  catalogTravelTimeRequest?.abort();
  catalogTravelTimeRequest = new AbortController();
  const signal = catalogTravelTimeRequest.signal;
  const sequence = ++catalogTravelTimeSequence;
  elements.bikerCatalogStatus.textContent = "Calculating road times from your start…";
  const batches = [];
  for (let index = 0; index < BIKER_PLACES.length; index += CATALOG_TABLE_BATCH_SIZE) {
    batches.push(BIKER_PLACES.slice(index, index + CATALOG_TABLE_BATCH_SIZE));
  }

  const results = await Promise.allSettled(
    batches.map(async (batch) => {
      await routingServicesReady;
      const coordinates = [start, ...batch]
        .map((place) => `${place.longitude.toFixed(6)},${place.latitude.toFixed(6)}`)
        .join(";");
      const url = new URL(`${routingServices.osrmBaseUrl}/table/v1/driving/${coordinates}`);
      url.searchParams.set("sources", "0");
      url.searchParams.set(
        "destinations",
        batch.map((_place, index) => String(index + 1)).join(";"),
      );
      url.searchParams.set("annotations", "duration");
      const response = await fetch(url, { headers: { Accept: "application/json" }, signal });
      if (!response.ok) throw new Error(`Travel-time lookup failed (${response.status}).`);
      const data = await response.json();
      if (data?.code !== "Ok" || !Array.isArray(data?.durations?.[0])) {
        throw new Error(data?.message || "Travel-time lookup returned no durations.");
      }
      return batch.map((place, index) => [bikerPlaceKey(place), data.durations[0][index]]);
    }),
  );

  if (signal.aborted || sequence !== catalogTravelTimeSequence) return;
  const durations = new Map();
  for (const result of results) {
    if (result.status !== "fulfilled") continue;
    for (const [key, duration] of result.value) {
      if (Number.isFinite(duration)) durations.set(key, duration);
    }
  }
  catalogTravelTimes = { startKey, durations };
  renderBikerCatalog();
  if (durations.size < BIKER_PLACES.length) {
    elements.bikerCatalogStatus.textContent += ` Road time was unavailable for ${BIKER_PLACES.length - durations.size}.`;
  }
}

async function selectSearchResult(result) {
  let selected = result;
  if (!isCoordinate(result.longitude, result.latitude)) {
    renderSearchMessage(`Locating ${result.name}…`);
    const waitMilliseconds = Math.max(0, 1000 - (Date.now() - lastSearchAt));
    if (waitMilliseconds > 0) {
      await new Promise((resolve) => window.setTimeout(resolve, waitMilliseconds));
    }
    lastSearchAt = Date.now();
    await routingServicesReady;
    const geocoder = routingServices.geocoder;
    const url = placeSearchUrl(geocoder, result.address || result.name, {
      limit: 1,
      language: document.documentElement.lang || "en-GB",
    });

    try {
      const response = await fetch(url, { headers: { Accept: "application/json" } });
      if (!response.ok) throw new Error("Location lookup failed.");
      const [match] = placeSearchResults(geocoder, await response.json());
      selected = {
        name: result.name,
        address: result.address,
        latitude: Number(match?.latitude),
        longitude: Number(match?.longitude),
      };
    } catch {
      renderSearchMessage(
        `We could not place ${result.name} on the map. Try its postcode or tap the map.`,
      );
      return;
    }
  }

  if (!isCoordinate(selected.longitude, selected.latitude)) {
    renderSearchMessage(
      `We could not place ${result.name} on the map. Try its postcode or tap the map.`,
    );
    return;
  }
  addStop(selected);
  elements.searchResults.replaceChildren();
  elements.placeQuery.value = "";
  map.flyTo({ center: [selected.longitude, selected.latitude], zoom: 13 });
}

function renderSearchMessage(message) {
  elements.searchResults.replaceChildren();
  const paragraph = document.createElement("p");
  paragraph.className = "search-message";
  paragraph.textContent = message;
  elements.searchResults.append(paragraph);
}

function showBikerPlacePopup(feature) {
  const place = passports.pins(elements.bikerLayerVisible.checked)
    .find(p => bikerPlaceKey(p) === feature.properties.key);
  if (place) showPlacePopup(place, bikerPlaceLabel(place), feature.geometry.coordinates);
}

function showPlacePopup(place, kind, coordinates) {
  bikerPlacePopup?.remove();
  const content = document.createElement("div");
  content.className = "biker-place-popup-content";
  const label = document.createElement("span");
  label.textContent = kind;
  const title = document.createElement("strong");
  title.textContent = place.name;
  const address = document.createElement("p");
  address.textContent = place.address;
  const addButton = document.createElement("button");
  addButton.type = "button";
  addButton.textContent = "Add to route";
  addButton.addEventListener("click", (event) => {
    event.stopPropagation();
    addStop(place);
    bikerPlacePopup?.remove();
  });
  content.append(label, title, address);
  if (place.sourceUrl) {
    const sourceLink = document.createElement("a");
    sourceLink.href = place.sourceUrl;
    sourceLink.target = "_blank";
    sourceLink.rel = "noreferrer";
    sourceLink.textContent = place.category === "pass" ? "View on OpenStreetMap" : "Check venue details";
    content.append(sourceLink);
  }
  const day = passports.latest(place);
  const visits = document.createElement("button");
  visits.type = "button";
  visits.textContent = day ? `✓ Visited ${day} · View visits` : "Log a visit";
  visits.onclick = () => {
    bikerPlacePopup?.remove();
    passports.history(place);
  };
  content.append(visits);
  if (!place.archived) content.append(addButton);
  bikerPlacePopup = new maplibregl.Popup({
    className: "biker-place-popup",
    offset: 12,
    maxWidth: "280px",
  })
    .setLngLat(coordinates)
    .setDOMContent(content)
    .addTo(map);
}

function fitBikerPlaces(places = passports.pins(elements.bikerLayerVisible.checked)) {
  if (!map.getSource("biker-places") || !places.length) return;
  const bounds = places.reduce(
    (current, place) => current.extend([place.longitude, place.latitude]),
    new maplibregl.LngLatBounds(),
  );
  map.fitBounds(bounds, { padding: 60, maxZoom: 13, duration: 700 });
}

function changeBikerLayerVisibility(event) {
  const visible = event.target.checked;
  elements.bikerLayerVisible.checked = visible;
  elements.bikerLayerVisibleMenu.checked = visible;
  updateBikerLayerVisibility();
}

function updatePassportPins() {
  const enabled = elements.bikerLayerVisible.checked;
  const source = map.getSource("biker-places");
  if (!source) return;
  source.setData(bikerPlacesGeoJson(passports.pins(enabled), passports.latest));
  map.getSource("own-places")?.setData(placesPanel.geoJson(passports.latest));
  if (map.getLayer("own-place-dots")) {
    map.setLayoutProperty("own-place-dots", "visibility", passports.focused ? "none" : "visible");
  }
  bikerPlacePopup?.remove();
}

function updateBikerLayerVisibility() {
  elements.bikerLayerVisibleMenu.checked = elements.bikerLayerVisible.checked;
  updatePassportPins();
  scheduleDraftSave();
}

function bikerPlaceLabel(place) {
  if (place.archived) return "Bike + Brew 2026 · May have closed";
  if (place.category === "start") return "Meeting point";
  if (place.category === "pass") return "Mountain pass";
  if (place.own) return "Your place";
  return "Biker café";
}

function scheduleDraftSave() {
  if (restoringDraft || routeDrag) return;
  elements.planShareResult.hidden = true;
  latestPlanShare = null;
  window.clearTimeout(draftSaveTimer);
  draftSaveTimer = window.setTimeout(savePlannerDraft, 180);
}

function savePlannerDraft() {
  if (restoringDraft || routeDrag) return;
  // The saved ride loads after the map. Until then an empty planner must not
  // replace it.
  if (!draftLoaded && !stops.length) return;
  try {
    localStorage.setItem(
      PLANNER_DRAFT_KEY,
      encodePlannerDraft({
        ...routeStateSnapshot(),
        rideName: elements.rideName.value,
        markerReview,
        routeCoordinates,
        routeDistance,
        routeDuration,
        routeBendScore: routeBendScoreValue,
        bikerLayerVisible: elements.bikerLayerVisible.checked,
        twistyLayerVisible: elements.layerTwisty.checked,
        mountainPassLayerVisible: elements.layerMountainPass.checked,
        goodRoadLayerVisible: elements.layerGoodRoad.checked,
      }),
    );
  } catch {
    elements.draftSaveStatus.textContent = "Local saving is unavailable in this browser.";
  }
}

function restorePlannerDraft() {
  draftLoaded = true;
  if (stops.length) return; // The rider started a new ride before the map loaded.
  let draft;
  try {
    const savedDraft = localStorage.getItem(PLANNER_DRAFT_KEY);
    draft = decodePlannerDraft(savedDraft);
    if (savedDraft && !draft) localStorage.removeItem(PLANNER_DRAFT_KEY);
  } catch {
    return;
  }
  if (!draft) return;

  restoringDraft = true;
  elements.rideName.value = draft.rideName;
  elements.routeStyle.value = draft.routeStyle;
  elements.avoidMotorways.checked = draft.avoidMotorways;
  elements.avoidMajorRoads.checked = draft.avoidMajorRoads;
  elements.avoidTolls.checked = draft.avoidTolls;
  elements.avoidFerries.checked = draft.avoidFerries;
  elements.avoidUnsurfacedByways.checked =
    draft.avoidUnsurfacedByways === undefined
      ? true
      : Boolean(draft.avoidUnsurfacedByways);
  elements.bikerLayerVisible.checked = draft.bikerLayerVisible;
  elements.bikerLayerVisibleMenu.checked = draft.bikerLayerVisible;
  elements.layerTwisty.checked = draft.twistyLayerVisible;
  elements.layerMountainPass.checked = draft.mountainPassLayerVisible;
  elements.layerGoodRoad.checked = draft.goodRoadLayerVisible;
  for (const preference of routePreferenceElements) {
    rememberPreferenceValue({ target: preference });
  }
  for (const stop of draft.stops) addStop(stop, stops.length, false, false);
  for (const shape of draft.shapingPoints) {
    createShapingPoint(shape, shapingPoints.length);
  }
  markerReview = draft.markerReview;
  routeCoordinates = draft.routeCoordinates;
  routedControls = routingControls();
  routeAppliedPreferences = null;
  routeDistance = draft.routeDistance;
  routeDuration = draft.routeDuration;
  routeBendScoreValue =
    draft.routeBendScore ??
    (routeCoordinates.length > 1
      ? routeBendScore({
          geometry: { coordinates: routeCoordinates },
          distance: routeDistance,
        })
      : null);
  setSummary(routeDistance, routeDuration, routeBendScoreValue);
  updateBikerLayerVisibility();
  updateDiscoveryViewport();
  updateMapLines();
  updateDownloadState();
  updateBikerSortAvailability();
  restoringDraft = false;

  if (routeCoordinates.length > 1) {
    setStatus("Your saved route has been restored.");
    fitRoute();
    if (stops.length > 1) void routeStops(false, true);
  } else if (stops.length > 1) {
    void routeStops();
  } else if (stops.length === 1) {
    map.flyTo({ center: [stops[0].longitude, stops[0].latitude], zoom: 11 });
    setStatus("Your saved start point has been restored.");
  }
}

async function clearSavedPlannerData() {
  if (
    !window.confirm(
      "Clear this route, your preferences, bike, fuel settings, saved places, passports, visits, photos and recent searches from this browser?",
    )
  ) {
    return;
  }
  try {
    await passports.clear();
  } catch {
    if (!window.confirm("Could not access the visit journal. Clear the rest of the planner data anyway?")) {
      return;
    }
  }
  window.clearTimeout(draftSaveTimer);
  // Leaving the page saves the draft, which would put back what was cleared.
  window.removeEventListener("pagehide", savePlannerDraft);
  try {
    for (const key of [
      PLANNER_DRAFT_KEY,
      SEARCH_CACHE_KEY,
      BIKE_PROFILE_KEY,
      FUEL_SETTINGS_KEY,
      CUSTOM_PLACES_KEY,
    ]) {
      localStorage.removeItem(key);
    }
  } finally {
    window.location.reload();
  }
}

function getCachedSearch(query) {
  try {
    const cache = JSON.parse(localStorage.getItem(SEARCH_CACHE_KEY) || "{}");
    const entry = cache[query.toLowerCase()];
    return entry && Date.now() - entry.savedAt < SEARCH_CACHE_MAX_AGE
      ? entry.results
      : null;
  } catch {
    return null;
  }
}

function pruneSearchCache() {
  try {
    const cache = JSON.parse(localStorage.getItem(SEARCH_CACHE_KEY) || "{}");
    const current = Object.fromEntries(
      Object.entries(cache).filter(
        ([, entry]) => Date.now() - entry.savedAt < SEARCH_CACHE_MAX_AGE,
      ),
    );
    if (Object.keys(current).length === 0) {
      localStorage.removeItem(SEARCH_CACHE_KEY);
    } else if (Object.keys(current).length !== Object.keys(cache).length) {
      localStorage.setItem(SEARCH_CACHE_KEY, JSON.stringify(current));
    }
  } catch {
    try {
      localStorage.removeItem(SEARCH_CACHE_KEY);
    } catch {
      // Place search still works when browser storage is unavailable.
    }
  }
}

function cacheSearch(query, results) {
  try {
    const cache = JSON.parse(localStorage.getItem(SEARCH_CACHE_KEY) || "{}");
    const entries = Object.entries(cache)
      .filter(([, entry]) => Date.now() - entry.savedAt < SEARCH_CACHE_MAX_AGE)
      .slice(-19);
    localStorage.setItem(
      SEARCH_CACHE_KEY,
      JSON.stringify({
        ...Object.fromEntries(entries),
        [query.toLowerCase()]: { savedAt: Date.now(), results },
      }),
    );
  } catch {
    // Search still works when storage is unavailable or full.
  }
}

function routingControls() {
  const controls = [];
  for (let stopIndex = 0; stopIndex < stops.length; stopIndex += 1) {
    const stop = stops[stopIndex];
    controls.push({
      id: stop.id,
      kind: "stop",
      longitude: stop.longitude,
      latitude: stop.latitude,
    });
    if (stopIndex === stops.length - 1) continue;
    for (const shape of shapingPoints) {
      if (shape.segmentStartId !== stop.id) continue;
      controls.push({ ...shape, kind: "shape" });
    }
  }
  return controls;
}

function legGeometry(leg) {
  const coordinates = [];
  for (const step of leg?.steps || []) {
    for (const coordinate of step?.geometry?.coordinates || []) {
      const previous = coordinates.at(-1);
      if (!previous || previous[0] !== coordinate[0] || previous[1] !== coordinate[1]) {
        coordinates.push(coordinate);
      }
    }
  }
  return coordinates;
}

function closestRouteLeg(lngLat, maximumDistancePixels = Number.POSITIVE_INFINITY) {
  if (!lngLat || routeLegGeometries.length === 0) return -1;
  const target = map.project(lngLat);
  let closestIndex = -1;
  let closestDistance = Number.POSITIVE_INFINITY;
  routeLegGeometries.forEach((coordinates, legIndex) => {
    for (let index = 1; index < coordinates.length; index += 1) {
      const distance = squaredPointToSegmentDistance(
        target,
        map.project(coordinates[index - 1]),
        map.project(coordinates[index]),
      );
      if (distance < closestDistance) {
        closestDistance = distance;
        closestIndex = legIndex;
      }
    }
  });
  return closestDistance <= maximumDistancePixels ** 2 ? closestIndex : -1;
}

function squaredPointToSegmentDistance(point, start, end) {
  const deltaX = end.x - start.x;
  const deltaY = end.y - start.y;
  if (deltaX === 0 && deltaY === 0) {
    return (point.x - start.x) ** 2 + (point.y - start.y) ** 2;
  }
  const position = Math.max(
    0,
    Math.min(
      1,
      ((point.x - start.x) * deltaX + (point.y - start.y) * deltaY) /
        (deltaX ** 2 + deltaY ** 2),
    ),
  );
  const projectedX = start.x + position * deltaX;
  const projectedY = start.y + position * deltaY;
  return (point.x - projectedX) ** 2 + (point.y - projectedY) ** 2;
}

function insertStopOnRoute(lngLat) {
  const legIndex = closestRouteLeg(lngLat);
  if (legIndex < 0) return;
  const startControl = routedControls[legIndex];
  if (!startControl) return;
  const segmentStartId =
    startControl.kind === "stop" ? startControl.id : startControl.segmentStartId;
  const stopIndex = stops.findIndex((stop) => stop.id === segmentStartId);
  if (stopIndex < 0 || stopIndex >= stops.length - 1) return;

  const afterShapes = shapesAfterControl(segmentStartId, startControl);
  addStop(
    {
      longitude: lngLat.lng,
      latitude: lngLat.lat,
      name: `Waypoint ${stopIndex + 2}`,
    },
    stopIndex + 1,
    false,
  );
  const newStop = stops[stopIndex + 1];
  for (const shape of afterShapes) shape.segmentStartId = newStop.id;
  renderStops();
  routeStops();
  focusStop(newStop.id);
}

function shapesAfterControl(segmentStartId, control) {
  const shapes = shapingPoints.filter(
    (shape) => shape.segmentStartId === segmentStartId,
  );
  if (control.kind === "stop") return shapes;
  const controlIndex = shapes.findIndex((shape) => shape.id === control.id);
  return controlIndex < 0 ? [] : shapes.slice(controlIndex + 1);
}

function installRouteDragging() {
  const canvas = map.getCanvas();
  canvas.addEventListener("pointerdown", (event) => {
    if (event.button > 0 || routeCoordinates.length < 2) return;
    const point = mapEventPoint(event, canvas);
    const startLngLat = map.unproject(point);
    const legIndex = closestRouteLeg(startLngLat, 20);
    if (legIndex < 0) return;
    routeDrag = {
      pointerId: event.pointerId,
      startX: event.clientX,
      startY: event.clientY,
      legIndex,
      moved: false,
      dragPanWasEnabled: map.dragPan.isEnabled(),
      baseRouteCoordinates: routeCoordinates.map((coordinate) => [...coordinate]),
      baseDistance: elements.distance.textContent,
      baseDuration: elements.duration.textContent,
      baseDistanceValue: routeDistance,
      baseDurationValue: routeDuration,
      baseBendScoreValue: routeBendScoreValue,
      baseBendScore: elements.twistiness.textContent,
      controlsAtStart: routedControls.map((control) => ({ ...control })),
    };
    canvas.setPointerCapture?.(event.pointerId);
    map.dragPan.disable();
    canvas.classList.add("is-reshaping-route");
    window.addEventListener("pointermove", updateRouteDrag);
    window.addEventListener("pointerup", finishRouteDrag, { once: true });
    window.addEventListener("pointercancel", cancelRouteDrag, { once: true });
  });
}

function updateRouteDrag(event) {
  if (!routeDrag || event.pointerId !== routeDrag.pointerId) return;
  const distance = Math.hypot(
    event.clientX - routeDrag.startX,
    event.clientY - routeDrag.startY,
  );
  if (distance < 7) return;
  routeDrag.moved = true;
  const canvas = map.getCanvas();
  const lngLat = map.unproject(mapEventPoint(event, canvas));
  showShapePreview(lngLat);
  const startControl = routeDrag.controlsAtStart[routeDrag.legIndex];
  const segmentStartId =
    startControl.kind === "stop" ? startControl.id : startControl.segmentStartId;
  const controls = routeDrag.controlsAtStart.map((control) => ({ ...control }));
  controls.splice(routeDrag.legIndex + 1, 0, {
    id: "preview",
    kind: "shape",
    segmentStartId,
    longitude: lngLat.lng,
    latitude: lngLat.lat,
  });
  queueRoutePreview(controls);
}

function finishRouteDrag(event) {
  if (!routeDrag || event.pointerId !== routeDrag.pointerId) return;
  const completedDrag = routeDrag;
  cleanupRouteDrag(false);
  if (!completedDrag.moved) return;
  suppressNextMapClick = true;
  window.setTimeout(() => {
    suppressNextMapClick = false;
  }, 400);
  const lngLat = map.unproject(mapEventPoint(event, map.getCanvas()));
  addShapingPoint(completedDrag.legIndex, lngLat);
}

function cancelRouteDrag() {
  cleanupRouteDrag();
}

function cleanupRouteDrag(restoreRoute = true) {
  if (!routeDrag) return;
  const completedDrag = routeDrag;
  const canvas = map.getCanvas();
  canvas.releasePointerCapture?.(routeDrag.pointerId);
  if (routeDrag.dragPanWasEnabled) map.dragPan.enable();
  routeDrag = null;
  cancelRoutePreview();
  if (restoreRoute) {
    routeCoordinates = completedDrag.baseRouteCoordinates;
    routeDistance = completedDrag.baseDistanceValue;
    routeDuration = completedDrag.baseDurationValue;
    routeBendScoreValue = completedDrag.baseBendScoreValue;
    elements.distance.textContent = completedDrag.baseDistance;
    elements.duration.textContent = completedDrag.baseDuration;
    elements.twistiness.textContent = completedDrag.baseBendScore;
    updateMapLines();
  }
  canvas.classList.remove("is-reshaping-route");
  document.querySelector(".route-shape-preview")?.remove();
  window.removeEventListener("pointermove", updateRouteDrag);
  window.removeEventListener("pointerup", finishRouteDrag);
  window.removeEventListener("pointercancel", cancelRouteDrag);
}

function addShapingPoint(legIndex, lngLat) {
  const startControl = routedControls[legIndex];
  if (!startControl) return;
  recordRouteChange();
  const segmentStartId =
    startControl.kind === "stop" ? startControl.id : startControl.segmentStartId;
  let insertIndex;
  if (startControl.kind === "shape") {
    insertIndex = shapingPoints.findIndex((point) => point.id === startControl.id) + 1;
  } else {
    const index = shapingPoints.findIndex(
      (point) => point.segmentStartId === segmentStartId,
    );
    insertIndex = index < 0 ? shapingPoints.length : index;
  }
  createShapingPoint(
    {
      segmentStartId,
      longitude: lngLat.lng,
      latitude: lngLat.lat,
    },
    insertIndex,
  );
  renderStops();
  routeStops(false);
}

function createShapingPoint(
  { id: requestedId, segmentStartId, longitude, latitude },
  insertIndex,
) {
  const id = Number.isInteger(requestedId) ? requestedId : ++shapeSequence;
  shapeSequence = Math.max(shapeSequence, id);
  const markerElement = document.createElement("button");
  markerElement.className = "route-shape-marker";
  markerElement.type = "button";
  markerElement.title = "Drag to adjust this route shaping point";
  markerElement.setAttribute("aria-label", "Route adjustment. Drag to move or press Delete to remove.");
  const shape = {
    id,
    segmentStartId,
    longitude,
    latitude,
    marker: null,
  };
  const marker = new maplibregl.Marker({
    element: markerElement,
    draggable: true,
    anchor: "center",
  })
    .setLngLat([longitude, latitude])
    .addTo(map);
  shape.marker = marker;
  markerElement.addEventListener("click", (event) => {
    event.stopPropagation();
    showRouteAdjustmentPopup(shape);
  });
  markerElement.addEventListener("keydown", (event) => {
    if (!["Backspace", "Delete"].includes(event.key)) return;
    event.preventDefault();
    removeShapingPoint(shape.id);
  });
  marker.on("dragstart", () => {
    recordRouteChange();
    routeAdjustmentPopup?.remove();
  });
  marker.on("drag", () => {
    const position = marker.getLngLat();
    shape.longitude = position.lng;
    shape.latitude = position.lat;
    queueRoutePreview(routingControls());
  });
  marker.on("dragend", () => {
    cancelRoutePreview();
    routeStops(false);
  });
  shapingPoints.splice(insertIndex, 0, shape);
  return shape;
}

function showRouteAdjustmentPopup(shape) {
  routeAdjustmentPopup?.remove();
  routeAdjustmentPopup = null;
  const content = document.createElement("div");
  content.className = "route-adjustment-popup-content";
  const title = document.createElement("strong");
  title.textContent = "Route adjustment";
  const help = document.createElement("p");
  help.textContent = "Drag the handle to change the road again.";
  const removeButton = document.createElement("button");
  removeButton.type = "button";
  removeButton.textContent = "Remove adjustment";
  removeButton.addEventListener("click", (event) => {
    event.stopPropagation();
    removeShapingPoint(shape.id);
  });
  content.append(title, help, removeButton);
  routeAdjustmentPopup = new maplibregl.Popup({
    className: "route-adjustment-popup",
    offset: 12,
    maxWidth: "250px",
  })
    .setLngLat([shape.longitude, shape.latitude])
    .setDOMContent(content)
    .addTo(map);
}

function removeShapingPoint(id) {
  const index = shapingPoints.findIndex((shape) => shape.id === id);
  if (index < 0) return;
  recordRouteChange();
  routeAdjustmentPopup?.remove();
  shapingPoints[index].marker.remove();
  shapingPoints.splice(index, 1);
  renderStops();
  routeStops(false);
}

function queueRoutePreview(controls) {
  pendingPreviewControls = controls.map((control) => ({ ...control }));
  updateMapLines(pendingPreviewControls);
  const delay = Math.max(0, 1000 - (Date.now() - lastPreviewRouteAt));
  window.clearTimeout(previewRouteTimer);
  previewRouteTimer = window.setTimeout(runRoutePreview, delay);
}

async function runRoutePreview() {
  const controls = pendingPreviewControls;
  if (!controls || controls.length < 2) return;
  previewRouteRequest?.abort();
  previewRouteRequest = new AbortController();
  lastPreviewRouteAt = Date.now();
  const sequence = ++previewRouteSequence;
  try {
    const route = await fetchStandardRoadRoute(
      controls,
      previewRouteRequest.signal,
    );
    if (sequence !== previewRouteSequence) return;
    routeCoordinates = route.geometry.coordinates;
    routeManeuverList = routeManeuvers(route);
    setSummary(route.distance, route.duration, routeBendScore(route));
    updateMapLines(controls);
  } catch (error) {
    if (error.name !== "AbortError") {
      // Keep the last valid preview while the pointer continues moving.
    }
  }
}

function cancelRoutePreview() {
  previewRouteRequest?.abort();
  previewRouteRequest = null;
  window.clearTimeout(previewRouteTimer);
  previewRouteTimer = null;
  pendingPreviewControls = null;
  previewRouteSequence += 1;
}

function showShapePreview(lngLat) {
  let preview = document.querySelector(".route-shape-preview");
  if (!preview) {
    preview = document.createElement("div");
    preview.className = "route-shape-preview";
    map.getCanvasContainer().append(preview);
  }
  const point = map.project(lngLat);
  preview.style.transform = `translate(${point.x - 8}px, ${point.y - 8}px)`;
}

function mapEventPoint(event, canvas) {
  const bounds = canvas.getBoundingClientRect();
  return { x: event.clientX - bounds.left, y: event.clientY - bounds.top };
}

async function toggleExpandedMap() {
  const isExpanded =
    document.fullscreenElement === elements.mapShell ||
    elements.mapShell.classList.contains("is-expanded");
  if (isExpanded) {
    if (document.fullscreenElement) await document.exitFullscreen();
    setExpandedMap(false);
    return;
  }

  try {
    if (elements.mapShell.requestFullscreen) {
      await elements.mapShell.requestFullscreen();
      syncExpandedMapState();
    } else {
      setExpandedMap(true);
    }
  } catch {
    setExpandedMap(true);
  }
}

function syncExpandedMapState() {
  setExpandedMap(document.fullscreenElement === elements.mapShell);
}

function setExpandedMap(isExpanded) {
  elements.mapShell.classList.toggle("is-expanded", isExpanded);
  elements.expand.setAttribute("aria-pressed", String(isExpanded));
  elements.expand.setAttribute(
    "aria-label",
    isExpanded ? "Close full-screen map" : "Open map full screen",
  );
  elements.expandLabel.textContent = isExpanded ? "Close" : "Full screen";
  document.body.style.overflow = isExpanded ? "hidden" : "";
  window.setTimeout(() => map.resize(), 0);
}

function fitRoute() {
  if (routeCoordinates.length < 2) return;
  const bounds = routeCoordinates.reduce(
    (current, coordinate) => current.extend(coordinate),
    new maplibregl.LngLatBounds(routeCoordinates[0], routeCoordinates[0]),
  );
  map.fitBounds(bounds, {
    padding: { top: 70, right: 70, bottom: 100, left: 70 }, // Clears the map key.
    maxZoom: 14,
    duration: 700,
  });
}

function focusStop(id) {
  document.querySelector(`[data-stop-id="${id}"] input`)?.focus({ preventScroll: false });
}

function installDiscoveryLayers() {
  map.addSource("discovery-lines", {
    type: "geojson",
    data: emptyFeatureCollection(),
  });
  map.addSource("discovery-passes", {
    type: "geojson",
    data: emptyFeatureCollection(),
    cluster: true,
    clusterMaxZoom: 9,
    clusterRadius: 42,
  });
  map.addSource("discovery-road-anchors", {
    type: "geojson",
    data: emptyFeatureCollection(),
  });
  const beforeRoute = "road-route-casing";
  map.addLayer(
    {
      id: "discovery-line-casing",
      type: "line",
      source: "discovery-lines",
      paint: {
        "line-color": "#14231f",
        "line-width": 7,
        "line-opacity": 0.78,
      },
    },
    beforeRoute,
  );
  map.addLayer(
    {
      id: "discovery-twisty-lines",
      type: "line",
      source: "discovery-lines",
      filter: ["==", ["get", "category"], "twisty_highlight"],
      paint: {
        "line-color": DISCOVERY_CATEGORIES.twisty_highlight.colour,
        "line-width": 4,
        "line-opacity": 0.92,
        "line-dasharray": [1.2, 1.2],
      },
    },
    beforeRoute,
  );
  map.addLayer(
    {
      id: "discovery-good-road-lines",
      type: "line",
      source: "discovery-lines",
      filter: ["==", ["get", "category"], "good_biking_road"],
      paint: {
        "line-color": DISCOVERY_CATEGORIES.good_biking_road.colour,
        "line-width": 4,
        "line-opacity": 0.92,
      },
    },
    beforeRoute,
  );
  map.addLayer(
    {
      id: "discovery-road-anchor-dots",
      type: "circle",
      source: "discovery-road-anchors",
      minzoom: 8,
      paint: {
        "circle-color": [
          "match",
          ["get", "category"],
          "twisty_highlight",
          DISCOVERY_CATEGORIES.twisty_highlight.colour,
          DISCOVERY_CATEGORIES.good_biking_road.colour,
        ],
        "circle-radius": 6,
        "circle-stroke-color": "#14231f",
        "circle-stroke-width": 2,
      },
    },
    beforeRoute,
  );
  map.addLayer(
    {
      id: "discovery-pass-clusters",
      type: "circle",
      source: "discovery-passes",
      filter: ["has", "point_count"],
      paint: {
        "circle-color": DISCOVERY_CATEGORIES.mountain_pass.colour,
        "circle-radius": ["step", ["get", "point_count"], 14, 6, 18],
        "circle-stroke-color": "#14231f",
        "circle-stroke-width": 3,
      },
    },
    beforeRoute,
  );
  map.addLayer(
    {
      id: "discovery-pass-cluster-count",
      type: "symbol",
      source: "discovery-passes",
      filter: ["has", "point_count"],
      layout: {
        "text-field": ["get", "point_count_abbreviated"],
        "text-font": ["Noto Sans Bold"],
        "text-size": 11,
        "text-allow-overlap": true,
      },
      paint: { "text-color": "#ffffff" },
    },
    beforeRoute,
  );
  map.addLayer(
    {
      id: "discovery-pass-dots",
      type: "circle",
      source: "discovery-passes",
      filter: ["!", ["has", "point_count"]],
      paint: {
        "circle-color": DISCOVERY_CATEGORIES.mountain_pass.colour,
        "circle-radius": 7,
        "circle-stroke-color": "#14231f",
        "circle-stroke-width": 3,
      },
    },
    beforeRoute,
  );
  for (const layerId of [
    "discovery-twisty-lines",
    "discovery-good-road-lines",
    "discovery-road-anchor-dots",
    "discovery-pass-dots",
    "discovery-pass-clusters",
  ]) {
    map.on("mouseenter", layerId, () => {
      map.getCanvas().style.cursor = "pointer";
    });
    map.on("mouseleave", layerId, () => {
      map.getCanvas().style.cursor = "";
    });
  }
  updateDiscoveryViewport();
}

function enabledDiscoveryCategories() {
  return [
    elements.layerTwisty.checked ? "twisty_highlight" : null,
    elements.layerMountainPass.checked ? "mountain_pass" : null,
    elements.layerGoodRoad.checked ? "good_biking_road" : null,
  ].filter(Boolean);
}

function changeDiscoveryLayers() {
  closeDiscoveryPopup();
  updateDiscoveryViewport();
  scheduleDraftSave();
}

async function loadDiscoveryCatalogue() {
  if (discoveryCatalogue.features.length) return discoveryCatalogue;
  if (discoveryLoadRequest) return discoveryLoadRequest;
  discoveryLoadRequest = fetch(DISCOVERY_CATALOGUE_URL, {
    headers: { accept: "application/geo+json, application/json" },
  })
    .then((response) => {
      if (!response.ok) throw new Error("Discovery catalogue unavailable");
      return response.json();
    })
    .then((collection) => {
      discoveryCatalogue = collection;
      return collection;
    })
    .finally(() => {
      discoveryLoadRequest = null;
    });
  return discoveryLoadRequest;
}

async function updateDiscoveryViewport() {
  if (!map.loaded() || !map.getSource("discovery-lines")) return;
  const categories = enabledDiscoveryCategories();
  if (!categories.length) {
    setDiscoverySourceData(emptyFeatureCollection());
    elements.discoveryLayerStatus.textContent = "Layers are off by default.";
    return;
  }
  elements.discoveryLayerStatus.textContent = "Loading visible highlights…";
  try {
    const catalogue = await loadDiscoveryCatalogue();
    const mapBounds = map.getBounds();
    const bounds = {
      west: mapBounds.getWest(),
      south: mapBounds.getSouth(),
      east: mapBounds.getEast(),
      north: mapBounds.getNorth(),
    };
    const local = filterDiscoveryFeatures(catalogue, bounds, categories);
    const publicFeatures = await fetchPublicDiscoveryFeatures(bounds, categories);
    visibleDiscoveryCatalogue = {
      type: "FeatureCollection",
      features: mergeDiscoveryFeatures(local.features, publicFeatures.features),
    };
    setDiscoverySourceData(visibleDiscoveryCatalogue);
    const count = visibleDiscoveryCatalogue.features.length;
    elements.discoveryLayerStatus.textContent = count
      ? `${count} reviewed highlight${count === 1 ? "" : "s"} in this view.`
      : "No reviewed highlights in this view yet.";
  } catch {
    setDiscoverySourceData(emptyFeatureCollection());
    elements.discoveryLayerStatus.textContent =
      "Discovery highlights could not be loaded. Your route is unaffected.";
  }
}

async function fetchPublicDiscoveryFeatures(bounds, categories) {
  if (!DISCOVERY_API_URL) return emptyFeatureCollection();
  const query = new URLSearchParams({
    west: bounds.west,
    south: bounds.south,
    east: bounds.east,
    north: bounds.north,
    categories: categories.join(","),
    include_removals: "true",
  });
  try {
    const response = await fetch(
      `${DISCOVERY_API_URL}/api/v1/discovery/features?${query}`,
      { headers: { accept: "application/geo+json, application/json" } },
    );
    return response.ok ? response.json() : emptyFeatureCollection();
  } catch {
    return emptyFeatureCollection();
  }
}

function setDiscoverySourceData(collection) {
  visibleDiscoveryCatalogue = collection;
  const lines = collection.features.filter(
    (feature) => feature.geometry?.type === "LineString",
  );
  const passes = collection.features.filter(
    (feature) => feature.geometry?.type === "Point",
  );
  const anchors = lines.map((feature) => ({
    type: "Feature",
    properties: feature.properties,
    geometry: { type: "Point", coordinates: discoveryFeatureAnchor(feature) },
  }));
  map.getSource("discovery-lines")?.setData({
    type: "FeatureCollection",
    features: lines,
  });
  map.getSource("discovery-passes")?.setData({
    type: "FeatureCollection",
    features: passes,
  });
  map.getSource("discovery-road-anchors")?.setData({
    type: "FeatureCollection",
    features: anchors,
  });
}

function queryDiscoveryFeature(point) {
  const layerIds = [
    "discovery-pass-dots",
    "discovery-road-anchor-dots",
    "discovery-twisty-lines",
    "discovery-good-road-lines",
  ].filter((layerId) => map.getLayer(layerId));
  const rendered = map.queryRenderedFeatures(point, { layers: layerIds })[0];
  if (!rendered) return null;
  return (
    visibleDiscoveryCatalogue.features.find(
      (feature) => feature.properties.id === rendered.properties.id,
    ) || rendered
  );
}

function closeDiscoveryPopup() {
  discoveryPopup?.remove();
  discoveryPopup = null;
  discoveryPopupFeatureId = null;
  discoveryPopupIsHover = false;
}

function showDiscoveryPopup(feature, clickedLocation, { hover = false } = {}) {
  closeDiscoveryPopup();
  const properties = feature.properties || {};
  const category = DISCOVERY_CATEGORIES[properties.category];
  const anchor = discoveryFeatureAnchor(feature) || [
    clickedLocation.lng,
    clickedLocation.lat,
  ];
  const content = document.createElement("div");
  content.className = "discovery-popup-content";
  const kicker = document.createElement("span");
  kicker.textContent = category?.label || "Discovery highlight";
  const title = document.createElement("strong");
  title.textContent = properties.name || "Unnamed highlight";
  const facts = discoveryRoadFacts(properties);
  // A pending candidate must not be presented with the confidence of a cited
  // one (#160).
  const researchBadge = document.createElement("span");
  researchBadge.className = `discovery-research-badge ${
    facts.isVerified ? "is-researched" : "is-pending"
  }`;
  researchBadge.textContent = facts.researchLabel;
  researchBadge.title = facts.researchDetail;
  const detail = document.createElement("p");
  const details = [
    properties.score == null ? null : `Score ${properties.score}/100`,
    properties.confidence ? `${properties.confidence} confidence` : null,
    properties.lastVerified ? `checked ${properties.lastVerified}` : null,
  ].filter(Boolean);
  detail.textContent = details.join(", ");
  const roadFacts = discoveryFactsElement(facts);
  const warning = document.createElement("p");
  warning.className = "discovery-warning";
  warning.textContent =
    properties.warning || "Not a safety endorsement; check current conditions.";
  const source = document.createElement("a");
  source.textContent = `Source: ${properties.sourceName || "approved community submission"}`;
  source.href = properties.sourceUrl || "https://www.openstreetmap.org/copyright";
  source.target = "_blank";
  source.rel = "noreferrer";
  const routeButton = document.createElement("button");
  routeButton.type = "button";
  routeButton.textContent = "Add to route via here";
  routeButton.addEventListener("click", () => {
    addStop(discoveryRouteStop(feature));
    closeDiscoveryPopup();
  });
  const correctionButton = document.createElement("button");
  correctionButton.type = "button";
  correctionButton.textContent = "Suggest a correction";
  correctionButton.addEventListener("click", () => {
    suggestionCoordinate = anchor;
    suggestionGeometry = JSON.parse(JSON.stringify(feature.geometry));
    suggestionTargetFeatureId = properties.id || null;
    elements.suggestionAction.value = "correct";
    elements.suggestionCategory.value = properties.category;
    elements.suggestionName.value = properties.name || "";
    openSuggestionDialog(false);
    closeDiscoveryPopup();
  });
  content.append(kicker, researchBadge, title);
  if (details.length) content.append(detail);
  if (facts.description) {
    const description = document.createElement("p");
    description.className = "discovery-description";
    description.textContent = facts.description;
    content.append(description);
  }
  content.append(roadFacts);
  content.append(warning, source);
  for (const evidence of facts.evidenceSources) {
    const link = document.createElement("a");
    link.className = "discovery-evidence";
    link.href = evidence;
    link.target = "_blank";
    link.rel = "noreferrer";
    try {
      link.textContent = new URL(evidence).host;
    } catch {
      link.textContent = evidence;
    }
    content.append(link);
  }
  content.append(routeButton, correctionButton);
  discoveryPopup = new maplibregl.Popup({
    maxWidth: "340px",
    offset: 12,
    closeButton: !hover,
    closeOnClick: !hover,
  })
    .setLngLat(anchor)
    .setDOMContent(content)
    .addTo(map);
  discoveryPopupFeatureId = properties.id || null;
  discoveryPopupIsHover = hover;
}

/// Speed limit, enforcement, busy periods, review state and source confidence,
/// in reading order.
///
/// A mapped limit and an unknown one are given different classes so they cannot
/// read the same: an untagged road must not look like an unrestricted one (#145).
function discoveryFactsElement(facts) {
  const list = document.createElement("dl");
  list.className = "discovery-facts";
  const row = (term, className, lines) => {
    const label = document.createElement("dt");
    label.textContent = term;
    const value = document.createElement("dd");
    if (className) value.className = className;
    for (const line of lines) {
      const paragraph = document.createElement("p");
      paragraph.textContent = line;
      value.append(paragraph);
    }
    list.append(label, value);
  };
  row(
    "Speed limit",
    facts.speedLimitIsKnown ? "is-known" : "is-unknown",
    [facts.speedLimit, facts.speedLimitProvenance],
  );
  row("Enforcement", null, facts.enforcementLines);
  row("Busy periods", null, [facts.busyPeriods]);
  row(
    "Research",
    facts.isVerified ? "is-known" : "is-unknown",
    [facts.researchLabel, facts.researchDetail],
  );
  row(
    "Source confidence",
    facts.sourceIsFetched ? "is-known" : "is-unknown",
    [facts.sourceVerificationLabel, facts.sourceVerificationDetail],
  );
  return list;
}

function openSuggestionDialog(reset = true) {
  if (reset) {
    elements.suggestionForm.reset();
    suggestionCoordinate = null;
    suggestionGeometry = null;
    suggestionSegmentStart = null;
    suggestionTargetFeatureId = null;
  }
  updateSuggestionLocation();
  updateSuggestionNearby();
  elements.suggestionDialog.showModal();
  if (!discoveryCatalogue.features.length) {
    void loadDiscoveryCatalogue()
      .then(updateSuggestionNearby)
      .catch(() => {});
  }
}

function pickSuggestionLocation() {
  suggestionPickMode = true;
  suggestionGeometry = null;
  suggestionCoordinate = null;
  suggestionSegmentStart = null;
  elements.suggestionDialog.close();
  elements.mapInstructions.textContent = isLineSuggestionCategory()
    ? "Tap the start of the road section you want to suggest"
    : "Tap the map to place your private suggestion draft";
}

function updateSuggestionLocation() {
  elements.suggestionLocation.textContent =
    suggestionGeometry?.type === "LineString"
      ? `Road section with ${suggestionGeometry.coordinates.length} trace points`
      : suggestionCoordinate
        ? `${suggestionCoordinate[1].toFixed(5)}, ${suggestionCoordinate[0].toFixed(5)}`
        : "No point or road segment selected";
  updateSuggestionNearby();
}

function changeSuggestionCategory() {
  const expectsLine = isLineSuggestionCategory();
  if (
    suggestionGeometry &&
    (expectsLine !== (suggestionGeometry.type === "LineString"))
  ) {
    suggestionGeometry = null;
    suggestionCoordinate = null;
    suggestionSegmentStart = null;
    updateSuggestionLocation();
  } else {
    updateSuggestionNearby();
  }
}

function isLineSuggestionCategory() {
  return ["twisty_highlight", "good_biking_road"].includes(
    elements.suggestionCategory.value,
  );
}

async function selectSuggestionMapLocation(lngLat) {
  const coordinate = [lngLat.lng, lngLat.lat];
  if (!isLineSuggestionCategory()) {
    suggestionPickMode = false;
    suggestionCoordinate = coordinate;
    suggestionGeometry = { type: "Point", coordinates: coordinate };
    elements.mapInstructions.textContent = "Suggestion location selected";
    updateSuggestionLocation();
    elements.suggestionDialog.showModal();
    return;
  }
  if (!suggestionSegmentStart) {
    suggestionSegmentStart = coordinate;
    elements.mapInstructions.textContent =
      "Now tap the end of this road section. Press Esc to cancel.";
    return;
  }
  elements.mapInstructions.textContent = "Matching your selected section to roads…";
  try {
    const route = await requestRoadRoute(
      [
        {
          id: "suggestion-start",
          kind: "stop",
          longitude: suggestionSegmentStart[0],
          latitude: suggestionSegmentStart[1],
        },
        {
          id: "suggestion-end",
          kind: "stop",
          longitude: coordinate[0],
          latitude: coordinate[1],
        },
      ],
      new AbortController().signal,
    );
    suggestionGeometry = {
      type: "LineString",
      coordinates: route.geometry.coordinates,
    };
    suggestionCoordinate = discoveryFeatureAnchor({ geometry: suggestionGeometry });
    suggestionPickMode = false;
    suggestionSegmentStart = null;
    elements.mapInstructions.textContent = "Road segment selected";
    updateSuggestionLocation();
    elements.suggestionDialog.showModal();
  } catch {
    suggestionSegmentStart = null;
    elements.mapInstructions.textContent =
      "That section could not be matched to roads. Tap its start to try again.";
  }
}

function updateSuggestionNearby() {
  elements.suggestionNearby.replaceChildren();
  if (!suggestionCoordinate || !discoveryCatalogue.features.length) return;
  const nearby = nearbyDiscoveryFeatures(discoveryCatalogue, suggestionCoordinate, 5);
  if (!nearby.length) return;
  const title = document.createElement("strong");
  title.textContent = "Nearby reviewed entries";
  const list = document.createElement("ul");
  for (const { feature, distanceKm } of nearby.slice(0, 4)) {
    const item = document.createElement("li");
    item.textContent = `${feature.properties.name} (${distanceKm.toFixed(1)} km)`;
    list.append(item);
  }
  elements.suggestionNearby.append(title, list);
}

async function queueSuggestion(event) {
  if (event.submitter?.value === "cancel") return;
  event.preventDefault();
  if (!suggestionCoordinate) {
    setStatus("Pick the suggestion location on the map first.", true);
    return;
  }
  const nearby = nearbyDiscoveryFeatures(
    discoveryCatalogue,
    suggestionCoordinate,
    1,
  );
  if (
    elements.suggestionAction.value === "add" &&
    nearby.length &&
    !window.confirm(
      `There ${nearby.length === 1 ? "is" : "are"} ${nearby.length} reviewed map ${nearby.length === 1 ? "entry" : "entries"} within 1 km. Submit this as a new suggestion anyway?`,
    )
  ) {
    return;
  }
  let draft;
  try {
    draft = createSuggestionDraft({
      action: elements.suggestionAction.value,
      category: elements.suggestionCategory.value,
      targetFeatureId: suggestionTargetFeatureId,
      name: elements.suggestionName.value,
      reason: elements.suggestionReason.value,
      evidenceUrl: elements.suggestionEvidence.value,
      geometry: suggestionGeometry,
      longitude: suggestionCoordinate[0],
      latitude: suggestionCoordinate[1],
    });
  } catch {
    setStatus("Check the suggestion fields and location, then try again.", true);
    return;
  }
  suggestionQueue.push(draft);
  saveSuggestionQueue();
  elements.suggestionDialog.close();
  suggestionCoordinate = null;
  suggestionGeometry = null;
  suggestionSegmentStart = null;
  suggestionTargetFeatureId = null;
  if (navigator.onLine && DISCOVERY_API_URL) {
    await sendQueuedSuggestions([draft.clientSubmissionId]);
  } else {
    setStatus(
      DISCOVERY_API_URL
        ? "Suggestion saved on this device. Use Send queued suggestions when you are online."
        : "Suggestion saved locally. This preview is not connected to the moderation service yet.",
    );
  }
}

function loadSuggestionQueue() {
  try {
    return decodeSuggestionQueue(localStorage.getItem(DISCOVERY_SUGGESTION_QUEUE_KEY));
  } catch {
    return [];
  }
}

function saveSuggestionQueue() {
  try {
    if (suggestionQueue.length) {
      localStorage.setItem(
        DISCOVERY_SUGGESTION_QUEUE_KEY,
        encodeSuggestionQueue(suggestionQueue),
      );
    } else {
      localStorage.removeItem(DISCOVERY_SUGGESTION_QUEUE_KEY);
    }
  } catch {
    setStatus("This browser could not save the suggestion draft locally.", true);
  }
  updateSuggestionQueueStatus();
}

function updateSuggestionQueueStatus() {
  const count = suggestionQueue.filter((draft) => draft.status === "queued").length;
  elements.sendSuggestionQueue.hidden = count === 0;
  elements.sendSuggestionQueue.textContent = `Send ${count} queued suggestion${count === 1 ? "" : "s"}`;
  elements.sendSuggestionQueue.disabled = !navigator.onLine || !DISCOVERY_API_URL;
}

async function confirmSendSuggestionQueue() {
  if (!navigator.onLine || !DISCOVERY_API_URL || !suggestionQueue.length) return;
  if (
    !window.confirm(
      "Send your queued suggestions for administrator review now? They will not become public automatically.",
    )
  ) {
    return;
  }
  await sendQueuedSuggestions();
}

async function sendQueuedSuggestions(onlyIds = null) {
  const selected = suggestionQueue.filter(
    (draft) => !onlyIds || onlyIds.includes(draft.clientSubmissionId),
  );
  let submitted = 0;
  for (const draft of selected) {
    try {
      const response = await fetch(
        `${DISCOVERY_API_URL}/api/v1/discovery/suggestions`,
        {
          method: "POST",
          headers: { "content-type": "application/json", accept: "application/json" },
          body: JSON.stringify(submissionPayload(draft)),
        },
      );
      if (!response.ok) throw new Error("Suggestion rejected");
      suggestionQueue = suggestionQueue.filter(
        (item) => item.clientSubmissionId !== draft.clientSubmissionId,
      );
      submitted += 1;
    } catch {
      // Keep the draft queued; never retry or publish without another user action.
    }
  }
  saveSuggestionQueue();
  setStatus(
    submitted
      ? `${submitted} suggestion${submitted === 1 ? "" : "s"} sent for administrator review.`
      : "The suggestions could not be sent. They remain saved on this device.",
    submitted === 0,
  );
}

function findStop(item) {
  return stops.find((stop) => stop.id === Number(item.dataset.stopId));
}

function cleanPlaceName(name) {
  const text = String(name || "").trim();
  return text.length > 100 ? `${text.slice(0, 97)}…` : text;
}

function isCoordinate(longitude, latitude) {
  return (
    Number.isFinite(longitude) &&
    Number.isFinite(latitude) &&
    longitude >= -180 &&
    longitude <= 180 &&
    latitude >= -90 &&
    latitude <= 90
  );
}

function escapeAttribute(value) {
  return String(value)
    .replaceAll("&", "&amp;")
    .replaceAll('"', "&quot;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;");
}

function emptyLineSource() {
  return { type: "geojson", data: lineData([]) };
}

function createRouteArrowImage(colour) {
  const canvas = document.createElement("canvas");
  canvas.width = 64;
  canvas.height = 64;
  const context = canvas.getContext("2d");
  context.fillStyle = colour;
  context.strokeStyle = "rgba(23, 24, 35, 0.9)";
  context.lineWidth = 5;
  context.lineJoin = "round";
  context.beginPath();
  context.moveTo(7, 23);
  context.lineTo(34, 23);
  context.lineTo(34, 11);
  context.lineTo(57, 32);
  context.lineTo(34, 53);
  context.lineTo(34, 41);
  context.lineTo(7, 41);
  context.closePath();
  context.stroke();
  context.fill();
  return context.getImageData(0, 0, canvas.width, canvas.height);
}

function lineData(coordinates) {
  return {
    type: "FeatureCollection",
    features:
      coordinates.length < 2
        ? []
        : [
            {
              type: "Feature",
              properties: {},
              geometry: { type: "LineString", coordinates },
            },
          ],
  };
}

function pointData(points) {
  return {
    type: "FeatureCollection",
    features: points.map((point) => ({
      type: "Feature",
      properties: point.properties || {},
      geometry: { type: "Point", coordinates: point.coordinate },
    })),
  };
}

function isDiscoveryTombstone(feature) {
  const status = String(feature?.properties?.status || "").toLowerCase();
  return status === "removed" || status === "closed";
}

/// Approved remote records replace matching bundled IDs. Tombstones hide the
/// bundled feature instead of leaving a closed road on the map.
function mergeDiscoveryFeatures(localFeatures = [], remoteFeatures = []) {
  const remoteById = new Map();
  for (const feature of remoteFeatures) {
    const id = feature?.properties?.id;
    if (id) remoteById.set(id, feature);
  }

  const merged = [];
  const seen = new Set();
  for (const feature of localFeatures) {
    const id = feature?.properties?.id;
    const remote = id ? remoteById.get(id) : null;
    if (remote && isDiscoveryTombstone(remote)) {
      if (id) seen.add(id);
      continue;
    }
    merged.push(remote && !isDiscoveryTombstone(remote) ? remote : feature);
    if (id) seen.add(id);
  }

  for (const feature of remoteFeatures) {
    const id = feature?.properties?.id;
    if (isDiscoveryTombstone(feature)) continue;
    if (id && seen.has(id)) continue;
    merged.push(feature);
    if (id) seen.add(id);
  }
  return merged;
}

const PROVIDER_LABEL_GENERIC_TYPES = Object.freeze({
  charging_station: "EV charging",
  parcel_locker: "Parcel locker",
});
const PROVIDER_LABEL_VARIABLE = "tecPoiLabel";
const PROVIDER_LABEL_DIGITS = ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9"];
const PROVIDER_LABEL_GATE = [
  "match",
  ["get", "subclass"],
  Object.keys(PROVIDER_LABEL_GENERIC_TYPES),
  true,
  false,
];
const PROVIDER_LABEL_GENERIC = [
  "match",
  ["get", "subclass"],
  ...Object.entries(PROVIDER_LABEL_GENERIC_TYPES).flat(),
  "",
];

function unwrapProviderLabel(textField) {
  if (!Array.isArray(textField) || textField.length !== 4) return textField;
  if (textField[0] === "let" && textField[1] === PROVIDER_LABEL_VARIABLE) {
    return textField[2];
  }
  if (
    textField[0] === "case" &&
    JSON.stringify(textField[1]) === JSON.stringify(PROVIDER_LABEL_GATE)
  ) {
    return textField[3];
  }
  return textField;
}

function nativeProviderLabel(original) {
  return [
    "let",
    PROVIDER_LABEL_VARIABLE,
    original,
    [
      "case",
      [
        "all",
        PROVIDER_LABEL_GATE,
        [
          "any",
          ...PROVIDER_LABEL_DIGITS.map((digit) => [
            "in",
            digit,
            ["to-string", ["var", PROVIDER_LABEL_VARIABLE]],
          ]),
        ],
      ],
      PROVIDER_LABEL_GENERIC,
      ["var", PROVIDER_LABEL_VARIABLE],
    ],
  ];
}

/// Same rule as mobile ProviderLabelGuard: a charging-station or parcel-locker
/// name that contains a digit is treated as carrying a reference.
function applyProviderLabelGuard(style) {
  const layers = style?.layers;
  if (!Array.isArray(layers)) return style;
  for (let i = 0; i < layers.length; i += 1) {
    const layer = layers[i];
    if (layer?.["source-layer"] !== "poi") continue;
    const layout = layer.layout;
    if (!layout || !Object.prototype.hasOwnProperty.call(layout, "text-field")) {
      continue;
    }
    const original = unwrapProviderLabel(layout["text-field"]);
    layers[i] = {
      ...layer,
      layout: {
        ...layout,
        "text-field": nativeProviderLabel(original),
      },
    };
  }
  return style;
}

function applyProviderLabelGuardToMap(targetMap) {
  const style = targetMap?.getStyle?.();
  if (!style) return;
  applyProviderLabelGuard(style);
  for (const layer of style.layers || []) {
    if (layer?.["source-layer"] !== "poi") continue;
    const textField = layer.layout?.["text-field"];
    if (textField == null) continue;
    try {
      targetMap.setLayoutProperty(layer.id, "text-field", textField);
    } catch {
      // The style can still be swapping when style.load fires.
    }
  }
}

function decodeXmlEntities(value) {
  return String(value || "")
    .replaceAll("&lt;", "<")
    .replaceAll("&gt;", ">")
    .replaceAll("&quot;", '"')
    .replaceAll("&apos;", "'")
    .replaceAll("&amp;", "&");
}

function gpxAttribute(attrs, name) {
  const match = String(attrs || "").match(
    new RegExp(`\\b${name}\\s*=\\s*("([^"]*)"|'([^']*)')`, "i"),
  );
  return match ? match[2] ?? match[3] : "";
}

function parseGpxPoints(gpx, tagName) {
  const points = [];
  const pattern = new RegExp(
    `<${tagName}\\b([^>]*)(?:/>|>([\\s\\S]*?)</${tagName}>)`,
    "gi",
  );
  for (const match of String(gpx || "").matchAll(pattern)) {
    const latitude = Number(gpxAttribute(match[1], "lat"));
    const longitude = Number(gpxAttribute(match[1], "lon"));
    if (!isCoordinate(longitude, latitude)) {
      throw new Error("The GPX file contains an invalid map position.");
    }
    const inner = match[2] || "";
    // Backup fuel and alert pins are notes on the route, never stops.
    if (/<tec:alert\b/i.test(inner)) continue;
    const nameMatch = inner.match(/<name\b[^>]*>([\s\S]*?)<\/name>/i);
    points.push({
      longitude,
      latitude,
      name: decodeXmlEntities(nameMatch?.[1] || "").trim(),
      ...(/<sym\b[^>]*>\s*Gas Station\s*<\/sym>/i.test(inner) ? { kind: "fuel" } : {}),
    });
  }
  return points;
}

function parseImportedGpx(gpx, fallbackName = "Imported ride") {
  const source = String(gpx || "");
  if (!source.trim()) throw new Error("The GPX file is empty.");
  if (/<!DOCTYPE/i.test(source)) {
    throw new Error("GPX files containing a document type declaration are not accepted.");
  }
  if (!/<gpx\b/i.test(source)) {
    throw new Error("The document root must be <gpx>.");
  }

  const waypoints = parseGpxPoints(source, "wpt");
  const routePoints = parseGpxPoints(source, "rtept");
  const trackPoints = parseGpxPoints(source, "trkpt");
  const linePoints = trackPoints.length >= 2 ? trackPoints : routePoints;

  let stops = waypoints.slice(0, MAX_STOPS).map((point, index) => ({
    longitude: point.longitude,
    latitude: point.latitude,
    name: point.name || `Stop ${index + 1}`,
    ...(point.kind ? { kind: point.kind } : {}),
  }));
  if (stops.length < 2 && routePoints.length >= 2) {
    stops = routePoints.slice(0, MAX_STOPS).map((point, index) => ({
      longitude: point.longitude,
      latitude: point.latitude,
      name: point.name || `Stop ${index + 1}`,
    }));
  }
  if (stops.length < 2 && linePoints.length >= 2) {
    const first = linePoints[0];
    const last = linePoints.at(-1);
    stops = [
      { longitude: first.longitude, latitude: first.latitude, name: "Start" },
      { longitude: last.longitude, latitude: last.latitude, name: "Finish" },
    ];
  }
  if (stops.length < 2) {
    throw new Error("The GPX file does not contain enough points to plan a route.");
  }

  const metadataName = source.match(
    /<metadata\b[^>]*>[\s\S]*?<name\b[^>]*>([\s\S]*?)<\/name>/i,
  );
  const trackName = source.match(/<trk\b[^>]*>[\s\S]*?<name\b[^>]*>([\s\S]*?)<\/name>/i);
  const name =
    decodeXmlEntities(metadataName?.[1] || trackName?.[1] || "").trim() ||
    String(fallbackName || "").trim() ||
    "Imported ride";

  return {
    name,
    stops,
    routeCoordinates: linePoints.map((point) => [point.longitude, point.latitude]),
    // More route points than stops means the file spells out the road itself.
    hasRoadLine: trackPoints.length >= 2 || routePoints.length > MAX_STOPS,
    markerReview: { rejected: [], added: [] },
  };
}

async function importGpxFile() {
  const file = elements.importGpx?.files?.[0];
  if (!file) return;
  try {
    const plan = parseImportedGpx(await file.text(), file.name.replace(/\.gpx$/i, ""));
    if (
      stops.length &&
      !window.confirm("Replace the current route with this GPX file?")
    ) {
      return;
    }
    replaceRouteWithPlan(plan);
    if (plan.routeCoordinates.length >= 2) fitRoute();
    if (plan.hasRoadLine) {
      setStatus(`Imported ${file.name}.`);
    } else {
      // Route points alone are joined by straight lines, so find the roads.
      await routeStops();
    }
  } catch (error) {
    setStatus(error.message || "The GPX file could not be imported.", true);
  } finally {
    if (elements.importGpx) elements.importGpx.value = "";
  }
}

function renderPlanCodeQr(planUrl, code) {
  if (!elements.planCodeQr) return;
  try {
    elements.planCodeQr.innerHTML = encodeQrSvg(planUrl, {
      label: `QR code for app code ${code}`,
    });
    elements.planCodeQr.hidden = false;
  } catch {
    elements.planCodeQr.replaceChildren();
    elements.planCodeQr.hidden = true;
  }
}

const QR_ECC_M = Object.freeze({
  1: { data: 16, ec: 10, blocks: [16] },
  2: { data: 28, ec: 16, blocks: [28] },
  3: { data: 44, ec: 26, blocks: [44] },
  4: { data: 64, ec: 18, blocks: [32, 32] },
  5: { data: 86, ec: 24, blocks: [43, 43] },
  6: { data: 108, ec: 16, blocks: [27, 27, 27, 27] },
  7: { data: 124, ec: 18, blocks: [31, 31, 31, 31] },
  8: { data: 154, ec: 22, blocks: [38, 38, 39, 39] },
  9: { data: 182, ec: 22, blocks: [36, 36, 36, 37, 37] },
  10: { data: 216, ec: 26, blocks: [43, 43, 43, 43, 44] },
});
const QR_ALIGNMENT = Object.freeze({
  1: [],
  2: [6, 18],
  3: [6, 22],
  4: [6, 26],
  5: [6, 30],
  6: [6, 34],
  7: [6, 22, 38],
  8: [6, 24, 42],
  9: [6, 26, 46],
  10: [6, 28, 50],
});

const QR_EXP = new Uint8Array(512);
const QR_LOG = new Uint8Array(256);
(() => {
  let value = 1;
  for (let i = 0; i < 255; i += 1) {
    QR_EXP[i] = value;
    QR_LOG[value] = i;
    value <<= 1;
    if (value & 0x100) value ^= 0x11d;
  }
  for (let i = 255; i < 512; i += 1) QR_EXP[i] = QR_EXP[i - 255];
})();

function qrMul(a, b) {
  if (!a || !b) return 0;
  return QR_EXP[QR_LOG[a] + QR_LOG[b]];
}

function qrGeneratorPoly(degree) {
  // Coefficients are stored highest degree first, leading 1 omitted from the
  // remainder step below, matching the QR Model 2 generator ∏(x + α^i).
  let poly = [1];
  for (let i = 0; i < degree; i += 1) {
    const next = new Array(poly.length + 1).fill(0);
    for (let j = 0; j < poly.length; j += 1) {
      next[j] ^= poly[j];
      next[j + 1] ^= qrMul(poly[j], QR_EXP[i]);
    }
    poly = next;
  }
  return poly;
}

function qrReedSolomon(data, ecCount) {
  const generator = qrGeneratorPoly(ecCount);
  const remainder = data.concat(new Array(ecCount).fill(0));
  for (let i = 0; i < data.length; i += 1) {
    const factor = remainder[i];
    if (!factor) continue;
    for (let j = 0; j < generator.length; j += 1) {
      remainder[i + j] ^= qrMul(generator[j], factor);
    }
  }
  return remainder.slice(data.length);
}

function qrChooseVersion(byteLength) {
  for (let version = 1; version <= 10; version += 1) {
    const countBits = version < 10 ? 8 : 16;
    const needed = 4 + countBits + byteLength * 8;
    if (needed <= QR_ECC_M[version].data * 8) return version;
  }
  throw new Error("The QR payload is too long.");
}

function qrDataCodewords(text, version) {
  const bytes = Array.from(new TextEncoder().encode(text));
  const bits = [];
  const pushBits = (value, length) => {
    for (let i = length - 1; i >= 0; i -= 1) bits.push((value >> i) & 1);
  };
  pushBits(0b0100, 4);
  pushBits(bytes.length, version < 10 ? 8 : 16);
  for (const byte of bytes) pushBits(byte, 8);
  const capacity = QR_ECC_M[version].data * 8;
  const terminator = Math.min(4, capacity - bits.length);
  for (let i = 0; i < terminator; i += 1) bits.push(0);
  while (bits.length % 8) bits.push(0);
  const codewords = [];
  for (let i = 0; i < bits.length; i += 8) {
    codewords.push(bits.slice(i, i + 8).reduce((sum, bit) => (sum << 1) | bit, 0));
  }
  const pads = [0xec, 0x11];
  let padIndex = 0;
  while (codewords.length < QR_ECC_M[version].data) {
    codewords.push(pads[padIndex % 2]);
    padIndex += 1;
  }
  return codewords;
}

function qrInterleave(data, version) {
  const spec = QR_ECC_M[version];
  const blocks = [];
  let offset = 0;
  for (const size of spec.blocks) {
    const block = data.slice(offset, offset + size);
    offset += size;
    blocks.push({ data: block, ecc: qrReedSolomon(block, spec.ec) });
  }
  const interleaved = [];
  const maxData = Math.max(...spec.blocks);
  for (let i = 0; i < maxData; i += 1) {
    for (const block of blocks) {
      if (i < block.data.length) interleaved.push(block.data[i]);
    }
  }
  for (let i = 0; i < spec.ec; i += 1) {
    for (const block of blocks) interleaved.push(block.ecc[i]);
  }
  return interleaved;
}

function qrSize(version) {
  return 21 + (version - 1) * 4;
}

function qrPlaceFinder(modules, reserved, row, col) {
  for (let r = -1; r <= 7; r += 1) {
    for (let c = -1; c <= 7; c += 1) {
      const rr = row + r;
      const cc = col + c;
      if (rr < 0 || cc < 0 || rr >= modules.length || cc >= modules.length) continue;
      const inFinder = r >= 0 && r <= 6 && c >= 0 && c <= 6;
      const dark =
        inFinder &&
        (r === 0 || r === 6 || c === 0 || c === 6 || (r >= 2 && r <= 4 && c >= 2 && c <= 4));
      modules[rr][cc] = dark ? 1 : 0;
      reserved[rr][cc] = true;
    }
  }
}

function qrPlaceAlignment(modules, reserved, version) {
  const positions = QR_ALIGNMENT[version];
  for (const row of positions) {
    for (const col of positions) {
      if (reserved[row][col]) continue;
      for (let r = -2; r <= 2; r += 1) {
        for (let c = -2; c <= 2; c += 1) {
          const dark = Math.max(Math.abs(r), Math.abs(c)) !== 1;
          modules[row + r][col + c] = dark ? 1 : 0;
          reserved[row + r][col + c] = true;
        }
      }
    }
  }
}

function qrMaskBit(mask, row, col) {
  switch (mask) {
    case 0:
      return (row + col) % 2 === 0;
    case 1:
      return row % 2 === 0;
    case 2:
      return col % 3 === 0;
    case 3:
      return (row + col) % 3 === 0;
    case 4:
      return (Math.floor(row / 2) + Math.floor(col / 3)) % 2 === 0;
    case 5:
      return ((row * col) % 2) + ((row * col) % 3) === 0;
    case 6:
      return (((row * col) % 2) + ((row * col) % 3)) % 2 === 0;
    default:
      return (((row + col) % 2) + ((row * col) % 3)) % 2 === 0;
  }
}

function qrFormatBits(mask) {
  let data = (0b00 << 3) | mask; // ECC M
  let bits = data << 10;
  for (let i = 14; i >= 10; i -= 1) {
    if ((bits >> i) & 1) bits ^= 0b10100110111 << (i - 10);
  }
  return ((data << 10) | bits) ^ 0b101010000010010;
}

function qrApplyFormat(modules, reserved, mask) {
  const bits = qrFormatBits(mask);
  const size = modules.length;
  const set = (row, col, dark) => {
    modules[row][col] = dark;
    reserved[row][col] = true;
  };
  for (let i = 0; i < 15; i += 1) {
    const dark = (bits >> i) & 1;
    if (i < 6) set(i, 8, dark);
    else if (i < 8) set(i + 1, 8, dark);
    else set(size - 15 + i, 8, dark);
  }
  for (let i = 0; i < 15; i += 1) {
    const dark = (bits >> i) & 1;
    if (i < 8) set(8, size - i - 1, dark);
    else if (i < 9) set(8, 15 - i - 1 + 1, dark);
    else set(8, 15 - i - 1, dark);
  }
  set(size - 8, 8, 1);
}

function qrPenalty(modules) {
  const size = modules.length;
  let score = 0;
  const runScore = (line) => {
    let run = 1;
    for (let i = 1; i < line.length; i += 1) {
      if (line[i] === line[i - 1]) run += 1;
      else {
        if (run >= 5) score += 3 + (run - 5);
        run = 1;
      }
    }
    if (run >= 5) score += 3 + (run - 5);
  };
  for (let i = 0; i < size; i += 1) {
    runScore(modules[i]);
    runScore(modules.map((row) => row[i]));
  }
  for (let r = 0; r < size - 1; r += 1) {
    for (let c = 0; c < size - 1; c += 1) {
      const value = modules[r][c];
      if (
        value === modules[r][c + 1] &&
        value === modules[r + 1][c] &&
        value === modules[r + 1][c + 1]
      ) {
        score += 3;
      }
    }
  }
  const pattern = [1, 0, 1, 1, 1, 0, 1, 0, 0, 0, 0];
  const hasPattern = (line, index) =>
    pattern.every((bit, offset) => line[index + offset] === bit);
  for (let i = 0; i < size; i += 1) {
    const row = modules[i];
    const col = modules.map((entry) => entry[i]);
    for (let j = 0; j <= size - 11; j += 1) {
      if (hasPattern(row, j)) score += 40;
      if (hasPattern(col, j)) score += 40;
    }
  }
  let dark = 0;
  for (const row of modules) for (const cell of row) dark += cell;
  score += Math.floor(Math.abs(dark * 100 / (size * size) - 50) / 5) * 10;
  return score;
}

function encodeQrModules(text) {
  const payload = String(text || "");
  const version = qrChooseVersion(new TextEncoder().encode(payload).length);
  const data = qrInterleave(qrDataCodewords(payload, version), version);
  const size = qrSize(version);
  const reserved = Array.from({ length: size }, () => Array(size).fill(false));
  const base = Array.from({ length: size }, () => Array(size).fill(0));

  qrPlaceFinder(base, reserved, 0, 0);
  qrPlaceFinder(base, reserved, 0, size - 7);
  qrPlaceFinder(base, reserved, size - 7, 0);
  for (let i = 8; i < size - 8; i += 1) {
    base[6][i] = i % 2 === 0 ? 1 : 0;
    base[i][6] = i % 2 === 0 ? 1 : 0;
    reserved[6][i] = true;
    reserved[i][6] = true;
  }
  qrPlaceAlignment(base, reserved, version);
  qrApplyFormat(base, reserved, 0);

  const bits = [];
  for (const byte of data) {
    for (let i = 7; i >= 0; i -= 1) bits.push((byte >> i) & 1);
  }
  let bitIndex = 0;
  let upward = true;
  for (let col = size - 1; col > 0; col -= 2) {
    if (col === 6) col -= 1;
    for (let i = 0; i < size; i += 1) {
      const row = upward ? size - 1 - i : i;
      for (const current of [col, col - 1]) {
        if (reserved[row][current]) continue;
        base[row][current] = bits[bitIndex] ?? 0;
        bitIndex += 1;
      }
    }
    upward = !upward;
  }

  let best = null;
  let bestScore = Infinity;
  for (let mask = 0; mask < 8; mask += 1) {
    const modules = base.map((row) => row.slice());
    const maskReserved = reserved.map((row) => row.slice());
    for (let row = 0; row < size; row += 1) {
      for (let col = 0; col < size; col += 1) {
        if (!maskReserved[row][col] && qrMaskBit(mask, row, col)) {
          modules[row][col] ^= 1;
        }
      }
    }
    qrApplyFormat(modules, maskReserved, mask);
    const score = qrPenalty(modules);
    if (score < bestScore) {
      bestScore = score;
      best = modules;
    }
  }
  return best;
}

function encodeQrSvg(text, { moduleSize = 5, quiet = 4, label = "QR code" } = {}) {
  const modules = encodeQrModules(text);
  const size = modules.length;
  const dim = (size + quiet * 2) * moduleSize;
  const rects = [];
  for (let row = 0; row < size; row += 1) {
    for (let col = 0; col < size; col += 1) {
      if (!modules[row][col]) continue;
      rects.push(
        `<rect x="${(col + quiet) * moduleSize}" y="${(row + quiet) * moduleSize}" width="${moduleSize}" height="${moduleSize}" />`,
      );
    }
  }
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${dim} ${dim}" width="${dim}" height="${dim}" role="img" aria-label="${escapeAttribute(label)}" shape-rendering="crispEdges"><rect width="100%" height="100%" fill="#fff"/><g fill="#111">${rects.join("")}</g></svg>`;
}
