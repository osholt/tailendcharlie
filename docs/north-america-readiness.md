# North America ride readiness

Checked 28 December 2026 against the federal and state sources cited
below. Companion to
[country-rollout-matrix.md](country-rollout-matrix.md). This is a
readiness note for riders and for the app, not legal advice. Roadside
signs and the officers on the road remain authoritative.

The mobile app recognises the United States, Canada and Mexico from the
same offline country-boundary layer used for France and Spain, rather
than from the phone's locale. A UK phone therefore changes road
behaviour when the ride crosses into North America:

- in the United States, journey distances switch automatically to miles
  and mapped posted limits are shown in mph on a MUTCD rectangular
  sign, unless the rider has explicitly chosen a unit;
- in Canada and Mexico, distances stay in kilometres and mapped limits
  are shown in km/h; Canadian limits use the MUTCD-style rectangular
  sign;
- roundabout guidance and symbols use right-hand traffic;
- route planning, destination search, GPX import/sharing and
  route-corridor map downloads continue to use their existing global
  providers; and
- camera and police alerts stay off until each state or province has
  been reviewed. Ordinary hazards such as debris, roadworks and
  collisions remain available.

Ride Lab's United States demo is the Boulder–Nederland route up Boulder
Canyon on CO 119. It is the quickest way to check miles, mph, MUTCD
rectangular signs and right-hand traffic before travelling.

Alaska, Hawaii, Puerto Rico and the other US territories resolve as
their own ISO codes in the offline layer. Puerto Rico uses MUTCD
rectangular signs and mph. This note covers the fifty states, Canada
and Mexico.

## United States (`US`)

Right-hand traffic. Miles and mph.

### MUTCD R2-1 signs

US speed-limit signs are rectangular, white, with a black border and
the legend SPEED LIMIT above the number. That is MUTCD sign R2-1, not a
Vienna circle
([MUTCD 11th edition, §2B.21](https://mutcd.fhwa.dot.gov/pdfs/11th_Editionr1/part2r1.pdf)).
The displayed limit is the limit established by law, ordinance,
regulation, or by the authorised agency after an engineering study, and
is posted in multiples of 5 mph. The app now renders that rectangular
sign in the United States. A UK-configured phone that still draws a
Vienna circle on a US ride is showing the wrong sign.

Canada uses the same rectangular family, with MAXIMUM or speed-limit
legends in km/h. Mexico uses a mixed local style; the app currently
draws Vienna circles there.

### Why there is no national default speed limit

The National Maximum Speed Limit compliance programme was repealed by
the National Highway System Designation Act of 1995. The repeal took
effect on 8 December 1995 for most states
([FHWA NHS Q&A](https://www.fhwa.dot.gov/legsregs/nhsqa.html);
[23 U.S.C. § 154, repealed](https://www.govinfo.gov/content/pkg/USCODE-1997-title23/html/USCODE-1997-title23-chap1-sec154.htm)).
States set their own maxima. MUTCD §2B.21 records the two ways a limit
is established: a statutory maximum for a class of road, or a speed
zone based on an engineering study.

There is therefore no federal motorcycle speed table the app can apply
to an untagged US road. A rural interstate may be 55, 65, 70, 75, 80 or
85 mph depending on the state and the posted zone. A city street may be
25 or 30 mph by ordinance even when no sign is visible at that point.
The product rule is the same as France and Spain: the app displays only
an explicit mapped limit. A missing limit reads as unknown. Routing
speed, a nearby road's limit, or a guessed state default is not a
substitute.

### Lane splitting and lane filtering

Lane splitting and lane filtering are state law. The app must not
encourage a manoeuvre that is illegal in the current state. A missing
state entry gives no permission to filter.

**California** defines lane splitting as driving a two-wheeled
motorcycle between rows of stopped or moving vehicles in the same lane,
including on divided and undivided streets, roads or highways
([Vehicle Code § 21658.1](https://leginfo.legislature.ca.gov/faces/codes_displaySection.xhtml?lawCode=VEH&sectionNum=21658.1)).
The CHP may publish educational guidelines. California is the
well-known splitting state; the statute defines the manoeuvre and
authorises guidance rather than writing a numeric speed cap into that
section.

**Utah** allows lane filtering only in stopped traffic, and has banned
lane splitting since 1 January 2026. Filtering means overtaking a
vehicle that is stopped in the same lane, on a road with two or more
lanes in the same direction (or a multi-lane off-ramp), posted at
45 mph or less, at 15 mph or less, when the movement can be made
safely. Filtering is not allowed on freeway on-ramps. Splitting —
riding between clearly marked lanes while traffic is in motion — is an
infraction, with endorsement suspension and possible impound
([Utah Code § 41-6a-704.1](https://le.utah.gov/xcode/Title41/Chapter6a/41-6a-S704.1.html);
[H.B. 190 enrolled](https://le.utah.gov/Session/2025/bills/enrolled/HB0190.pdf);
[Legislature sunset review, May 2026](https://le.utah.gov/interim/2026/pdf/00002356.pdf)).
The filtering permission itself has a sunset of 1 July 2027.

**Colorado** allows a two-wheeled motorcycle to pass stopped traffic on
the left at 15 mph or less when the lane is wide enough, and requires
the rider to rejoin when traffic moves. Passing on the right shoulder
or across the centre line is forbidden. Lane splitting remains illegal.
The filtering permission repeals on 1 September 2027 unless extended
([SB24-079](https://leg.colorado.gov/laws/session-laws/SB24-079/40/download);
[CDOT](https://www.codot.gov/safety/motorcycle/lanefiltering)).

**Montana** allows a two-wheeled motorcycle to filter past a vehicle
that is stopped or travelling at no more than 10 mph, at no more than
20 mph, on a road with lanes wide enough to pass safely
([MCA § 61-8-392](https://law.justia.com/codes/montana/title-61/chapter-8/part-3/section-61-8-392/)).

**Arizona** allows a two-wheeled motorcycle to pass a stopped vehicle
in the same lane, or to ride between lanes, when the street has at
least two adjacent lanes in the same direction, the speed limit is
45 mph or less, and the motorcycle travels at 15 mph or less
([A.R.S. § 28-903](https://www.azleg.gov/ars/28/00903.htm)).
From 12 September 2026, a violation of those filtering limits may be
charged as reckless driving
([HB 2941](https://www.azleg.gov/legtext/57leg/2R/laws/0261.htm)).
Splitting moving traffic remains illegal.

**Minnesota** allows a motorcycle to overtake and pass in the same
lane at no more than 25 mph and no more than 15 mph faster than the
surrounding traffic. The permission does not apply on the approach,
drive-through or exit of a roundabout, in a school zone, in a
single-lane work zone, or on a queued freeway or expressway on-ramp
([Minn. Stat. § 169.974 subd. 5](https://www.revisor.mn.gov/statutes/2025/cite/169.974)).

Most other states prohibit both splitting and filtering. The Boulder–
Nederland Ride Lab route is in Colorado: filtering is a stopped-traffic
permission there, and splitting is not.

### HOV lanes

Federal law requires a public authority operating an HOV facility to
allow motorcycles and bicycles to use it, unless the authority
certifies to the Secretary that such use would create a safety hazard
and the Secretary accepts the certification after Federal Register
notice and comment
([23 U.S.C. § 166(b)(2)](https://uscode.house.gov/view.xhtml?req=granuleid:USC-prelim-title23-section166&num=0&edition=prelim)).
MUTCD plaque R3-11hP marks MOTORCYCLES ALLOWED. A mapped HOV lane
without that plaque, or with a posted motorcycle prohibition, is
governed by the sign and the local certification, not by a national
assumption.

### Right turn on red

Right turn on red after a stop is widely allowed unless a sign
prohibits it. It is not universal. New York Vehicle and Traffic Law
§ 1111(d)(2) permits the turn except in a city of one million or more,
unless a sign prohibits it. New York City is that city: the turn is
prohibited throughout the five boroughs unless a sign expressly permits
it
([VTL § 1111](https://www.nysenate.gov/legislation/laws/VAT/1111);
[NY DMV](https://dmv.ny.gov/new-york-state-drivers-manual-and-practice-tests/chapter-4-traffic-control)).
A New York City route must not prompt a right turn on red.

### Tolls

US tolls are regional: E-ZPass in the Northeast and Midwest, plus
FasTrak, SunPass, TxTag, Peach Pass and other local systems.
Motorcycles are often a separate class and may pay a lower rate.
Cash lanes are disappearing; many plazas are cashless or
licence-plate billed. A UK or Canadian rider needs the correct
transponder or a plate account before using a cashless facility.
The app does not currently know toll-plaza polygons or motorcycle
toll classes.

### Traffic circles and roundabouts

Older traffic circles and modern roundabouts coexist. Guidance must
follow the mapped control. A US circle may give priority to entering
traffic; a modern roundabout gives priority to circulating traffic.
The app must not apply a national stereotype.

### Helmet laws

Helmet rules are state law. As of December 2026 the IIHS table records
17 states and the District of Columbia with all-rider laws; 30 states
with laws covering some riders, usually younger riders; and no helmet
law in Illinois, Iowa and New Hampshire
([IIHS helmet laws](https://www.iihs.org/research-areas/motorcycles/motorcycle-helmet-laws-table)).
Colorado, the Ride Lab state, requires helmets for riders and
passengers aged 17 and younger. California requires helmets for all
riders. A touring group that crosses state lines must meet the
strictest rule on the route. The app does not currently vary helmet
advice by state.

### Fuel

US pumps show prices per US gallon. The app formats a USD price as
`$/gal` after converting from the per-litre relay value
(`apps/mobile/lib/services/fuel_prices.dart`). Ordinary US petrol is
E10; pumps show AKI octane, and ethanol content is a separate check.
There is no single statutory national live-price API comparable to UK
Fuel Finder. EIA and state feeds exist; live US prices stay off until
an official, attributable source is chosen and enabled.

### Ride Lab

The Boulder–Nederland route is 26.9 km of Colorado canyon on CO 119,
right-hand traffic, miles and MUTCD mph signs. A UK-configured phone
must switch units and sign style without a locale change.

## Canada (`CA`)

Right-hand traffic. Kilometres and km/h. MUTCD-style rectangular signs.
A UK-configured phone switches speed units to km/h and sign style to
the rectangle when the ride enters Canada.

Provinces and territories set most riding rules. There is no single
national motorcycle speed table. Quebec is the worked example:
autoroutes 100 km/h with a 60 km/h minimum; paved public highways
90 km/h; built-up areas 50 km/h, unless signed otherwise
([Highway Safety Code s. 328](https://www.legisquebec.gouv.qc.ca/en/document/cs/C-24.2)).
Other provinces publish their own maxima. The app displays only an
explicit mapped limit.

**Helmets.** Every province requires a helmet; accepted standards vary
by province. Transport Canada does not set a wearing rule. Ontario and
British Columbia official pages require an approved helmet for rider
and passenger
([Ontario MTO handbook](https://www.ontario.ca/document/official-ministry-transportation-mto-motorcycle-handbook/getting-ready-drive);
[British Columbia](https://www2.gov.bc.ca/gov/content/transportation/driving-and-cycling/road-safety-rules-and-consequences/motorcycle-safety)).
A DOT, ECE 22 or Snell helmet is commonly accepted; British Columbia
does not treat CSA or BSI as a substitute for its designated list.
Check the province on the route.

**Island of Montréal right-turn-on-red ban.** Right turn on red is
allowed in Quebec except on the island of Montréal and where a sign
prohibits it
([Québec](https://www.quebec.ca/en/transports/traffic-road-safety/traffic-rules-tips-for-all-vehicles/traffic-rules-intersections/turning-right-red-light)).
A Montréal route must not prompt a right turn on red.

**Seasonal mountain passes.** The Icefields Parkway is a scenic
parkway, not a winter through-route. Snow tires or chains are
mandatory from 1 November to 31 March, snow clearing runs 07:00–15:30,
and the parkway can close for weather or avalanche risk
([Parks Canada: Icefields Parkway winter](https://parks.canada.ca/pn-np/ab/jasper/activ/experience/hiver-winter/pcghiver-ipwinter/pcg-securite-safety-ip)).
Rogers Pass on the Trans-Canada Highway closes for avalanche control,
sometimes for hours
([Parks Canada: Rogers Pass](https://parks.canada.ca/pn-np/bc/glacier/visit/hiver-winter/conduite-driving)).
Check 511 Alberta or DriveBC on the day. The app does not ingest those
feeds.

Fuel is sold per litre. The app formats a CAD price as `CA$` with three
decimal places per litre. Ordinary Canadian petrol is E10.

Camera-alert law is provincial. Until each province and territory is
reviewed, camera alerts stay `prohibited`.

## Mexico (`MX`)

Right-hand traffic. Kilometres and km/h.

Federal highway speeds are signed maxima of up to 110 km/h for vehicles
other than buses and trucks. Where a federal stretch has no speed
sign, the default for a motorcycle (any vehicle other than a car, bus
or truck in the statutory table — and cars share the same unsigned
figures) is **100 km/h by day and 90 km/h by night** on a *carretera*,
and 50 km/h on an urban highway
([Reglamento de Tránsito, art. 134](https://mexico.justia.com/recursos/transito/reglamento-de-transito-en-carreteras-y-puentes-de-jurisdiccion-federal/titulo-cuarto/capitulo-ii/seccion-sexta/)).
State and city rules add further limits. The app displays only an
explicit mapped limit; the unsigned night figure is a rider rule, not
a number to paint onto an untagged road.

***Cuota* and *libre*.** A *cuota* road is a toll highway. A *libre*
road is the parallel free federal highway. The Ley de Caminos requires
a free alternative where one exists. Toll plazas (*casetas*) charge by
vehicle class. Motorcycles are class M and pay half the car tariff
under the Ley de Caminos. CAPUFE publishes the current FONADIN tariff
table
([Tarifas vigentes 2026](https://iave.capufe.gob.mx/assets/Doc/Tarifas-vigentes-2026.pdf)).
A *cuota* itinerary and a *libre* itinerary are different rides: the
free road usually passes through towns. Cash and tags (IAVE, PASE and
others) both exist; a motorcycle tag must be registered as a
motorcycle.

***Topes*.** Speed bumps on federal highways must be crossed at no
more than 5 km/h
([Reglamento art. 14](https://www.sct.gob.mx/JURE/doc/regl-transito-carrets-puentes-federales.pdf)).
Many *topes* are unmarked. A night ride on a *libre* road needs a
lower pace than the daytime figure.

**Night riding.** Unsigned federal *carreteras* drop from 100 km/h by
day to 90 km/h by night. Livestock, unlit vehicles, *topes* and
washed-out shoulders are the practical hazards. Prefer *cuota* roads
after dark where the itinerary allows.

Camera-alert law was not confirmed on this pass. Camera alerts stay
`prohibited`.

Fuel is sold per litre in Mexican pesos. The app currently formats an
unlisted currency as `MXN` with two decimal places per litre.

## Before leaving

1. Plan or import the complete route while online, including any
   ferry or border crossing between the United States, Canada and
   Mexico.
2. Open the route actions and choose **Download map for offline use**
   for each ride. Route and group state are already offline-first, but
   destination search and creation of a new road-snapped route need
   connectivity.
3. Start a short test ride with the actual group phones. Confirm
   miles and MUTCD signs in the United States, kilometres and
   rectangular signs in Canada, right-hand roundabouts, group joining
   and Nearby/internet relay behaviour before travel day. Ride Lab’s
   Boulder–Nederland route is the indoor check for the United States.
4. Read the helmet rule for every state or province on the route.
   Carry a helmet that meets the strictest jurisdiction you will
   enter.
5. Do not split or filter unless the current state’s statute allows
   that exact manoeuvre. California splitting is not Utah filtering.
   Utah splitting has been illegal since 1 January 2026.
6. Check HOV plaques. Motorcycles may use a federal HOV lane unless a
   certified safety exception or a posted prohibition says otherwise.
7. Arrange toll payment before a cashless plaza. In Mexico, choose
   *cuota* or *libre* deliberately, and register a motorcycle tag as
   a motorcycle.
8. In New York City and on the island of Montréal, do not turn right
   on red unless a sign permits it.
9. Treat roadside signs as authoritative. Do not assume a national US
   freeway figure, a Canadian provincial generic, or a Mexican
   daytime 100 km/h after dark.
10. For a Rockies or British Columbia itinerary, check seasonal
    closures, avalanche control and winter-tyre rules on the day.
11. Disable any radar detector. Do not rely on camera or
    police-checkpoint alerts in the United States, Canada or Mexico
    until the relevant state or province has been reviewed.

## Known boundary

The configured live-traffic incident integration remains UK-only. In
North America the app continues to provide the planned route, offline
maps, turn guidance, group coordination and rider-reported
non-enforcement hazards, but it does not claim a US, Canadian or
Mexican live-traffic feed.

The live enforcement gate currently treats the United States as
`allowed` even though the country profile records `prohibited` pending
state-by-state review. Canada and Mexico likewise need that gate wired
to the conservative policy. Until that wiring ships, a rider must
treat camera alerts as unavailable in all three countries.

US state speed overlays, HOV plaque routing, cashless-toll classes,
ZTL-style city rules, Montréal and New York City turn prompts, Mexican
*tope* mapping, and live fuel prices are documented here as sources,
not as shipped features.

The offline road-country layer is generated by
`tools/discovery/generate_road_jurisdictions.py` from Natural Earth
5.1.2. It is used only for national road conventions; route geometry
and roadside signs stay authoritative. Alaska and Hawaii are United
States (`US`); a ride that starts in Anchorage or Honolulu must
resolve as `US`, with miles and mph.
