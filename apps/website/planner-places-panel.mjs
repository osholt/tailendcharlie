import { el, readStored, writeStored } from "./planner-panel-kit.mjs?v=e1cbd55b";
import {
  CUSTOM_PLACES_KEY,
  decodeCustomPlaces,
  upsertCustomPlace,
} from "./planner-storage.mjs?v=591a50f0";

/// A rider's own places. They stay in this browser and feed search, the map
/// and the route in the same way as the public list.
export function createPlacesPanel({ map, pickOnMap, onAdd, onChange }) {
  const find = (id) => document.getElementById(id);
  const ui = {
    panel: find("own-places"),
    count: find("own-places-count"),
    list: find("own-places-list"),
    add: find("own-place-new"),
    form: find("own-place-form"),
    name: find("own-place-name"),
    note: find("own-place-note"),
    position: find("own-place-position"),
    pick: find("own-place-pick"),
    centre: find("own-place-centre"),
    cancel: find("own-place-cancel"),
    error: find("own-place-error"),
  };
  let places = readStored(CUSTOM_PLACES_KEY, decodeCustomPlaces);
  let draft = null;

  ui.add.addEventListener("click", () => edit({}));
  ui.cancel.addEventListener("click", closeForm);
  ui.pick.addEventListener("click", () => {
    pickOnMap("Tap the map to place your spot. Press Esc to cancel.", (position) => {
      if (draft && position) setPosition(position);
      ui.form.scrollIntoView({ block: "nearest" });
      ui.name.focus({ preventScroll: true });
    });
  });
  ui.centre.addEventListener("click", () => {
    const { lng, lat } = map.getCenter();
    setPosition({ longitude: lng, latitude: lat });
  });
  ui.form.addEventListener("submit", (event) => {
    event.preventDefault();
    try {
      const next = upsertCustomPlace(places, {
        ...draft,
        name: ui.name.value,
        note: ui.note.value,
      });
      if (!save(next)) {
        ui.error.textContent = "This browser would not save the place.";
        return;
      }
      closeForm();
    } catch (error) {
      ui.error.textContent = error.message;
    }
  });
  ui.list.addEventListener("click", (event) => {
    const button = event.target.closest("[data-place-action]");
    const place = places.find(({ id }) => id === button?.dataset.placeId);
    if (!place) return;
    switch (button.dataset.placeAction) {
      case "add":
        onAdd(place);
        break;
      case "show":
        map.flyTo({ center: [place.longitude, place.latitude], zoom: 13 });
        break;
      case "edit":
        edit(place);
        break;
      case "delete":
        if (window.confirm(`Delete ${place.name} from your places?`)) {
          save(places.filter(({ id }) => id !== place.id));
          if (draft?.id === place.id) closeForm();
        }
        break;
    }
  });

  function save(next) {
    if (!writeStored(CUSTOM_PLACES_KEY, next)) return false;
    places = next;
    render();
    onChange();
    return true;
  }

  function edit(place) {
    draft = { id: place.id ?? crypto.randomUUID() };
    ui.panel.open = true;
    ui.form.hidden = false;
    ui.add.hidden = true;
    ui.name.value = place.name ?? "";
    ui.note.value = place.note ?? "";
    ui.error.textContent = "";
    ui.position.textContent = "No position yet.";
    if (place.longitude != null) setPosition(place);
    ui.name.focus();
  }

  function setPosition({ longitude, latitude }) {
    Object.assign(draft, { longitude, latitude });
    ui.position.textContent = `Position: ${latitude.toFixed(5)}, ${longitude.toFixed(5)}`;
    ui.error.textContent = "";
  }

  function closeForm() {
    draft = null;
    ui.form.hidden = true;
    ui.add.hidden = false;
  }

  function render() {
    ui.count.textContent = places.length ? String(places.length) : "";
    ui.list.replaceChildren(
      ...places.map((place) =>
        el(
          "li",
          {},
          el("strong", { textContent: place.name }),
          place.note && el("p", { textContent: place.note }),
          el(
            "div",
            { className: "row-actions" },
            ...[
              ["add", "Add to route"],
              ["show", "Show on map"],
              ["edit", "Edit"],
              ["delete", "Delete"],
            ].map(([action, label]) =>
              el("button", {
                className: "text-button",
                type: "button",
                textContent: label,
                ariaLabel: `${label}: ${place.name}`,
                dataset: { placeAction: action, placeId: place.id },
              }),
            ),
          ),
        ),
      ),
    );
  }

  render();
  return {
    startFrom: edit,
    find: (id) => places.find((place) => place.id === id),
    search(query) {
      const wanted = query.trim().toLocaleLowerCase("en-GB");
      return places
        .filter(({ name, note }) =>
          `${name} ${note}`.toLocaleLowerCase("en-GB").includes(wanted),
        )
        .map((place) => ({ ...place, address: place.note, catalog: true, own: true }));
    },
    geoJson: (lastVisit = () => "") => ({
      type: "FeatureCollection",
      features: places.map(({ id, name, longitude, latitude }) => ({
        type: "Feature",
        properties: { id, name, visited: lastVisit({ id, own: true }) },
        geometry: { type: "Point", coordinates: [longitude, latitude] },
      })),
    }),
  };
}
