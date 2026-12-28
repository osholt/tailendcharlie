from __future__ import annotations

from contextlib import contextmanager
from datetime import UTC, datetime, timedelta

import pytest
from fastapi.testclient import TestClient
from pydantic import SecretStr
from sqlalchemy import select

from ride_relay_server import cleanup
from ride_relay_server.app import create_app
from ride_relay_server.models import DiscoveryFeature, DiscoveryModerationEvent, DiscoverySuggestion


@contextmanager
def _admin_client(settings):
    configured = settings.model_copy(
        update={
            "discovery_admin_token": SecretStr("admin-token-at-least-32-characters"),
            "discovery_admin_name": "test-reviewer",
        }
    )
    with TestClient(create_app(configured)) as client:
        yield client


def _suggestion(client_submission_id: str = "browser-draft-1") -> dict:
    return {
        "clientSubmissionId": client_submission_id,
        "category": "mountain_pass",
        "action": "add",
        "targetFeatureId": None,
        "name": "Test summit",
        "reason": "Mapped summit sign and public road access",
        "evidenceUrl": "https://www.openstreetmap.org/copyright",
        "geometry": {"type": "Point", "coordinates": [-3.115, 52.01]},
        "createdAt": "2026-07-22T12:00:00Z",
    }


def test_unreviewed_suggestion_is_private_until_admin_approval(settings):
    with _admin_client(settings) as client:
        submitted = client.post(
            "/api/v1/discovery/suggestions",
            json=_suggestion(),
        )
        assert submitted.status_code == 202
        suggestion_id = submitted.json()["id"]
        assert set(submitted.json()) == {
            "id",
            "clientSubmissionId",
            "status",
            "submittedAt",
            "updatedAt",
            "publishedFeatureId",
        }

        bounds = (
            "/api/v1/discovery/features"
            "?west=-3.2&south=51.9&east=-3&north=52.1&categories=mountain_pass"
        )
        assert client.get(bounds).json()["features"] == []
        assert client.get("/api/v1/admin/discovery/suggestions").status_code == 401

        admin_headers = {"authorization": "Bearer admin-token-at-least-32-characters"}
        queue = client.get(
            "/api/v1/admin/discovery/suggestions",
            headers=admin_headers,
        )
        assert queue.status_code == 200
        assert queue.json()["suggestions"][0]["reason"].startswith("Mapped summit")

        approved = client.post(
            f"/api/v1/admin/discovery/suggestions/{suggestion_id}:moderate",
            headers=admin_headers,
            json={"action": "approve", "reason": "Location and licence checked"},
        )
        assert approved.status_code == 200
        assert approved.json()["status"] == "approved"
        assert approved.json()["auditTrail"][0]["actor"] == "test-reviewer"

        public = client.get(bounds)
        assert public.status_code == 200
        feature = public.json()["features"][0]
        assert feature["properties"]["moderationStatus"] == "approved"
        assert feature["properties"]["approvedRevisionId"] == suggestion_id
        assert public.headers["cache-control"].startswith("public")


def test_rejected_and_superseded_suggestions_never_publish(settings):
    with _admin_client(settings) as client:
        headers = {"authorization": "Bearer admin-token-at-least-32-characters"}
        for index, action in enumerate(("reject", "supersede"), start=1):
            response = client.post(
                "/api/v1/discovery/suggestions",
                json=_suggestion(f"rejected-{index}"),
            )
            moderated = client.post(
                f"/api/v1/admin/discovery/suggestions/{response.json()['id']}:moderate",
                headers=headers,
                json={"action": action, "reason": "Duplicate or unsuitable evidence"},
            )
            assert moderated.status_code == 200
            assert moderated.json()["publishedFeatureId"] is None

        public = client.get(
            "/api/v1/discovery/features"
            "?west=-3.2&south=51.9&east=-3&north=52.1&categories=mountain_pass"
        )
        assert public.json()["features"] == []


def test_submission_identifier_is_idempotent_but_cannot_change_body(client):
    first = client.post("/api/v1/discovery/suggestions", json=_suggestion())
    replay = client.post("/api/v1/discovery/suggestions", json=_suggestion())
    assert replay.status_code == 202
    assert replay.json()["id"] == first.json()["id"]

    changed = _suggestion()
    changed["name"] = "Different summit"
    conflict = client.post("/api/v1/discovery/suggestions", json=changed)
    assert conflict.status_code == 409


def test_public_discovery_requests_must_be_geographically_bounded(client):
    response = client.get(
        "/api/v1/discovery/features?west=-10&south=40&east=10&north=60&categories=mountain_pass"
    )
    assert response.status_code == 400


_VIEW = "/api/v1/discovery/features?min_lon=-3.2&min_lat=51.9&max_lon=-3&max_lat=52.1"
_HEADERS = {"authorization": "Bearer admin-token-at-least-32-characters"}


def _moderate(client, payload, action="approve"):
    receipt = client.post("/api/v1/discovery/suggestions", json=payload)
    assert receipt.status_code == 202
    assert "observation" not in receipt.json()
    response = client.post(
        f"/api/v1/admin/discovery/suggestions/{receipt.json()['id']}:moderate",
        headers=_HEADERS,
        json={"action": action, "reason": "Checked against local evidence"},
    )
    assert response.status_code == 200
    return response.json()


@pytest.mark.parametrize("category", ["biker_stop", "fuel_station", "ev_charger", "viewpoint"])
def test_poi_edit_close_and_reopen(settings, category):
    with _admin_client(settings) as client:
        payload = _suggestion("edit")
        del payload["targetFeatureId"]
        payload.update(
            action="correct",
            category=category,
            target_id="bundled-1",
            evidenceUrl=None,
            opening_hours="Mo-Fr 09:00-17:00",
            biker_tags=["parking", "hot food"],
            observation="Private reviewer context",
        )
        result = _moderate(client, payload)
        assert result["targetFeatureId"] == result["target_id"] == "bundled-1"
        assert result["observation"] == payload["observation"]
        assert result["geometry"] == payload["geometry"]
        response = client.get(_VIEW)
        assert "observation" not in response.text
        feature = response.json()["features"][0]
        assert feature["geometry"] == payload["geometry"]
        properties = feature["properties"]
        assert properties["id"] == "bundled-1"
        assert properties["sourceUrl"] is None
        assert properties["opening_hours"] == payload["opening_hours"]
        assert properties["biker_tags"] == payload["biker_tags"]
        for action in ("close", "still_open", "remove"):
            _moderate(
                client,
                _suggestion(action)
                | {
                    "action": action,
                    "category": category,
                    "targetFeatureId": "bundled-1",
                    "name": "Unrelated report title",
                },
            )
            visible = action == "still_open"
            assert len(client.get(_VIEW).json()["features"]) == int(visible)
            overlay = client.get(_VIEW + "&include_removals=true").json()["features"]
            assert len(overlay) == 1
            assert overlay[0]["properties"]["status"] == ("active" if visible else "removed")
            if visible:
                assert overlay[0]["properties"]["name"] == payload["name"]
            else:
                assert overlay[0]["geometry"] is None
                assert set(overlay[0]["properties"]) == {
                    "id",
                    "category",
                    "status",
                    "moderationStatus",
                }


@pytest.mark.parametrize(
    "change",
    [
        {"action": "close"},
        {"action": "still_open", "targetFeatureId": "   "},
        {"biker_tags": ["x"] * 17},
        {"biker_tags": ["<script>"]},
        {"opening_hours": "x" * 257},
        {"observation": "x" * 501},
        {"geometry": {"type": "Point", "coordinates": [False, 50]}},
        {
            "category": "fuel_station",
            "geometry": {"type": "LineString", "coordinates": [[0, 0], [1, 1]]},
        },
    ],
)
def test_invalid_structured_edits_are_rejected(client, change):
    assert (
        client.post("/api/v1/discovery/suggestions", json=_suggestion() | change).status_code == 400
    )


def test_filter_before_limit_including_crossing_roads(settings):
    with _admin_client(settings) as client:
        revision = _moderate(client, _suggestion())
        with client.app.state.session_factory() as session:
            common = dict(
                category="good_biking_road",
                name="Road",
                status="active",
                source_name="Test",
                source_feature_id="test",
                confidence="reviewed",
                warning="Test",
                approved_revision_id=revision["id"],
                last_verified_at=datetime.now(UTC),
            )
            for i in range(1001):
                session.add(
                    DiscoveryFeature(
                        id=f"a-{i}",
                        **common,
                        geometry_json={"type": "LineString", "coordinates": [[-4, 51], [-3, 51]]},
                    )
                )
            session.add(
                DiscoveryFeature(
                    id="z-crossing",
                    **common,
                    geometry_json={"type": "LineString", "coordinates": [[-4, 52], [-2, 52]]},
                )
            )
            session.commit()
        features = client.get(_VIEW + "&categories=good_biking_road").json()["features"]
        assert [f["properties"]["id"] for f in features] == ["z-crossing"]
        assert client.get(_VIEW + "&west=-3").status_code == 400
        assert client.get("/api/v1/discovery/features?min_lat=51").status_code == 400


def test_scheduled_cleanup_removes_expired_private_records_and_audits(settings, monkeypatch):
    with _admin_client(settings) as client:
        for action in ("reject", "supersede", "approve", "request_changes"):
            _moderate(client, _suggestion(action), action)
        _moderate(client, _suggestion("recent"), "reject")
        with client.app.state.session_factory() as session:
            for row in session.scalars(select(DiscoverySuggestion)):
                if row.client_submission_id != "recent":
                    row.updated_at = datetime.now(UTC) - timedelta(days=91)
            session.commit()
        monkeypatch.setattr(cleanup, "get_settings", lambda: settings)
        cleanup.main()
        with client.app.state.session_factory() as session:
            assert set(session.scalars(select(DiscoverySuggestion.client_submission_id))) == {
                "approve",
                "request_changes",
                "recent",
            }
            assert len(list(session.scalars(select(DiscoveryModerationEvent)))) == 3
