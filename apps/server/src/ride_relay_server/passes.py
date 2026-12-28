"""Seasonal guidance, optionally supplemented by dated operator reports."""

from collections.abc import Iterable
from dataclasses import asdict, dataclass
from datetime import UTC, datetime, timedelta

from .schemas import PassStatus, PassStatusUpdate


@dataclass(frozen=True)
class _Pass:
    id: str
    name: str
    country_code: str
    latitude: float
    longitude: float
    elevation_m: int
    typical_open_month: int
    typical_close_month: int


# Keep aligned with mountain_pass_status_service.dart. Inclusive months include
# the uncertain opening/closing weeks. 1..12 means no routine winter closure.
# Seasonal references include nasjonaleturistveger.no, nps.gov (ROMO, YOSE),
# codot.gov, and the Route des Grandes Alpes pass guides.
PASSES = (
    _Pass("galibier", "Col du Galibier", "FR", 45.0641, 6.4078, 2642, 6, 10),
    _Pass("iseran", "Col de l'Iseran", "FR", 45.4173, 7.0308, 2764, 6, 10),
    _Pass("izoard", "Col d'Izoard", "FR", 44.8197, 6.7353, 2360, 5, 10),
    _Pass("bonette", "Col de la Bonette", "FR", 44.3264, 6.8077, 2715, 6, 10),
    _Pass("vars", "Col de Vars", "FR", 44.5386, 6.7028, 2108, 1, 12),
    _Pass("croix-de-fer", "Col de la Croix de Fer", "FR", 45.2273, 6.2037, 2067, 5, 10),
    _Pass("glandon", "Col du Glandon", "FR", 45.2395, 6.1754, 1924, 5, 10),
    _Pass("allos", "Col d'Allos", "FR", 44.2974, 6.5942, 2247, 5, 10),
    _Pass("cayolle", "Col de la Cayolle", "FR", 44.2591, 6.7444, 2326, 5, 10),
    _Pass("madeleine", "Col de la Madeleine", "FR", 45.4356, 6.3751, 1993, 5, 10),
    _Pass("petit-saint-bernard", "Col du Petit-Saint-Bernard", "FR", 45.6804, 6.8835, 2188, 5, 10),
    _Pass("furka", "Furka Pass", "CH", 46.5725, 8.4151, 2429, 6, 10),
    _Pass("grimsel", "Grimsel Pass", "CH", 46.5613, 8.3362, 2164, 5, 10),
    _Pass("susten", "Susten Pass", "CH", 46.7295, 8.4497, 2224, 6, 10),
    _Pass("nufenen", "Nufenen Pass", "CH", 46.4776, 8.3874, 2478, 6, 10),
    _Pass("gotthard", "Gotthard Pass", "CH", 46.5589, 8.5611, 2106, 5, 11),
    _Pass("klausen", "Klausen Pass", "CH", 46.8681, 8.8553, 1948, 5, 10),
    _Pass("great-st-bernard", "Great St Bernard Pass", "CH", 45.8691, 7.1709, 2469, 6, 10),
    _Pass("albula", "Albula Pass", "CH", 46.5824, 9.8379, 2312, 5, 11),
    _Pass("stelvio", "Passo dello Stelvio", "IT", 46.5286, 10.4531, 2757, 5, 10),
    _Pass("gavia", "Passo di Gavia", "IT", 46.3436, 10.4875, 2621, 6, 10),
    _Pass("rombo", "Passo del Rombo (Timmelsjoch)", "AT", 46.9056, 11.0974, 2474, 5, 10),
    _Pass("staller-sattel", "Staller Sattel", "AT", 46.8881, 12.2, 2052, 5, 10),
    _Pass("grossglockner", "Grossglockner (Hochtor)", "AT", 47.0816, 12.8425, 2504, 5, 11),
    _Pass("silvretta", "Silvretta (Bielerhöhe)", "AT", 46.9183, 10.0953, 2032, 6, 10),
    _Pass("agnello", "Colle dell'Agnello", "IT", 44.6847, 6.9797, 2744, 6, 10),
    _Pass("tourmalet", "Col du Tourmalet", "FR", 42.9089, 0.1453, 2115, 5, 11),
    _Pass("aubisque", "Col d'Aubisque", "FR", 42.9764, -0.3396, 1709, 5, 11),
    _Pass("bonaigua", "Port de la Bonaigua", "ES", 42.6639, 0.9819, 2072, 1, 12),
    _Pass("envalira", "Port d'Envalira", "AD", 42.54, 1.721, 2408, 1, 12),
    _Pass("san-glorio", "Puerto de San Glorio", "ES", 43.0669, -4.7659, 1609, 1, 12),
    _Pass("trollstigen", "Trollstigen", "NO", 62.4536, 7.6649, 858, 5, 11),
    _Pass("sognefjellet", "Sognefjellet", "NO", 61.5646, 8.0168, 1434, 4, 11),
    _Pass("independence", "Independence Pass", "US", 39.1083, -106.564, 3687, 5, 10),
    _Pass("beartooth", "Beartooth Pass", "US", 44.969, -109.4713, 3337, 5, 10),
    _Pass("trail-ridge", "Trail Ridge Road", "US", 40.4284, -105.759, 3713, 5, 10),
    _Pass("tioga", "Tioga Pass", "US", 37.9108, -119.2578, 3031, 5, 11),
    _Pass("bealach-na-ba", "Bealach na Bà", "GB", 57.4114, -5.7016, 626, 1, 12),
)
_PASS_IDS = frozenset(item.id for item in PASSES)


class PassStatusRegistry:
    """Per-application registry. No feed is configured by default."""

    def __init__(self) -> None:
        self._reports: dict[str, PassStatusUpdate] = {}

    def apply_status_updates(
        self, updates: Iterable[PassStatusUpdate | dict], *, now: datetime | None = None
    ) -> None:
        """Validate the entire batch before replacing any older report."""
        at = now or datetime.now(UTC)
        reports = self._reports.copy()
        for raw in updates:
            report = PassStatusUpdate.model_validate(raw)
            if report.id not in _PASS_IDS or report.updated_at > at or report.source == "seasonal":
                raise ValueError("Invalid pass id, timestamp or source")
            previous = reports.get(report.id)
            if previous is None or report.updated_at >= previous.updated_at:
                reports[report.id] = report
        self._reports = reports

    def statuses(self, now: datetime | None = None) -> list[PassStatus]:
        at = (now or datetime.now(UTC)).astimezone(UTC)
        result = []
        for item in PASSES:
            report = self._reports.get(item.id)
            if report and timedelta(0) <= at - report.updated_at < timedelta(hours=24):
                result.append(PassStatus(**(asdict(item) | report.model_dump())))
                continue
            winter = not item.typical_open_month <= at.month <= item.typical_close_month
            result.append(
                PassStatus(
                    **asdict(item),
                    status="seasonal_likely_closed" if winter else "unknown",
                    reason=(
                        "Likely seasonal closure. Check local road notices."
                        if winter
                        else "No current report. Check local road notices."
                    ),
                    source="seasonal",
                    updated_at=at,
                )
            )
        return result
