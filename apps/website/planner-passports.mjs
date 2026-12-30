import { bikerPlaceKey, visiblePlaces } from "./biker-places.mjs?v=677b35c8";
import { formatDistance, formatDuration } from "./planner-core.mjs?v=cc190644";
import { el, readStored, writeStored } from "./planner-panel-kit.mjs?v=e1cbd55b";
import {
  PASSPORT_KEY,
  candidates,
  catalogue,
  createJournal,
  lastVisit,
  progress,
  readPreferences,
  today,
  within,
} from "./ride-passports.mjs?v=b3cee8ab";

const dayLabel = (value) =>
  new Date(value + "T12:00:00").toLocaleDateString("en-GB", {
    day: "numeric",
    month: "short",
    year: "numeric",
  });
const text = (textContent, className = "field-help") => el("p", { textContent, className });
const action = (textContent, onclick, className = "text-button") =>
  el("button", { type: "button", textContent, onclick, className });
const row = (...items) => el("div", { className: "row-actions" }, ...items);
const toggle = (label, checked, change) =>
  el(
    "label",
    { className: "checkbox-field" },
    el("input", { type: "checkbox", checked, onchange: (e) => change(e.target.checked) }),
    label,
  );
const member = (ids, id, enabled) => [...ids.filter((key) => key !== id), ...(enabled ? [id] : [])];
const dates = (list) =>
  list.end
    ? `${list.end < today() ? "Ended · " : list.start > today() ? "Upcoming · " : ""}${dayLabel(list.start)} – ${dayLabel(list.end)}`
    : "No end date";

function dialog(title) {
  const heading = el("h2", { textContent: title });
  const error = el("p", { role: "alert", className: "passport-error" });
  const body = el("div", { className: "passport-body" });
  const modal = el(
    "dialog",
    { className: "passport-dialog", ariaLabel: title },
    row(
      heading,
      action("Close", () => modal.close()),
    ),
    body,
    error,
  );
  document.body.append(modal);
  modal.onclose = () => modal.remove();
  modal.showModal();
  return { body, error, modal };
}

export function createPassports({ personal, refreshMap, fit, add, estimate, start }) {
  const find = (id) => document.getElementById(id);
  const panel = find("passports"),
    body = find("passport-list"),
    archive = find("brew-2026");
  const suggestion = find("passport-ride"),
    notice = find("passport-message");
  const journal = createJournal();
  let prefs = readStored(PASSPORT_KEY, readPreferences);
  let visits = new Map(),
    ready = false,
    selected = "",
    focus = "",
    dismissed = false;
  let data = catalogue(prefs, personal());
  const findList = (id) => data.lists.find((p) => p.id === id);
  const latest = (place) => lastVisit(visits, place, findList(focus));
  const pins = (general) => findList(focus)?.stops ?? visiblePlaces(general, prefs.archive);

  function save(change) {
    const next = { ...prefs, ...change };
    if (!writeStored(PASSPORT_KEY, next)) {
      archive.checked = prefs.archive;
      window.alert("Your browser could not save these settings. Check your storage and try again.");
      return false;
    }
    prefs = next;
    if (change.joined || change.suggest) dismissed = false;
    refresh();
    return true;
  }
  async function reload() {
    try {
      visits = await journal.index();
      ready = true;
      notice.textContent = "";
      refresh();
    } catch {
      notice.textContent =
        "Your browser could not open the private visit journal. Check local storage permissions.";
    }
  }
  panel.addEventListener("toggle", () => {
    if (!panel.open && focus) {
      focus = "";
      refresh();
    }
  });
  archive.addEventListener("change", () => {
    focus = "";
    save({ archive: archive.checked });
  });

  function history(place, list = findList(focus), key = bikerPlaceKey(place)) {
    const { body, error, modal } = dialog(place?.name ?? "Removed place");
    function show() {
      error.textContent = "";
      body.replaceChildren(
        place?.address && text(place.address),
        list?.end && text(dates(list)),
        place?.archived && text("2026 archive. This venue may have closed."),
        text("Visits, comments and photos stay in this browser."),
        place && action("Log a visit", () => edit(), "button button-primary"),
        ...(visits.get(key) ?? []).map((day) =>
          action(
            `✓ ${dayLabel(day)}${within(list, day) ? "" : " · Outside these dates"}`,
            () => edit(day),
            "outline-button",
          ),
        ),
        place &&
          !place.archived &&
          toggle("Skip in ride suggestions", prefs.skipped.includes(key), (value) =>
            save({ skipped: member(prefs.skipped, key, value) }),
          ),
      );
    }
    async function edit(original) {
      let entry;
      try {
        if (original) {
          entry = await journal.entry(key, original);
          if (!entry) throw new Error("Visit no longer exists.");
        }
      } catch {
        error.textContent = "This visit could not be opened.";
        return;
      }
      if (!modal.open) return;
      const day = el("input", {
        type: "date",
        required: true,
        max: today(),
        value: original ?? today(),
      });
      const note = el("textarea", { maxLength: 600, rows: 3, value: entry?.note ?? "" });
      const file = el("input", { type: "file", accept: "image/jpeg,image/png,image/webp" });
      const image = el("img", { alt: "Visit photo" });
      let photo = entry?.photo,
        url;
      const dispose = () => {
        if (url) URL.revokeObjectURL(url);
      };
      modal.addEventListener("close", dispose, { once: true });
      const remove = action("Remove photo", () => {
        file.value = "";
        preview(null);
      });
      function preview(blob) {
        dispose();
        photo = blob;
        image.hidden = remove.hidden = !photo;
        if (photo) image.src = url = URL.createObjectURL(photo);
      }
      file.onchange = () => {
        const next = file.files[0];
        if (!next) return;
        if (
          next.size > 4 * 1024 * 1024 ||
          !["image/jpeg", "image/png", "image/webp"].includes(next.type)
        ) {
          file.value = "";
          error.textContent = "Choose a JPEG, PNG or WebP photo up to 4 MB.";
          return;
        }
        error.textContent = "";
        preview(next);
      };
      preview(photo);
      const warning = text("");
      day.onchange = () => {
        warning.textContent = within(list, day.value)
          ? ""
          : "This visit falls outside the passport dates.";
      };
      day.onchange();
      let writing = false;
      async function commit(deleting) {
        if (writing) return;
        if (
          deleting &&
          !window.confirm("Delete this visit and its comment and photo from all passports?")
        )
          return;
        if (!deleting && !day.reportValidity()) return;
        writing = true;
        try {
          if (deleting) await journal.remove(key, original);
          else await journal.save(key, day.value, { note: note.value.trim(), photo }, original);
          await reload();
          dispose();
          if (!place && !visits.has(key)) modal.close();
          else show();
        } catch (err) {
          error.textContent =
            err?.name === "ConstraintError"
              ? "This date already has a visit. Edit that visit instead."
              : "Could not save this change. Check the date and available storage.";
        } finally {
          writing = false;
        }
      }
      body.replaceChildren(
        el("label", {}, "Visit date", day),
        warning,
        el("label", {}, "Private comment", note),
        el("label", {}, "Photo (up to 4 MB)", file),
        image,
        remove,
        action("Save visit", () => commit(false), "button button-primary"),
        row(
          action("Back", () => {
            dispose();
            show();
          }),
          original && action("Delete visit", () => commit(true)),
        ),
      );
    }
    show();
  }

  function editList(old) {
    const { body, error, modal } = dialog(old ? "Edit passport" : "New passport");
    const name = el("input", { maxLength: 60, value: old?.name ?? "", required: true });
    const from = el("input", { type: "date", value: old?.start ?? "" });
    const until = el("input", { type: "date", value: old?.end ?? "" });
    const chosen = new Set(old?.keys ?? []);
    const filter = el("input", {
      type: "search",
      placeholder: "Find a stop",
      ariaLabel: "Find a stop",
    });
    const options = el("div", { className: "passport-stops" });
    const submit = action(
      "Save passport",
      () => {
        if (!from.reportValidity() || !until.reportValidity()) return;
        const keys = [...chosen].filter((key) => data.available.has(key));
        if (!name.value.trim() || !keys.length) {
          error.textContent = "Name your passport and choose at least one place.";
          return;
        }
        if (!!from.value !== !!until.value || until.value < from.value) {
          error.textContent = "Choose both dates in order, or leave both empty.";
          return;
        }
        const id = old?.id ?? `local:${crypto.randomUUID()}`;
        const next = { id, name: name.value.trim(), start: from.value, end: until.value, keys };
        const join = (!old || prefs.joined.includes(id)) && (!next.end || next.end >= today());
        if (
          save({
            lists: [next, ...prefs.lists.filter((l) => l.id !== id)],
            joined: member(prefs.joined, id, join),
          })
        ) {
          modal.close();
          open(id);
        }
      },
      "button button-primary",
    );
    function renderOptions() {
      options.replaceChildren(
        ...Array.from(data.available)
          .filter(([, p]) =>
            `${p.name} ${p.address}`.toLowerCase().includes(filter.value.toLowerCase().trim()),
          )
          .map(([key, p]) =>
            toggle(p.name, chosen.has(key), (value) =>
              value ? chosen.add(key) : chosen.delete(key),
            ),
          ),
      );
    }
    filter.oninput = renderOptions;
    renderOptions();
    body.append(
      el("label", {}, "Passport name", name),
      text("Leave both dates blank for an open challenge."),
      row(el("label", {}, "Starts", from), el("label", {}, "Ends", until)),
      filter,
      options,
      submit,
    );
  }

  let onlyRemaining = false,
    query = "";
  function open(id) {
    onlyRemaining = false;
    query = "";
    selected = id;
    focus = "";
    refresh();
    panel.scrollIntoView({ block: "nearest" });
  }
  function overview() {
    const cards = [...data.lists].sort(
      (a, b) => Number(prefs.joined.includes(b.id)) - Number(prefs.joined.includes(a.id)),
    );
    const known = new Set(
      [...visiblePlaces(true, true), ...data.available.values()].map(bikerPlaceKey),
    );
    body.replaceChildren(
      action("New passport", () => editList(), "outline-button"),
      text("Join on this browser. Check opening hours before riding to a café."),
      ...cards.map((list) => {
        const { count, total, label } = progress(visits, list);
        const button = action("", () => open(list.id), "passport-card");
        button.append(
          row(el("strong", { textContent: list.name }), el("strong", { textContent: label })),
          el("small", {
            textContent: (prefs.joined.includes(list.id) ? "Joined · " : "") + dates(list),
          }),
          el("progress", { value: count, max: total || 1, ariaLabel: list.name }),
        );
        return button;
      }),
      el("a", {
        href: "https://makeyourmark.co.uk/passport/",
        target: "_blank",
        rel: "noreferrer",
        textContent: "Bike + Brew 2027 · Check with Make Your Mark",
      }),
      text(
        "Dates and stops to be confirmed. Joining a passport here does not register you with an organiser.",
      ),
      ...[...visits.keys()]
        .filter((k) => !known.has(k))
        .map((k) =>
          action(`Removed place · ${dayLabel(visits.get(k)[0])}`, () => history(null, null, k)),
        ),
    );
  }
  function details(list) {
    const joined = prefs.joined.includes(list.id);
    const ended = list.archive || (list.end && list.end < today());
    const stops = el("div", { className: "passport-stops" });
    const search = el("input", {
      type: "search",
      placeholder: "Find a stop",
      ariaLabel: "Find a stop",
      value: query,
    });
    function draw() {
      query = search.value;
      const matches = list.stops.filter(
        (p) =>
          (!onlyRemaining || !lastVisit(visits, p, list)) &&
          `${p.name} ${p.address}`.toLowerCase().includes(search.value.toLowerCase().trim()),
      );
      stops.replaceChildren(
        ...matches.map((p) => {
          const stamp = lastVisit(visits, p, list);
          return el(
            "div",
            { className: "passport-stop" },
            action(`${stamp ? "✓ " : ""}${p.name}`, () => history(p, list), "passport-name"),
            text(stamp ? `Visited ${dayLabel(stamp)}` : p.address),
            row(
              action(stamp ? "Visits and photos" : "Log a visit", () => history(p, list)),
              !list.archive && action("Add to route", () => add(p)),
            ),
          );
        }),
      );
      if (!matches.length)
        stops.append(
          text(
            list.id === "saved" && !list.stops.length
              ? "Save a stop under Your places to see it here."
              : onlyRemaining && !search.value
                ? "No stops left."
                : "No matching stops.",
          ),
        );
    }
    search.oninput = draw;
    draw();
    body.replaceChildren(
      action("‹ All passports", () => open("")),
      row(el("strong", { textContent: list.name }), progress(visits, list).label),
      text(dates(list)),
      list.archive && text("Some of these venues have closed. Archived stops won’t be suggested."),
      row(
        (joined || (!ended && list.stops.length > 0)) &&
          action(joined ? "Leave passport" : "Join passport", () =>
            save({ joined: member(prefs.joined, list.id, !joined) }),
          ),
        list.stops.length > 0 &&
          action(focus ? "Close passport map" : "Show on map", () => {
            focus = focus ? "" : list.id;
            refresh();
            if (focus) fit(list.stops);
          }),
        list.custom && action("Edit", () => editList(list)),
        list.custom &&
          action("Delete", () => {
            if (
              window.confirm("Delete this passport? Visits and photos will stay in the journal.") &&
              save({
                lists: prefs.lists.filter((p) => p.id !== list.id),
                joined: member(prefs.joined, list.id, false),
              })
            )
              open("");
          }),
      ),
      focus && text("Green pins are visited. Select a pin for dates and photos."),
      search,
      toggle("Only unvisited", onlyRemaining, (value) => {
        onlyRemaining = value;
        draw();
      }),
      stops,
    );
  }

  let running,
    lastKey = "",
    offset = 0;
  function suggest() {
    const origin = start();
    const choices =
      ready && !dismissed
        ? candidates({ start: origin, lists: data.lists, visits, preferences: prefs })
        : [];
    suggestion.hidden = !choices.length;
    if (!choices.length) {
      running?.abort();
      lastKey = "";
      offset = 0;
      suggestion.replaceChildren();
      return;
    }
    const { place, list } = choices[offset % choices.length];
    const key = JSON.stringify([
      origin.longitude,
      origin.latitude,
      list.id,
      bikerPlaceKey(place),
      place.longitude,
      place.latitude,
      choices.length,
    ]);
    if (key === lastKey) return;
    lastKey = key;
    running?.abort();
    running = new AbortController();
    const { signal } = running;
    const status = text("Checking ride time…");
    suggestion.replaceChildren(
      el("strong", { textContent: `${list.name} · ${place.name}` }),
      status,
      row(
        action("Add to route", () => {
          dismissed = true;
          add(place);
          suggest();
        }),
        choices.length > 1 &&
          action("Another stop", () => {
            offset++;
            suggest();
          }),
        action("Dismiss", () => {
          dismissed = true;
          suggest();
        }),
      ),
    );
    estimate(origin, place, signal)
      .then(({ distance, duration }) => {
        if (!signal.aborted)
          status.textContent = `${formatDistance(distance)} · ${formatDuration(duration)} one way`;
      })
      .catch(() => {
        if (!signal.aborted) status.textContent = "Road estimate unavailable.";
      });
  }

  function refresh() {
    data = catalogue(prefs, personal());
    archive.checked = prefs.archive;
    find("passport-suggest").checked = prefs.suggest;
    find("passport-count").textContent = prefs.joined.length ? `${prefs.joined.length} joined` : "";
    if (findList(selected)) details(findList(selected));
    else overview();
    refreshMap();
    suggest();
  }
  find("passport-suggest").onchange = (e) => {
    if (!save({ suggest: e.target.checked })) e.target.checked = prefs.suggest;
  };
  queueMicrotask(() => {
    refresh();
    void reload();
  });
  return {
    refresh,
    suggest,
    pins,
    latest,
    history,
    get focused() {
      return !!focus;
    },
    async clear() {
      localStorage.removeItem(PASSPORT_KEY);
      await journal.clear();
    },
  };
}
