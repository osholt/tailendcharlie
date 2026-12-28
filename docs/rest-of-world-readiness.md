# Oceania, Asia, South America and Africa ride readiness

Checked 28 December 2026 against the national statutes and transport-authority
pages cited in [country-rollout-matrix.md](country-rollout-matrix.md). This is
a readiness note for riders and for the app, not legal advice. Roadside signs
and local officers remain authoritative.

This note covers Wave 5 markets (`AU`, `NZ`, `JP`, `KR`, `TW`, `SG`, `HK`,
`TH`, `VN`, `MY`, `ID`, `IN`, `AE`, `OM`, `ZA`, `MA`, `NA`, `AR`, `CL`, `BR`,
`CO`, `PE`, `UY`, `EC`, `CR`, `PA`) plus the offline fallback rules for the
remaining territories in [road_jurisdictions.geojson](../apps/mobile/assets/road_jurisdictions.geojson).

## Offline jurisdiction and conventions

The bundled Natural Earth 1:110m + 1:10m layer resolves **190 jurisdictions**
offline without using the phone's locale, including detached islands and
microstates such as **Tasmania (`AU`)**, **Okinawa (`JP`)**, **Singapore
(`SG`)**, **Hong Kong (`HK`)**, **Macau (`MO`)**, **Bahrain (`BH`)**,
**Hawaii (`US`)**, **Puerto Rico (`PR`)**, **Azores / Madeira (`PT`)**, and
**Ceuta / Melilla (`ES`)**.

- **Left-hand traffic + km/h**: `AU`, `NZ`, `JP`, `SG`, `HK`, `MO`, `TH`, `MY`,
  `ID`, `IN`, `ZA`, `NA` (and Commonwealth Caribbean/Pacific islands where
  distances or signs may use miles — see `CountryRoadRulesRegistry`).
- **Right-hand traffic + km/h**: `KR`, `TW`, `VN`, `AE`, `OM`, `MA`, `AR`,
  `CL`, `BR`, `CO`, `PE`, `UY`, `EC`, `CR`, `PA`.
- **Sign styles**: Japan (`JP`) uses its domestic circular regulatory speed
  sign (`SpeedSignStyle.japanCircle`); most other Wave 5 markets use
  Vienna-style circular red-border signs (`SpeedSignStyle.viennaCircle`).

## High-impact motorcycle restrictions

Several Wave 5 jurisdictions enforce motorcycle rules that differ sharply from
car routing and European norms:

| Country | Code | Critical motorcycle rule | App behaviour |
| --- | --- | --- | --- |
| **South Korea** | `KR` | **Total motorway ban** (Road Traffic Act Art. 63): two-wheeled motorcycles are prohibited on all expressways and car-only roads regardless of displacement (emergency vehicles only). | `RouteVerifier` flags every `KR` motorway edge as a hard `motorcycleRestricted` concern and automatically attempts to re-plan off expressways. `CountryRoadProfile.motorwaysProhibitedForMotorcycles == true`. |
| **Japan** | `JP` | Motorcycles **≤125 cc** are prohibited on expressways; mopeds (≤50 cc) must perform a **two-stage right turn** at signed or 3+ lane signalised junctions. Left-hand traffic, 100 km/h expressway / 60 km/h general. | `motorwayMinimumCc: 125`, `SpeedSignStyle.japanCircle`, explicit expressway & two-stage right-turn advisories. |
| **Taiwan** | `TW` | Four plate tiers govern road access: green (≤50 cc), white (50–250 cc), yellow (250–550 cc), red (≥550 cc). Freeways are closed to motorcycles except ≥550 cc on designated sections; expressways generally require yellow/red plates. | `motorwayMinimumCc: 550` with explicit plate-tier advisory. |
| **Australia** | `AU` | State-by-state road rules: learner/provisional speed caps, state-specific lane filtering rules (typically ≤30 km/h in stationary/slow traffic for full licences only), and wildlife/outback fuel range gaps. | No invented national default limit (posted signs only); state advisory surfaced. |
| **New Zealand** | `NZ` | Left-hand traffic, 100 km/h open road / 50 km/h urban; gravel secondary roads and rapid alpine weather changes in the South Island. | Statutory defaults 100 / 50 km/h; posted signs authoritative. |
| **South Africa** | `ZA` | Left-hand traffic, 120 km/h freeway / 100 km/h rural / 60 km/h urban; motorcycles ≤50 cc and certain electric classes prohibited on freeways. | `motorwayMinimumCc: 50`. |
| **Morocco** | `MA` | Right-hand traffic, 120 km/h autoroute (tolled) / 100 km/h rural / 60 km/h urban; land borders with Spanish exclaves **Ceuta** and **Melilla** (`ES`) resolve separately in the offline boundary layer. | Distinct `MA` vs `ES` polygons around Ceuta & Melilla. |
| **India / SE Asia** | `IN`, `TH`, `VN`, `MY`, `ID` | Many expressways ban motorcycles or restrict them to dedicated lanes (e.g. Malaysian motorcycle lanes alongside federal highways, Indian expressway exclusions, Vietnamese urban/motorway bans). | Conservative advisories; check roadside entry plates before joining expressways. |
| **South America** | `AR`, `CL`, `BR`, `CO`, `PE`, `UY`, `EC` | Right-hand traffic, metric units; high Andean passes close seasonally (e.g. Paso Internacional Los Libertadores between Chile and Argentina); urban restriction schemes such as *pico y placa* in Colombia. | Metric RHT conventions, local currency formatting, seasonal-pass reminders. |

## Enforcement and camera alerts

Outside the primary-statute-verified jurisdictions (`GB`, `AT` allowed; `ES`,
`IT` fixed-cameras-only), **every unverified Wave 5 country defaults to
`EnforcementAlertPolicy.prohibited`** in `CountryRoadRulesRegistry` until its
national statute is reviewed and closed. Ordinary road hazards (debris,
roadworks, collisions) always remain available.

## Remaining countries (116 fallback jurisdictions)

Every other country in `assets/road_jurisdictions.geojson` resolves offline via
`CountryRoadRulesRegistry.fallbackFor(...)`, supplying verified driving side
(left vs right), journey distance unit (`miles` vs `kilometres`), speed unit
(`mph` vs `km/h`), sign style, and conservative fail-safe enforcement defaults
without ever inventing unverified speed limits or enabling unreviewed alerts.

## Before leaving

1. Plan or import the complete route while online and choose **Download map for
   offline use** — cellular coverage drops quickly in the Outback, Andes,
   Patagonia, Atlas Mountains, and rural Japan/NZ.
2. Confirm local licence/IDP requirements, expressway displacement or plate
   rules, and toll payment methods (e.g. ETC in Japan, e-toll in Australia/Chile,
   autoroute cash/card in Morocco).
3. Check winter or monsoon pass closures independently before riding high
   mountain routes.

## Known boundaries

- Live fuel prices and EV charger telemetry are not yet ingested by the relay
  for Wave 5 markets (only UK Fuel Finder, France prix-carburants, Spain MITECO,
  and Italy MIMIT are currently integrated on the relay).
- Bundled offline speed-camera and biker-café catalogues do not yet cover Wave 5
  regions; riders can save unlimited local personal places (in beta) and queue
  public POI additions from the map anywhere in the world.
