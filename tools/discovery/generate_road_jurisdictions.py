#!/usr/bin/env python3
"""Build the compact offline road-jurisdiction layer used by the mobile app.

Use Natural Earth 5.1.2 Admin 0 countries GeoJSON at 1:110m (--source) and
1:10m (--detail-source). The finer layer supplies missing small jurisdictions
and detached touring islands. Strip the cartographic properties and keep:

* which side of the road traffic uses; and
* whether rider-facing journey distances conventionally use miles or km.

The layer is deliberately global. France support must not be a coordinate-box
special case that gets the Channel coast or a border road wrong.
"""

from __future__ import annotations

import argparse
import json
from collections.abc import Mapping, Sequence
from datetime import date
from pathlib import Path

NATURAL_EARTH_SOURCE = (
    "https://github.com/nvkelso/natural-earth-vector/"
    "tree/v5.1.2/geojson/ne_110m_admin_0_countries.geojson"
)
DETAIL_SOURCE = NATURAL_EARTH_SOURCE.replace("ne_110m_", "ne_10m_")
SMALL_JURISDICTIONS = {
    "AD",
    "BH",
    "FO",
    "GG",
    "GI",
    "HK",
    "IM",
    "JE",
    "LI",
    "MC",
    "MO",
    "MT",
    "PR",
    "SG",
    "SM",
    "VA",
}
ATTRIBUTION = "Made with Natural Earth (public domain)"

# Sovereign states and territories whose roads use left-hand traffic. Natural
# Earth represents some territories through their administering state at this
# scale; the list still names them so a higher-resolution source can replace the
# geometry without changing the policy.
LEFT_HAND_TRAFFIC = {
    "AG",
    "AI",
    "AU",
    "BB",
    "BD",
    "BM",
    "BN",
    "BS",
    "BT",
    "BW",
    "CY",
    "DM",
    "FJ",
    "FK",
    "GB",
    "GD",
    "GG",
    "GY",
    "HK",
    "ID",
    "IE",
    "IM",
    "IN",
    "JE",
    "JM",
    "JP",
    "KE",
    "KI",
    "KN",
    "KY",
    "LC",
    "LK",
    "LS",
    "MO",
    "MS",
    "MT",
    "MU",
    "MV",
    "MW",
    "MY",
    "MZ",
    "NA",
    "NP",
    "NR",
    "NZ",
    "PG",
    "PK",
    "SB",
    "SC",
    "SG",
    "SH",
    "SR",
    "SZ",
    "TC",
    "TH",
    "TL",
    "TO",
    "TT",
    "TV",
    "TZ",
    "UG",
    "VC",
    "VG",
    "WS",
    "ZA",
    "ZM",
    "ZW",
}

# Journey distances are independent of the units of a mapped speed limit.
MILE_DISTANCE_COUNTRIES = {
    "AG",
    "AI",
    "BS",
    "BZ",
    "DM",
    "FK",
    "GB",
    "GD",
    "GG",
    "IM",
    "JE",
    "KN",
    "KY",
    "LC",
    "LR",
    "MM",
    "MS",
    "SH",
    "TC",
    "US",
    "VC",
    "VG",
    "WS",
}


def _country_code(properties: Mapping[str, object]) -> str | None:
    for key in ("ISO_A2_EH", "ISO_A2"):
        raw = properties.get(key)
        if isinstance(raw, str):
            code = raw.strip().upper()
            if len(code) == 2 and code.isalpha():
                return code
    return None


def _features(source: Mapping[str, object]) -> dict[str, dict]:
    raw_features = source.get("features")
    if not isinstance(raw_features, list):
        raise ValueError("Natural Earth source has no feature list")
    features = {}
    for raw in raw_features:
        if not isinstance(raw, Mapping):
            continue
        properties = raw.get("properties")
        geometry = raw.get("geometry")
        if not isinstance(properties, Mapping) or not isinstance(geometry, Mapping):
            continue
        code = _country_code(properties)
        geometry_type = geometry.get("type")
        if code is None or geometry_type not in {"Polygon", "MultiPolygon"}:
            continue
        name = properties.get("NAME_EN") or properties.get("NAME") or code
        features[code] = {
            "type": "Feature",
            "properties": {
                "countryCode": code,
                "name": str(name),
                "drivingSide": "left" if code in LEFT_HAND_TRAFFIC else "right",
                "distanceUnit": "miles"
                if code in MILE_DISTANCE_COUNTRIES
                else "kilometres",
            },
            "geometry": geometry,
        }
    return features


def _parts(feature: dict) -> list:
    geometry = feature["geometry"]
    coordinates = geometry["coordinates"]
    return coordinates if geometry["type"] == "MultiPolygon" else [coordinates]


def _longitude_span(polygon: list) -> float:
    longitudes = [point[0] for point in polygon[0]]
    return max(longitudes) - min(longitudes)


def _supplement_islands(features: dict, detail: dict) -> None:
    # Keep coarse shared land borders. Replace detached rings, rather than
    # covering the same island twice. Coarse Sicily clips Palermo, for example.
    for code in ("ES", "PT", "IT"):
        if code not in features:
            continue
        mainland = max(_parts(features[code]), key=_longitude_span)
        parts = _parts(detail[code])
        continent = max(parts, key=_longitude_span)
        detached = [polygon for polygon in parts if polygon is not continent]
        if not detached or (
            code == "ES" and (_longitude_span(continent) < 10 or len(detached) < 13)
        ):
            raise ValueError(f"Missing mainland or detached territories for {code}")
        features[code]["geometry"] = {
            "type": "MultiPolygon",
            "coordinates": [mainland, *detached],
        }

    # Select whole source polygons south of the main islands (Japan) or
    # continental US. Includes Okinawa and the smaller Hawaiian islands.
    for code, latitude in (("JP", 30), ("US", 24)):
        if code not in features:
            continue
        retained = [
            p for p in _parts(features[code]) if max(y for _, y in p[0]) >= latitude
        ]
        islands = [
            p for p in _parts(detail[code]) if max(y for _, y in p[0]) < latitude
        ]
        if not islands:
            raise ValueError(f"Missing island polygons for {code}")
        features[code]["geometry"] = {
            "type": "MultiPolygon",
            "coordinates": [*retained, *islands],
        }


def _harbour_edges(feature: dict, edges: dict) -> None:
    # Even 1:10m straight coastline segments can cut across waterfront roads.
    # Refine the specified Natural Earth vertices along the harbour edge.
    geometry = feature["geometry"]
    parts = []
    for outer, *holes in _parts(feature):
        ring = []
        for point in outer:
            ring.extend(edges.get(tuple(point), [point]))
        parts.append([ring, *holes])
    feature["geometry"] = {
        "type": geometry["type"],
        "coordinates": parts if geometry["type"] == "MultiPolygon" else parts[0],
    }


def build_collection(
    source: Mapping[str, object],
    *,
    generated_at: str,
    detail_source: Mapping[str, object] | None = None,
) -> dict[str, object]:
    features = _features(source)
    if detail_source is not None:
        detail = _features(detail_source)
        missing = (
            SMALL_JURISDICTIONS | {"ES"} | ({"IT", "PT", "JP", "US"} & features.keys())
        ) - detail.keys()
        if missing or "ES" not in features:
            raise ValueError("Incomplete Natural Earth country layers")
        for code in SMALL_JURISDICTIONS:
            features[code] = detail[code]
            features[code]["properties"]["priority"] = 1

        _supplement_islands(features, detail)
        _harbour_edges(
            features["JE"],
            {  # St Helier
                (-2.096995, 49.183661): [
                    [-2.096995, 49.183661],
                    [-2.108, 49.178],
                    [-2.119, 49.18],
                    [-2.121, 49.19],
                ],
            },
        )
        _harbour_edges(
            features["HK"],
            {  # Central and Admiralty
                (114.157074, 22.281684): [[114.158, 22.288], [114.165, 22.284]],
            },
        )
        if "PT" in features:
            _harbour_edges(
                features["PT"],
                {
                    # Ponta Delgada (São Miguel) and Horta (Faial).
                    (-25.615549, 37.740912): [
                        [-25.615549, 37.740912],
                        [-25.666, 37.737],
                        [-25.685, 37.735],
                    ],
                    (-28.603017, 38.5515): [
                        [-28.603017, 38.5515],
                        [-28.624, 38.538],
                        [-28.627, 38.53],
                    ],
                },
            )

    # Small surfaces override overlapping low-resolution neighbours. Keep a
    # stable alphabetical tie-breaker, including for unsupplemented collections.
    ordered = sorted(features, key=lambda code: (code not in SMALL_JURISDICTIONS, code))
    return {
        "type": "FeatureCollection",
        "properties": {
            "attribution": ATTRIBUTION,
            "source": NATURAL_EARTH_SOURCE,
            "sourceVersion": "5.1.2",
            **({"detailSource": DETAIL_SOURCE} if detail_source is not None else {}),
            "generatedAt": generated_at,
            "count": len(features),
            "precisionCaveat": (
                "Low-resolution country boundaries choose road conventions; "
                "routing geometry and roadside signs remain authoritative."
            ),
        },
        "features": [features[code] for code in ordered],
    }


def parse_args(argv: Sequence[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, required=True)
    parser.add_argument("--detail-source", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    return parser.parse_args(argv)


def main(argv: Sequence[str] | None = None) -> int:
    args = parse_args(argv)
    with args.source.open(encoding="utf-8") as handle:
        source = json.load(handle)
    if not isinstance(source, Mapping):
        raise SystemExit("Natural Earth source is not a GeoJSON object")
    with args.detail_source.open(encoding="utf-8") as handle:
        detail_source = json.load(handle)
    collection = build_collection(
        source, generated_at=date.today().isoformat(), detail_source=detail_source
    )
    if len(collection["features"]) < 150:
        raise SystemExit("Natural Earth source produced too few country features")
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with args.output.open("w", encoding="utf-8") as handle:
        json.dump(collection, handle, separators=(",", ":"), sort_keys=True)
        handle.write("\n")
    print(f"Wrote {len(collection['features'])} road jurisdictions to {args.output}")
    return 0


if __name__ == "__main__":  # pragma: no cover
    raise SystemExit(main())
