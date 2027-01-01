# Tail End Charlie website

This is the static marketing site and browser ride planner for
`tailendcharlie.app`.

The site uses no analytics, web fonts, cookies, or tracking storage.
`planner.html` uses pinned MapLibre GL JS, OpenFreeMap tiles, OSRM road routing,
Valhalla motorcycle routing for motorway, major-road, toll, and ferry
preferences, and user-triggered place searches. The routing and search services
are the ones the relay advertises in `/api/v1/compatibility` `serviceUrls`
(the self-hosted Valhalla and Photon of
[`docs/routing-service.md`](../../docs/routing-service.md)), resolved by
`planner-services.mjs`; with none advertised, or the relay unreachable, the
planner uses the public OSRM, Valhalla and Nominatim instances. The everyday map shows
independently listed cafés and meeting points. Riders can switch on the
historical Bike + Brew 2026 layer separately. Some venues have closed, so
archive-only stops stay out of search, route planning and suggestions.
Riders can drag handles to reshape the route, see it change as they drag,
and undo or redo edits. Direction arrows follow the route,
with larger arrows distinguishing each traversal near a self-crossing. Flowing,
twisty and very-twisty choices use a reproducible bend score and explicit detour
limits, documented in
[`docs/route-twistiness.md`](../../docs/route-twistiness.md). Catalogue matching
stays in the browser. Draft rides and preferences are retained in first-party
browser storage for save-and-return, with an in-planner clear control and no
cookies or tracking. A rider can explicitly create an eight-character app code;
that sends the generated GPX to the configured relay's existing encrypted plan
store for 30 days. The same code imports the route into the mobile app, and its
HTTPS planner link reopens an editable web copy or offers the route to an
installed mobile app through Universal Links/App Links. The email action opens
the rider's own mail client and does not send email from the website. Route
coordinates and other place queries go only to the documented providers.

The two association files are in `.well-known/`. The Apple entry is the
production team/bundle identifier. The Android entry contains both the local
debug certificate and the Play App Signing SHA-256 fingerprint. The upload-key
fingerprint is not a substitute because Play-distributed APKs are signed with
the app-signing key. `/planner.html` opens a shared route, while `/join.html`
opens a private ride invitation whose resolve token remains in the URL fragment.
The latter falls back to a static, no-script install/help page when the app is
not installed.

The planner's bike, fuel, country and own-place sections live in
`planner-bike.mjs` and `planner-fuel.mjs` (plain functions, unit tested) and the
matching `planner-*-panel.mjs` files (the page). Fuel stops follow the app's
planner in `apps/mobile/lib/services/planned_fuel_stops.dart`; change both
together. Stations come from `data/fuel-stations.json`, which covers the UK,
Ireland, the Isle of Man and the Channel Islands. Live prices, charger status
and pass closures come from the relay, and the page says so when they are
missing. Bike details, fuel settings and own places stay in first-party browser
storage until **Clear local data** removes them.

Three default-off motorcycle discovery layers use the bounded Wales
proof-of-concept catalogue in `data/discovery-catalogue.geojson`. The planner
filters it to the current viewport, renders the planned route above the
highlights, and provides attribution, warnings and route-via-here actions.
Rider suggestions are queued in first-party local storage and never auto-send.
Set the `tec-discovery-api` meta value in `planner.html` to the deployed relay
origin to enable explicit suggestion submission and route-code sharing.
`admin-suggestions.html` is the no-index
authenticated moderation client; update its default API origin when deploying
the relay.

Cloudflare Pages is connected directly to this repository and publishes the
site automatically from `main`.

`observer.html` is the no-index, read-only watcher view. A rider can share one
phone's last-known status; a group leader can instead disclose a bounded live
roster, individual position freshness and planned-route outline. Both use a
time-limited link whose high-entropy secret remains in the URL fragment and is
sent only to the relay in an authorization header. The page never accepts a
ride join code or makes the watcher a participant. Released apps share the copy
served by their own relay host, so
production and pre-production credentials cannot cross environments. The
Cloudflare Pages copy uses the `tec-observer-api` meta value only as a
production-site fallback. Observer map requests are same-origin and fall back
to coordinates until the relay's optional map style/assets are installed.
The observer page serves its reviewed MapLibre GL JS 5.24.0 executable and
stylesheet from `assets/maplibre-gl-5.24.0/`; the upstream MIT licence is
vendored alongside them. It does not permit a third-party script origin.

### Homepage images

The four screenshots in `index.html` come from the build 109 mobile source
(`dcfd1a36`) on the iPhone 17 Pro simulator. The captures use a normalised
status bar and 2× resolution. The two group screens show the five-bike
Castle Combe to Tetbury simulation in Ride Lab. The other screens show
a circular ride and a simulated location in central Bristol.

When the phone UI changes, capture the same views again and export them as
WebP. Use new filenames for both the image links and the thumbnails so
browsers pick up the change. Keep ride codes and personal locations out of
the captures. The mountain scene is generated artwork, separate from the
app screenshots.

### Catalogue and site checks

The 2026 event has finished. Keep the authorised roster in
`bike-and-brew-places.mjs` as an archive. A new event needs its own verified
list, start and end dates and organiser link. Rebuild both mobile catalogues
after editing `biker-places.mjs` and the compact pass list after updating
`data/discovery-catalogue.geojson`.

```bash
node scripts/export-mobile-biker-places.mjs
node scripts/export-web-passport-stops.mjs
```

`ride-passports.mjs` matches visits by place ID and local calendar day.
Only one visit per place counts in each eligible list. The browser keeps
list preferences in local storage and the journal, including photos, in
IndexedDB. The app has a separate SQLite journal. Joining a challenge is
local to that installation. The organiser handles external registrations.
Ride suggestions require explicit opt-in and a start. The planner uses
a single OSRM distance and duration lookup per proposed destination.

Refresh the planner copies of the app's station list, country rules and road
jurisdictions after the app's data changes:

```bash
node scripts/export-web-fuel-stations.mjs
node scripts/export-web-country-rules.mjs
```

After editing any page, stylesheet or script, restamp the `?v=` hashes so
browsers load matching files:

```bash
node scripts/stamp-asset-versions.mjs
```

The web export and asset stamping scripts accept `--check` to report stale files without rewriting them.

Run the planner unit tests with:

```bash
node --test
```
