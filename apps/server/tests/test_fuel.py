"""Spain's MITECO and Italy's MIMIT fuel feeds. All requests use synthetic responses."""

from __future__ import annotations

import asyncio
from datetime import UTC, datetime
from threading import Event

import httpx
import pytest
from fastapi.testclient import TestClient
from pydantic import ValidationError

from ride_relay_server.app import create_app
from ride_relay_server.config import Settings
from ride_relay_server.fuel import (
    ES_SOURCE_ID,
    FUEL_PRICES_CAPABILITY,
    IT_SOURCE_ID,
    FuelPriceError,
    FuelPriceService,
    MimitSource,
    MitecoSource,
    SourceSnapshot,
    parse_mimit,
    parse_miteco,
)

ROW = {
    "IDEESS": "12345",
    "Rótulo": " ESTACIÓN   RONDA ",
    "Dirección": "CARRETERA A-367 KM 2",
    "Municipio": "Ronda",
    "Latitud": "36,746200",
    "Longitud (WGS84)": "-5,161200",
    "Precio Gasolina 95 E10": "1,539",
    "Precio Gasolina 95 E5": "1,549",
    "Precio Gasolina 98 E5": "1,729",
    "Precio Gasoleo A": "1,449",
    "Precio Gasoleo Premium": "1,519",
    "Precio Gasolina 98 E10": "1,859",
}
BODY = {
    "Fecha": "15/07/2026 14:35:06",
    "ListaEESSPrecio": [ROW],
    "ResultadoConsulta": "OK",
    "Nota": "Datos de estaciones de servicio",
}
NOW = datetime(2026, 7, 15, 12, 40, tzinfo=UTC)
BOUNDS = {"west": -5.3, "south": 36.6, "east": -5.0, "north": 36.9}


def test_miteco_is_opt_in_with_an_independent_schedule(settings):
    assert not settings.fuel_es_enabled
    assert settings.fuel_es_refresh_seconds == 1800
    assert settings.fuel_es_url == (
        "https://sedeaplicaciones.minetur.gob.es/ServiciosRESTCarburantes/"
        "PreciosCarburantes/EstacionesTerrestres/"
    )
    for override in ({"fuel_es_url": "http://example.org/"}, {"fuel_es_refresh_seconds": 0}):
        with pytest.raises(ValidationError):
            Settings.model_validate({**settings.model_dump(), **override})


@pytest.mark.parametrize(
    ("date", "reported"),
    [
        ("15/07/2026 14:35:06", "2026-07-15T12:35:06Z"),
        ("01/01/2026 00:00:01", "2025-12-31T23:00:01Z"),
        ("29/03/2026 03:00:00", "2026-03-29T01:00:00Z"),
        ("25/10/2026 03:00:00", "2026-10-25T02:00:00Z"),
    ],
)
def test_miteco_prices_and_madrid_publication_time(date, reported):
    station = parse_miteco({**BODY, "Fecha": date}, maximum_stations=1)["es:12345"]
    assert station.source == ES_SOURCE_ID
    assert station.latitude == 36.7462
    assert station.longitude == -5.1612
    assert station.brand == "ESTACIÓN RONDA"
    assert station.name == ROW["Dirección"]
    assert station.as_json()["prices"] == {
        grade: {"minorPerLitre": value, "reportedAt": reported}
        for grade, value in {
            "e5": 154.9,
            "e10": 153.9,
            "diesel": 144.9,
            "dieselPremium": 151.9,
        }.items()
    }


def test_e5_falls_back_only_when_95_e5_is_absent():
    rows = [
        {**ROW, "IDEESS": "1", "Precio Gasolina 95 E5": " "},
        {**ROW, "IDEESS": "2", "Precio Gasolina 95 E5": "malformed"},
        {**ROW, "IDEESS": "3", "Precio Gasolina 95 E5": None, "Precio Gasolina 98 E5": ""},
        {k: v for k, v in ROW.items() if k != "Precio Gasolina 95 E5"},
    ]
    stations = parse_miteco({**BODY, "ListaEESSPrecio": rows}, maximum_stations=4)
    assert stations["es:1"].prices["e5"].minor_per_litre == 172.9
    assert stations["es:12345"].prices["e5"].minor_per_litre == 172.9
    assert "e5" not in stations["es:2"].prices
    assert "e5" not in stations["es:3"].prices


def test_invalid_stations_and_prices_are_filtered_without_losing_valid_grades():
    rows = [
        None,
        {},
        {**ROW, "IDEESS": ""},
        {**ROW, "Latitud": "NaN"},
        {**ROW, "Latitud": "91,000"},
        {**ROW, "Longitud (WGS84)": "-181,00"},
        {**ROW, "Latitud": "0", "Longitud (WGS84)": "0"},
        {
            **ROW,
            "Latitud": "28,1235",
            "Longitud (WGS84)": "-15,4363",
            "Precio Gasolina 95 E5": "0,499",
            "Precio Gasolina 95 E10": "4,001",
            "Precio Gasoleo A": "0,500",
            "Precio Gasoleo Premium": "4,000",
        },
    ]
    stations = parse_miteco({**BODY, "ListaEESSPrecio": rows}, maximum_stations=1)
    assert list(stations) == ["es:12345"]
    assert {k: v.minor_per_litre for k, v in stations["es:12345"].prices.items()} == {
        "diesel": 50,
        "dieselPremium": 400,
    }


@pytest.mark.parametrize(
    "body",
    [
        None,
        [],
        {},
        {**BODY, "Fecha": "bad"},
        {**BODY, "ResultadoConsulta": "ERROR"},
        {**BODY, "ListaEESSPrecio": {}},
    ],
)
def test_rejects_bad_miteco_envelopes(body):
    with pytest.raises(FuelPriceError):
        parse_miteco(body, maximum_stations=1)


def test_station_limit_rejects_partial_snapshot():
    rows = [ROW, {**ROW, "IDEESS": "9999"}]
    with pytest.raises(FuelPriceError, match="more stations"):
        parse_miteco({**BODY, "ListaEESSPrecio": rows}, maximum_stations=1)


def test_miteco_preserves_snapshot_on_failed_empty_or_oversized_refresh(settings):
    enabled = settings.model_copy(
        update={"fuel_es_enabled": True, "fuel_es_maximum_source_bytes": 2048}
    )
    responses = iter(
        [
            httpx.Response(200, json=BODY),
            httpx.Response(503),
            httpx.Response(200, content=b"{bad"),
            httpx.Response(200, json={**BODY, "ListaEESSPrecio": []}),
            httpx.Response(200, content=b" " * 2049),
        ]
    )

    async def scenario():
        async with httpx.AsyncClient(
            transport=httpx.MockTransport(lambda _: next(responses))
        ) as client:
            source = MitecoSource(enabled, client=client, clock=lambda: NOW)
            service = FuelPriceService(enabled, sources=[source], clock=lambda: NOW)
            assert await service.refresh_once(source)
            first = service.viewport(**BOUNDS)
            for _ in range(4):
                assert not await service.refresh_once(source)
                assert service.viewport(**BOUNDS) == first

    asyncio.run(scenario())


def test_miteco_network_failure(settings):
    def disconnected(request):
        raise httpx.ConnectError("offline")

    async def scenario():
        async with httpx.AsyncClient(transport=httpx.MockTransport(disconnected)) as client:
            with pytest.raises(FuelPriceError, match="could not be reached"):
                await MitecoSource(settings, client=client).refresh(SourceSnapshot())

    asyncio.run(scenario())


def test_spanish_feed_wires_into_the_existing_capability_and_viewport(settings):
    enabled = settings.model_copy(update={"fuel_es_enabled": True, "fuel_es_refresh_seconds": 1234})
    waits = []
    parked = Event()

    def handler(request):
        assert str(request.url) == enabled.fuel_es_url
        assert "authorization" not in request.headers
        return httpx.Response(200, json=BODY)

    async def sleep(seconds):
        waits.append(seconds)
        parked.set()
        await asyncio.Event().wait()

    client = httpx.AsyncClient(transport=httpx.MockTransport(handler))
    service = FuelPriceService(enabled, client=client, clock=lambda: NOW, sleep=sleep)
    with TestClient(create_app(enabled, fuel_price_service=service)) as relay:
        assert parked.wait(timeout=5)
        assert waits == [1234]
        assert FUEL_PRICES_CAPABILITY in relay.get("/api/v1/compatibility").json()["capabilities"]
        result = relay.get("/api/v1/fuel/prices", params=BOUNDS).json()
        assert result["sources"] == [
            {
                "id": "es-miteco",
                "name": "MITECO",
                "currency": "EUR",
                "checkedAt": "2026-07-15T12:40:00Z",
                "attribution": (
                    "Ministerio para la Transición Ecológica y el Reto Demográfico "
                    "(MITECO) — Geoportal de Hidrocarburos."
                ),
                "reportErrorUrl": "https://geoportalgasolineras.es/",
            }
        ]
        assert [station["id"] for station in result["stations"]] == ["es:12345"]
        assert service.viewport(west=0, south=0, east=0.1, north=0.1)["stations"] == []
    asyncio.run(client.aclose())


ITALY_STATIONS = """Estrazione del 2026-07-15
idImpianto|Gestore|Bandiera|Tipo Impianto|Nome Impianto|Addr|City|Prov|Latitudine|Longitudine
17|Company| Agip  Eni |Stradale|"Città| Centro"|Street|Roma|RM|41.9028|12.4964
18|Company|Test|Stradale|Island|Road|Palermo|PA|38.1157|13.3615
""".encode()
ITALY_HEADER = b"""Estrazione del 2026-07-15
idImpianto|descCarburante|prezzo|isSelf|dtComu
"""
ITALY_PRICES = (
    ITALY_HEADER
    + b"""17|Benzina|2.100|0|15/07/2026 13:00:00
17|Benzina|1.899|1|15/07/2026 11:00:00
17|Benzina|1.765|1|15/07/2026 12:00:00
17|Benzina|1.700|1|14/07/2026 12:00:00
17|Benzina|2.200|0|15/07/2026 14:00:00
17|Gasolio|1.789|0|01/01/2026 00:01:00
18|Blue Diesel|1.999|1|29/03/2026 03:00:00
"""
)
ROME = {"west": 12.4, "south": 41.8, "east": 12.6, "north": 42.0}


def test_mimit_is_opt_in_with_validated_https_endpoints(settings):
    assert not settings.fuel_it_enabled
    assert settings.fuel_it_refresh_seconds == 3600
    base = "https://www.mimit.gov.it/images/exportCSV/"
    assert settings.fuel_it_stations_url == base + "anagrafica_impianti_attivi.csv"
    assert settings.fuel_it_prices_url == base + "prezzo_alle_8.csv"
    assert settings.fuel_it_maximum_stations >= 24_030
    for override in (
        {"fuel_it_stations_url": "http://example.org/"},
        {"fuel_it_prices_url": "https://user@example.org/"},
        {"fuel_it_refresh_seconds": 0},
    ):
        with pytest.raises(ValidationError):
            Settings.model_validate({**settings.model_dump(), **override})


@pytest.mark.parametrize("separator", [b"|", b";"])
def test_mimit_joins_grades_prefers_self_and_converts_rome_time(separator):
    stations = parse_mimit(
        b"\xef\xbb\xbf" + ITALY_STATIONS.replace(b"|", separator),
        ITALY_PRICES.replace(b"|", separator),
        maximum_stations=2,
    )
    station = stations["it:17"]
    assert station.source == IT_SOURCE_ID
    assert (station.latitude, station.longitude) == (41.9028, 12.4964)
    assert station.brand == "Agip Eni"
    assert station.name == f"Città{separator.decode()} Centro"
    assert station.as_json()["prices"] == {
        "e5": {"minorPerLitre": 176.5, "reportedAt": "2026-07-15T10:00:00Z"},
        "diesel": {"minorPerLitre": 178.9, "reportedAt": "2025-12-31T23:01:00Z"},
    }
    assert stations["it:18"].as_json()["prices"] == {
        "dieselPremium": {"minorPerLitre": 199.9, "reportedAt": "2026-03-29T01:00:00Z"}
    }


@pytest.mark.parametrize(
    "name", ["Blue Diesel", "Gasolio Special", "Hi-Q Diesel", "Excellium Diesel", "Gasolio Alpino"]
)
def test_mimit_filters_bad_rows_and_unknown_grades(name):
    stations = (
        ITALY_STATIONS
        + b"""19|Company|Test|Stradale|Invalid|Road|Roma|RM|NaN|12.49
20|Company|Test|Stradale|Invalid|Road|Roma|RM|41.9|0
21|Company|Test|Stradale|Invalid|Road|Roma|RM|12.49|41.9
"""
    )
    prices = (
        ITALY_HEADER
        + f"""17|{name}|4,000|1|25/10/2026 03:00:00
17|Gasolio|0.500|0|25/10/2026 03:00:00
17|Gasolio|0.499|1|25/10/2026 03:00:00
17|Benzina|4.001|1|25/10/2026 03:00:00
17|Benzina|1.700|1|bad
17|Benzina|1.700|2|25/10/2026 03:00:00
17|Benzina|NaN|1|25/10/2026 03:00:00
17|Benzina
18|GPL|1.200|1|25/10/2026 03:00:00
18|Metano|1.200|1|25/10/2026 03:00:00
18|Benzina Special|1.900|1|25/10/2026 03:00:00
19|Benzina|1.900|1|25/10/2026 03:00:00
20|Benzina|1.900|1|25/10/2026 03:00:00
21|Benzina|1.900|1|25/10/2026 03:00:00
22|Benzina|1.900|1|25/10/2026 03:00:00
""".encode()
    )
    result = parse_mimit(stations, prices, maximum_stations=2)
    assert list(result) == ["it:17"]
    assert result["it:17"].as_json()["prices"] == {
        "dieselPremium": {"minorPerLitre": 400, "reportedAt": "2026-10-25T02:00:00Z"},
        "diesel": {"minorPerLitre": 50, "reportedAt": "2026-10-25T02:00:00Z"},
    }


def test_mimit_rejects_excess_stations_even_before_join():
    with pytest.raises(FuelPriceError, match="more stations"):
        parse_mimit(ITALY_STATIONS, ITALY_HEADER, maximum_stations=1)


def test_mimit_keeps_previous_snapshot_when_either_file_fails(settings):
    enabled = settings.model_copy(
        update={"fuel_it_enabled": True, "fuel_price_maximum_source_bytes": 1024}
    )
    failures = [
        (503, b"", b""),
        (200, b" " * 1025, ITALY_PRICES),
        (200, ITALY_STATIONS, b" " * 1025),
        (200, ITALY_STATIONS, b"invalid"),
        (200, ITALY_STATIONS, ITALY_HEADER),
        (200, ITALY_STATIONS, ITALY_PRICES.replace(b"prezzo", b"unknown")),
        (200, ITALY_STATIONS, b"\xff"),
        (200, ITALY_STATIONS, None),
    ]

    async def scenario():
        status, stations, prices = 200, ITALY_STATIONS, ITALY_PRICES

        def handler(request):
            if str(request.url) == enabled.fuel_it_stations_url:
                return httpx.Response(status, content=stations)
            if prices is None:
                raise httpx.ConnectError("offline")
            return httpx.Response(200, content=prices)

        async with httpx.AsyncClient(transport=httpx.MockTransport(handler)) as client:
            source = MimitSource(enabled, client=client, clock=lambda: NOW)
            service = FuelPriceService(enabled, sources=[source], clock=lambda: NOW)
            assert await service.refresh_once(source)
            first = service.viewport(**ROME)
            for failure in failures:
                status, stations, prices = failure
                assert not await service.refresh_once(source)
                assert service.viewport(**ROME) == first

    asyncio.run(scenario())


def test_mimit_wires_into_existing_relay_and_refreshes_independently(settings):
    enabled = settings.model_copy(update={"fuel_it_enabled": True, "fuel_it_refresh_seconds": 3456})
    feeds = {enabled.fuel_it_stations_url: ITALY_STATIONS, enabled.fuel_it_prices_url: ITALY_PRICES}
    waits = []
    parked = Event()

    def handler(request):
        assert "authorization" not in request.headers
        return httpx.Response(200, content=feeds[str(request.url)])

    async def sleep(seconds):
        waits.append(seconds)
        parked.set()
        await asyncio.Event().wait()

    client = httpx.AsyncClient(transport=httpx.MockTransport(handler))
    service = FuelPriceService(enabled, client=client, clock=lambda: NOW, sleep=sleep)
    with TestClient(create_app(enabled, fuel_price_service=service)) as relay:
        assert parked.wait(timeout=5)
        assert waits == [3456]
        assert FUEL_PRICES_CAPABILITY in relay.get("/api/v1/compatibility").json()["capabilities"]
        result = relay.get("/api/v1/fuel/prices", params=ROME).json()
        assert result["sources"] == [
            {
                "id": "it-mimit",
                "name": "MIMIT",
                "currency": "EUR",
                "checkedAt": "2026-07-15T12:40:00Z",
                "attribution": (
                    "Ministero delle Imprese e del Made in Italy (MIMIT) — "
                    "Osservaprezzi Carburanti, IODL 2.0."
                ),
                "reportErrorUrl": "https://carburanti.mise.gov.it/",
            }
        ]
        assert [station["id"] for station in result["stations"]] == ["it:17"]
    asyncio.run(client.aclose())
