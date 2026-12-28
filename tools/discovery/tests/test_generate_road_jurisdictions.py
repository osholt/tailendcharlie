"""Tests for the global road-jurisdiction layer generator."""

from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools/discovery"))

from generate_road_jurisdictions import (  # noqa: E402
    SMALL_JURISDICTIONS,
    build_collection,
)


def _feature(code: str, name: str) -> dict[str, object]:
    return {
        "type": "Feature",
        "properties": {"ISO_A2_EH": code, "NAME_EN": name},
        "geometry": {
            "type": "Polygon",
            "coordinates": [[[0, 0], [1, 0], [1, 1], [0, 0]]],
        },
    }


def _contains(geometry: dict, lat: float, lon: float) -> bool:
    def inside(ring: list) -> bool:
        crossings = sum(
            (y1 > lat) != (y2 > lat) and lon < (x2 - x1) * (lat - y1) / (y2 - y1) + x1
            for (x1, y1), (x2, y2) in zip(ring, ring[1:])
        )
        return crossings % 2 == 1

    parts = geometry["coordinates"]
    if geometry["type"] == "Polygon":
        parts = [parts]
    return any(inside(outer) and not any(map(inside, holes)) for outer, *holes in parts)


class RoadJurisdictionGeneratorTest(unittest.TestCase):
    def test_marks_france_metric_and_right_hand(self) -> None:
        collection = build_collection(
            {"features": [_feature("FR", "France")]},
            generated_at="2026-08-31",
        )

        properties = collection["features"][0]["properties"]
        self.assertEqual(properties["countryCode"], "FR")
        self.assertEqual(properties["drivingSide"], "right")
        self.assertEqual(properties["distanceUnit"], "kilometres")

    def test_marks_the_existing_uk_market_left_hand_and_miles(self) -> None:
        collection = build_collection(
            {"features": [_feature("GB", "United Kingdom")]},
            generated_at="2026-08-31",
        )

        properties = collection["features"][0]["properties"]
        self.assertEqual(properties["drivingSide"], "left")
        self.assertEqual(properties["distanceUnit"], "miles")

    def test_strips_unneeded_source_properties_and_is_stably_sorted(self) -> None:
        source = {
            "features": [
                _feature("GB", "United Kingdom"),
                _feature("FR", "France"),
            ]
        }
        source["features"][0]["properties"]["POP_EST"] = 1
        collection = build_collection(source, generated_at="2026-08-31")

        self.assertEqual(
            [item["properties"]["countryCode"] for item in collection["features"]],
            ["FR", "GB"],
        )
        self.assertNotIn("POP_EST", collection["features"][1]["properties"])
        self.assertIn("Natural Earth", collection["properties"]["attribution"])

    def test_journey_units_are_independent_of_driving_side(self) -> None:
        miles = "GB US IM JE GG LR MM BS BZ AG DM GD KN LC VC VG KY TC AI MS SH FK WS".split()
        metric = "IE CA AU NZ GI ES FR PT AD JP MT".split()
        collection = build_collection(
            {"features": [_feature(code, code) for code in miles + metric]},
            generated_at="2026-12-28",
        )
        for item in collection["features"]:
            props = item["properties"]
            code = props["countryCode"]
            self.assertEqual(
                props["distanceUnit"], "miles" if code in miles else "kilometres"
            )
            if code in {"GB", "IM", "JE", "GG", "IE", "JP", "MT"}:
                self.assertEqual(props["drivingSide"], "left")
            if code in {"GI", "ES", "AD", "US", "CA", "PT"}:
                self.assertEqual(props["drivingSide"], "right")

    def test_supplements_keep_mainland_and_replace_coarse_enclaves(self) -> None:
        spain = _feature("ES", "Spain")
        mainland = spain["geometry"]["coordinates"]
        islands = [[[[i, 0], [i + 1, 0], [i + 1, 1], [i, 0]]] for i in range(13)]
        detail = [_feature(code, code) for code in SMALL_JURISDICTIONS]
        jersey = next(f for f in detail if f["properties"]["ISO_A2_EH"] == "JE")
        jersey["geometry"]["coordinates"][0][1] = [-2.096995, 49.183661]
        fine = _feature("ES", "Spain")
        fine["geometry"] = {
            "type": "MultiPolygon",
            "coordinates": [*islands, [[[-9, 36], [3, 36], [3, 43], [-9, 36]]]],
        }
        collection = build_collection(
            {"features": [spain, _feature("GI", "Coarse"), _feature("FR", "France")]},
            detail_source={"features": [*detail, fine]},
            generated_at="2026-12-28",
        )
        features = collection["features"]
        self.assertEqual(
            [f["properties"]["countryCode"] for f in features],
            [*sorted(SMALL_JURISDICTIONS), "ES", "FR"],
        )
        self.assertTrue(all(f["properties"]["priority"] == 1 for f in features[:-2]))
        self.assertEqual(features[-2]["geometry"]["coordinates"], [mainland, *islands])
        self.assertEqual(spain["geometry"]["type"], "Polygon")

    def test_bundled_islands_enclaves_and_touring_cities(self) -> None:
        path = ROOT / "apps/mobile/assets/road_jurisdictions.geojson"
        self.assertLess(path.stat().st_size, 400_000)
        features = json.loads(path.read_text())["features"]
        for expected, name, lat, lon in [
            ("PT", "Ponta Delgada", 37.7412, -25.6756),
            ("PT", "Funchal", 32.6669, -16.9241),
            ("PT", "Horta", 38.536, -28.63),
            ("IT", "Palermo", 38.1157, 13.3615),
            ("IT", "Cagliari", 39.2238, 9.1217),
            ("IT", "Catania", 37.5079, 15.083),
            ("US", "Honolulu", 21.3069, -157.8583),
            ("US", "Hilo", 19.7241, -155.0868),
            ("PR", "San Juan", 18.4655, -66.1057),
            ("SG", "Singapore", 1.3521, 103.8198),
            ("HK", "Hong Kong", 22.3193, 114.1694),
            ("HK", "Central", 22.2819, 114.1589),
            ("MO", "Macau", 22.1987, 113.5439),
            ("BH", "Manama", 26.2235, 50.5876),
            ("JP", "Naha", 26.2124, 127.6809),
            ("AU", "Hobart", -42.8821, 147.3272),
            ("VA", "Vatican City", 41.9029, 12.4534),
            ("FO", "Torshavn", 62.0079, -6.79),
            ("JP", "Tokyo", 35.6762, 139.6503),
            ("KR", "Seoul", 37.5665, 126.978),
            ("AU", "Sydney", -33.8688, 151.2093),
            ("NZ", "Auckland", -36.8485, 174.7633),
            ("ZA", "Cape Town", -33.9249, 18.4241),
            ("AR", "Buenos Aires", -34.6037, -58.3816),
            ("CL", "Santiago", -33.4489, -70.6693),
        ]:
            with self.subTest(place=name):
                match = next(
                    (
                        f["properties"]
                        for f in features
                        if _contains(f["geometry"], lat, lon)
                    ),
                    None,
                )
                self.assertIsNotNone(match)
                self.assertEqual(match["countryCode"], expected)
                if expected in SMALL_JURISDICTIONS:
                    self.assertEqual(match["priority"], 1)

    def test_bundled_jurisdictions_have_closed_rings_and_unique_codes(self) -> None:
        data = json.loads(
            (ROOT / "apps/mobile/assets/road_jurisdictions.geojson").read_text()
        )
        features = data["features"]
        codes = [f["properties"]["countryCode"] for f in features]
        self.assertEqual(len(set(codes)), data["properties"]["count"])
        self.assertEqual(codes[: len(SMALL_JURISDICTIONS)], sorted(SMALL_JURISDICTIONS))
        for feature in features:
            geometry = feature["geometry"]
            parts = geometry["coordinates"]
            if geometry["type"] == "Polygon":
                parts = [parts]
            for polygon in parts:
                for ring in polygon:
                    self.assertEqual(ring[0], ring[-1])
                    self.assertGreaterEqual(len(ring), 4)


if __name__ == "__main__":  # pragma: no cover
    unittest.main()
