# Europe ride readiness — Waves 2 and 3

Checked 28 December 2026 against the statutes, official operator pages and
government guidance cited below. Companion to
[france-readiness.md](france-readiness.md),
[spain-readiness.md](spain-readiness.md) and
[country-rollout-matrix.md](country-rollout-matrix.md). This is a readiness
note for riders and for the app, not legal advice. Roadside signs and the
officers on the road remain authoritative.

The mobile app recognises each country from the same offline country-boundary
layer used for France and Spain, rather than from the phone's locale. A UK
phone therefore changes road behaviour when the ride crosses a border:

- journey distances switch automatically to kilometres unless the rider has
  explicitly chosen a unit;
- mapped posted limits are shown in km/h, while British limits remain in mph;
- Ireland, Malta and Cyprus keep left-hand traffic with metric signs, unlike
  Great Britain;
- roundabout guidance and symbols follow the country's circulation direction;
- route planning, destination search, GPX import/sharing and route-corridor map
  downloads continue to use their existing global providers; and
- camera and police alerts follow that country's own policy. A country whose
  camera statute was not confirmed on this date stays `prohibited`. Ordinary
  hazards such as debris, roadworks and collisions remain available.

The last rule is intentional. A neighbouring country's camera policy does not
travel. France is `prohibited`, Spain is `fixedCamerasOnly`, Germany is
`prohibited`, the United Kingdom is `allowed`.

Ride Lab's Germany demo is the Baden-Baden–Mummelsee route along the Black
Forest B 500. It is the quickest way to check metric units, right-hand
traffic and the German enforcement-alert ban before travelling.

Portugal (`PT`), Andorra (`AD`) and Gibraltar (`GI`) sit on the Spain wave
and are already covered in [spain-readiness.md](spain-readiness.md). This
note covers Wave 2 Western and Central Europe and Wave 3 Northern, Eastern
and Southern Europe.

## How to read a country

Speed figures below are the ordinary motorcycle maxima unless a sign says
otherwise. A posted sign always wins. The app displays only an explicit
mapped limit and does not infer a national generic onto an untagged road
([france-speed-limit-findings.md](france-speed-limit-findings.md)). Camera
policy uses the product labels `Allowed`, `Fixed only` and `Prohibited`.
`Verify` means the figure or the legal classification was not confirmed
against a primary statute on this date.

---

## Wave 2 — Western and Central Europe

`DE`, `CH`, `AT`, `IT`, `BE`, `NL`, `LU`, `IE`, `MC`, `SM`, `LI`, `MT`.

### Germany (`DE`)

Right-hand traffic, kilometres, Vienna signs.

Ordinary motorcycle maxima, unless signed otherwise
([StVO § 3](https://www.gesetze-im-internet.de/stvo_2013/__3.html)):
50 km/h in built-up areas; 100 km/h outside built-up areas for vehicles up
to 3.5 t. The 100 km/h rural cap does not apply on Autobahnen (sign 330.1)
or on other roads with separated directions, or with at least two marked
lanes each way.

**There is no blanket Autobahn speed cap for cars and motorcycles.** The
[Autobahn-Richtgeschwindigkeits-Verordnung](https://www.gesetze-im-internet.de/babrigeschwv_1978/__1.html)
*recommends* that drivers of vehicles up to 3.5 t do not exceed 130 km/h
when conditions are favourable. That recommendation is not a mandatory
limit. The app must never display 130 as if it were a posted Autobahn
maximum. A mapped `maxspeed=none` on a German road may be shown as
unrestricted; a missing tag stays unknown. Fixed and variable limits, and
the 50 km/h rule when visibility is under 50 m, still apply.

A motorcycle with a trailer is limited to 60 km/h on Autobahnen and on
divided Kraftfahrstraßen outside built-up areas
([StVO § 18](https://www.gesetze-im-internet.de/stvo_2013/__18.html)).

**Camera and police alerts are prohibited.**
[StVO § 23(1c)](https://www.gesetze-im-internet.de/stvo_2013/__23.html)
forbids operating or carrying ready-to-use a device intended to display or
disrupt traffic-enforcement measures, and forbids using those functions on
a multi-purpose device such as a phone or navigator. The product policy
that matches this is `prohibited`.

Weekend and holiday *Streckensperrungen* close named motorcycle roads.
There is no nationwide weekend ban. Worked examples from the ADAC touring
pages: the Schauinslandstraße in the southern Black Forest is closed to
motorcycles on Saturdays, Sundays and public holidays from 1 April to
1 November
([ADAC Schwarzwald](https://www.adac.de/reise-freizeit/reisen-mit-motorrad/motorradtouren/schwarzwald/));
the Sudelfeld B 307 and the Kesselberg B 11 have seasonal one-way
motorcycle closures
([ADAC Bayern](https://www.adac.de/reise-freizeit/reisen-mit-motorrad/motorradtouren/bayern/)).
The app does not ingest a live closure feed. A planned weekend route over
a popular pass needs a human check of the current local order.

Ride Lab's Germany demo is Baden-Baden to Mummelsee along the B 500
Schwarzwaldhochstraße (27.3 km). It is the indoor check for right-hand
traffic, kilometres, km/h signs and the German camera-alert ban.

Germany sells both E5 and E10. Ordinary Super is commonly E10. Live prices,
if the operator later enables them, come through licensed Tankerkönig
reuse of the MTS-K data, not from a direct public MTS-K API. That feed is
documented here as a source, not as a shipped feature.

### Switzerland (`CH`)

Right-hand traffic, kilometres, Vienna signs.

General maxima under favourable conditions
([VRV art. 4a](https://www.fedlex.admin.ch/eli/cc/1962/1364_1409_1420/de)):
50 km/h in localities, 80 km/h outside localities, 100 km/h on
*Autostrassen*, 120 km/h on *Autobahnen*. Signed limits win.

**Camera warnings are prohibited.** The FOCBS states that radar warning
devices may not be imported, carried or used
([BAZG: radar warning devices](https://www.bazg.admin.ch/en/radar-detectors-banned-switzerland)).
The consolidated Road Traffic Act in force on 1 July 2026 places the
offence at
[Art. 98a SVG](https://www.fedlex.admin.ch/eli/cc/1959/679_705_685/de):
devices that hinder, disrupt or defeat official traffic control, and
public or paid warnings of official controls, are punishable. Art. 57b in
that consolidation is a heading, not the radar article. Older notes that
cite Art. 57b are citing the earlier numbering. The product policy is
`prohibited`. FEMA's touring note also says a navigator that shows fixed
speed cameras must have that function deactivated in Switzerland
([FEMA: riding abroad](https://www.femamotorcycling.eu/consumer-information/riding-abroad/)).

**Motorway vignette: CHF 40, annual only.** Use of Swiss motorways is
charged by vignette for motor vehicles up to 3.5 t. The sticker and the
e-vignette both cost CHF 40 and are valid from 1 December of the previous
year until 31 January of the following year. **Switzerland has no
short-term vignette.** A trailer attached to a motorcycle is exempt; the
motorcycle itself is not. See the
[FOCBS vignette FAQ](https://www.bazg.admin.ch/en/faq-vignette-and-e-vignette-purchase).

Alpine passes close in winter. A closed pass is closed. The app does not
ingest a Swiss snow feed; a winter itinerary needs a human check of the
current pass status before departure.

### Austria (`AT`)

Right-hand traffic, kilometres, Vienna signs.

Motorcycle maxima
([oesterreich.gv.at](https://www.oesterreich.gv.at/de/themen/mobilitaet/kfz/10/Seite.063300)):
50 km/h in built-up areas, 100 km/h on rural roads and *Autostraßen*,
130 km/h on motorways. Night limits of 110 km/h apply on named stretches
of the A 10, A 12, A 13 and A 14. IG-L signs can impose lower limits.

**Vignette plus Streckenmaut.** Motorcycles need a category A vignette on
vignette-liable motorways and expressways. ASFINAG's 2026 motorcycle
tariffs are €3.80 for one day, €5.10 for ten days, €12.80 for two months
and €42.70 for a year
([ASFINAG vignette](https://www.asfinag.at/maut-vignette/vignette/)).
Five Alpine crossings charge a separate *Streckenmaut* instead of the
vignette on that section: A 9 Pyhrn (Bosruck and Gleinalm tunnels), A 10
Tauern (Tauern and Katschberg tunnels), A 11 Karawanken tunnel, A 13
Brenner and S 16 Arlberg tunnel
([ASFINAG Streckenmaut](https://www.asfinag.at/maut-vignette/streckenmaut/)).
The 2026 Brenner single trip is €12.50. A vignette is still required for
the approach and continuation on other Austrian motorways. The
Großglockner Hochalpenstraße is a private seasonal toll road, open
roughly May to early November, and is not covered by the ASFINAG
vignette.

**Tirol >95 dB(A) stationary-noise ban.** From 15 April to 31 October
each year, motorcycles whose registered stationary noise exceeds 95 dB(A)
are banned on named stretches in the Reutte and Imst districts: B 198
Lechtalstraße, B 199 Tannheimerstraße, L 21, L 72 and L 246
Hahntennjochstraße, and L 266 Bschlaber Straße
([Land Tirol](https://www.tirol.gv.at/verkehr/verkehrs-und-seilbahnrecht/motorrad-fahrverbot/)).
The registered figure is on the registration document. The Fernpass
B 179 is not on that list. Weekend diversion closures also exist on
popular motorcycle roads; check the current local order.

Radar detectors that receive enforcement radio signals need a telecoms
licence and are treated as unlawful without one. Devices that interfere
with enforcement equipment are banned by
[KFG § 98a](https://www.ris.bka.gv.at/NormDokument.wxe?Abfrage=Bundesnormen&Gesetzesnummer=10011384&Paragraf=98a).
GPS location warnings drawn from a stored database are widely treated as
lawful. This pass did not open a StVO article that states that GPS
exception in terms, so the live camera gate should stay `prohibited`
until that reading is closed. Jammers remain prohibited either way.

E-Control's Spritpreisrechner publishes Austrian pump prices; third-party
reuse is restricted. Live Austrian prices stay off until a reuse path is
documented.

### Italy (`IT`)

Right-hand traffic, kilometres, Vienna signs.

Ordinary maxima
([Codice della Strada art. 142](https://www.normattiva.it/atto/caricaDettaglioAtto?atto.articolo.numero=142&atto.codiceRedazionale=092G0306&atto.dataPubblicazioneGazzetta=1992-05-18)):
130 km/h on autostrade, 110 km/h on *extraurbane principali*, 90 km/h on
*extraurbane secondarie* and local extra-urban roads, 50 km/h in built-up
areas (raisable to 70 km/h where signed). In any precipitation the
autostrada maximum falls to 110 km/h and the main extra-urban maximum to
90 km/h. Three-lane autostrade with average-speed equipment may be signed
up to 150 km/h. Ciclomotori are limited to 45 km/h. Motorcycles of at
least 120 cm³, or electric machines of at least 6 kW, may use autostrade
only when ridden by an adult (art. 142 comma 2-bis, as published in the
consolidated text).

**Historic-centre ZTL.** Municipalities delimit *zone a traffico
limitato* under
[art. 7](https://www.normattiva.it/atto/caricaDettaglioAtto?atto.articolo.numero=7&atto.codiceRedazionale=092G0306&atto.dataPubblicazioneGazzetta=1992-05-18).
There is no national motorcycle exemption. Rome generally admits
motorcycles to most ZTLs and then excepts named zones such as ZTL A1
Tridente
([Roma Mobilità FAQ](https://romamobilita.it/faq/)).
Each city publishes its own perimeter, hours and permit route. The app
does not currently know ZTL polygons.

**Autostrada tolls.** Most autostrade are distance-tolled. An autostrada
prefix is not a free-road flag.

**Tutor average-speed cameras.** SICVe-Tutor measures average speed
between gantries. Motorcycles are not immune: the rear plate is read.
Published Tutor sections are enforcement sites, not ordinary hazards.

**Cameras.** [Art. 45 commi 9-bis and 9-ter](https://aci.gov.it/codice-della-strada/art-45/)
prohibit producing, selling or using devices that signal or locate speed
cameras. Italian police guidance has treated a navigator that only
replays previously stored fixed-camera positions as distinct from a
detector that reports a live control. Live police-checkpoint alerts stay
off. The conservative product policy is `fixedCamerasOnly` for published
fixed and Tutor sites, matching the matrix, and only after a published
Italian camera layer exists. Until that layer ships, an empty camera
layer reports unavailable.

**Fuel.** MIMIT publishes daily Osservaprezzi files under IODL 2.0:
station registry and prices in force at 08:00
([MIMIT open data](https://www.mimit.gov.it/it/open-data/elenco-dataset/carburanti-prezzi-praticati-e-anagrafica-degli-impianti)).
The ordinary petrol grade reported as *Benzina* is E5, not E10. A UK
rider whose preference is “unleaded (E10)” must not be shown an Italian
E5 price as if it were E10. Phones never call the ministry files: a
relay would fetch, bound and attribute the feed, and the feature stays
off until the operator enables it.

### Belgium (`BE`)

Right-hand traffic, kilometres, Vienna signs.

Motorway maximum 120 km/h. Ordinary rural roads are generally **70 km/h
in Flanders** and **90 km/h in Wallonia**. Most Brussels streets are
30 km/h; Flanders and Wallonia built-up areas are generally 50 km/h
([Wegcode: speed limits](https://www.trafficrules.be/en/the-road-traffic-code/explanation-of-traffic-regulations/speed-limits)).
A regional generic is unsafe without the sign: an untagged rural road
must not be filled with 70 or 90.

**Brussels LEZ includes motorcycles from 2026.** Since 1 January 2026,
petrol motorcycles (L3–L5) below Euro 3 no longer meet the access
criteria, following the Constitutional Court ruling of 11 September 2025
([LEZ.brussels practical](https://lez.brussels/mytax/en/practical?tab=Motorbikes),
[City of Brussels](https://www.brussels.be/low-emission-zone-new-ban-2026)).
Foreign-registered motorcycles must be registered on
[lez.brussels](https://lez.brussels/lez/en/registration)
before entering, or within five days after the journey. Registration is
free and lasts five years. An unregistered foreign bike can be fined
€150 even if it meets the Euro standard. Dutch-registered vehicles have
a narrower registration rule. The app does not currently know the LEZ
polygon.

Radar detectors are prohibited. Whether a GPS camera-location warning is
lawful after the 2026 amendment of the relevant traffic-code article was
not re-read on this pass. Camera alerts stay `prohibited` until that
article is confirmed.

### Netherlands (`NL`)

Right-hand traffic, kilometres, Vienna signs.

Statutory motorway maximum is 130 km/h; main roads 100 km/h; other rural
roads 80 km/h; built-up areas 50 km/h
([RVV 1990 arts. 20–21](https://www.government.nl/site/binaries/site-content/collections/documents/2024/02/09/road-traffic-signs-and-regulations-in-the-netherlands/Road%2BTraffic%2BSigns%2Band%2BRegulations%2Bin%2Bthe%2BNetherlands.pdf)).
**From 06:00 to 19:00 most motorways are limited to 100 km/h.** Evening
and night limits are 100, 120 or 130 km/h depending on the section.
Matrix boards and time plates win
([Rijksoverheid](https://www.rijksoverheid.nl/documenten/vraag-en-antwoord/verkeersveiligheid/wat-is-de-maximumsnelheid-voor-auto-s-op-de-snelweg)).
The app must not display 130 on a Dutch motorway merely because that is
the statutory ceiling.

**Filtering in congestion is allowed in practice.** It is not written as
a dedicated article of the RVV. The Motorplatform *filegedragscode*,
restated by the ANWB, KNMV and VVN, is the working rule: filter only in
slow or stationary traffic, keep the speed difference at most 10 km/h,
ride between the two leftmost lanes, do not use the hard shoulder, and
rejoin when traffic moves
([ANWB](https://www.anwb.nl/auto/rijden/motoren-in-de-file),
[KNMV](https://knmv.nl/kennisbank/veilig-motorrijden/)).
The app must not present filtering as a legal right.

Camera-alert law was not confirmed against a primary Dutch statute on
this pass. Camera alerts stay `prohibited`.

### Luxembourg (`LU`)

Right-hand traffic, kilometres, Vienna signs. No vignette and no
motorcycle motorway toll
([Visit Luxembourg](https://www.visitluxembourg.com/plan-your-stay/getting-around/road-traffic-regulations)).

Motorcycle maxima: 50 km/h in built-up areas, 90 km/h on open roads,
130 km/h on motorways, **reduced to 110 km/h in wet conditions**.
Winter tyres are required in snow, slush, ice or frost for cars; the
same official page states that winter tyres are not required for
motorcycles.

Camera-alert law was not confirmed on this pass. Camera alerts stay
`prohibited`.

### Ireland (`IE`)

**Left-hand traffic and km/h**, unlike Great Britain. A ride from
Northern Ireland into the Republic keeps the left and changes the speed
unit from mph to km/h.

Defaults
([Citizens Information, edited 1 December 2025](https://www.citizensinformation.ie/en/travel-and-recreation/motoring/roads-and-safety/road-traffic-speed-limits-in-ireland/)):
120 km/h on motorways, 100 km/h on national roads, 80 km/h on regional
roads, **60 km/h on rural local roads since 7 February 2025**, 50 km/h
in built-up areas. Local authorities are reducing many urban limits
towards 30 km/h, with a target of 31 March 2027. The planned reduction
of national secondary roads from 100 to 80 km/h had not been introduced
on that page. The rural 60 km/h sign is a white circle with five
diagonal black lines and a “Go Mall / Slow” plate. Learner riders and
machines under 50 cm³ may not use motorways.

A generic rural figure is unsafe without the sign. The app displays
only an explicit mapped limit.

It is an offence to use a speed-meter detector. Importing, fitting and
supplying detectors and jammers is also an offence (Road Traffic (Speed
Meter Detectors) Regulations 1991), as restated on the same Citizens
Information page. Whether a GPS camera-location warning is lawful was
not confirmed. Camera alerts stay `prohibited`.

Some motorways and the Dublin Port Tunnel are tolled. Check the current
operator list; a motorway prefix is not a toll flag.

### Malta (`MT`) and Cyprus (`CY`)

Both keep **left-hand traffic and km/h**.

Malta: keep left
([Motor Vehicles Regulations, S.L. 65.11](https://legislation.mt/eli/sl/65.11/eng/pdf)).
Motorcycles: 50 km/h in towns and villages, 80 km/h outside, unless
signed otherwise. There is no motorway.

Cyprus: keep left. Motorway maximum 100 km/h and minimum 65 km/h;
ordinary inter-urban and rural roads 80 km/h; built-up areas 50 km/h
([Cyprus government road-safety leaflet](https://www.gov.cy/media/sites/22/2024/05/ROAD-SAFTY-A5-english.pdf)).
The northern part of the island is a separate administration and is not
covered by this note.

Cyprus Law 55(I)/2001 art. 9A prohibits devices that interfere with
photo-enforcement systems
([cylaw](http://www.cylaw.org/nomoi/enop/ind/2001_1_55/section-sc2c582f4f-8913-b08f-060d-52dc1934b696.html)).
Whether a GPS camera-location warning is independently prohibited was
disputed in 2023 ministerial comment. Camera alerts stay `prohibited`.
Malta camera-alert law was not confirmed on this pass; Malta stays
`prohibited`.

### Microstates: Monaco (`MC`), San Marino (`SM`), Liechtenstein (`LI`)

All three use right-hand traffic and km/h. None has a domestic motorway
network of the Swiss or Austrian kind.

San Marino: **70 km/h on the whole network unless signed lower**
([San Marino road rules](https://www.consigliograndeegenerale.sm/on-line/documento17134259.html)).

Liechtenstein: 50 km/h in built-up areas, 80 km/h outside, 100 km/h on
an expressway where present. There is no Liechtenstein vignette. A ride
that uses Swiss motorways to reach Liechtenstein still needs the Swiss
vignette
([ÖAMTC Liechtenstein](https://www.oeamtc.at/laenderinfo/liechtenstein/)).

Monaco: the general limit is 50 km/h unless signed otherwise; signed
30 and 70 zones exist. Camera-alert law for all three microstates was
not confirmed. Camera alerts stay `prohibited`.

---

## Wave 3 — Northern, Eastern and Southern Europe

`NO`, `SE`, `DK`, `FI`, `IS`, `PL`, `CZ`, `SK`, `HU`, `SI`, `HR`, `GR`,
`CY`, `RO`, `BG`, `RS`, `BA`, `ME`, `AL`, `MK`, `EE`, `LV`, `LT`, `TR`.
Cyprus is covered with Malta above.

Every Wave 3 camera cell that this pass did not close against a primary
statute stays `prohibited`. Several of these states ban detectors even
where this note did not open the article.

### Motorcycle motorway caps that differ from cars

**Turkey (`TR`).** Karayolları Trafik Yönetmeliği art. 100 sets L3
motorcycle maxima at 50 km/h in built-up areas, 80 km/h on two-way
intercity roads, 90 km/h on divided roads and **100 km/h on motorways**.
Cars are higher: 120 km/h on KGM-operated motorways and 140 km/h on
PPP motorways where signed. L4, L5 and L7 machines are lower still
(80 km/h on motorways). See
[mevzuat.gov.tr](https://www.mevzuat.gov.tr/MevzuatMetin/yonetmelik/7.5.8182.htm)
and
[KGM speed limits](https://www.kgm.gov.tr/Sayfalar/KGM/SiteTr/Trafik/HizSinirlari.aspx).
The app must not show the car figure for an L3 motorcycle.

Foreign plates using Turkish toll roads must hold an HGS account with
enough balance. Unpaid passages can block exit at the customs gate
([KGM: foreign plates](https://www.kgm.gov.tr/Sayfalar/KGM/SiteTr/Otoyollar/YabanciPlakaliAraclar.aspx)).
Motorcycles are HGS class 6.

**Bulgaria (`BG`) — the matrix figure is out of date.** Until
7 September 2025, category A and A2 motorcycles were limited to
100 km/h on motorways, 90 km/h on expressways and 80 km/h outside
built-up areas, below the car figures. The amendment published in
State Gazette issue 64 of 5 August 2025, in force 7 September 2025,
rewrote Road Traffic Act art. 21 so that **A and A2 motorcycles share
the car maxima: 140 km/h on motorways, 120 km/h on expressways,
90 km/h outside built-up areas and 50 km/h in towns**. A1 machines
remain banned from motorways and expressways. The same amendment
applies the limits to average speed over a monitored section. See
[State Gazette 64/2025](https://dv.parliament.bg/DVWeb/showMaterialDV.jsp?idMat=236331)
and the consolidated
[art. 21 table](https://exlege.bg/normi/zdvp/links/4292).
A readiness note that still quotes 100 km/h for a Bulgarian A/A2
motorcycle is describing the repealed table. The app still displays
only a mapped posted limit.

### Vignettes and motorcycle exemptions

| Country | Motorcycle on the vignette network | Source |
| --- | --- | --- |
| Czechia (`CZ`) | Exempt. The obligation covers vehicles with at least four wheels up to 3.5 t. | [eDalnice](https://edalnice.gov.cz/en) |
| Slovakia (`SK`) | Outside the charge. Only two-track vehicles are subject to the vignette. | [eznamka.sk charged vehicles](https://eznamka.sk/en/charged-vehicles) |
| Romania (`RO`) | Not in the charged categories. From 1 October 2026 the rovinieta applies to registered vehicles built for passenger transport or for goods up to 3.5 t; the official FAQ lists cars as category A. | [Law 226/2023](https://legislatie.just.ro/Public/DetaliiDocumentAfis/310825), [roviniete.ro FAQ](https://www.roviniete.ro/ro/intrebari-frecvente) |
| Bulgaria (`BG`) | Exempt. Vignette fee is not due for vehicles with fewer than four wheels. | [BG TOLL](https://www.bgtoll.bg/en/) |
| Austria (`AT`) | Required, category A. | [ASFINAG](https://www.asfinag.at/maut-vignette/vignette/) |
| Switzerland (`CH`) | Required, CHF 40 annual. | [FOCBS](https://www.bazg.admin.ch/en/faq-vignette-and-e-vignette-purchase) |
| Hungary (`HU`) | Required, category D1M. Annual motorcycle vignettes are sold as D1 products. | [nemzetiutdij.hu](https://nemzetiutdij.hu/en/e-vignette/tolls/e-vignette-rates) |
| Slovenia (`SI`) | Required, toll class 1 (track up to 50 cm). | [DARS e-vinjeta](http://evinjeta.dars.si/en) |

A support car on the same ride pays the car vignette even where the
bikes are exempt. Croatia, Greece, Serbia, Bosnia and Herzegovina,
Montenegro and North Macedonia use distance or section tolls rather
than a national motorcycle vignette; check the current operator list.

Hungary allows filtering in stationary queues under the conditions in
the national code; this pass did not re-read that article, so the
readiness note records the matrix statement and leaves the article
citation as a Known boundary.

### Seasonal speeds, gravel and Nordic rules

**Finland (`FI`).** Winter and darkness limits are lowered each autumn,
usually by the end of October, and summer limits return around the turn
of March and April
([Väylävirasto](https://vayla.fi/kunnossapito/tieverkon-kunnossapito/talvihoito/talvinopeudet)).
Visit Finland states summer motorway 120 km/h and winter motorway
100 km/h, rural 80 km/h, urban 50 km/h
([Visit Finland](https://www.visitfinland.com/en/articles/guide-to-drive-in-finland/)).
The posted seasonal sign is authoritative. Filtering is not allowed.

**Estonia (`EE`).** There is no motorway in the legal sense. Dual
carriageways may be signed up to 110 km/h in summer
([Your Europe: Estonia](https://europa.eu/youreurope/citizens/travel/driving-abroad/road-rules-and-safety/estonia/index_en.htm)).
Winter tyres are mandatory from 1 December to 1 March.

**Lithuania (`LT`).** Motorways 130 km/h from April to October and
110 km/h from November to March; expressways 120 / 110. Novice riders
have lower caps
([Your Europe: Lithuania](https://europa.eu/youreurope/citizens/travel/driving-abroad/road-rules-and-safety/lithuania/index_en.htm)).

**Iceland (`IS`).** No motorway. Common maxima: 30–50 km/h in urban
areas, **80 km/h on gravel**, 90 km/h on paved roads outside towns
([Ísland.is](https://island.is/en/hradaakstur)).
Gravel, weather and closures dominate. A motorcycle itinerary on the
highlands needs a same-day road check.

**Denmark (`DK`).** 50 / 80 / 130 km/h for cars, vans and motorcycles
unless signed otherwise
([borger.dk](https://www.borger.dk/transport-trafik-rejser/Biler-og-koerekort/Biler/Faerdselsloven-og-fartgraenser)).
Filtering in a jam is not allowed. Storebælt and Øresund crossings are
charged.

**Norway (`NO`) and Sweden (`SE`).** Right-hand traffic, km/h. Norwegian
motorways are generally 100 km/h, with 110 km/h where signed. Swedish
motorways are signed 110 or 120 km/h; the rural generic is 70 km/h.
This pass relied on the matrix compilations for those two countries
rather than re-opening the national statutes, so both remain `Verify`
for camera policy and stay `prohibited`.

### Other Wave 3 touring notes

Poland: motorway 140 km/h is the figure in the matrix, from Your Europe
and the 2026 police mini-code; confirm against the current Road Traffic
Act before treating it as Done. Some motorway sections are tolled.
Bus-lane access changed in 2026 and needs a local check.

Greece: motorway 130 km/h, rural 90, urban 50. A lower motorway figure
for machines up to 125 cm³ is reported and remains `Verify`. Rider
alcohol limit 0.2 g/l is widely stated and should be confirmed against
the current code before the app repeats it as a hard rule. Distance
tolls apply.

Serbia: motorway 120 or 130 km/h — sources disagree, so `Verify`.
Motorcycle alcohol limit is widely stated as 0.00; confirm before
repeating it as Done. Motorway tolls apply.

Albania: matrix figures 110 / 80 / 40 remain `Verify`.

Bosnia and Herzegovina, North Macedonia: camera alerts are already
`prohibited` in the live gate. Toll sections exist.

Latvia: no motorway; rural 90 km/h, urban 50, unless signed.

---

## Offline jurisdiction and borders

The generator keeps mainland polygons and attaches detached parts from
Natural Earth 1:10m
([generate_road_jurisdictions.py](../tools/discovery/generate_road_jurisdictions.py)).
A ride that starts in Palermo, Valletta, Limassol, Reykjavík or
Las Palmas must resolve to the correct ISO code. Small jurisdictions
(`MC`, `SM`, `LI`, `MT`, `AD`, `GI`) come from the 1:10m source.

Low-resolution boundaries choose the convention. Routing geometry and
roadside signs stay authoritative, especially on Alpine, Balkan and
Nordic crossings. Northern Cyprus is not the Republic of Cyprus.

A Wave 2 or Wave 3 ride commonly continues into a Wave 1 neighbour.
France remains `prohibited`. Spain remains `fixedCamerasOnly`. The
United Kingdom remains left-hand traffic and miles.

## Before leaving

1. Plan or import the complete route while online, including any ferry
   to Ireland, Malta, Cyprus, Iceland or a Greek island.
2. Open the route actions and choose **Download map for offline use**
   for each ride. Route and group state are already offline-first, but
   destination search and creation of a new road-snapped route need
   connectivity.
3. Start a short test ride with the actual group phones. Confirm
   kilometres, roundabout direction, group joining and Nearby/internet
   relay behaviour before travel day. Ride Lab’s Black Forest B 500
   route is the indoor check for Germany.
4. Buy the vignettes the itinerary actually needs: Swiss CHF 40 annual
   (no short-stay option), Austrian category A plus any Streckenmaut,
   Hungarian D1M, Slovenian class 1. Czech, Slovak, Romanian and
   Bulgarian motorcycles do not buy a vignette; a support car does.
5. Check every city on the route for a LEZ or ZTL. Brussels: register a
   foreign motorcycle and confirm Euro 3 or better for a petrol L3–L5
   machine. Italian historic centres: read that city’s ZTL rule.
6. For a Tirol itinerary between 15 April and 31 October, read the
   registered stationary-noise figure and avoid the named Reutte and
   Imst roads if it exceeds 95 dB(A).
7. For a German weekend, check current *Streckensperrungen*. For a
   winter Alpine, Nordic or Icelandic itinerary, check pass and gravel
   closures on the day.
8. Treat roadside signs as authoritative. Do not assume 130 km/h on a
   German Autobahn, 130 km/h on a Dutch motorway between 06:00 and
   19:00, 80 km/h on an Irish rural local road, or the car motorway
   figure on a Turkish L3 motorcycle.
9. Disable any radar detector or jammer. Do not rely on camera or
   police-checkpoint alerts in Germany, Switzerland, Cyprus, or in any
   country whose statute is still `Verify`.
10. Ireland, Malta and Cyprus: keep left, read km/h.

## Known boundary

The configured live-traffic incident integration remains UK-only. In
these countries the app continues to provide the planned route, offline
maps, turn guidance, group coordination and rider-reported
non-enforcement hazards, but it does not claim a national live-traffic
feed.

The live enforcement gate currently prohibits alerts in France, Germany,
Switzerland, Cyprus, Bosnia and Herzegovina and North Macedonia, and
limits Spain to fixed cameras. Other countries in this note still fall
through to `allowed` until the gate is wired to the country profile.
Until that wiring ships, a rider must treat camera alerts as unavailable
in every Wave 2 and Wave 3 country whose statute is `prohibited` or
`Verify`.

German, Italian, Austrian and other national fuel feeds, LEZ/ZTL
polygons, vignette purchase, Tirol noise polygons, weekend closure
orders and Alpine or Nordic snow feeds are documented here as sources,
not as shipped features.

The offline road-country layer is generated by
`tools/discovery/generate_road_jurisdictions.py` from Natural Earth
5.1.2. It is used only for national road conventions; route geometry
and roadside signs stay authoritative.

Several Wave 3 speed figures still rest on Your Europe or FEMA
compilations rather than a freshly opened national statute. Those
countries are not Done until every `Verify` cell in
[country-rollout-matrix.md](country-rollout-matrix.md) is closed.
