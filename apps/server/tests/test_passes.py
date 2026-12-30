from datetime import UTC, datetime, timedelta

import pytest
from fastapi.testclient import TestClient

from ride_relay_server.passes import PassStatusRegistry

URL = "/api/v1/passes/status"


def test_passes_and_bounds(client: TestClient):
    all_passes = client.get(URL).json()["passes"]
    assert len(all_passes) == len({p["id"] for p in all_passes}) >= 30
    assert {p["country_code"] for p in all_passes} >= {
        "FR",
        "IT",
        "CH",
        "AT",
        "AD",
        "ES",
        "NO",
        "US",
        "GB",
    }
    assert all(p["status"] in {"unknown", "seasonal_likely_closed"} for p in all_passes)
    bounds = dict(min_lat=45, max_lat=45.1, min_lon=6.3, max_lon=6.5)
    passes = client.get(URL, params={**bounds, "country_code": "fr"}).json()["passes"]
    assert [p["id"] for p in passes] == ["galibier"]
    assert client.get(URL, params={**bounds, "country_code": "IT"}).json()["passes"] == []
    assert client.get(URL, params={"max_lat": 91}).status_code in {400, 422}
    assert client.get(URL, params={"min_lon": 50, "max_lon": 20}).status_code == 400


def test_no_live_claim_from_calendar():
    registry = PassStatusRegistry()
    winter = {p.id: p for p in registry.statuses(datetime(2027, 1, 1, tzinfo=UTC))}
    assert winter["galibier"].status == "seasonal_likely_closed"
    assert winter["bealach-na-ba"].status == "unknown"
    assert all(p.source == "seasonal" for p in winter.values())
    summer = registry.statuses(datetime(2027, 7, 1, tzinfo=UTC))
    assert all(p.status == "unknown" for p in summer)


def test_feed_override_expires_and_rejects_invalid_batches(client: TestClient):
    registry = client.app.state.pass_registry
    now = datetime.now(UTC)
    update = dict(id="galibier", status="closed", source="test feed", reason="Snow", updated_at=now)
    registry.apply_status_updates([update])
    registry.apply_status_updates(
        [{**update, "status": "open", "updated_at": now - timedelta(hours=1)}]
    )
    with pytest.raises(ValueError):
        registry.apply_status_updates([{**update, "status": "open"}, {**update, "id": "missing"}])
    with pytest.raises(ValueError):
        registry.apply_status_updates([{**update, "updated_at": now + timedelta(days=1)}])
    with pytest.raises(ValueError):
        registry.apply_status_updates([{**update, "status": "seasonal_likely_closed"}])
    item = next(p for p in client.get(URL).json()["passes"] if p["id"] == "galibier")
    assert (item["status"], item["source"], item["reason"]) == ("closed", "test feed", "Snow")
    assert all(p.source == "seasonal" for p in registry.statuses(now + timedelta(days=1)))
