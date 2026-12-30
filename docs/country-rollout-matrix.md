# Country rollout matrix

Research date: 28 December 2026. Companion to
[spain-readiness.md](spain-readiness.md) and
[france-readiness.md](france-readiness.md).

This is the engineering order for global country support. It records the
road conventions the offline jurisdiction layer must get right, the
motorcycle rules that change routing or alerts, and whether an official
open fuel or charger feed exists. It is not a substitute for the
country-readiness note that each release still needs.

**How to read a row.** Speed limits are the ordinary motorcycle maxima
unless a sign says otherwise. A posted sign always wins. `Verify` means
the figure or the legal classification was not confirmed against a
primary statute on this date and must be checked before that country is
called Done. Camera policy uses the product labels `Allowed`,
`Fixed only` and `Prohibited`. Fuel/EV is the *availability of an
official open feed*, not a promise that the relay already ingests it.

Driving side and journey-distance unit for the offline layer come from
[`generate_road_jurisdictions.py`](../tools/discovery/generate_road_jurisdictions.py).
Gibraltar (`GI`) is the standing exception to “British territory means
left and miles”: it drives on the right and signs in km/h.

Sign style:

- **Vienna** — circular red-border speed signs (Vienna Convention).
- **MUTCD** — rectangular white speed-limit signs.
- **Japan** — Japanese regulatory signs; not Vienna circles.

## What makes a country Done

A country is Done only when every item below is true. Skipping an item
because the previous country did not need it is how edge cases are
missed.

1. **Jurisdiction.** The offline layer resolves the mainland and every
   detached territory, island and exclave that uses that country’s road
   rules. Border points resolve to the correct ISO code. Small
   jurisdictions (`AD`, `GI`, `MC`, `SM`, `LI`, `IM`, `JE`, `GG`, `MT`)
   come from the 1:10m source.
2. **Conventions.** Driving side, journey unit, speed unit and sign
   style match the statute. A UK-configured phone switches automatically
   when the ride crosses the border, unless the rider has locked a unit.
3. **Roundabouts.** Guidance and symbols use the country’s circulation
   direction. Multi-lane and turbo layouts are checked on a Ride Lab
   route or a recorded ride.
4. **Speed display.** Only an explicit mapped limit is shown. An
   untagged urban road is never filled with the national generic. Rain,
   novice, trailer and motorcycle-specific caps are not promoted into a
   universal motorcycle limit.
5. **Cameras.** The country policy is one of `Allowed`, `Fixed only` or
   `Prohibited`, taken from the statute, not from a neighbouring
   country. Live police-checkpoint alerts follow that policy. An empty
   camera layer reports unavailable, never “clear”.
6. **Motorcycle access.** Motorway bans, displacement minima, plate
   tiers, LEZ/ZTL/Crit’Air/distintivo rules, noise bans, weekend
   closures, vignettes and tolls that apply to motorcycles are listed
   in the country-readiness note, with the official source.
7. **Fuel and charging.** Station and charger locations work offline
   where the bundled layer covers the country. Live prices appear only
   from an official feed the operator has enabled, with attribution,
   timestamps and a stale state. No price is guessed. The ordinary
   local petrol grade is named (Spain is E5, not E10).
8. **Readiness note.** A short `docs/<country>-readiness.md` exists,
   with Before leaving and Known boundary sections, matching the France
   and Spain notes.
9. **Ride Lab or field check.** A demo route or a recorded ride
   confirms units, driving side, roundabouts and at least one
   country-specific restriction.
10. **Local verification.** Every `Verify` cell in this matrix for that
    country has been closed against a primary source, or left as a
    Known boundary.

Waves are sequential. Wave *n+1* does not start a public release until
Wave *n* countries that the ride can enter are Done or explicitly
deferred.

---

## Wave 1 — Active: Spain, Iberia and the core

Already shipping or in the current Spain wave: `GB`, `IM`, `JE`, `GG`,
`FR`, `ES`, `PT`, `AD`, `GI`.

| ISO | Side | Dist. | Speed / signs | Motorcycle limits (motorway / rural / urban) | Cameras | Key motorcycle restrictions | Official open fuel / EV |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `GB` | L | mi | mph / Vienna-style numbers in mph | 70 / 60 / 30 mph (20 mph built-up in Wales) | Allowed (location warnings lawful; jammers unlawful) | London ULEZ charges pre-Euro 3 motorcycles; Northern Ireland uses the NI Highway Code | Fuel Finder (registration); OSM chargers, no central tariff feed |
| `IM` | L | mi | mph / UK-style | Unrestricted rural unless signed; 30 mph towns | Verify | No national rural limit; L-plate riders 50 mph | None identified |
| `JE` | L | mi | mph / UK-style | Island max 40 mph; 30 built-up; 20 village; 15 green lanes | Verify | Helmet compulsory | None identified |
| `GG` | L | mi | mph / UK-style | Island max 35 mph; lower limits signed | Verify | Helmet compulsory; Ruette Tranquille 15 mph is advisory | None identified |
| `FR` | R | km | km/h / Vienna | 130 / 80 (90 if 2+ lanes same direction) / 50; rain 110/100/80 | Prohibited | Crit’Air / ZFE including motorcycles; most motorways tolled | prix-carburants (open, relay, off until enabled) |
| `ES` | R | km | km/h / Vienna | 120 / 90 / 50–30–20 by lane and platform | Fixed only | ZBE + distintivo; foreign bikes register per city; `AP-` not always tolled; +20 overtaking allowance abolished March 2022 | MITECO Geoportal (E5 standard); REVE / MITECO chargers |
| `PT` | R | km | km/h / Vienna | 120 / 90 / 50 (VRAM 100) | Detectors Prohibited; app warnings Verify | Motorway tolls (Via Verde); ≤50 cm³ banned from motorways | DGEG prices exist; reuse terms Verify |
| `AD` | R | km | km/h / Vienna | No motorway; 90 main / 60 secondary / 50 urban | Verify | Helmet and gloves compulsory; winter passes | Verify |
| `GI` | R | km | km/h / mixed | No motorway; national 50 unless signed | Verify | Right-hand traffic and km/h; helmet compulsory; frontier and runway road | Verify |

Sources: [GOV.UK speed limits](https://www.gov.uk/speed-limits);
[Ask the Police Q367](https://www.askthe.police.uk/faq/?id=11a6b302-4475-ec11-8943-0022480702b6);
[Jersey](https://www.gov.je/LifeEvents/MovingToJersey/LivingInJersey/pages/traveltransport.aspx);
[Guernsey Highway Code](https://www.gov.gg/CHttpHandler.ashx?id=101157&p=0);
[Isle of Man Highway Code](https://www.gov.im/media/documents/travel-traffic-and-motoring/highway-code/highway-code.pdf);
[Sécurité Routière](https://www.service-public.gouv.fr/particuliers/vosdroits/F19460);
[spain-readiness.md](spain-readiness.md);
[Portugal art. 27](https://ansr.pt/sites/default/files/2026-07/republicacao-do-codigo-da-estrada.pdf);
[Andorra art. 8](https://bopa.mca.ad/en/llei/12-2021/art-8);
[Gibraltar](https://www.visitgibraltar.gi/driving-and-park).

Isle of Man unrestricted roads are a display hazard: a missing limit is
not “national speed limit applies”.

---

## Wave 2 — Western and Central Europe

`DE`, `CH`, `AT`, `IT`, `BE`, `NL`, `LU`, `IE`, `MC`, `SM`, `LI`, `MT`.

| ISO | Side | Dist. | Speed / signs | Motorcycle limits (motorway / rural / urban) | Cameras | Key motorcycle restrictions | Official open fuel / EV |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `DE` | R | km | km/h / Vienna | Autobahn: 130 recommended, no general car/motorcycle cap; 100 / 50 | Prohibited (StVO §23(1c), including apps) | Umweltzone stickers historically cars-first; confirm current motorcycle LEZ rules per city | MTS-K via licensed Tankerkönig (CC BY 4.0; not a direct public MTS-K API) |
| `CH` | R | km | km/h / Vienna | 120 / 80 / 50 | Prohibited (detectors and camera warnings) | Annual motorway vignette (CHF 40); trailers on motorcycles exempt | Verify |
| `AT` | R | km | km/h / Vienna | 130 / 100 / 50; night 110 on A10/A12/A13/A14 | GPS warnings generally treated as Allowed; jammers Prohibited | Motorway vignette; Tirol >95 dB(A) ban 15 Apr–31 Oct on named passes; weekend diversion closures | E-Control Spritpreisrechner exists; third-party reuse restricted |
| `IT` | R | km | km/h / Vienna | 130 / 90 (extraurbane secondarie) / 50; rain 110 motorway | Detectors Prohibited; fixed-camera POI generally treated as Allowed | ZTL in historic centres; Autostrada tolls; Tutor average-speed | MIMIT Osservaprezzi (IODL 2.0, daily) |
| `BE` | R | km | km/h / Vienna | 120 / 70–90 by region / 50 (Brussels 30) | Detectors Prohibited; apps treated as Allowed in the 2023 Vias report — re-check after the 2026 art. 62bis amendment | Brussels LEZ includes motorcycles from 2026; foreign bikes must register | Verify |
| `NL` | R | km | km/h / Vienna | 130 statutory; 100 daytime 06:00–19:00 on most motorways / 80 / 50 | Verify | Filtering in congestion allowed | Verify |
| `LU` | R | km | km/h / Vienna | 130 (110 wet) / 90 / 50 | Verify | Wet-weather motorway reduction | Verify |
| `IE` | L | km | km/h / Vienna | 120 / 100 national, 80 regional, 60 rural local / 50 (30 spreading) | Detectors Prohibited; camera-POI policy Verify | Left-hand traffic, metric signs | Verify |
| `MC` | R | km | km/h / Vienna | No motorway; 50 general, signed 30 or 70 | Verify | Tight urban network | Verify |
| `SM` | R | km | km/h / Vienna | No motorway; 70 on the whole network unless signed lower | Verify | Verify | Verify |
| `LI` | R | km | km/h / Vienna | No domestic motorway; 80 / 50; expressway 100 where present | Verify | Swiss-adjacent; vignette rules Verify | Verify |
| `MT` | L | km | km/h / Vienna | No motorway; Verify rural/urban | Verify | Left-hand traffic | Verify |

Sources: [StVO §23](https://www.gesetze-im-internet.de/stvo_2013/__23.html);
[Swiss radar ban](https://www.bazg.admin.ch/en/radar-detectors-banned-switzerland);
[Swiss vignette](https://www.bazg.admin.ch/en/faq-vignette-and-e-vignette-purchase);
[Austria speeds](https://www.oesterreich.gv.at/de/themen/mobilitaet/kfz/10/Seite.063300);
[Tirol 95 dB](https://www.tirol.gv.at/verkehr/verkehrs-und-seilbahnrecht/motorrad-fahrverbot/);
[Italy art. 142](https://www.normattiva.it/atto/caricaDettaglioAtto?atto.articolo.numero=142&atto.codiceRedazionale=092G0306&atto.dataPubblicazioneGazzetta=1992-05-18);
[Belgium speeds](https://www.trafficrules.be/en/the-road-traffic-code/explanation-of-traffic-regulations/speed-limits);
[Brussels LEZ motorbikes](https://lez.brussels/mytax/en/practical?tab=Motorbikes);
[Netherlands RVV art. 21](https://wetten.overheid.nl/BWBR0004825);
[Luxembourg](https://www.visitluxembourg.com/plan-your-stay/getting-around/road-traffic-regulations);
[Ireland speeds](https://www.citizensinformation.ie/en/travel-and-recreation/motoring/roads-and-safety/road-traffic-speed-limits-in-ireland/);
[San Marino art. 37](https://www.consigliograndeegenerale.sm/on-line/documento17134259.html).

Germany must never display a numeric Autobahn “limit” of 130 as if it
were mandatory. Ireland’s 2025–27 limit reductions mean a generic rural
figure is unsafe without the sign.

---

## Wave 3 — Northern, Eastern and Southern Europe

`NO`, `SE`, `DK`, `FI`, `IS`, `PL`, `CZ`, `SK`, `HU`, `SI`, `HR`, `GR`,
`CY`, `RO`, `BG`, `RS`, `BA`, `ME`, `AL`, `MK`, `EE`, `LV`, `LT`, `TR`.

| ISO | Side | Dist. | Speed / signs | Motorcycle limits (motorway / rural / urban) | Cameras | Key motorcycle restrictions | Official open fuel / EV |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `NO` | R | km | km/h / Vienna | 100 (110 signed) / 80 / 50 | Verify | Daytime lights; vest within reach | Verify |
| `SE` | R | km | km/h / Vienna | 110–120 signed / 70 / 50 | Verify | Motorcycles often exempt from congestion charges; Öresund bridge charged | Verify |
| `DK` | R | km | km/h / Vienna | 130 / 80 / 50 | Verify | Filtering in a jam not allowed | Verify |
| `FI` | R | km | km/h / Vienna | 120 summer, 100 winter / 80 / 50 | Verify | Filtering not allowed | Verify |
| `IS` | R | km | km/h / Vienna | No motorway; 90 paved, 80 gravel / 50 | Verify | Gravel and weather dominate | Verify |
| `PL` | R | km | km/h / Vienna | 140 / 90 / 50 | Verify | Some motorway tolls; bus-lane access changed 2026 — Verify | Verify |
| `CZ` | R | km | km/h / Vienna | 130 / 90 / 50 | Verify | Motorcycles exempt from the vignette | Verify |
| `SK` | R | km | km/h / Vienna | 130 / 90 / 50 | Verify | Motorcycles exempt from the vignette (Verify against eznamka) | Verify |
| `HU` | R | km | km/h / Vienna | 130 / 90 / 50 | Verify | Motorcycle e-vignette D1M; filtering when columns are stationary | Verify |
| `SI` | R | km | km/h / Vienna | 130 / 90 / 50 | Verify | Motorcycle e-vignette | Verify |
| `HR` | R | km | km/h / Vienna | 130 / 90 / 50 | Verify | Distance tolls | Verify |
| `GR` | R | km | km/h / Vienna | 130 / 90 / 50; ≤125 cm³ reported at 80 — Verify | Verify | Distance tolls; 0.2 g/l alcohol for riders | Verify |
| `CY` | L | km | km/h / Vienna | 100 / 80 / 50 | Verify | Left-hand traffic | Verify |
| `RO` | R | km | km/h / Vienna | 130 / 90 (100 on E-roads) / 50 | Verify | Motorcycles exempt from the rovinieta | Verify |
| `BG` | R | km | km/h / Vienna | 140 / 90 / 50 (A/A2 motorcycles, DV 64/2025 from 7 Sep 2025) | Verify | Motorcycles exempt from the vignette | Verify |
| `RS` | R | km | km/h / Vienna | 120 or 130 — sources disagree, Verify / 80 / 50 | Verify | Motorway tolls; 0.00 alcohol for motorcycles | Verify |
| `BA` | R | km | km/h / Vienna | 130 / 80 / 50 | Verify | Toll sections | Verify |
| `ME` | R | km | km/h / Vienna | 130 / 80 / 50 | Verify | Toll sections | Verify |
| `AL` | R | km | km/h / Vienna | 110 / 80 / 40 | Verify | Verify | Verify |
| `MK` | R | km | km/h / Vienna | 130 / 90 / 50 | Verify | Toll sections | Verify |
| `EE` | R | km | km/h / Vienna | 90, summer dual carriageway up to 110 signed / 90 / 50 | Verify | Verify | Verify |
| `LV` | R | km | km/h / Vienna | No motorway; 90 / 50 | Verify | Verify | Verify |
| `LT` | R | km | km/h / Vienna | 130 summer, 110 winter / 90 / 50 | Verify | Verify | Verify |
| `TR` | R | km | km/h / Vienna | L3 motorcycle 100 / 80–90 / 50 | Verify | HGS electronic tolls; foreign plates must register; cars have higher motorway limits than L3 bikes | Verify |

Nordic and Baltic figures above are from official pages where cited
([Denmark](https://www.borger.dk/transport-trafik-rejser/Biler-og-koerekort/Biler/Faerdselsloven-og-fartgraenser),
[Iceland](https://island.is/en/hradaakstur)) and otherwise from the
European Commission / FEMA compilations, which themselves say they can
be wrong. Poland 140 km/h is from
[Your Europe](https://europa.eu/youreurope/citizens/travel/driving-abroad/road-rules-and-safety/poland/index_en.htm)
and the 2026 Polish police mini-code. Turkey L3 limits are from
[KGM](https://www.kgm.gov.tr/Sayfalar/KGM/SiteTr/Trafik/HizSinirlari.aspx).
Treat every Wave 3 camera cell marked Verify as Prohibited until the
statute is read: several of these states ban detectors even where this
pass did not open the article.

Turkey is the Wave 3 case where L3 motorcycle motorway limits (100 km/h)
are lower than car limits. The app must not show the car figure. (Bulgaria
raised A/A2 motorcycle motorway limits from 100 to 140 km/h under DV 64/2025
from 7 September 2025.)

---

## Wave 4 — North America

`US`, `CA`, `MX`.

| ISO | Side | Dist. | Speed / signs | Motorcycle limits (motorway / rural / urban) | Cameras | Key motorcycle restrictions | Official open fuel / EV |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `US` | R | mi | mph / MUTCD rectangular | No national figure: state statute or posted zone | Verify by state | See below | EIA and state feeds exist; no single statutory national live price API comparable to Fuel Finder — Verify |
| `CA` | R | km | km/h / MUTCD-style | Provincial; Quebec autoroute 100 / 90 paved highway / 50 built-up | Verify by province | See below | Verify |
| `MX` | R | km | km/h / mixed | Federal: signed, else up to 110; unsigned carretera 100 day / 90 night; urban 50 | Verify | See below | Verify |

### United States — state-level differences that the country layer cannot flatten

- Units are miles and mph. Speed-limit signs are MUTCD rectangular
  R2-1, not Vienna circles
  ([MUTCD 11th ed., §2B.21](https://mutcd.fhwa.dot.gov/pdfs/11th_Editionr1/part2r1.pdf)).
- There is no federal motorcycle speed table. A Done US release needs a
  state overlay or an honest “posted signs only” rule.
- **Lane splitting / filtering** is state law. California defines lane
  splitting in [Vehicle Code 21658.1](https://leginfo.legislature.ca.gov/faces/codes_displaySection.xhtml?lawCode=VEH&sectionNum=21658.1)
  and the CHP publishes educational guidance. Utah allows filtering
  only in stopped traffic, ≤15 mph, on roads posted 45 mph or less, not
  on freeways or on-ramps
  ([Utah DPS](https://ridetolive.utah.gov/lane-filtering/)); lane
  splitting is prohibited from 1 January 2026
  ([Utah Code 41-6a-704.1](https://le.utah.gov/xcode/Title41/Chapter6a/C41-6a-S704.1_2026010120250507.html)).
  Montana allows a limited filter. Most other states prohibit both.
  The app must not encourage a manoeuvre that is illegal in the current
  state.
- **HOV.** Federal law lets motorcycles use HOV lanes unless the
  authority certifies a safety exception
  ([23 U.S.C. 166(b)(2)](https://ops.fhwa.dot.gov/freewaymgmt/hovguidance/chapter3.htm)).
  MUTCD plaque R3-11hP marks MOTORCYCLES ALLOWED.
- **Tolls.** E-ZPass and regional systems; motorcycles are often a
  separate class. Cash lanes are disappearing.
- **Right turn on red** is widely allowed unless signed otherwise, and
  is not universal (New York City is the well-known prohibition).
- **Traffic circles vs roundabouts.** Older circles and modern
  roundabouts coexist; guidance must follow the mapped control, not a
  national stereotype.
- Helmet laws, passenger age and daytime-light rules vary by state.

### Canada

Provinces set most riding rules. Distances and speeds are metric.
Quebec autoroutes are 100 km/h with a 60 km/h minimum; paved highways
90; built-up areas 50
([Highway Safety Code s. 328](https://www.legisquebec.gouv.qc.ca/en/pdf/cs/C-24.2.pdf)).
Right turn on red is allowed in Quebec **except on the island of
Montréal** and where a sign prohibits it
([Québec](https://www.quebec.ca/en/transports/traffic-road-safety/traffic-rules-tips-for-all-vehicles/traffic-rules-intersections/turning-right-red-light)).
A Montréal route must not prompt a right turn on red.

### Mexico

Federal highway regulation distinguishes signed maxima (up to 110 km/h
for vehicles other than buses and trucks) from unsigned defaults
(carretera 100 day / 90 night; urban 50)
([DOF, Reglamento de Tránsito](https://diariooficial.gob.mx/nota_detalle.php?codigo=5278684&fecha=22%2F11%2F2012)).
*Cuota* (toll) and *libre* (free) roads are different itineraries.
*Topes* (speed bumps) must be crossed at no more than 5 km/h. State and
city rules add further limits. Camera-alert law was not confirmed on
this pass.

---

## Wave 5 — Oceania, Asia, South America, Africa

Named first: `AU`, `NZ`, `JP`, `KR`, `TW`, `TH`, `VN`, `MY`, `ID`,
`IN`, `ZA`, `MA`, `AR`, `CL`, `BR`, `CO`, `PE`. Remaining countries
follow.

| ISO | Side | Dist. | Speed / signs | Motorcycle limits (motorway / rural / urban) | Cameras | Key motorcycle restrictions | Official open fuel / EV |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `AU` | L | km | km/h / local | 110 signed / 100 default open / 50 urban; state variation | Verify by state | Learner/provisional caps in some states | Verify |
| `NZ` | L | km | km/h / local | 100 open / 50 urban (30–50 signed) | Verify | Verify | Verify |
| `JP` | L | km | km/h / Japan | 100 expressway / 60 general with centre line / 30 unmarked residential | Verify | **≤125 cm³ banned from expressways**; two-stage right turn for 一般原付 (typically ≤50 cm³) at signed or 3+ lane signalised junctions | Verify |
| `KR` | R | km | km/h / local | Expressway figures are irrelevant: **all motorcycles banned** | Verify | Road Traffic Act art. 63: two-wheeled vehicles on expressways and car-only roads only if emergency vehicles. Rural 60/80; urban 50 (30 side streets) | Verify |
| `TW` | R | km | km/h / local | Freeway posted, often 100–110 where allowed / Verify / Verify | Verify | Plate tiers: green ≤50; white 50–250; yellow 250–550; **red ≥550**. Motorcycles banned from freeways except ≥550 cm³ on announced sections and hours; large heavy bikes may use expressways (*rápido*) unless banned | Verify |
| `TH` | L | km | km/h / local | Ordinary motorcycle 80 divided / 70 rural / 60 urban; high-power class higher | Verify | Motorcycles banned from some motorways — Verify current list | Verify |
| `VN` | R | km | km/h / local | Motorcycle ~70 divided / 60 two-way / 50–60 urban (Circular 38/2024) — Verify | Verify | High motorcycle share; many urban bans | Verify |
| `MY` | L | km | km/h / local | Expressway up to 110 / 70–90 / 50–80 | Verify | Verify motorcycle expressway rules | Verify |
| `ID` | L | km | km/h / local | 100 / 80 / 50 (WHO 2023 profile) | Verify | Verify | Verify |
| `IN` | L | km | km/h / local | Motorcycle 80 expressway if permitted / 80 divided / 60 municipal | Verify | Expressway access “if permitted”; many corridors ban two-wheelers | Verify |
| `ZA` | L | km | km/h / local | 120 freeway / 100 / 60 urban | Verify | ≤50 cm³ and electric motorcycles banned from freeways | Verify |
| `MA` | R | km | km/h / Vienna | 120 autoroute / 100 / 60 (signed 40–80) | Verify | Autoroute tolls; Ceuta/Melilla crossings | Verify |
| `AR` | R | km | km/h / local | 130 autopista / 110 rural / 40 street, 60 avenue | Verify | Verify | Verify |
| `CL` | R | km | km/h / local | 120 multi-lane rural / 100 / 50 | Verify | Verify | Verify |
| `BR` | R | km | km/h / local | 110 dual rural / 100 single rural / 30–80 urban by street class | Verify | Helmet and protective clothing | Verify |
| `CO` | R | km | km/h / local | 120 dual carriageway / 90 / 50 (30 school/residential) | Verify | Pico y placa in some cities — Verify motorcycle rules | Verify |
| `PE` | R | km | km/h / local | Verify | Verify | Verify | Verify |

Sources: [Australia](https://www.sa.gov.au/topics/driving-and-transport/roads-and-traffic/australian-road-rules);
[NZTA](https://www.nzta.govt.nz/driving-skills/learn-to-drive/roadcode/general-road-code/about-limits/speed-limits);
[Japan NPA rules](https://www.npa.go.jp/bureau/traffic/20261106kyousoku.pdf);
[NEXCO: ≤125 cm³](https://www.c-nexco.co.jp/en/safety/safety_drive/false_entry/);
[Japan RTA art. 34](https://laws.e-gov.go.jp/);
[Korea art. 63](https://www.law.go.kr/);
[Korea speeds](https://www.easylaw.go.kr/);
[Taiwan freeway rules](https://law.moj.gov.tw/LawClass/LawAll.aspx?pcode=K0040019);
[Taiwan art. 92](https://law.moj.gov.tw/LawClass/LawSingle.aspx?flno=92&pcode=K0040012);
[India S.O. 1522(E)](https://www.pib.gov.in/PressReleasePage.aspx?PRID=1539335&lang=2&reg=3);
[South Africa reg. 292](https://www.acts.co.za/national_road_traffic_act_1996_/r225_292__general_speed_limits);
[Morocco décret 2-10-420](https://maroctl.com/routier/code-de-la-route/lois-et-reglements-de-code-de-la-route/decret-n-2-10-420-regles-de-la-circulation-routiere/);
[Argentina Ley 24.449 art. 51](https://www.argentina.gob.ar/normativa/nacional/norma-818/texto);
[Chile art. 145](https://leyes-cl.com/ley_de_transito/145.htm);
[Brazil CTB art. 61](https://www.planalto.gov.br/ccivil_03/leis/l9503compilado.htm);
[Colombia Ley 2251](http://secretariasenado.gov.co/senado/basedoc/ley_0769_2002_pr002.html).

### Wave 5 restrictions that routing must honour

- **Japan.** Expressway routing for a machine of 125 cm³ or less is a
  hard failure, not a preference. Two-stage right turns apply to
  ordinary mopeds, not to every motorcycle.
- **South Korea.** Expressway and *jadongcha-jeonyong* routing for any
  motorcycle is a hard failure. Displacement is irrelevant. The
  Constitutional Court upheld the ban (2012헌바378).
- **Taiwan.** Routing depends on plate class. A white- or yellow-plate
  bike on a national freeway is a hard failure. A red-plate bike may
  use only announced sections and hours, may not carry a passenger on
  the freeway, and may not overtake in the same lane.
- **India.** The 80 km/h expressway figure applies only “if permitted
  to ply”. Many access-controlled roads ban motorcycles.
- **South Africa.** The urban generic is 60 km/h, not 50.

### Remaining countries

Every other ISO 3166-1 code the offline layer already emits is Wave 5
remainder. Until a country-readiness note exists, the app may use the
jurisdiction layer for driving side and journey unit only, and must
not enable camera alerts, inferred speed limits, or live fuel prices.

Left-hand traffic among the remainder follows the generator list
(including `BD`, `BN`, `BT`, `HK`, `ID`, `JM`, `KE`, `LK`, `MO`, `MY`,
`NP`, `PK`, `SG`, `TH`, `TZ`, `UG`, `ZW` and the other codes in
`LEFT_HAND_TRAFFIC`). Mile-distance countries among the remainder
include `BS`, `BZ`, `KY`, `LR`, `MM`, `WS` and the other codes in
`MILE_DISTANCE_COUNTRIES`. Those two lists are policy, not a claim
that every remaining country’s speed statute has been read.

For each remaining country, before Done:

- confirm driving side and units against the national highway code;
- confirm motorcycle motorway access;
- confirm camera-alert law;
- confirm whether an official fuel or charger feed exists;
- write the readiness note.

---

## Cross-cutting product rules

These apply in every wave.

- **Signs win.** Generic limits in this matrix are for research and for
  explaining a missing tag. They are never written onto an untagged
  road.
- **Motorcycle ≠ car** where the statute differs: Bulgaria, Turkey,
  India, Thailand, Japan mopeds, Portugal sidecar machines, Greece
  ≤125 cm³ (Verify).
- **A prefix is not a toll.** Spanish `AP-`, French *autoroute*,
  Italian *autostrada* and Mexican *cuota* each need a current toll
  source.
- **A neighbouring country’s camera policy does not travel.** France
  Prohibited, Spain Fixed only, Germany Prohibited, UK Allowed.
- **Fuel grade is local.** UK unleaded is E10; Spanish ordinary petrol
  is E5; Germany sells both E5 and E10.
- **Live traffic stays UK-only** until a country feed is chosen and
  documented, as France and Spain already record.

## Suggested execution order inside a wave

1. Jurisdiction geometry and border tests.
2. Units, driving side, roundabout symbols.
3. Speed-limit display (mapped only).
4. Camera policy gate.
5. Motorcycle access restrictions that change routing.
6. Offline fuel/charger locations.
7. Optional official price feed, relay-only, off until enabled.
8. Readiness note, Ride Lab or field check, close every Verify cell.
