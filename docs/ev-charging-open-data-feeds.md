# UK public charging open-data feed register

Research date: **11 October 2026**, Europe/London. Weev access-route review: **13 October 2026**. Live audit, mailbox follow-up and open-feed expansion: **27 December 2026**. Refs #970; parent #969.
Companion to [the charging-data decision](fuel-and-charging-data-decision.md#chargers).

This register records **68 network, platform and legacy-name entries**, including
all the names in the issue, with aliases combined where appropriate. It identifies
19 anonymously working locations samples. It is a verified record of the
observations below, **not a verified census of every current legal CPO**, nor a
certification that any feed meets every statutory requirement.

## Method and source selection

1. Start with the issue's operator names, the
   [OSM UK charging-data page](https://wiki.openstreetmap.org/wiki/EV_charge_points_in_the_United_Kingdom)
   and [Zapmap's public network list](https://www.zapmap.com/ev-guides/public-charging-point-networks)
   for **names only**. No Zapmap locations, prices, counts or other dataset was
   copied. Search operator websites for open data, OCPI and PCPR publications;
   follow their documented providers and add smaller, regional and host-operated
   networks. OSM is a lead, not proof of current access; its reviewed revision was
   dated 30 August 2025.
2. Review the latest available
   [DfT infrastructure statistics, 1 July 2026](https://www.gov.uk/government/statistics/electric-vehicle-charging-infrastructure-statistics-1-july-2026/public-electric-vehicle-charging-infrastructure-statistics-1-july-2026).
   Its EVSE/device statistics are not a complete named-CPO or physical-site
   census. No device counts were converted into sites. Site estimates below come
   only from first-party statements or the sampled feed's Location count.
3. Prefer the operator's own publication; distinguish provider documentation,
   third-party access reports and a live HTTP observation. For entries without a
   feed, the linked site and targeted searches are the evidence boundary.
   `not-published` means **no statutory endpoint located in the reviewed sources**,
   not that the operator has no data or is breaching the law.
4. Use the bounded standard-library probe below, with no credentials: at most two
   feed requests per entry, a 20-second socket timeout, a read deadline, and
   `User-Agent: TailEndCharlie-feed-register/1.0 (+https://tailendcharlie.app)`.
   A published versions URL would be checked first, then one locations page with
   `limit=1` (Monta uses `per_page=1`). No reviewed source supplied a versions URL,
   so none was guessed and no protocol version was negotiated. Documented OCPI
   versions and API-path versions are labelled separately.
5. Read at most **64 KiB per response**, below the requested 2 MB ceiling. Skip
   bodies whose Content-Length exceeds that cap and compressed bodies. Never
   follow pagination, fetch individual EVSEs, download a bulk archive,
   retry, or automatically follow redirects. The six Eco-Movement entries each
   used two requests: the documented path returned 307, then the separately
   documented trailing-slash path returned 401. Seven open entries also received one separately documented tariff-page request
   with `limit=1`; all other sampled entries used one request.
   **31 feed requests across 18 entries**, still at most two per entry; other entries have no
   live feed observation. Website/document retrieval is separate from these feed
   requests. No saved responses, station records or personal addresses are included.
6. Record sanitized metadata only: HTTP codes, offered versions, module names,
   field-presence evidence, total-count and pagination-presence flags. The initial anonymous research made no account registrations or authenticated
   requests. Later operator-authorized access work is distinguished below; the
   request text remains reusable templates rather than a current submission log.

[Regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
requires reference and availability data to be open, with changes to availability
reflected within 30 seconds. Its no-terms requirement concerns **use of the data**.
The [government guidance](https://www.gov.uk/government/publications/the-public-charge-point-regulations-2023-guidance/public-charge-point-regulations-2023-guidance)
allows access-management terms such as API authentication and rate limits, while
restricting terms on reuse. Consequently, a key or access agreement alone is not
classified here as non-compliance. The guidance also describes OCPI 2.2.1 data
requirements and the reference-only exception for equipment incapable of reporting
availability. This review records terms for follow-up, not a legal determination.
The [National Chargepoint Registry was withdrawn on 28 November 2024](https://www.gov.uk/guidance/find-and-use-data-on-public-electric-vehicle-chargepoints).

## Outcomes

These counts are mutually exclusive **register-entry counts**, not sums of legal
operators or independent datasets. Seven entries describe platforms/host networks,
and two are legacy names (EVC, now ROAM Charging; and ZeroNet); the other 59 are
network entries. Networks can overlap.

| Outcome | Entries | Interpretation |
| --- | ---: | --- |
| `open-and-working` | 19 | Anonymous HTTP 200 with working UK Location observations; no completeness claim |
| `needs-key` | 24 | Key, login, or access-request route; includes active authenticated feeds and pending requests |
| `basic-auth` | 1 | Osprey: Basic authentication verified and collecting in production |
| `published-but-failing` | 0 | MFG EV Power recovered on 27 December 2026 |
| `not-published` | 21 | No verified statutory feed URL found within reviewed sources |
| `published-not-sampled` | 3 | Publication exists, but format or bulk delivery prevents OCPI ingestion without bespoke support |
| **Total** | **68** | |

The sixth category prevents bulk-only publications, non-OCPI schemas and
unresolved publication links from being misleadingly called failed APIs.

- **Working anonymous samples (19):** 3ti / Papilio (five active Fuuse sites), Amey EV Charging (Trafford, Manchester and Walsall), Arnold Clark Charge, BrightGreen, char.gy, ChargePlace Scotland, Clenergy EV, EV Dot (BMM Networks), Evolt Network (SWARCO E.Connect), GeniePoint (Equans — reachable from a residential IP; HTTP 403 from the collector host), Go Zero, Mer, MFG EV Power, Monta, Park & Recharge, PoGo Charge, ROAM Charging (formerly EVC), ScottishPower Recharge and Urban Fox.
- **Key/access routes (24):** Active authenticated production feeds: Allego, Blink, ChargePoint CMS, Evology, EVYVE, Fastned, GRIDSERVE, IONITY, Shell Recharge (now consolidating ubitricity) and Source EV (plus Osprey via Basic auth). Retired duplicate token: ubitricity (HTTP 401 after Eco-Movement merged its estate into Shell Recharge). Onboarding in progress: InstaVolt (OCPI 2.1.1 credentials handshake complete / Token C stored; awaiting missing `x-api-key`). Pending requests/access routes: Believ, BP Pulse, Connected Kerb, ESB Energy / ecars, EVPoint, EZO (EasyGo), Lidl, Pod (Pod Point), RAW Charging, Sainsbury's Smart Charge, Weev and Zest.
- **Published but not sampled (3):** JOLT (Reference Data API uses a query-string `apiKey` and omits top-level location IDs), Qwello (custom non-OCPI `groupsFull`/`groupsStatus` schema) and Wenea (bulk ZIP; support escalated the paginated API request on 12 November 2026).

## Register

The table is generated from [feeds.toml](../tools/charging/feeds.toml); an offline
unit test checks every cell and the row order. `unknown` means unverified,
`documented` means asserted in source documentation, `observed` means present in
one sampled Location or separately labelled Tariff, and `not-observed` means
absent from that one sample only.
`references-only` means connector tariff IDs, **not a verified per-kWh price**.
Five separate tariff samples expose numeric ENERGY prices; these have not been
joined to the sampled Locations or converted to rider-facing pence/kWh. Modules
are documented publications, not a discovered OCPI module list. An empty EVSE
array can produce a working Location sample with no status observation.

A blank endpoint means none verified. A portal root or ZIP URL is labelled in the
notes; it is not automatically a probe target. `auth=unknown` does not imply
anonymous access. Counts from `X-Total-Count` are Location-object estimates,
not deduplicated physical sites; Be.EV's 600 is its published lower bound.

<!-- register:start -->
| Operator | Open-data page | Feed base URL | Format / OCPI | Modules (documented) | EVSE status | kWh tariffs | Auth | Terms | Sites approx | Checked / result | Sources |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| [3ti / Papilio](https://3ti.co.uk/) | [Page](https://3ti.co.uk/3ti-public-charge-points/) | [https://api.fuuse.io/opendata/](https://api.fuuse.io/opendata/) | OCPI-shaped JSON (site-specific) / unknown | locations, tariffs | observed | not-observed (separate tariff sample); location references-only | none | Not found | 6 | 2026-12-27: open-and-working; Replaced retired site UUID (HTTP 204) with 5 active Fuuse site endpoints published on operator page; Raigmore, Riverbridge and Salford verified HTTP 200 | [1](https://3ti.co.uk/) [2](https://3ti.co.uk/3ti-public-charge-points/) |
| [Allego](https://www.allego.eu/) | [Page](https://www.allego.eu/charge-point-data/) | [https://open-chargepoints.com/api/ocpi/cpo/2.2.1/](https://open-chargepoints.com/api/ocpi/cpo/2.2.1/) | OCPI JSON / 2.2.1 (URL; guide calls it 2.2) | locations, tariffs, statuses | unknown | unknown | emailed-key | Request form and UK GDPR notice | unknown | 2026-10-19: needs-key; Eco-Movement issued an access token 2026-10-19 by 1Password share; credential loaded, not yet sampled | [1](https://www.allego.eu/charge-point-data/) |
| [Amey EV Charging](https://evc.amey.co.uk/charging) | [Page](https://evc.amey.co.uk/open-data-access) | [https://api.fuuse.io/opendata/](https://api.fuuse.io/opendata/) | OCPI-shaped JSON / unknown | locations, tariffs | observed | references-only | none | No feed-specific acceptance shown on publication page | 47 | 2026-12-27: open-and-working; Published Fuuse links for Trafford (HTTP 200, X-Total-Count 47 from collector host), Manchester and Walsall | [1](https://evc.amey.co.uk/charging) [2](https://evc.amey.co.uk/open-data-access) |
| [APCOA Charging](https://www.apcoa.co.uk/ev-charging/) | — | — | unknown / unknown | unknown | unknown | unknown | unknown | Not found | unknown | 2026-10-11: not-published; No statutory feed URL found in reviewed sources; no feed request | [1](https://www.apcoa.co.uk/ev-charging/) |
| [Applegreen Electric](https://www.applegreenfastcharge.com/) | — | — | unknown / unknown | unknown | unknown | unknown | unknown | Not found | unknown | 2026-10-11: not-published; No statutory feed URL found in reviewed sources; no feed request | [1](https://www.applegreenfastcharge.com/) |
| [Arnold Clark Charge](https://www.arnoldclark.com/charge) | [Page](https://www.arnoldclark.com/charge) | [https://api.fuuse.io/opendata/e6397b95-1624-49cd-824d-ab2f9dfe7294/](https://api.fuuse.io/opendata/e6397b95-1624-49cd-824d-ab2f9dfe7294/) | OCPI-shaped JSON / unknown | locations, tariffs | observed | not-observed | none | No feed-specific acceptance shown on publication page | 126 | 2026-10-11: open-and-working; HTTP 200; one-location-observed; X-Total-Count 126; Link present | [1](https://www.arnoldclark.com/charge) |
| [Be.EV](https://be-ev.co.uk/) | [Page](https://be-ev.co.uk/public-charge-point-regulations/) | — | unknown / unknown | unknown | unknown | unknown | unknown | Not found | 680 | 2026-12-27: not-published; No statutory feed URL found in reviewed sources; runs on Fuuse and acquired Mer UK public network in Feb 2026 | [1](https://be-ev.co.uk/) [2](https://be-ev.co.uk/public-charge-point-regulations/) [3](https://fuuse.io/be-ev) [4](https://be-ev.co.uk/about-us/news/beev-triples-footprint-with-acquisition-of-mer-s-uk-public-charging-network/) |
| [Believ (Liberty Charge)](https://www.believ.com/) | [Page](https://www.believ.com/open-data/) | [https://api.believ.com/](https://api.believ.com/) | Custom JSON EVSE lookup / unknown | evses (embedded location and tariffs) | observed (authenticated single EVSE) | observed (numeric ENERGY price; single EVSE) | token | Developer portal registration/login; larger-data request form | unknown | 2026-10-16: needs-key; Account verified 2026-10-16; credentials not generated because the API cannot enumerate the network | [1](https://www.believ.com/open-data/) [2](https://api.believ.com/) [3](https://www.believ.com/press-releases/liberty-charge-rebrands-to-believ/) [4](https://api.believ.com/register) [5](https://api.believ.com/doc) |
| [Blink (EB Charging / Electric Blue)](https://blinkcharging.com/en-gb) | [Page](https://blinkcharging.com/en-gb/getintouch/blink-open-data-request) | [https://open-chargepoints.com/api/ocpi/cpo/2.2.1/](https://open-chargepoints.com/api/ocpi/cpo/2.2.1/) | OCPI JSON / 2.2.1 (URL; guide calls it 2.2) | locations, tariffs, statuses | unknown | unknown | emailed-key | Request form; sharing personal data with Eco-Movement disclosed | unknown | 2026-10-16: needs-key; Eco-Movement issued an access token 2026-10-12 by 1Password share; credential not yet loaded or sampled | [1](https://blinkcharging.com/en-gb/getintouch/blink-open-data-request) [2](https://developers.eco-movement.com/docs/eco-movement-pcpr-api-user-guide) [3](https://developers.eco-movement.com/reference/get-all-locations-pcpr-api) [4](https://ir.blinkcharging.com/sec-filings/all-sec-filings/content/0001493152-22-011169/0001493152-22-011169.pdf) [5](https://developers.eco-movement.com/reference/getting-started-data-api) [6](https://developers.eco-movement.com/reference/get-tariffs-pcpr-api) [7](https://developers.eco-movement.com/reference/get-statuses-pcpr-api) |
| [BP Pulse](https://www.bppulse.co.uk/) | [Page](https://www.bppulse.co.uk/help-centre/charging/faq/public-charge-point-regulations) | [https://open-chargepoints.com/api/ocpi/cpo/2.2.1/](https://open-chargepoints.com/api/ocpi/cpo/2.2.1/) | OCPI JSON / 2.2.1 (URL; guide calls it 2.2) | locations, tariffs, statuses | unknown | unknown | emailed-key | Not found | unknown | 2026-10-11: needs-key; HTTP 307/401; http-error | [1](https://www.bppulse.co.uk/help-centre/charging/faq/public-charge-point-regulations) [2](https://developers.eco-movement.com/docs/eco-movement-pcpr-api-user-guide) [3](https://developers.eco-movement.com/reference/get-all-locations-pcpr-api) [4](https://wiki.openstreetmap.org/wiki/EV_charge_points_in_the_United_Kingdom) [5](https://www.bppulse.com/en-gb/help-and-support/contact) [6](https://developers.eco-movement.com/reference/getting-started-data-api) [7](https://developers.eco-movement.com/reference/get-tariffs-pcpr-api) [8](https://developers.eco-movement.com/reference/get-statuses-pcpr-api) |
| [BrightGreen](https://bright.green/) | [Page](https://bright.green/open-data/) | [https://connect.bright.green/ocpp/](https://connect.bright.green/ocpp/) | OCPI-shaped JSON / unknown | locations, tariffs | not-observed | observed | none | No feed-specific acceptance shown on publication page | 8 | 2026-12-27: open-and-working; HTTP 200 from collector host; 15 locations (8 UK normalizable) and 12 tariffs (11 unconditional GBP ENERGY with explicit 20% VAT) | [1](https://bright.green/open-data/) |
| [char.gy](https://char.gy/) | [Page](https://help.char.gy/support/solutions/articles/77000576948-public-charge-point-regulations-2023) | [https://char.gy/open-ocpi/](https://char.gy/open-ocpi/) | OCPI-shaped JSON / unknown | locations, tariffs | not-observed | observed | none | No feed-specific acceptance shown on publication page | 5962 | 2026-10-11: open-and-working; HTTP 200; one-location-observed; X-Total-Count 5962; Link present | [1](https://help.char.gy/support/solutions/articles/77000576948-public-charge-point-regulations-2023) |
| [ChargeMyStreet](https://chargemystreet.co.uk/) | — | — | unknown / unknown | unknown | unknown | unknown | unknown | Not found | unknown | 2026-10-11: not-published; No statutory feed URL found in reviewed sources; no feed request | [1](https://chargemystreet.co.uk/) |
| [ChargePlace Scotland](https://chargeplacescotland.org/) | [Page](https://chargeplacescotland.org/network-performance-2/) | [https://info.smartcharging.uk/public_feed/locations/2463](https://info.smartcharging.uk/public_feed/locations/2463) | OCPI-shaped JSON / unknown | locations, tariffs | observed | observed | none | No feed-specific acceptance shown on publication page | 1479 | 2026-10-11: open-and-working; HTTP 200; one-location-observed; X-Total-Count 1479 | [1](https://chargeplacescotland.org/network-performance-2/) |
| [ChargePoint CMS (platform networks)](https://www.chargepoint.com/en-gb) | [Page](https://www.chargepoint.com/en-gb/blog/navigating-uk-public-charging-regulations-guide-charge-point-operators) | [https://open-chargepoints.com/api/ocpi/cpo/2.2.1/](https://open-chargepoints.com/api/ocpi/cpo/2.2.1/) | OCPI JSON / 2.2.1 (URL; guide calls it 2.2) | locations, tariffs, statuses | observed | references-only | emailed-key | Not found | 327 | 2026-10-16: needs-key; Eco-Movement issued an access token 2026-10-12 by 1Password share; credential not yet loaded or sampled | [1](https://www.chargepoint.com/en-gb/blog/navigating-uk-public-charging-regulations-guide-charge-point-operators) [2](https://docs.google.com/forms/d/e/1FAIpQLSeJ9Z3dyMdsBjaQ3pj9F3aOAXE4jstoHFBxwVq3wxs5lU5JLg/viewform) [3](https://developers.eco-movement.com/reference/getting-started-data-api) [4](https://developers.eco-movement.com/reference/get-tariffs-pcpr-api) [5](https://developers.eco-movement.com/reference/get-statuses-pcpr-api) |
| [CityEV / EVopencard (platform networks)](https://cityev.net/) | — | — | unknown / unknown | unknown | unknown | unknown | unknown | Not found | unknown | 2026-10-11: not-published; No statutory feed URL found in reviewed sources; no feed request | [1](https://cityev.net/faqs/) [2](https://cityev.net/evopencard-app/) |
| [Clenergy EV](https://www.clenergy-ev.com/) | [Page](https://www.clenergy-ev.com/open-data/) | [https://api.clenergy.online/development/pcpr/](https://api.clenergy.online/development/pcpr/) | OCPI-shaped JSON / unknown | locations, tariffs | observed | references-only | none | No feed-specific acceptance shown on publication page | 1401 | 2026-12-27: open-and-working; HTTP 200 unpaged 2.24 MB from collector host; 1411 locations (1401 UK normalizable) with EVSE status and tariff refs; 130 tariffs without VAT field | [1](https://www.clenergy-ev.com/open-data/) |
| [Connected Kerb](https://connectedkerb.com/) | [Page](https://api.cpms.connectedkerb.co.uk/api-docs) | [https://api.cpms.connectedkerb.co.uk/](https://api.cpms.connectedkerb.co.uk/) | OCPI-like JSON (charging-pools and tariffs) / 2.2.1 (path) | locations, tariffs | unknown | unknown | emailed-key | Not found | unknown | 2026-12-27: needs-key; Emailed access request yields token for api.cpms.connectedkerb.co.uk charging-pools and tariffs API; request pending | [1](https://connectedkerb.com/) [2](https://api.cpms.connectedkerb.co.uk/api-docs) [3](https://wiki.openstreetmap.org/wiki/EV_charge_points_in_the_United_Kingdom) |
| [Dragon Charging](https://dragoncharging.co.uk/) | — | — | unknown / unknown | unknown | unknown | unknown | unknown | Not found | unknown | 2026-10-11: not-published; No statutory feed URL found in reviewed sources; no feed request | [1](https://dragoncharging.co.uk/) |
| [E.ON Drive](https://www.eonenergy.com/electric-vehicle-charging.html) | — | — | unknown / unknown | unknown | unknown | unknown | unknown | Not found | unknown | 2026-10-11: not-published; No statutory feed URL found in reviewed sources; no feed request | [1](https://www.eonenergy.com/electric-vehicle-charging.html) |
| [ESB Energy / ESB ecars (UK and NI)](https://www.esbenergy.co.uk/ev) | [Page](https://www.esbenergy.co.uk/ev) | [https://open-chargepoints.com/api/ocpi/cpo/2.2.1/](https://open-chargepoints.com/api/ocpi/cpo/2.2.1/) | OCPI JSON / 2.2.1 (URL; guide calls it 2.2) | locations, tariffs, statuses | unknown | unknown | emailed-key | Request form; sharing personal data with Eco-Movement disclosed | unknown | 2026-12-27: needs-key; Verified PCPR Data Request Google Form on esbenergy.co.uk/ev routes to Eco-Movement; token not yet requested | [1](https://www.esbenergy.co.uk/ev) [2](https://docs.google.com/forms/d/e/1FAIpQLSfAe5GBI7djZfhpr-yq1QBpb6oSs2dF1rG4SxIYK7rj9AVnHw/viewform) |
| [EV Dot (BMM Networks)](https://www.bmmnetworks.co.uk/) | [Page](https://www.bmmnetworks.co.uk/open-data/) | [https://api.evdot.clenergy.online/development/pcpr/](https://api.evdot.clenergy.online/development/pcpr/) | OCPI-shaped JSON / unknown | locations, tariffs | observed | references-only | none | No feed-specific acceptance shown on publication page | 118 | 2026-12-27: open-and-working; HTTP 200 unpaged 208 KB from collector host; 118 UK normalizable locations with EVSE status and tariff refs; 10 tariffs without VAT field | [1](https://www.bmmnetworks.co.uk/open-data/) |
| [EVC](https://www.evc.co.uk/) | — | — | unknown / unknown | unknown | unknown | unknown | unknown | Not found | unknown | 2026-12-27: not-published; Rebranded to ROAM Charging (covered by roam feed at data.evc.ninja) | [1](https://www.evc.co.uk/) [2](https://www.roamcharging.com/news/evc-is-now-roam) |
| [Evology](https://evologyparking.com/) | [Page](https://evologyparking.com/open-data/) | [https://opendata.evologyparking.com/evcharging/](https://opendata.evologyparking.com/evcharging/) | OCPI-shaped JSON / unknown | locations | observed | references-only | emailed-key | Submission accepts Privacy Policy and Terms and Conditions and processing for the enquiry | 15 | 2026-10-28: needs-key; Issued token verified: HTTP 200; 15 UK Location objects with EVSE status and tariff references; 110051 bytes; no total-count or pagination header | [1](https://evologyparking.com/open-data/) |
| [Evolt Network (SWARCO E.Connect)](https://evoltnetwork.co.uk/) | [Page](https://evoltnetwork.co.uk/faqs/) | [https://info.smartcharging.uk/public_feed/locations/3666](https://info.smartcharging.uk/public_feed/locations/3666) | OCPI-shaped JSON / unknown | locations, tariffs | observed | observed | none | No feed-specific acceptance shown on publication page | 710 | 2026-10-11: open-and-working; HTTP 200; one-location-observed; X-Total-Count 710 | [1](https://evoltnetwork.co.uk/faqs/) |
| [EVPoint / EG on the move](https://www.eg-otm.com/ev-charging/) | [Page](https://www.chargepoint.com/en-gb/blog/navigating-uk-public-charging-regulations-guide-charge-point-operators) | — | unknown / unknown | unknown | unknown | unknown | unknown | Request form; access and reuse conditions not verified | unknown | 2026-10-11: needs-key; ChargePoint request form explicitly lists this network; endpoint and credentials pending | [1](https://www.eg-otm.com/ev-charging/) [2](https://www.chargepoint.com/en-gb/blog/navigating-uk-public-charging-regulations-guide-charge-point-operators) [3](https://docs.google.com/forms/d/e/1FAIpQLSeJ9Z3dyMdsBjaQ3pj9F3aOAXE4jstoHFBxwVq3wxs5lU5JLg/viewform) |
| [EVYVE](https://evyve.co.uk/) | [Page](https://evyve.co.uk/) | [https://open-chargepoints.com/api/ocpi/cpo/2.2.1/](https://open-chargepoints.com/api/ocpi/cpo/2.2.1/) | OCPI JSON / 2.2.1 (URL; guide calls it 2.2) | locations, tariffs, statuses | observed | numeric ENERGY observed (separate sample; not joined) | emailed-key | Request form; data-use conditions not stated on homepage | 223 | 2026-10-15: needs-key; Location/status verified 13 October; tariff sample 15 October HTTP 307 then 200; numeric GBP ENERGY price with explicit VAT; tariff count 15; connector join not verified | [1](https://evyve.co.uk/) [2](https://developers.eco-movement.com/docs/eco-movement-pcpr-api-user-guide) [3](https://developers.eco-movement.com/reference/get-all-locations-pcpr-api) [4](https://developers.eco-movement.com/reference/getting-started-data-api) [5](https://developers.eco-movement.com/reference/get-tariffs-pcpr-api) [6](https://developers.eco-movement.com/reference/get-statuses-pcpr-api) |
| [EZO (EasyGo)](https://ezo.co.uk/) | [Page](https://ezo.co.uk/regulations-compliance/) | [https://open-chargepoints.com/api/ocpi/cpo/2.2.1/](https://open-chargepoints.com/api/ocpi/cpo/2.2.1/) | OCPI JSON / 2.2.1 (URL; guide calls it 2.2) | locations, tariffs, statuses | unknown | unknown | emailed-key | Request form; sharing personal data with Eco-Movement disclosed | unknown | 2026-12-27: needs-key; Verified PCPR Data Request Google Form on ezo.co.uk/regulations-compliance/ routes to Eco-Movement; token not yet requested | [1](https://ezo.co.uk/news/ezo-begins-rollout-in-scotland/) [2](https://scotlandchargers.ezo.co.uk/infrastructure-faqs) [3](https://ezo.co.uk/regulations-compliance/) [4](https://docs.google.com/forms/d/e/1FAIpQLSepF9L_17D1xBib2vG3KTekh95PFWQQhr6QTA9E9T87pjr4dQ/viewform) |
| [Fastned](https://www.fastnedcharging.com/en-gb) | [Page](https://www.fastnedcharging.com/en-gb/uk-open-data) | [https://uk-public.api.fastned.nl/uk-public/ocpi/cpo/2.2.1/](https://uk-public.api.fastned.nl/uk-public/ocpi/cpo/2.2.1/) | OCPI JSON / 2.2.1d2 (access email) | locations, tariffs | observed | observed (separate tariff sample; not location-matched) | emailed-key | Fair-use policy: attribution, adapted-data notice, revocable licence, indemnity; access implies agreement | 42 | 2026-10-11: needs-key; Authenticated locations and tariffs HTTP 200; one Location with status and tariff IDs; separate numeric ENERGY tariff; Location count 42 and Link present | [1](https://www.fastnedcharging.com/en-gb/uk-open-data) [2](https://form.typeform.com/to/y9Adcjqe) |
| [FOR EV](https://forev.co.uk/) | — | — | unknown / unknown | unknown | unknown | unknown | unknown | Not found | unknown | 2026-10-11: not-published; No statutory feed URL found in reviewed sources; no feed request | [1](https://forev.co.uk/) |
| [Fuuse (platform networks)](https://fuuse.io/) | [Page](https://fuuse.io/blog/public-charge-point-regulations) | — | OCPI-shaped JSON (tenant dependent) / unknown | locations, tariffs | unknown | unknown | unknown | Not found | unknown | 2026-10-11: not-published; No statutory feed URL found in reviewed sources; no feed request | [1](https://fuuse.io/blog/public-charge-point-regulations) [2](https://content.fuuse.io/hubfs/User%20Guides%20and%20Onboarding%20Support/Customer%20Journeys%20-%20F-MK-0066-V2.pdf) [3](https://content.fuuse.io/hubfs/User%20Guides%20and%20Onboarding%20Support/Customer%20Journeys%20-%20F-MK-0066-V2.pdf) |
| [GeniePoint (Equans)](https://www.equans.co.uk/drivers-geniepoint) | [Page](https://www.equans.co.uk/drivers-geniepoint/open-data) | [https://opendata.geniepoint.co.uk/](https://opendata.geniepoint.co.uk/) | OCPI-shaped JSON / unknown | locations, tariffs | observed | references-only | none | No feed-specific acceptance shown on publication page | 306 | 2026-10-11: open-and-working; HTTP 200; one Location with EVSE status and tariff IDs | [1](https://www.equans.co.uk/drivers-geniepoint/open-data) [2](https://drivers.geniepoint.co.uk/open-data) |
| [Go Zero](https://www.gozerocharge.com/) | [Page](https://cpo-data.gozerocharge.network/) | [https://ocpi.gozerocharge.com/api/v1/ocpi/](https://ocpi.gozerocharge.com/api/v1/ocpi/) | OCPI JSON / 2.2.1 (locations path) | locations, tariffs | observed | references-only | none | No feed-specific acceptance shown on publication page | 55 | 2026-12-27: open-and-working; HTTP 200 from collector host; X-Total-Count 55 with Link pagination; EVSE status and time-restricted tariffs observed | [1](https://www.gozerocharge.com/) [2](https://cpo-data.gozerocharge.network/) |
| [GRIDSERVE (Electric Highway)](https://www.gridserve.com/) | [Page](https://www.gridserve.com/open-data/) | [https://api.gridserve.com/ocpi/v1/](https://api.gridserve.com/ocpi/v1/) | OCPI 2.2.1 Location objects as a bare JSON array (no envelope) / unknown | locations | documented | documented | emailed-key | API/fair-use acceptance required; terms assert data IP/confidentiality and restrictions; clarify statutory reuse rights | unknown | 2026-10-16: needs-key; Authenticated HTTP 200; whole network in one 2.0 MB bare array (237 locations, 2710 EVSEs, tariff_ids on every connector); limit/offset ignored; collecting ok in production 2026-10-16 | [1](https://www.gridserve.com/open-data/) [2](https://www.gridserve.com/wp-content/uploads/2024/11/GRIDSERVE-PCPR-API-Developer-Documentation.pdf) [3](https://www.gridserve.com/wp-content/uploads/2024/11/GRIDSERVE-PCPR-Open-Data-Onboarding-Information.pdf) [4](https://www.gridserve.com/ecotricity-completes-electric-highway-sale-to-gridserve/) [5](https://www.gridserve.com/legal-area/open-data-api-terms-and-conditions/) |
| [InstaVolt](https://instavolt.co.uk/) | [Page](https://instavolt.co.uk/public-charge-point-regulation-data/) | [https://emsp-data-aggregator.prod.emsp.instavolt.co.uk/data-aggregator/emsp/](https://emsp-data-aggregator.prod.emsp.instavolt.co.uk/data-aggregator/emsp/) | OCPI JSON / 2.1.1 (negotiated via /versions) | locations, credentials | unknown | unknown | emailed-key | Signed Open Data Agreement (12-month term); OGL reuse for Open Data | unknown | 2026-12-27: needs-key; Signed agreement returned 2026-10-16; Token A received 2026-11-02; OCPI 2.1.1 /versions, /2.1.1 and POST /credentials succeeded (Token C stored), but /2.1.1/locations returns HTTP 401 pending missing x-api-key header from InstaVolt | [1](https://instavolt.co.uk/public-charge-point-regulation-data/) |
| [IONITY](https://www.ionity.eu/) | [Page](https://www.ionity.eu/open-data-request) | [https://open-chargepoints.com/api/ocpi/cpo/2.2.1/](https://open-chargepoints.com/api/ocpi/cpo/2.2.1/) | OCPI JSON / 2.2.1 (URL; guide calls it 2.2) | locations, tariffs, statuses | observed | numeric ENERGY observed (separate sample; not joined) | emailed-key | Request form and personal-data processing notice | 83 | 2026-10-15: needs-key; Location/status verified 13 October; tariff sample 15 October HTTP 307 then 200; numeric GBP ENERGY price with explicit VAT; tariff count 4; connector join not verified | [1](https://www.ionity.eu/open-data-request) [2](https://developers.eco-movement.com/docs/eco-movement-pcpr-api-user-guide) [3](https://developers.eco-movement.com/reference/get-all-locations-pcpr-api) [4](https://developers.eco-movement.com/reference/getting-started-data-api) [5](https://developers.eco-movement.com/reference/get-tariffs-pcpr-api) [6](https://developers.eco-movement.com/reference/get-statuses-pcpr-api) |
| [Joju Charging](https://www.jojusolar.co.uk/) | — | — | unknown / unknown | unknown | unknown | unknown | unknown | Not found | unknown | 2026-10-11: not-published; No statutory feed URL found in reviewed sources; no feed request | [1](https://www.jojusolar.co.uk/a-10-million-kwh-milestone-joju-and-mer-ev-charging/) [2](https://play.google.com/store/apps/details?id=com.jojucharging) |
| [JOLT](https://joltcharge.com/uk/) | [Page](https://support.joltcharge.com/hc/en-gb/articles/27955558493207-UK-Public-Charge-Point-Regulations-Open-Data-Request) | [https://api.joltcharge.com/v1/uk/public/](https://api.joltcharge.com/v1/uk/public/) | Custom OCPI-like JSON (locations array; lowercase status; query apiKey) / unknown | locations, tariffs | observed | references-only | token | Public Reference Data API article; extended open data by email request | 65 | 2026-12-27: published-not-sampled; Published help article exposes Reference Data API (65 UK locations, 104 KB) via query apiKey; omits top-level location id and uses lowercase status | [1](https://joltcharge.com/uk/) [2](https://support.joltcharge.com/hc/en-gb/articles/27955558493207-UK-Public-Charge-Point-Regulations-Open-Data-Request) |
| [Lidl](https://www.lidl.co.uk/c/electric-vehicle-charging/s10022527) | [Page](https://www.chargepoint.com/en-gb/blog/navigating-uk-public-charging-regulations-guide-charge-point-operators) | — | unknown / unknown | unknown | unknown | unknown | unknown | Request form; access and reuse conditions not verified | unknown | 2026-10-11: needs-key; ChargePoint request form explicitly lists this network; endpoint and credentials pending | [1](https://www.lidl.co.uk/c/electric-vehicle-charging/s10022527) [2](https://www.chargepoint.com/en-gb/blog/navigating-uk-public-charging-regulations-guide-charge-point-operators) [3](https://docs.google.com/forms/d/e/1FAIpQLSeJ9Z3dyMdsBjaQ3pj9F3aOAXE4jstoHFBxwVq3wxs5lU5JLg/viewform) |
| [Mer](https://uk.mer.eco/) | [Page](https://uk.mer.eco/live-charge-point-data/) | [https://uk.mer.eco/wp-json/ozev/v1/](https://uk.mer.eco/wp-json/ozev/v1/) | Nested OCPI 2.2.1 JSON (data.locations and data.tariffs) / 2.2.1 | locations, tariffs | observed | references-only | none | No feed-specific acceptance shown on publication page | 180 | 2026-12-27: open-and-working; HTTP 200 from collector host; 764 KB combined envelope with 180 UK normalizable locations and 61 tariffs | [1](https://uk.mer.eco/) [2](https://uk.mer.eco/live-charge-point-data/) |
| [MFG EV Power](https://www.motorfuelgroup.com/) | [Page](https://www.motorfuelgroup.com/ev-power/) | [https://opendata.motorfuelgroup.net/](https://opendata.motorfuelgroup.net/) | OCPI-shaped JSON / unknown | locations, tariffs | observed | observed | none | No feed-specific acceptance shown on publication page | 608 | 2026-12-27: open-and-working; HTTP 200 unpaged 2.05 MB from collector host; 608 UK normalizable locations with EVSE status and tariff refs; 3 GBP ENERGY tariffs with explicit 20% VAT | [1](https://www.motorfuelgroup.com/ev-power/) |
| [Monta (platform networks)](https://monta.com/uk/) | [Page](https://docs.public-api.monta.com/reference/get-open-data-locations) | [https://public-api.monta.com/api/v1/open-data/](https://public-api.monta.com/api/v1/open-data/) | OCPI JSON / 2.2.1 (documented) | locations | observed | references-only | none | Bearer UI shown in API docs, but locations returned anonymously; feed-specific terms unverified | unknown | 2026-12-27: open-and-working; HTTP 200; cursor pagination via meta.pagination.after and has_more verified (previous page= parameter was ignored and repeated page 1) | [1](https://docs.public-api.monta.com/reference/get-open-data-locations) |
| [Osprey](https://www.ospreycharging.co.uk/) | [Page](https://www.ospreycharging.co.uk/post/consumer-charge-point-regulations) | [https://apigw.ospreycharging.co.uk/portal/backend/opendata/](https://apigw.ospreycharging.co.uk/portal/backend/opendata/) | Object with OCPI 2.2.1 locations[] and a non-OCPI camelCase tariffs[] / unknown | locations | unknown | unknown | basic | Not found | unknown | 2026-10-16: basic-auth; Authenticated HTTP 200; whole network in one 1.8 MB object (409 locations, 2813 EVSEs); limit/offset ignored; tariffs not OCPI so not priced; collecting ok in production 2026-10-16 | [1](https://www.ospreycharging.co.uk/post/consumer-charge-point-regulations) [2](https://wiki.openstreetmap.org/wiki/EV_charge_points_in_the_United_Kingdom) |
| [Park & Recharge](https://parkrecharge.com/) | [Page](https://parkrecharge.com/public-charging/) | [https://ocpi.hubeleon.net/ocpi/public/2.2.1/](https://ocpi.hubeleon.net/ocpi/public/2.2.1/) | OCPI JSON / 2.2.1 (URL) | locations, tariffs | observed | observed | none | No registration required per operator page | 304 | 2026-12-27: open-and-working; HTTP 200 from collector host; X-Total-Count 304 locations and 351 tariffs with Link pagination and explicit 20% VAT | [1](https://parkrecharge.com/public-charging/) |
| [Plug-N-Go](https://plug-n-go.com/) | — | — | unknown / unknown | unknown | unknown | unknown | unknown | Not found | unknown | 2026-10-11: not-published; No statutory feed URL found in reviewed sources; no feed request | [1](https://plug-n-go.com/) |
| [Pod (Pod Point)](https://podenergy.com/) | [Page](https://podenergy.com/contact-us) | [https://open-chargepoints.com/api/ocpi/cpo/2.2.1/](https://open-chargepoints.com/api/ocpi/cpo/2.2.1/) | OCPI JSON / 2.2.1 (URL; guide calls it 2.2) | locations, tariffs, statuses | unknown | unknown | emailed-key | Request form; sharing personal data with Eco-Movement disclosed | unknown | 2026-12-27: needs-key; Verified PCPR Data Request Google Form on podenergy.com/contact-us routes to Eco-Movement; token not yet requested | [1](https://podenergy.com/) [2](https://podenergy.com/contact-us) [3](https://docs.google.com/forms/d/e/1FAIpQLScNZ1BAAvtnlg407DU3Xaxqsrvg7kJ5XPsBX9DPQWJMQKTSWA/viewform) |
| [PoGo Charge](https://pogocharge.com/) | [Page](https://pogocharge.com/faqs/) | [https://info.smartcharging.uk/public_feed/locations/4009](https://info.smartcharging.uk/public_feed/locations/4009) | OCPI-shaped JSON / unknown | locations, tariffs | observed | observed | none | No feed-specific acceptance shown on publication page | 161 | 2026-10-11: open-and-working; HTTP 200; one-location-observed; X-Total-Count 161 | [1](https://pogocharge.com/faqs/) |
| [Project EV (platform networks)](https://www.projectev.co.uk/) | — | — | unknown / unknown | unknown | unknown | unknown | unknown | Not found | unknown | 2026-10-11: not-published; No statutory feed URL found in reviewed sources; no feed request | [1](https://www.projectev.co.uk/) |
| [Qwello](https://qwello.uk/) | — | [https://api.qwello.eu/springspinne/v1/](https://api.qwello.eu/springspinne/v1/) | Custom JSON (groupsFull and groupsStatus) / unknown | locations | observed | not-observed | none | Not found | 106 | 2026-12-27: published-not-sampled; HTTP 200 (366 KB) from collector host on custom non-OCPI groupsFull/groupsStatus format; requires custom adapter | [1](https://qwello.uk/) |
| [RAW Charging](https://rawcharging.com/) | [Page](https://www.chargepoint.com/en-gb/blog/navigating-uk-public-charging-regulations-guide-charge-point-operators) | — | unknown / unknown | unknown | unknown | unknown | unknown | Request form; access and reuse conditions not verified | unknown | 2026-10-11: needs-key; ChargePoint request form explicitly lists this network; endpoint and credentials pending | [1](https://rawcharging.com/) [2](https://www.chargepoint.com/en-gb/blog/navigating-uk-public-charging-regulations-guide-charge-point-operators) [3](https://docs.google.com/forms/d/e/1FAIpQLSeJ9Z3dyMdsBjaQ3pj9F3aOAXE4jstoHFBxwVq3wxs5lU5JLg/viewform) |
| [Revive (West of England)](https://travelwest.info/electric-vehicles/charging-points/) | — | — | unknown / unknown | unknown | unknown | unknown | unknown | Not found | unknown | 2026-10-11: not-published; No statutory feed URL found in reviewed sources; no feed request | [1](https://travelwest.info/electric-vehicles/charging-points/) |
| [ROAM Charging](https://www.roamcharging.com/) | [Page](https://www.roamcharging.com/news/evc-is-now-roam) | [https://data.evc.ninja/public/v1/](https://data.evc.ninja/public/v1/) | OCPI JSON / 2.2.1 | locations, tariffs | observed | references-only | none | No feed-specific acceptance shown | 402 | 2026-12-27: open-and-working; HTTP 200 unpaged 1.27 MB from collector host; 402 UK normalizable locations with EVSE status and tariff refs; 736 tariffs without VAT field | [1](https://www.roamcharging.com/) [2](https://www.roamcharging.com/news/evc-is-now-roam) |
| [Sainsbury's Smart Charge](https://smartcharge.co.uk/) | [Page](https://smartcharge.co.uk/faq) | — | unknown / unknown | unknown | unknown | unknown | unknown | Not found | unknown | 2026-10-11: needs-key; Endpoint supplied on request; authentication mechanism unknown | [1](https://smartcharge.co.uk/faq) |
| [ScottishPower Recharge](https://www.scottishpower.co.uk/electric-vehicle-charging) | [Page](https://www.scottishpower.co.uk/electric-vehicle-charging) | [https://api.fuuse.io/opendata/e11a667d-c56a-468f-b8d3-a50b41628292/](https://api.fuuse.io/opendata/e11a667d-c56a-468f-b8d3-a50b41628292/) | OCPI-shaped JSON / unknown | locations, tariffs | observed | references-only | none | No feed-specific acceptance shown on publication page | 65 | 2026-12-27: open-and-working; HTTP 200 from collector host; X-Total-Count 65 locations with Link pagination and EVSE status | [1](https://www.scottishpower.co.uk/electric-vehicle-charging) |
| [Shell Recharge / ubitricity](https://www.shell.co.uk/electric-vehicle-charging.html) | [Page](https://www.shell.co.uk/electric-vehicle-charging/shell-recharge-open-data-request.html) | [https://open-chargepoints.com/api/ocpi/cpo/2.2.1/](https://open-chargepoints.com/api/ocpi/cpo/2.2.1/) | OCPI JSON / 2.2.1 (URL; guide calls it 2.2) | locations, tariffs, statuses | observed | references-only | emailed-key | Contact-details form; data-use terms not displayed in readable page | 12900 | 2026-12-27: needs-key; Authenticated HTTP 200 from collector host; X-Total-Count 12900 (now includes consolidated ubitricity estate) | [1](https://www.shell.co.uk/electric-vehicle-charging/shell-recharge-open-data-request.html) [2](https://developers.eco-movement.com/docs/eco-movement-pcpr-api-user-guide) [3](https://developers.eco-movement.com/reference/get-all-locations-pcpr-api) [4](https://wiki.openstreetmap.org/wiki/EV_charge_points_in_the_United_Kingdom) [5](https://developers.eco-movement.com/reference/getting-started-data-api) [6](https://developers.eco-movement.com/reference/get-tariffs-pcpr-api) [7](https://developers.eco-movement.com/reference/get-statuses-pcpr-api) |
| [ubitricity (Shell group)](https://www.shell.co.uk/electric-vehicle-charging.html) | [Page](https://www.shell.co.uk/electric-vehicle-charging/shell-recharge-open-data-request.html) | [https://open-chargepoints.com/api/ocpi/cpo/2.2.1/](https://open-chargepoints.com/api/ocpi/cpo/2.2.1/) | OCPI JSON / 2.2.1 (URL; guide calls it 2.2) | locations, tariffs, statuses | unknown | unknown | emailed-key | Contact-details form; data-use terms not displayed in readable page | unknown | 2026-12-27: needs-key; Separate ubitricity token returns HTTP 401 since ~2026-12-23 after Eco-Movement merged ubitricity into Shell Recharge (X-Total-Count 12900); removed from collection.toml | [1](https://www.shell.co.uk/electric-vehicle-charging/shell-recharge-open-data-request.html) [2](https://developers.eco-movement.com/docs/eco-movement-pcpr-api-user-guide) [3](https://developers.eco-movement.com/reference/get-all-locations-pcpr-api) [4](https://wiki.openstreetmap.org/wiki/EV_charge_points_in_the_United_Kingdom) [5](https://developers.eco-movement.com/reference/getting-started-data-api) [6](https://developers.eco-movement.com/reference/get-tariffs-pcpr-api) [7](https://developers.eco-movement.com/reference/get-statuses-pcpr-api) |
| [Source EV](https://source-ev.com/) | [Page](https://source-ev.com/legal/request-compliance-data) | [https://open-chargepoints.com/api/ocpi/cpo/2.2.1/](https://open-chargepoints.com/api/ocpi/cpo/2.2.1/) | OCPI JSON / 2.2.1 (URL; guide calls it 2.2) | locations, tariffs, statuses | observed | numeric ENERGY observed (separate sample; not joined) | emailed-key | Form asks for signed agreement and acceptance; OGL-equivalent reuse with attribution | 37 | 2026-10-15: needs-key; Location/status verified 13 October; tariff sample 15 October HTTP 307 then 200; numeric GBP ENERGY price with explicit VAT; tariff count 2; connector join not verified | [1](https://source-ev.com/legal/request-compliance-data) [2](https://developers.eco-movement.com/docs/eco-movement-pcpr-api-user-guide) [3](https://developers.eco-movement.com/reference/get-all-locations-pcpr-api) [4](https://developers.eco-movement.com/reference/getting-started-data-api) [5](https://developers.eco-movement.com/reference/get-tariffs-pcpr-api) [6](https://developers.eco-movement.com/reference/get-statuses-pcpr-api) |
| [SureCharge (FM Conway)](https://www.fmconway.co.uk/our-services/surecharge) | — | — | unknown / unknown | unknown | unknown | unknown | unknown | Not found | unknown | 2026-10-11: not-published; No statutory feed URL found in reviewed sources; no feed request | [1](https://www.fmconway.co.uk/our-services/surecharge) |
| [Tesla Supercharger](https://www.tesla.com/en_gb/supercharger) | — | — | unknown / unknown | unknown | unknown | unknown | unknown | Not found | unknown | 2026-10-11: not-published; No statutory feed URL found in reviewed sources; no feed request | [1](https://www.tesla.com/en_gb/support/charging/supercharging-other-evs) [2](https://wiki.openstreetmap.org/wiki/EV_charge_points_in_the_United_Kingdom) |
| [TotalEnergies Charging Services (Source London)](https://chargingservices.totalenergies.com/) | — | — | unknown / unknown | unknown | unknown | unknown | unknown | Not found | unknown | 2026-10-11: not-published; No statutory feed URL found in reviewed sources; no feed request | [1](https://totalenergies.co.uk/contact-us) [2](https://chargingservices.totalenergies.com/en/assistance/faq?category=2&country=united-kingdom) |
| [Trojan Energy](https://trojan.energy/) | — | — | unknown / unknown | unknown | unknown | unknown | unknown | Not found | unknown | 2026-10-11: not-published; No statutory feed URL found in reviewed sources; no feed request | [1](https://trojan.energy/) |
| [Urban Fox](https://urbanfox.network/) | [Page](https://urbanfox.network/public-charge-point-regulations-data-access/) | [https://api.urbanfox.network/api/opendata/](https://api.urbanfox.network/api/opendata/) | OCPI-shaped JSON / unknown | locations, tariffs | not-observed | observed | none | No feed-specific acceptance shown on publication page | 139 | 2026-10-11: open-and-working; HTTP 200; one-location-observed; X-Total-Count 139; Link present | [1](https://urbanfox.network/public-charge-point-regulations-data-access/) [2](https://api.urbanfox.network/api-docs/opendata/v1/api.yaml) |
| [VendElectric (Rolec platform)](https://www.rolecserv.com/vendelectric) | — | — | unknown / unknown | unknown | unknown | unknown | unknown | Not found | unknown | 2026-10-11: not-published; No statutory feed URL found in reviewed sources; no feed request | [1](https://www.rolecserv.com/vendelectric) |
| [Wattif EV](https://www.wattifev.com/) | — | — | unknown / unknown | unknown | unknown | unknown | unknown | Not found | unknown | 2026-10-11: not-published; No statutory feed URL found in reviewed sources; no feed request | [1](https://www.wattifev.com/) |
| [Weev](https://weev.ie/) | [Page](https://api.weev.ie/) | [https://api.weev.ie/](https://api.weev.ie/) | unknown / unknown | unknown | unknown | unknown | token | Free account required for documentation and credential generation; detailed terms not verified | unknown | 2026-10-16: needs-key; Account registered and verified 2026-10-16; documentation read; credentials not generated because no network listing exists | [1](https://weev.ie/open-data) [2](https://api.weev.ie/) |
| [Wenea](https://wenea.com/uk/) | [Page](https://wenea.com/uk/open-data/) | [https://wenea.com/apilocation/data.zip](https://wenea.com/apilocation/data.zip) | ZIP (contents not downloaded) / unknown | locations, tariffs | documented | documented | none | Open-data policy: attribution, no misrepresentation, access controls; request form | unknown | 2026-12-27: published-not-sampled; Support reply 2026-11-12 (found in Spam) confirmed open-data page works and escalated paginated API request to technical team; no follow-up credentials yet | [1](https://wenea.com/uk/open-data/) [2](https://wenea.com/uk/thanks-page-open-data/) |
| [ZeroNet (Zero Carbon World)](https://zerocarbonworld.org/zero-net/) | — | — | unknown / unknown | unknown | unknown | unknown | unknown | Not found | unknown | 2026-10-11: not-published; No statutory feed URL found in reviewed sources; no feed request | [1](https://zerocarbonworld.org/zero-net/) |
| [Zest](https://www.zest.uk.com/) | [Page](https://www.zest.uk.com/charge-point-open-data) | — | unknown / unknown | unknown | unknown | unknown | unknown | CC BY 4.0 stated; form accepts privacy policy | unknown | 2026-10-11: needs-key; Data request form; credential mechanism unknown | [1](https://www.zest.uk.com/charge-point-open-data) |
<!-- register:end -->

## Evidence, scope and operational notes

The machine-readable row includes its detailed notes and exact reviewed request
URLs. Additional fields preserve `http_statuses` (0 means no HTTP response),
`versions_offered`, `modules_observed`, `x_total_count` (-1 means unknown), and
`link_pagination`. Empty observed lists mean unverified, not unsupported. Only the
presence of a Link header is retained; its URL and any response body are discarded.
`checked_on` is the research date for unprobed rows, not a claim of live access.

| Feed or group | Update and access observations |
| --- | --- |
| Eco-Movement: BP Pulse, Shell, Blink, EVYVE, IONITY, Source | [Guide](https://developers.eco-movement.com/docs/eco-movement-pcpr-api-user-guide) describes locations, tariffs and statuses. [Locations reference](https://developers.eco-movement.com/reference/get-all-locations-pcpr-api) states 30 requests/hour. The URL says 2.2.1 while guide text calls it 2.2. Raw Authorization API key is documented. The common gateway's 401 does not establish any operator's tenant coverage. |
| GRIDSERVE | [Onboarding guide](https://www.gridserve.com/wp-content/uploads/2024/11/GRIDSERVE-PCPR-Open-Data-Onboarding-Information.pdf) states changes within 30 seconds. [API terms](https://www.gridserve.com/legal-area/open-data-api-terms-and-conditions/) default to one request per 30 seconds per key; API path v1 is not an OCPI version. Terms asserting data IP/confidentiality merit clarification about statutory reuse. |
| Wenea | [Policy](https://wenea.com/uk/open-data/) states availability changes within 30 seconds and possible throttling without a numeric rate. A publicly reachable confirmation page links a bulk ZIP; no form was submitted to reach it. |
| Fastned | [Policy](https://www.fastnedcharging.com/en-gb/uk-open-data) mentions API keys, attribution/adaptation notices and possible throttling, but gives neither a numeric limit nor a verified endpoint. |
| Monta | One Location returned anonymously despite the Bearer credential UI. Documented cursor pagination uses per_page, after and before. Its platform scope can overlap named CPOs and roaming-enabled records; a UK-only public census was not established. |
| char.gy and Urban Fox | One Location each returned, but an EVSE status value was not observed in either sample. char.gy had tariff references; Urban Fox did not. This says nothing about unsampled locations. |
| All other entries | Unless a row explicitly says otherwise, refresh frequency and rate limits were not stated in the reviewed sources. The statutory 30-second obligation must not be substituted for measured or promised feed behavior. |

Aliases are deliberately consolidated: Electric Highway with GRIDSERVE; Liberty
Charge with Believ; SWARCO E.Connect with Evolt; EB Charging / Electric Blue with
Blink; Equans with GeniePoint; Pod Point with Pod; EasyGo with EZO. Shell's common
request route needs confirmation for Shell Recharge, ubitricity and Community by
Shell Recharge. Source EV is separate from TotalEnergies' former Source London.
ESB Energy/ecars is separate from EB Charging. CPS, PoGo and Evolt use different
published tenant URLs on the same provider. Some Joju installations run on Mer.

EZO's [operator FAQ](https://scotlandchargers.ezo.co.uk/infrastructure-faqs) reports
completed migration from CPS in four northern Scottish council areas; the CPS
feed must not be treated as all of Scotland. Fuuse, Clenergy, Monta, ChargePoint
CMS, CityEV, VendElectric and Project EV are marked `platform-network`, rather
than counted as extra legal CPOs. ZeroNet is marked `legacy-network`: its former
operator domain served unrelated content and its current publisher remains
unverified. ESB's separately published quarterly island-of-Ireland reference CSV
is not established as a statutory live UK feed. No bulk CSV was downloaded.

## Tariff endpoint follow-up — 11 October 2026

The six documented tariff endpoints each returned HTTP 200 with one JSON object
using `limit=1`. No whole dataset was downloaded or response saved. Location
outcome counts above are unchanged; this check establishes a separate module.

| Network | Numeric ENERGY price | X-Total-Count (tariffs, not sites) | Link pagination |
| --- | --- | ---: | --- |
| Arnold Clark Charge | Not observed in first tariff | 2 | Yes |
| char.gy | Observed | 3 | Yes |
| ChargePlace Scotland | Observed | 323 | Yes |
| Evolt Network | Observed | 289 | Yes |
| PoGo Charge | Observed | 13 | Yes |
| Urban Fox | Observed | 22 | Yes |

GeniePoint was subsequently checked using the exact links extracted from its
[rendered publication page](https://www.equans.co.uk/drivers-geniepoint/open-data).
Its anonymous locations sample contains EVSE status and tariff IDs, with
`X-Total-Count: 306` and no Link header. The tariff response reports 530 objects
and no Link header, but its declared body size exceeds 64 KiB; the body was
skipped. This is not a numeric-price observation or proof of ignored pagination.

Targets are stored as `tariffs_url` beside their operator publication sources.
Monta has no reviewed tariff URL, so none was guessed. The probe requires a
single tariff object, currency field and a finite, nonnegative numeric ENERGY
component. It does not output the price, IDs or other record contents.
[OCPI 2.2.1](https://github.com/ocpi/ocpi/blob/2.2.1/mod_tariffs.asciidoc)
defines ENERGY as per-kWh pricing. A usable rider price still requires matching
connector tariff IDs, currency and VAT handling, time/restriction evaluation and
other fee components. One arbitrary tariff must not be attached to an arbitrary
Location, and an absent ENERGY component can be a legitimate non-energy tariff.

## Access-route follow-up — 11 October 2026

A browser review of the operator-linked request forms found three additional
network scopes in the [ChargePoint request form](https://docs.google.com/forms/d/e/1FAIpQLSeJ9Z3dyMdsBjaQ3pj9F3aOAXE4jstoHFBxwVq3wxs5lU5JLg/viewform): **Raw Charging**,
**ev-point**, and **Lidl Great Britain Limited**. These rows now have an access
route, but no endpoint, credentials or authenticated sample. The separate
**ChargePoint platform CPOs** option must not be assumed to include every scope.
Confirm coverage and avoid counting shared records twice.

[Believ registration](https://api.believ.com/register) provides a simpler API
onboarding route than its separate larger-data questionnaire. Fastned's policy
page offers a [Request API Access form](https://form.typeform.com/to/y9Adcjqe).
BP's old PCPR page redirected to its homepage; use the
[current contact form](https://www.bppulse.com/en-gb/help-and-support/contact)
to confirm the statutory access route. These are publication observations, not
additional feed requests. Forms were initially prepared for the app operator. Subsequent explicit
authorization allowed access requests and email verification; submission does not
establish feed access. Believ authentication was verified as described below.

### Believ authenticated follow-up — 11 October 2026

After operator-authorized registration and email verification, the authenticated
[developer documentation](https://api.believ.com/doc) describes OAuth
`client_credentials` at `POST /oauth/token`, followed by Bearer authentication
for `GET /1.0/evses/{label}`. It documents **100 calls per 24 hours**, with at
most **one request per second**. It does not document a network listing,
pagination or OCPI discovery; the separate larger-data request route is still
needed for aggregation.

Two small requests (OAuth, then the documentation's single-EVSE example) both
returned **HTTP 200**. The sample contains a location, connectors, EVSE status
and a numeric ENERGY tariff. No response body or credentials were saved in the
repository. This brings feed/authentication checks to 33 requests across 19
entries, still at most two per entry. The `needs-key` outcome remains because
access is authenticated; the eight anonymous working-location outcomes are
unchanged. No network completeness, tariff currency/VAT conversion or live
freshness claim follows from this single sample. The generic page probe is left
without a target because a charger-label lookup is not a locations page.

### Fastned access email — 11 October 2026

The response to the operator-authorized access request documents OCPI 2.2.1d2,
two GET endpoints under `https://uk-public.api.fastned.nl/uk-public/ocpi/cpo/2.2.1/`
(`locations` and `tariffs`), and the `x-api-key` header. These targets are now in
the register. No key or email body is included in the public repository. Two bounded authenticated requests (`limit=1`) returned HTTP 200: one Location
with EVSE status and tariff IDs, then one Tariff with a numeric ENERGY price.
The locations response reported `X-Total-Count: 42` and a Link header; the tariff
response reported count 1 without a Link header. Location objects are not a
verified physical-site census. The separate tariff was not joined to the sampled
connectors; currency/VAT conversion and 30-second freshness remain unverified.
These checks bring the total to **35 requests across 20 entries**, still at most
two per entry. Outcome counts are unchanged because working authenticated feeds
remain in `needs-key`, distinct from the eight anonymous working samples.

The first probe attempts made no HTTP requests because header validation was
case-sensitive. The probe now canonicalizes its allowlisted credential header
names case-insensitively. Mocked tests cover lowercase API-key and Authorization
headers, preserve authenticated classification, and ensure secrets stay absent
from results. Reverting that normalization makes the regression test fail.

### Eco-Movement authenticated follow-up — 13 October 2026

IONITY, EVYVE, Source EV and ChargePoint CPMS supplied credentials through private
sharing links. Credentials were stored outside the repository with owner-only
permissions; no private links or message bodies are included here. Two additional
requests per entry were authorized for this follow-up, separately from the initial
anonymous survey. All four locations requests returned 401 with the register's
incorrect bare Authorization header; all four documented tariff URLs returned
307, which was not followed. These failures do not establish that the credentials
are invalid. The linked [Getting Started documentation](https://developers.eco-movement.com/reference/getting-started-data-api)
specifies `Authorization: Token <credential>`. The register now supplies that
prefix for all Eco-Movement entries, with a mocked HTTP regression test.

The first batch added eight requests. The user then authorized one additional
corrected location request per provider. IONITY, EVYVE and Source EV returned
HTTP 200 with one Location, recognized EVSE status and tariff references each.
Their X-Total-Count values were 83, 223 and 37 respectively; all supplied a Link
header. These are feed Location counts, not independently verified physical-site
counts. Numeric tariffs and freshness remain unverified. ChargePoint CPMS
returned HTTP 429; no retry was made and its network scope remains unverified.
Do not count RAW, Lidl or EVPoint as covered merely because they appear as
request-form choices.

The cumulative total is **47 feed/authentication requests across 21 entries**.
The original survey's two-request-per-entry ceiling is distinct from these
explicitly authorized authenticated follow-ups. At that stage there were **13 entries with
working samples**: eight anonymous, Fastned, Believ's single-EVSE lookup, IONITY,
EVYVE and Source EV. Outcome counts remain unchanged: authenticated feeds stay in
`needs-key`, which describes their access requirement, not an outstanding request
for a credential. ChargePoint's latest failure is recorded separately in its row.

### Additional publication routes

[Evology](https://evologyparking.com/open-data/) explicitly offers an API-key
request form; its endpoint and credential header remain unverified. Submission
includes privacy and terms acceptance requiring an operator decision.
[3ti](https://3ti.co.uk/3ti-public-charge-points/) now exposes seven site IDs
and constructs site-specific Fuuse location/tariff URLs in its public page.
On 13 October, one location and its separate tariff returned HTTP 200, each
with X-Total-Count 1 and no Link header. The location contains EVSE status and
tariff references; the tariff sample has no numeric ENERGY price. The two checks
were separated by more than 31 seconds, matching the page's request spacing.
The page refreshes displayed availability every minute and caches tariffs for a
day; upstream 30-second freshness remains unverified. Only one of seven sites
was sampled, with no network-wide endpoint verified. This raises the current
working sample count to **14** (nine anonymous, five authenticated) and the
cumulative request count to **49 across 22 entries**.
The [Fuuse onboarding guide](https://content.fuuse.io/hubfs/User%20Guides%20and%20Onboarding%20Support/Customer%20Journeys%20-%20F-MK-0066-V2.pdf)
tells site operators to publish the two links from Organisation > Open Data
Access. Request those public tenant links; data consumers need not be assumed
to require a Fuuse customer account. Go Zero's previously listed open-data page
renders a 404; its register entry remains unresolved.

## Approved bounded retry — 15 October 2026

The previously approved one-time retry automation was disabled before the batch.
Requests used the existing Token credentials, 20-second timeout, 64 KiB read cap
and documented User-Agent. No raw responses or credentials were saved.

| Feed | Requests | Result |
| --- | ---: | --- |
| IONITY tariffs | 2 | 307 then 200; one numeric GBP ENERGY tariff with explicit VAT; total 4 |
| EVYVE tariffs | 2 | 307 then 200; one numeric GBP ENERGY tariff with explicit VAT; total 15 |
| Source EV tariffs | 2 | 307 then 200; one numeric GBP ENERGY tariff with explicit VAT; total 2 |
| ChargePoint locations | 1 | 200; one location with EVSE status and tariff references; total 327 |

The only second requests were exact same-origin trailing-slash canonicalizations
observed in redirects, counted within each provider's two-request allowance.
No retries followed failures. Link pagination was present in every successful
sample. Tariff totals are tariff objects, not sites; ChargePoint's total counts
Location objects, not deduplicated physical sites. No numeric ChargePoint tariff
or connector-to-tariff join was checked. No further batch requests are scheduled.

The three verified canonical tariff URLs are now configured in the register for
reviewed collection. This changes the available collection jobs after deployment;
it does not claim they are already running in production. Outcome counts remain
unchanged because authenticated working feeds remain in `needs-key`.

## InstaVolt access documents — reviewed 15 October 2026

The operator replied on 14 October with **InstaVolt- API License Agreement
2026.pdf** and **InstaVolt Open Data Request Process 2026.pdf**. These are
operator-supplied correspondence, not a live API observation. The attachments,
private mailbox links and personal details are not reproduced in this public
repository. The live-check date and unknown field-presence results remain
unchanged; the outcome remains `needs-key`.

The setup guide describes a locations-only interface, with tariff objects inside
`evses -> connectors -> tariffs`, and both OCPI TOKEN A and an `x-api-key` header.
The agreement specifies OCPI 2.1.1, a maximum of 96 API calls per 24 hours and a
12-month term. Credentials and the endpoint are issued only after the signed
agreement is returned. No agreement has been signed and no credentials issued.

Before enabling collection, obtain the endpoint and credentials, confirm the
actual OCPI version, token header encoding, pagination and whether every page
counts toward the daily limit. At 96 calls/day, evenly spaced requests would be
15 minutes apart even before pagination. This is not evidence of 30-second
availability delivery to this app. Confirm EVSE status fields and timestamps in
a bounded sample and distinguish embedded tariff values from tariff references.

The probe detects embedded numeric ENERGY components, and the shared header
builder supports an optional second API key from a named environment variable.
Missing or invalid dual credentials make no request; the collector isolates a
credential configuration error to that source. The exact InstaVolt header scheme
is not configured until confirmed. The collector now accepts a single embedded
tariff object (or a one-object list) on a connector, using the same conservative
GBP/VAT/expiry checks as separate tariffs. Embedded prices remain local to that
connector; ambiguous or invalid embedded data never falls back to a separate
price. InstaVolt remains absent from the collection allowlist until credentials,
endpoint, request budget and a live sample are verified. No provider
requests were made for this document review.

## Correspondence and collection follow-up — 28 October 2026

Evology replied on 27 October with an issued token, the exact
`https://opendata.evologyparking.com/evcharging/locations.json` endpoint and
`Authorization: Token` instructions. An authenticated request from the Mac on
28 October returned HTTP 200, a 110,051-byte OCPI-shaped envelope and 15
normalizable UK Location objects with EVSE status and connector tariff
references. No total-count or pagination headers were present. The endpoint is
also reachable from the collector host: a second bounded check returned the
same HTTP status and 15 normalizable locations. It is configured as a bounded,
unpaginated publication; no tariff URL or protocol
version was guessed. Numeric prices, refresh latency and a provider request
budget remain unverified. The token and private correspondence are excluded
from this public register. The collection allowlist now includes Evology;
production activation still requires an approved collector deployment.

The project mailbox also contains the sent InstaVolt agreement response dated
16 October. This supersedes the earlier statement that no agreement had been
returned. No subsequent endpoint or credentials were found, so InstaVolt stays
disabled. The other recent access replies (Allego, Shell/ubitricity and
GRIDSERVE) are already represented in the register and their existing
credential variables are present in the running collector.

The deployed audit found 18 of 20 sources returning data, two failing sources
(3ti and GeniePoint), and a char.gy page-size defect. See
[the collector audit](charging-collector.md#deployed-audit--28-october-2026) for
the failure boundaries and rollout status. Earlier survey counts and dates
remain historical observations.

## Correspondence, live audit and gap closure — 27 December 2026

A full audit of all project and operator mailboxes (including Junk/Spam and
Archive folders) located two charger-access replies that arrived after the
28 October review:

- **Wenea (12 November 2026, landed in Spam):** Support confirmed
  `https://wenea.com/uk/open-data/` is operational and escalated the request for
  a paginated API (rather than the bulk ZIP) to Wenea's technical team. No API
  key has been issued yet.
- **InstaVolt (2 November 2026, Archive):** Following the signed agreement sent
  on 16 October, InstaVolt supplied the OCPI 2.1.1 Version URL
  (`https://emsp-data-aggregator.prod.emsp.instavolt.co.uk/data-aggregator/emsp/versions`),
  `GB` / `HFC` identifiers and Token A, omitting the `x-api-key` header
  documented in InstaVolt's setup PDF. On 27 December, live checks verified
  `/versions` (offering `2.1.1` and `1.0`) and `/2.1.1` (`locations`,
  `credentials`) and completed the OCPI 2.1.1 `POST /2.1.1/credentials`
  handshake, obtaining `GB` / `INS` Token C (stored privately outside this
  repository and staged on the collector host). Direct `GET /2.1.1/locations`
  still returns HTTP 401 `UnauthorizedException` from AWS API Gateway until
  InstaVolt issues `x-api-key`. InstaVolt's `versions_url`, `locations_url`,
  `Authorization: Token` header format and `api_key_env` are now recorded in
  `feeds.toml`, while InstaVolt stays out of `collection.toml` until `x-api-key`
  arrives and a live locations sample succeeds.

Auditing the running collector on `oracle-relay` (13,994 fresh locations across
21 configured sources) diagnosed four production defects and led to ten newly
verified open UK feeds:

- **Monta pagination fix:** `collector.py` previously sent `page=N`, which Monta
  ignores (repeating the first 92 UK locations indefinitely). Switching Monta to
  `pagination = "cursor"` (`per_page=100&after=<meta.pagination.after>` when
  `meta.pagination.has_more` is true, with strict cursor validation and loop
  guards) advances cleanly through the dataset.
- **3ti active Fuuse sites:** The previously recorded single Fuuse UUID now
  returns HTTP 204. The operator page currently publishes six site UUIDs; the
  five active sites (Raigmore Hospital, Riverbridge House, University of Surrey,
  East Staffordshire Borough Council, Salford Royal Hospital) are configured as a
  multi-URL single-source sweep.
- **ubitricity consolidated into Shell Recharge:** The separate ubitricity token
  has returned HTTP 401 since ~23 December 2026 while Shell Recharge's feed grew
  to `X-Total-Count: 12900`. `ubitricity` is removed from `collection.toml` so it
  no longer consumes shared Eco-Movement origin budget.
- **GeniePoint collector-host block:** GeniePoint continues to return HTTP 403
  from the collector host (`Server: awselb/2.0`) while returning HTTP 200
  (`X-Total-Count: 283`) from a residential IP. It remains an upstream IP/WAF
  block rather than a parser defect.
- **Ten newly verified open UK feeds added to `collection.toml`** (each verified
  HTTP 200 directly from the collector host): **MFG EV Power** (608 UK locations,
  2.05 MB unpaged, 3 explicit-VAT GBP ENERGY tariffs), **Clenergy EV** (1,401 UK
  locations, 2.24 MB unpaged, zero overlap with EV Dot), **EV Dot / BMM
  Networks** (118 UK locations, 208 KB unpaged), **ROAM Charging** (formerly EVC;
  402 UK locations, 1.27 MB unpaged, spaced 900 s / 1800 s for its `5;w=3600`
  policy), **Park & Recharge** (304 locations and 351 explicit-VAT tariffs on
  Hubeleon, with zero-priced placeholder components), **Mer UK** (180 UK
  locations and 61 tariffs in one 764 KB `by-module` JSON response),
  **ScottishPower Recharge** (65 locations on Fuuse), **Go Zero** (55 locations
  and 55 tariffs), **Amey EV Charging** (Trafford 47 verified plus Manchester and
  Walsall on Fuuse), and **BrightGreen** (8 UK locations and 11 explicit-VAT GBP
  ENERGY tariffs).
- **Newly documented key-gated and custom-format routes:** First-party PCPR
  request forms on **Pod (Pod Point)**, **ESB Energy / ecars** and **EZO
  (EasyGo)** route to Eco-Movement (`open-chargepoints.com`); **Connected Kerb**
  issues emailed tokens for `api.cpms.connectedkerb.co.uk`; **Be.EV** runs on
  Fuuse and acquired Mer UK's public charging network in February 2026; **JOLT**
  and **Qwello** publish non-OCPI / query-key endpoints recorded as
  `published-not-sampled` pending bespoke adapter evaluation.

See [the collector audit](charging-collector.md#deployed-audit--27-december-2026)
for rollout configuration and verification details.

## Unsent access-request drafts

All drafts below are **from testing@tailendcharlie.app**, for the app operator to
send. No email was sent and no contact form was submitted. Where no verified
mailbox exists, the recipient is the published contact route; obtain the correct
open-data mailbox before sending. Do not guess addresses. Ask for credentials
privately and keep them out of the public repository.

### Raw Charging — ChargePoint request scope

To: [ChargePoint open-data request form](https://docs.google.com/forms/d/e/1FAIpQLSeJ9Z3dyMdsBjaQ3pj9F3aOAXE4jstoHFBxwVq3wxs5lU5JLg/viewform); select **Raw Charging**\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to public UK locations, connectors, payment methods, EVSE status and tariffs
(including price per kWh) for Tail End Charlie, a free motorcycle group-riding app
(https://tailendcharlie.app). Please include the OCPI version, endpoint URLs,
pagination, rate limits and update frequency. Please confirm the **Raw Charging**
network scope, any overlap with ChargePoint platform CPOs and how credentials
should be supplied privately.

Thank you,\
Tail End Charlie

### ev-point — ChargePoint request scope

To: [ChargePoint open-data request form](https://docs.google.com/forms/d/e/1FAIpQLSeJ9Z3dyMdsBjaQ3pj9F3aOAXE4jstoHFBxwVq3wxs5lU5JLg/viewform); select **ev-point**\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to public UK locations, connectors, payment methods, EVSE status and tariffs
(including price per kWh) for Tail End Charlie, a free motorcycle group-riding app
(https://tailendcharlie.app). Please include the OCPI version, endpoint URLs,
pagination, rate limits and update frequency. Please confirm the **ev-point**
network scope, any overlap with ChargePoint platform CPOs and how credentials
should be supplied privately.

Thank you,\
Tail End Charlie

### Lidl Great Britain Limited — ChargePoint request scope

To: [ChargePoint open-data request form](https://docs.google.com/forms/d/e/1FAIpQLSeJ9Z3dyMdsBjaQ3pj9F3aOAXE4jstoHFBxwVq3wxs5lU5JLg/viewform); select **Lidl Great Britain Limited**\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to public UK locations, connectors, payment methods, EVSE status and tariffs
(including price per kWh) for Tail End Charlie, a free motorcycle group-riding app
(https://tailendcharlie.app). Please include the OCPI version, endpoint URLs,
pagination, rate limits and update frequency. Please confirm the **Lidl Great Britain Limited**
network scope, any overlap with ChargePoint platform CPOs and how credentials
should be supplied privately.

Thank you,\
Tail End Charlie

### Evology Charging

To: [Evology open-data request form](https://evologyparking.com/open-data/)\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to public UK locations, connectors, payment methods, EVSE status and tariffs
(including price per kWh) for Tail End Charlie, a free motorcycle group-riding app
(https://tailendcharlie.app). Please include the OCPI version, endpoint URLs,
credential header format, pagination, rate limits and update frequency.
Please supply credentials privately to testing@tailendcharlie.app.

Thank you,\
Tail End Charlie

### Allego

To: Charge-point data request page; dedicated mailbox not published ([published route](https://www.allego.eu/charge-point-data/))\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access

Hello Allego open-data team,

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to your public UK locations, connectors, payment methods, EVSE status and tariffs
(including price per kWh) for Tail End Charlie, a free motorcycle group-riding app
([tailendcharlie.app](https://tailendcharlie.app)). Please include the OCPI version,
endpoint URLs, pagination, rate limits and update frequency. Please identify the read-only feed URL and access process behind your charge-point-data request page.

Thank you,\
Tail End Charlie

### Believ (Liberty Charge)

To: hello@believ.com ([published route](https://www.believ.com/open-data/))\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access

Hello Believ (Liberty Charge) open-data team,

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to your public UK locations, connectors, payment methods, EVSE status and tariffs
(including price per kWh) for Tail End Charlie, a free motorcycle group-riding app
([tailendcharlie.app](https://tailendcharlie.app)). Please include the OCPI version,
endpoint URLs, pagination, rate limits and update frequency. Please provide the documentation and read-only onboarding route for your API portal, including former Liberty Charge coverage.

Thank you,\
Tail End Charlie

### Blink (EB Charging / Electric Blue)

To: pcpr@eco-movement.com ([published route](https://blinkcharging.com/en-gb/getintouch/blink-open-data-request))\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access

Hello Blink (EB Charging / Electric Blue) open-data team,

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to your public UK locations, connectors, payment methods, EVSE status and tariffs
(including price per kWh) for Tail End Charlie, a free motorcycle group-riding app
([tailendcharlie.app](https://tailendcharlie.app)). Please include the OCPI version,
endpoint URLs, pagination, rate limits and update frequency. Please scope access to the UK Blink network, including former EB Charging and Electric Blue.

Thank you,\
Tail End Charlie

### BP Pulse

To: pcpr@eco-movement.com ([published route](https://www.bppulse.co.uk/help-centre/charging/faq/public-charge-point-regulations))\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access

Hello BP Pulse open-data team,

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to your public UK locations, connectors, payment methods, EVSE status and tariffs
(including price per kWh) for Tail End Charlie, a free motorcycle group-riding app
([tailendcharlie.app](https://tailendcharlie.app)). Please include the OCPI version,
endpoint URLs, pagination, rate limits and update frequency. Please confirm the current BP Pulse UK access route and that this Eco-Movement contact handles its statutory feed.

Thank you,\
Tail End Charlie

### ChargePoint CMS (platform networks)

To: External request link on operator page; select ChargePoint CMS ([published route](https://www.chargepoint.com/en-gb/blog/navigating-uk-public-charging-regulations-guide-charge-point-operators))\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access

Hello ChargePoint CMS (platform networks) open-data team,

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to your public UK locations, connectors, payment methods, EVSE status and tariffs
(including price per kWh) for Tail End Charlie, a free motorcycle group-riding app
([tailendcharlie.app](https://tailendcharlie.app)). Please include the OCPI version,
endpoint URLs, pagination, rate limits and update frequency. Please identify the UK public CPO scopes available through ChargePoint CMS and how to avoid duplicate host/operator records.

Thank you,\
Tail End Charlie

### EVYVE

To: pcpr@eco-movement.com ([published route](https://evyve.co.uk/))\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access

Hello EVYVE open-data team,

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to your public UK locations, connectors, payment methods, EVSE status and tariffs
(including price per kWh) for Tail End Charlie, a free motorcycle group-riding app
([tailendcharlie.app](https://tailendcharlie.app)). Please include the OCPI version,
endpoint URLs, pagination, rate limits and update frequency. Please scope access to the EVYVE UK public network.

Thank you,\
Tail End Charlie

### Fastned

To: Request API Access form on the [UK open-data page](https://www.fastnedcharging.com/en-gb/uk-open-data) ([direct form](https://form.typeform.com/to/y9Adcjqe))\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access

Hello Fastned open-data team,

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to your public UK locations, connectors, payment methods, EVSE status and tariffs
(including price per kWh) for Tail End Charlie, a free motorcycle group-riding app
([tailendcharlie.app](https://tailendcharlie.app)). Please include the OCPI version,
endpoint URLs, pagination, rate limits and update frequency. Please provide the API URL and confirm which fair-use clauses govern access versus statutory data reuse.

Thank you,\
Tail End Charlie

### GRIDSERVE (Electric Highway)

To: support@gridserve.com ([published route](https://www.gridserve.com/open-data/))\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access

Hello GRIDSERVE (Electric Highway) open-data team,

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to your public UK locations, connectors, payment methods, EVSE status and tariffs
(including price per kWh) for Tail End Charlie, a free motorcycle group-riding app
([tailendcharlie.app](https://tailendcharlie.app)). Please include the OCPI version,
endpoint URLs, pagination, rate limits and update frequency. Please supply the ec-subscription-key onboarding route, including Electric Highway, and clarify how the data IP/confidentiality terms apply to statutory reuse.

Thank you,\
Tail End Charlie

### InstaVolt (x-api-key follow-up)

To: opendata@instavolt.com ([published route](https://instavolt.co.uk/public-charge-point-regulation-data/))\
From: testing@tailendcharlie.app\
Subject: Re: Technical Support – signed InstaVolt API Licence Agreement (Holt Racing Limited / Tail End Charlie)

Hello InstaVolt open-data team,

Thank you for sending our OCPI 2.1.1 onboarding credentials on 2 November 2026.
We have completed the OCPI 2.1.1 credentials exchange against your `/versions`,
`/2.1.1` and `POST /2.1.1/credentials` endpoints and stored our exchanged token.

However, `GET /data-aggregator/emsp/2.1.1/locations` currently returns HTTP 401
(`UnauthorizedException`) because the `x-api-key` header documented in the
InstaVolt Open Data Request Process guide was not included in the onboarding
email. Could you please supply our `x-api-key` privately to
testing@tailendcharlie.app so we can complete our read-only integration?

Thank you,\
Tail End Charlie

### Pod (Pod Point) — Eco-Movement request form

To: [Pod Point PCPR Data Request form](https://docs.google.com/forms/d/e/1FAIpQLScNZ1BAAvtnlg407DU3Xaxqsrvg7kJ5XPsBX9DPQWJMQKTSWA/viewform) (linked from [podenergy.com/contact-us](https://podenergy.com/contact-us))\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to Pod Point's public UK locations, connectors, payment methods, EVSE status and
tariffs (including price per kWh) for Tail End Charlie, a free motorcycle
group-riding app (https://tailendcharlie.app). Please confirm the Eco-Movement
OCPI 2.2.1 token scope and supply credentials privately to
testing@tailendcharlie.app.

Thank you,\
Tail End Charlie

### ESB Energy / ESB ecars — Eco-Movement request form

To: [ESB PCPR Data Request form](https://docs.google.com/forms/d/e/1FAIpQLSfAe5GBI7djZfhpr-yq1QBpb6oSs2dF1rG4SxIYK7rj9AVnHw/viewform) (linked from [esbenergy.co.uk/ev](https://www.esbenergy.co.uk/ev))\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to ESB Energy / ESB ecars public UK locations (GB and Northern Ireland),
connectors, payment methods, EVSE status and tariffs for Tail End Charlie, a
free motorcycle group-riding app (https://tailendcharlie.app). Please confirm
whether GB and Northern Ireland use one token or separate scopes and supply
credentials privately to testing@tailendcharlie.app.

Thank you,\
Tail End Charlie

### EZO (EasyGo) — Eco-Movement request form

To: [EZO PCPR Data Request form](https://docs.google.com/forms/d/e/1FAIpQLSepF9L_17D1xBib2vG3KTekh95PFWQQhr6QTA9E9T87pjr4dQ/viewform) (linked from [ezo.co.uk/regulations-compliance/](https://ezo.co.uk/regulations-compliance/))\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to EZO's public UK locations (including migrated Scottish sites), connectors,
payment methods, EVSE status and tariffs for Tail End Charlie, a free motorcycle
group-riding app (https://tailendcharlie.app). Please supply Eco-Movement OCPI
2.2.1 credentials privately to testing@tailendcharlie.app.

Thank you,\
Tail End Charlie

### Connected Kerb

To: Connected Kerb open-data contact ([API documentation](https://api.cpms.connectedkerb.co.uk/api-docs); [website](https://connectedkerb.com/))\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access

Hello Connected Kerb open-data team,

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to your public UK locations, connectors, EVSE status and tariffs via
`https://api.cpms.connectedkerb.co.uk/api/2.2.1/v1/` (`charging-pools` and
`tariffs`) for Tail End Charlie, a free motorcycle group-riding app
([tailendcharlie.app](https://tailendcharlie.app)). Please include the required
header format, pagination limits and rate limits, and supply the token privately
to testing@tailendcharlie.app.

Thank you,\
Tail End Charlie

### Be.EV

To: Be.EV support / open-data contact ([compliance page](https://be-ev.co.uk/public-charge-point-regulations/))\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access (Fuuse ODA links)

Hello Be.EV open-data team,

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to your public UK locations, connectors, EVSE status and tariffs — including
the Fuuse Organisation > Open Data Access location and tariff URLs and any
migrated former Mer UK public sites — for Tail End Charlie, a free motorcycle
group-riding app ([tailendcharlie.app](https://tailendcharlie.app)).

Thank you,\
Tail End Charlie

### IONITY

To: pcpr@eco-movement.com ([published route](https://www.ionity.eu/open-data-request))\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access

Hello IONITY open-data team,

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to your public UK locations, connectors, payment methods, EVSE status and tariffs
(including price per kWh) for Tail End Charlie, a free motorcycle group-riding app
([tailendcharlie.app](https://tailendcharlie.app)). Please include the OCPI version,
endpoint URLs, pagination, rate limits and update frequency. Please scope access to IONITY public UK locations.

Thank you,\
Tail End Charlie

### Osprey

To: support@ospreycharging.co.uk (OSM-reported support route) ([published route](https://www.ospreycharging.co.uk/post/consumer-charge-point-regulations))\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access

Hello Osprey open-data team,

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to your public UK locations, connectors, payment methods, EVSE status and tariffs
(including price per kWh) for Tail End Charlie, a free motorcycle group-riding app
([tailendcharlie.app](https://tailendcharlie.app)). Please include the OCPI version,
endpoint URLs, pagination, rate limits and update frequency. Please confirm the reported HTTP Basic access route and privately supply read-only credentials and endpoint URLs.

Thank you,\
Tail End Charlie

### Sainsbury's Smart Charge

To: Customer support 0800 014 2141; request an open-data email contact ([published route](https://smartcharge.co.uk/faq))\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access

Hello Sainsbury's Smart Charge open-data team,

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to your public UK locations, connectors, payment methods, EVSE status and tariffs
(including price per kWh) for Tail End Charlie, a free motorcycle group-riding app
([tailendcharlie.app](https://tailendcharlie.app)). Please include the OCPI version,
endpoint URLs, pagination, rate limits and update frequency. Your FAQ directs data users to telephone support. Please route this request to the open-data team and provide its read-only endpoint.

Thank you,\
Tail End Charlie

### Shell Recharge / ubitricity

To: pcpr@eco-movement.com ([published route](https://www.shell.co.uk/electric-vehicle-charging/shell-recharge-open-data-request.html))\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access

Hello Shell Recharge / ubitricity open-data team,

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to your public UK locations, connectors, payment methods, EVSE status and tariffs
(including price per kWh) for Tail End Charlie, a free motorcycle group-riding app
([tailendcharlie.app](https://tailendcharlie.app)). Please include the OCPI version,
endpoint URLs, pagination, rate limits and update frequency. Please cover Shell Recharge, ubitricity and Community by Shell Recharge and confirm whether separate credentials or scopes are needed.

Thank you,\
Tail End Charlie

### Source EV

To: pcpr@eco-movement.com ([published route](https://source-ev.com/legal/request-compliance-data))\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access

Hello Source EV open-data team,

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to your public UK locations, connectors, payment methods, EVSE status and tariffs
(including price per kWh) for Tail End Charlie, a free motorcycle group-riding app
([tailendcharlie.app](https://tailendcharlie.app)). Please include the OCPI version,
endpoint URLs, pagination, rate limits and update frequency. Please scope access to Source EV, distinguish it from former Source London, and provide the proposed agreement for review.

Thank you,\
Tail End Charlie

### Weev

To: Open-data form / support +44 (0)28 9031 3031 ([published route](https://weev.ie/open-data))\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access

Hello Weev open-data team,

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to your public UK locations, connectors, payment methods, EVSE status and tariffs
(including price per kWh) for Tail End Charlie, a free motorcycle group-riding app
([tailendcharlie.app](https://tailendcharlie.app)). Please include the OCPI version,
endpoint URLs, pagination, rate limits and update frequency. Please identify the Northern Ireland/UK public subset separately from Republic of Ireland coverage.

Thank you,\
Tail End Charlie

### Wenea (technical-team follow-up)

To: customer@wenea.com ([published route](https://wenea.com/uk/open-data/))\
From: testing@tailendcharlie.app\
Subject: Re: Open data API access request (Public Charge Point Regulations 2023) – Tail End Charlie

Hello Wenea open-data team,

Thank you for your reply of 12 November 2026 escalating our request for a
paginated read-only API (instead of the bulk ZIP at `wenea.com/uk/open-data/`)
to your technical team. Could you please share an update on whether a paginated
OCPI locations and tariffs API endpoint and credentials are available for Tail
End Charlie ([tailendcharlie.app](https://tailendcharlie.app))?

Thank you,\
Tail End Charlie

### Zest

To: Charge point open-data enquiry form; email recipient not published ([published route](https://www.zest.uk.com/charge-point-open-data))\
From: testing@tailendcharlie.app\
Subject: PCPR regulation 10 — read-only UK open-data access

Hello Zest open-data team,

Please provide free read-only access under Public Charge Point Regulations 2023
[regulation 10](https://www.legislation.gov.uk/uksi/2023/1168/regulation/10/made)
to your public UK locations, connectors, payment methods, EVSE status and tariffs
(including price per kWh) for Tail End Charlie, a free motorcycle group-riding app
([tailendcharlie.app](https://tailendcharlie.app)). Please include the OCPI version,
endpoint URLs, pagination, rate limits and update frequency. Please confirm that access includes live availability and tariffs as well as reference data, and identify the read-only endpoint.

Thank you,\
Tail End Charlie

## Probe usage and schema

Python 3.12; standard library only. Install CI tooling with
`uv sync --frozen --extra dev` from `apps/server`, then run from the repository root.
Use the locked Ruff executable below; an older global Ruff can disagree with CI:

```bash
# One chosen feed, with at most two requests. This is a new live check.
python3 tools/charging/check_feeds.py --id arnold-clark
# Optional separate check: one documented tariff page, no Location join.
python3 tools/charging/check_feeds.py --id char-gy --tariffs-only
# No network: render the committed metadata as the documentation table.
python3 tools/charging/check_feeds.py --markdown
# Offline, mocked HTTP checks, including exact docs/register agreement.
python3 -m unittest discover -s tools/charging/tests
apps/server/.venv/bin/ruff format --check tools/charging
apps/server/.venv/bin/ruff check tools/charging
```

Without `--id` the tool checks all configured entries once, sequentially. It is a
manual spot-check tool, not a polling service; respect recorded limits before
rerunning it. A supplied versions endpoint would be called before locations,
without following its returned discovery URLs. `--tariffs-only` replaces both
requests with one tariff-page request, never a third request. Its outcome describes
only that tariff sample and must not overwrite the Location outcome. Budget
requests across runs; the tool does not persist a cross-run request counter.
A 401, 403 or 429 stops that entry.
Unpublished endpoints and deliberate bulk/link skips make no HTTP request.
The timeout bounds socket operations and a deadline stops further body reads;
it is not a hard process-wide deadline for DNS resolution.

The summary reports HTTP codes, offered versions, status/tariff evidence,
X-Total-Count, Link presence, observed modules and outcome. It never prints response
bodies, error text, returned URLs or credential headers. A process failure should
be investigated locally without enabling HTTP debug logging. Mock tests cover
request count/order, pagination, size/deadline bounds, redirects, HTTP failures,
malformed data, price-vs-reference distinctions and credential redaction. CI adds
these unittest tests and the directory to the existing discovery-tool lint steps.

Each `[[feed]]` has the requested common fields. `has_status` and `has_tariffs`
are evidence strings rather than misleading booleans; `sites_approx = -1` means
unknown. `modules` and `ocpi_version` are documented claims; their observed
counterparts are separate. `rate_limit`, `update_frequency`, `terms`, `notes`,
`contact` and `sources` preserve the qualifiers needed to interpret a row.
`record_kind` distinguishes network, platform-network and legacy-network.

`versions_url`, `locations_url` and optional `tariffs_url` contain reviewed HTTPS targets;
`base_url` is descriptive and is never guessed into a request. The optional
`page_size_parameter` selects the documented pagination field. `probe_skip`
prevents bulk downloads or unresolved links from being probed. Shared provider
URLs are intentional; they do not establish a provider-wide dataset or tenant
access. This tool does not update the register automatically. Update reviewed
metadata, regenerate the marked table with `--markdown`, and rerun the tests.

Credentials are read **only** from the environment variable named by
`credential_env` and optional `api_key_env`; the TOML contains names, never values. For Basic auth that
variable holds `username:password`; for a documented API-key scheme it holds
only the key. `auth_header` and `auth_scheme` describe a reviewed header format.
For a feed requiring both OCPI Authorization and `X-API-Key`, `api_key_env`
names the second secret. Both must be present and newline-free; partial credentials
are rejected before any request. InstaVolt is configured with both
`credential_env` and `api_key_env` in `feeds.toml`, and stays excluded from
`collection.toml` until its `x-api-key` arrives and a live sample succeeds.
If the format is unknown, the tool will not guess how to send a credential.
A reserved environment-variable name on an unknown row is not evidence that
access requires a key. Keep credentials in a local secret manager/environment;
do not put them on a command line, in the register, in a PR or in test output.

## Limitations and next evidence

- Coverage is broad, not exhaustive. The market changes, small site owners can be
  legal CPOs, some sites are private, and rebrands/platform tenants overlap. No
  source reviewed establishes a complete current denominator. Unverified legal
  operator identities and the legacy entry are explicit; do not market this as
  all UK chargers or sum its site estimates into a national total.
- Most rows are publication research, not authenticated live verification. A
  blocked website, missing URL or one timeout is not evidence of a statutory
  breach. Osprey's authentication report and BP Pulse's access route rely partly
  on OSM. Operators without located feeds need direct follow-up.
- One Location cannot establish network coverage, connector completeness,
  payment-method coverage, current prices, tariff currency/VAT interpretation,
  public accessibility, or whether an operator reports every working/broken EVSE.
  Separate tariff samples establish field presence only. Further verification must
  join tariff IDs and validate pence/kWh, currency and VAT; `references-only`
  must not be used as a price.
- No repeated status observation was made; **30-second freshness was not tested**.
  Documented refresh commitments and rate limits are not measured service levels.
  Versions/modules were not negotiated. Content-Length skips and pagination
  header presence alone do not establish whether pagination is implemented.
- Follow-up access requests were authorized separately by the app operator.
  Credentials stay outside this public repository. No driver APIs were
  reverse-engineered or whole datasets downloaded. Resolve remaining access
  and publication gaps before implementing ingestion.
  Integration, freshness validation and field tests belong to subsequent work in
  #969; this PR changes documentation, a manual probe and its offline CI only.
