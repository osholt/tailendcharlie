# Spain ride readiness

Checked 28 December 2026 against the consolidated
[Reglamento General de Circulación](https://www.boe.es/buscar/act.php?id=BOE-A-2003-23514)
(RD 1428/2003, version in force 26 June 2026, including RD 518/2026 from
1 October 2026), the
[Ley sobre Tráfico](https://www.boe.es/buscar/act.php?id=BOE-A-2015-11722)
(RDL 6/2015), and the DGT, MITECO and MITMA pages cited below. This is a
readiness note for riders and for the app, not legal advice. Roadside signs
and the officers on the road remain authoritative.

The mobile app recognises Spain from the same offline country-boundary layer
used for France, rather than from the phone's locale. A UK phone therefore
changes road behaviour when the ride crosses into Spain:

- journey distances switch automatically to kilometres unless the rider has
  explicitly chosen a unit;
- mapped posted limits are shown in km/h, while British limits remain in mph;
- roundabout guidance and symbols use right-hand traffic in Spain;
- route planning, destination search, GPX import/sharing and route-corridor map
  downloads continue to use their existing global providers; and
- camera alerts, if enabled, are limited to published fixed and section
  (*tramo*) sites. Live police-checkpoint alerts and radar-detector behaviour
  are not presented. Ordinary hazards such as debris, roadworks and collisions
  remain available.

The last rule is intentional. Article 13.6 of the Ley sobre Tráfico prohibits
carrying radar detectors or jammers, and expressly excludes warning devices
that report the position of traffic-surveillance systems. The DGT publishes
fixed-radar locations as open data. Live disclosure of a mobile control's
exact kilometre is treated differently: the DGT publishes mobile-control
*stretches*, not the current van. See
[DGT: avisar es legal; detectar e inhibir, no](https://revista.dgt.es/es/reportajes/2019/08AGOSTO/0806-Avisar-legal-detectar-no.shtml),
[artículo 13.6](https://www.boe.es/buscar/act.php?id=BOE-A-2015-11722)
and the NAP dataset
[Radares fijos DGT](https://nap.dgt.es/dataset/radares-fijos-dgt)
(DATEX2; state network except Catalonia and the Basque Country). The app
policy that matches this is `fixedCamerasOnly`.

Ride Lab's Spain demo is the Ronda–Grazalema route. It is the quickest way to
check metric units, right-hand *glorietas* (including multi-lane and turbo
layouts) and the mountain-road surface before travelling. Until that route is
bundled, the existing French Argentat–Saint-Privat excerpt remains the
right-hand-traffic rehearsal.

## Offline jurisdiction and territories

The traffic law applies in the whole national territory
([artículo 2](https://www.boe.es/buscar/act.php?id=BOE-A-2015-11722)).
The offline layer must therefore treat these as Spain (`ES`), with right-hand
traffic and kilometres:

- mainland Spain;
- the Balearic Islands (Mallorca, Menorca, Ibiza, Formentera);
- the Canary Islands (Tenerife, Gran Canaria, Lanzarote, Fuerteventura,
  La Palma, La Gomera, El Hierro);
- Ceuta and Melilla.

The generator already keeps the coarse mainland polygon and attaches the
detached parts from Natural Earth 1:10m
([generate_road_jurisdictions.py](../tools/discovery/generate_road_jurisdictions.py)).
A ride that starts in Santa Cruz de Tenerife, Palma or Melilla must resolve
as `ES`, not as open water or as a neighbouring state. Ceuta and Melilla
share land borders with Morocco (`MA`); the Moroccan side is a different
jurisdiction and must not inherit Spanish conventions.

Catalonia and the Basque Country run their own traffic authorities (Servei
Català de Trànsit and the Dirección de Tráfico of the Basque Government).
National speed, helmet and camera-detector rules still apply; local
enforcement and some camera publications do not sit on the DGT NAP feed.

### Border crossings

A Spain ride commonly continues into four neighbours. Each is a separate
ISO code in the offline layer, with its own conventions:

| Crossing | Code | What changes at the border |
| --- | --- | --- |
| Andorra | `AD` | Right-hand traffic and km/h continue. There is no motorway. Statutory maxima are 90 km/h on main roads, 60 km/h on secondary roads and 50 km/h in urban areas, with signed 30 and 20 zones ([Law 12/2021, art. 8](https://bopa.mca.ad/en/llei/12-2021/art-8)). Helmet and gloves are compulsory. Camera-alert legality needs a local check before any Spanish `fixedCamerasOnly` policy is reused. |
| Gibraltar | `GI` | Right-hand traffic and km/h, unlike the rest of the British territories. The national maximum is 50 km/h unless signed otherwise; some residential streets are 30 km/h. Crash helmets are compulsory on motorised two-wheelers. See [Visit Gibraltar: driving](https://www.visitgibraltar.gi/driving-and-park) and the [Gibraltar Highway Code](https://www.gibraltar.gov.gi/uploads/documents/transport/Gibraltar-Highway-Code-2022.pdf). The frontier crossing and the airport runway road are operational constraints, not a change of driving side. |
| Portugal | `PT` | Right-hand traffic and km/h continue. Motorcycle maxima for machines over 50 cm³ without a sidecar: 120 km/h on motorways, 100 km/h on roads reserved for cars and motorcycles, 90 km/h on other roads, 50 km/h in localities, 20 km/h in coexistence zones ([Código da Estrada, art. 27](https://ansr.pt/sites/default/files/2026-07/republicacao-do-codigo-da-estrada.pdf)). Radar detectors are prohibited ([art. 84.º](https://www.segurancarodoviaria.pt/en/highway-code/title-ii-transit-of-vehicles-and-animals/chapter-i-common-provisions/section-x-traffic-on-certain-roads-or-sections/section-xii-special-safety-rules/article-84-prohibition-on-the-use-of-certain-appliances/)). Whether a GPS camera-location warning is lawful in Portugal is not stated in that article and needs a local check before alerts are enabled. |
| France | `FR` | Right-hand traffic and km/h continue. Camera and police alerts stay off, as [france-readiness.md](france-readiness.md) already records. French rain and visibility reductions apply as soon as the ride is in France. |

Low-resolution Natural Earth boundaries choose the convention. Routing
geometry and roadside signs stay authoritative, especially on the La
Jonquera / Le Perthus, Fuentes de Oñoro / Vilar Formoso, La Línea /
Gibraltar and Pas de la Casa crossings.

## Driving side, units and *glorietas*

Spain uses right-hand traffic. Distances and speeds are metric. Roundabouts
(*glorietas*) circulate counter-clockwise: traffic already on the
roundabout has priority, entry is from the right-hand lane when it is free,
and the exit is taken from the outer lane unless a marking says otherwise
([DGT: glorietas](https://www.dgt.es/comunicacion/noticias/glorietas-como-circular-de-forma-segura)).

Spanish multi-lane *glorietas* are easy to get wrong in guidance:

- the outer lane is for leaving, and for circulating when that lane is free;
- inner lanes are for continuing to later exits or for a U-turn, then the
  rider moves out progressively, indicating each lane change;
- leaving from an inner lane is not the general rule; it is allowed only
  when a sign or a painted arrow says so
  ([DGT: six common situations](https://www.dgt.es/comunicacion/noticias/glorietas-como-actuar-en-6-situaciones-habituales/));
- a *turboglorieta* is different again: each lane is channelled to a
  specific exit, the outer lane cannot complete the circle, and a solid
  line forbids changing lane inside
  ([DGT magazine: turboglorietas](https://revista.dgt.es/es/reportajes/2017/12DICIEMBRE/1212turboglorietas.shtml)).

The Ronda–Grazalema demo is the Ride Lab check for these layouts: a
right-hand mountain itinerary with Spanish *glorietas*, metric distances
and km/h limits, ridden by a UK-configured phone that must switch units
and roundabout direction without a locale change.

## Speed limits after the March 2022 reform

Generic motorcycle limits, unless a sign says otherwise
([RGC arts. 47–50](https://www.boe.es/buscar/act.php?id=BOE-A-2003-23514)):

| Road | Motorcycle limit |
| --- | --- |
| Autopista / autovía (`AP-` / `A-`) outside built-up areas | 120 km/h |
| Autopista / autovía inside a built-up area | 80 km/h, unless raised by agreement and signed |
| Conventional road (*carretera convencional*) | 90 km/h |
| Conventional road with physical separation of directions | up to 100 km/h, only if the road authority signs it |
| Urban street with two or more lanes per direction | 50 km/h |
| Urban street with one lane per direction | 30 km/h |
| Single-platform street (carriageway and pavement undivided) | 20 km/h |
| *Travesía* (a road crossing a town) | 50 km/h |
| Unpaved road | 30 km/h |

A motorcycle is a two-wheeler over 50 cm³ or with a design speed over
45 km/h. A 125 cm³ machine is a motorcycle, not a moped, and may use
autopistas and autovías. Ciclomotores are banned from those roads
([art. 38.1](https://www.boe.es/buscar/act.php?id=BOE-A-2003-23514)).
On an autopista or autovía a motor vehicle must not travel below 60 km/h
without a justifying cause ([art. 49.1](https://www.boe.es/buscar/act.php?id=BOE-A-2003-23514)).

**The +20 km/h overtaking allowance for cars and motorcycles on
conventional roads was abolished on 21 March 2022.** Ley 18/2021 repealed
RGC article 51. The consolidated text now reads “Artículo 51. Velocidades
máximas en adelantamientos. (Derogado).” The DGT’s own notice is
[El lunes entra en vigor la nueva Ley de Tráfico](https://www.dgt.es/comunicacion/notas-de-prensa/el-lunes-entra-en-vigor-la-nueva-ley-de-trafico-y-seguridad-vial).
A 90 km/h conventional road is 90 km/h while overtaking.

From 1 October 2026, RD 518/2026 also requires a rider overtaking
pedestrians, cyclists, mopeds, personal-mobility vehicles, animals or
carts outside built-up areas to travel at least 20 km/h *below* the
posted limit for the whole manoeuvre, leave 1.5 m, and change lane
completely where there is more than one lane per direction. That is a
reduction, not a restoration of the old overtaking bonus.

### Why signs stay authoritative, and why an untagged urban road is never guessed as 50 km/h

Article 47 states that the road authority sets specific limits by signing,
and that the generic limit applies only in the absence of that signing.
Article 52 gives posted signs precedence over the generic figures. Urban
generic limits themselves depend on lane count and platform type, which
the app cannot see from a missing `maxspeed` tag. A residential street
with one lane per direction is 30 km/h, not 50. A shared-platform street
is 20 km/h. Municipalities may lower any of these, and may raise a
single-lane street to 50 km/h only with specific signing
([art. 50](https://www.boe.es/buscar/act.php?id=BOE-A-2003-23514)).

The France investigation already recorded the same product rule: the app
displays only an explicit mapped limit and does not infer a universal
urban figure from road class
([france-speed-limit-findings.md](france-speed-limit-findings.md)).
Spain is the same. A missing limit reads as unknown. Routing speed, a
nearby road’s limit, or the 50 km/h two-lane urban generic is not a
substitute.

## Enforcement and radar warnings

Spain is not France. The legal split is:

- **Published fixed and section radars.** Warning of their position is
  lawful. The DGT publishes the sites. Article 13.6 excludes warning
  mechanisms from the detector ban.
- **Radar detectors and jammers.** Carrying a detector is a serious
  offence; installing or carrying a jammer is a very serious offence
  (arts. 13.6, 76 and 77 of the Ley sobre Tráfico).
- **Live police-checkpoint evasion alerts.** The DGT does not publish the
  exact kilometre of a mobile control. Revealing that position is the
  case the 2019 DGT magazine article treated as unlawful, and it is why
  the app must not present live police-activity alerts in Spain.

The product consequence is `fixedCamerasOnly`: published fixed and *tramo*
sites may be shown; rider-reported or live police checkpoints may not.
Catalonia and the Basque Country are outside the DGT NAP extract, so a
DGT-only camera layer is incomplete there and must say so rather than
imply a clear road.

## Motorcycle restrictions, low-emission zones and tolls

### Zonas de Bajas Emisiones

Ley 7/2021, article 14.3, requires municipalities over 50,000 inhabitants,
island territories, and municipalities over 20,000 that exceed air-quality
limits, to establish low-emission zones. RD 1052/2022 sets the minimum
content. Access rules are municipal, use the DGT environmental
classification in the Reglamento General de Vehículos, and apply to
motorcycles. There is no national motorcycle exemption.

The DGT *distintivo ambiental* classes are 0, ECO, C and B; older machines
carry no distintivo. Spanish-registered bikes can be checked on the
[DGT distintivo service](https://sede.dgt.gob.es/es/vehiculos/informacion-de-vehiculos/distintivo-ambiental/).
The distintivo, if held, is displayed on a visible part of the motorcycle.

Foreign-registered bikes are not in the DGT classification. Barcelona’s
metropolitan ZBE requires every foreign vehicle, including motorcycles, to
be entered on the
[AMB metropolitan register](https://zberegistre.ambmobilitat.cat/en/VehiclesEstrangers)
before entering. Category L machines need Euro 2 or higher for a long-term
permit; processing can take 15 working days. Madrid, Valencia, Bilbao,
Seville and the other obligated cities each publish their own perimeter,
hours and registration route. The national overview is
[MITECO: ZBE](https://www.miteco.gob.es/es/calidad-y-evaluacion-ambiental/temas/movilidad/zonas_de_bajas_emisiones_en_espana.html).
The app does not currently know ZBE polygons; the rider checklist below
is the control.

### Autopistas and autovías

`A-` roads are autovías and are generally free. `AP-` roads are
autopistas. Many former toll autopistas have been liberalised and remain
signed `AP-` even though they are now free: AP-1 Burgos–Armiñón
(1 December 2018), AP-4 Sevilla–Cádiz and AP-7 Tarragona–Valencia–Alicante
(1 January 2020), AP-2 Zaragoza–El Vendrell and AP-7 Tarragona–La Jonquera
(1 September 2021)
([MITMA, 1 September 2021](https://www.transportes.gob.es/ministerio/comunicacion/sala-prensa/mie-01092021-0817)).

The Ministry’s current list of state toll autopistas still includes AP-66,
AP-46, AP-51, AP-53, AP-6, AP-61, AP-68, AP-7 Alicante–Cartagena, AP-7
Estepona–Guadiaro, AP-7 Málaga–Estepona, AP-71 and AP-9, plus the Madrid
radials
([peajes actuales](https://www.transportes.gob.es/carreteras/nuestra-red/autopistas-peaje/peajes-dependientes-de-la-age/peajes-actuales)).
Regional toll roads also exist. An `AP-` prefix is therefore not a toll
flag. The app must not treat every `AP-` as charged, or every `A-` as
free, without a current toll source.

### Mountain passes and winter closures

Pyrenean, Cantabrian, Sierra Nevada and Gredos passes close or restrict
traffic in snow. The DGT publishes live closures and chain requirements.
On 28 December 2026 several passes were already closed, including
Bonaigua, Toses, San Glorio and Lunada. For a motorcycle, a closed pass
is closed; a chain requirement on cars is not a safe motorcycle
itinerary. The app does not ingest the DGT snow feed today, so a planned
winter route over a high pass needs a human check of
[DGT traffic](https://www.dgt.es/) before departure.

### Rider equipment

From 1 October 2026, RGC article 118 requires, for motorcycle riders and
passengers:

- a helmet homologated to UNECE R22, fastened, on every road;
- protective gloves on interurban roads;
- closed footwear covering the whole foot, on every road.

A private rider must use a high-visibility vest from the vehicle’s
compulsory equipment when they leave the machine and occupy the
carriageway or hard shoulder of an interurban road. Professional riders
must wear the vest while riding. The connected V-16 beacon has been the
only legal breakdown warning for cars, vans, goods vehicles and buses
since 1 January 2026; it is **not** compulsory on motorcycles, though the
DGT recommends it
([DGT: V-16](https://www.dgt.es/muevete-con-seguridad/tecnologia-e-innovacion-en-carretera/Dispositivos-de-presenalizacion-V16/)).
Motorcycles must use dipped headlights by day on every road
([art. 104](https://www.boe.es/buscar/act.php?id=BOE-A-2003-23514)).

RD 518/2026 also allows motorcycles to use the right-hand hard shoulder
in congestion, at no more than 30 km/h, and only where the stretch is
signed. Lane filtering between moving traffic is not given a general
authorisation in that reform.

## Live fuel and EV charging

### Fuel

The official free source is the MITECO
[Geoportal de Hidrocarburos](https://geoportalgasolineras.es/).
Operators report prices under Orden ITC/2308/2007. The public REST
endpoint
`https://energia.serviciosmin.gob.es/ServiciosRESTCarburantes/PreciosCarburantes/EstacionesTerrestres/`
returns station identity, coordinates, hours and per-grade prices in
euros per litre, with no credentials. Coverage is mainland Spain, the
Balearics, the Canaries, Ceuta and Melilla. The geoportal states that it
refreshes every five minutes; the bulk REST file has also described a
half-hourly price update. Reuse sits under Ley 37/2007. As with France,
phones never call the government API: a relay would fetch, bound and
attribute the feed, and the feature stays off until the operator enables
it.

**Gasolina 95 E5 is the ordinary petrol in Spain, not E10.** MITECO’s
product list distinguishes G95E5, G95E5+, G95E10, G98E5 and G98E10. E10
is lawful and is reported when a station sells it, but it is not the
default grade. A UK rider whose preference is “unleaded (E10)” must not
be shown a Spanish E5 price as if it were E10, and must not be told that
E10 is the universal Spanish petrol. Super 98 in Spain is commonly E5 as
well.

Station locations without prices can follow the existing OpenStreetMap
`amenity=fuel` pattern. Spanish stations are not in the bundled offline
layer today.

### EV charging

MITECO publishes public charging-point reference data
([datos.gob.es: puntos de recarga](https://datos.gob.es/es/catalogo/e05068001-puntos-de-recarga-de-vehiculos-electricos),
CC BY 4.0). The operator map is
[REVE](https://www.mapareve.es/), run for MITECO, with location,
connector, and, where the operator reports it, availability and price.
Public chargers of 43 kW and above must send dynamic data; lower-power
sites appear when the operator opts in. That is a map and a dataset, not
yet a relay integration. Until a bounded, attributed ingest exists, the
rider sees OpenStreetMap charger locations where the bundled layer
covers them, and “tariff and availability not shown” rather than a guess
— the same rule as the UK charger decision
([fuel-and-charging-data-decision.md](fuel-and-charging-data-decision.md)).

## Before leaving

1. Plan or import the complete Spanish route while online, including any
   ferry to the Balearics, the Canaries, Ceuta or Melilla.
2. Open the route actions and choose **Download map for offline use** for
   each ride. Route and group state are already offline-first, but
   destination search and creation of a new road-snapped route need
   connectivity.
3. Start a short test ride with the actual group phones. Confirm
   kilometres, Spanish *glorieta* direction, group joining and
   Nearby/internet relay behaviour before travel day. Ride Lab’s
   Ronda–Grazalema route is the indoor check.
4. Check every city over 50,000 inhabitants on the route for a ZBE.
   Spanish-registered bikes: confirm the DGT distintivo. Foreign-registered
   bikes: register on the city’s own portal in advance — Barcelona’s AMB
   register is the worked example, and it is not optional.
5. Treat roadside signs as authoritative. Do not assume 50 km/h in town,
   90 km/h on a conventional road that is signed lower, or 120 km/h on an
   `A-` or `AP-` that is signed lower. The +20 km/h overtaking allowance
   is gone.
6. If the route uses an `AP-` road, check the current MITMA or regional
   toll list. Do not assume the prefix means a barrier, or that a
   liberalised `AP-` has been renamed.
7. Carry a UNECE R22 helmet, closed footwear, interurban gloves, and a
   high-visibility vest. A V-16 beacon is recommended on a motorcycle and
   compulsory on a support car.
8. Disable any radar-detector or jammer. Do not rely on live police
   checkpoint alerts in Spain.
9. For a winter or high-pass itinerary, check DGT closures for the
   Pyrenees, Picos de Europa, Sierra Nevada and Gredos on the day.

## Known boundary

The configured live-traffic incident integration remains UK-only. In Spain
the app continues to provide the planned route, offline maps, turn
guidance, group coordination and rider-reported non-enforcement hazards,
but it does not claim a Spanish live-traffic feed.

Spanish fuel prices, REVE charger status, ZBE polygons, live snow
closures and a DGT fixed-camera layer are documented here as sources, not
as shipped features. Catalan and Basque camera publications are outside
the DGT NAP extract.

The offline road-country layer is generated by
`tools/discovery/generate_road_jurisdictions.py` from Natural Earth 5.1.2.
It is used only for national road conventions; route geometry and
roadside signs stay authoritative. Detached Spanish territories are
included; Morocco on the far side of Ceuta and Melilla is not Spain.
