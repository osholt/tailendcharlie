from __future__ import annotations

import asyncio
import hmac
import json
import re
import time
from collections.abc import Callable
from contextlib import asynccontextmanager
from typing import get_args

import httpx
from fastapi import BackgroundTasks, Depends, FastAPI, Query, Request, Response
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.middleware.trustedhost import TrustedHostMiddleware
from fastapi.responses import JSONResponse
from prometheus_client import (
    CONTENT_TYPE_LATEST,
    CollectorRegistry,
    Counter,
    Histogram,
    generate_latest,
)
from pydantic import ValidationError
from sqlalchemy import text
from sqlalchemy.orm import Session, sessionmaker

from .charging import CHARGING_CAPABILITY, charger_viewport
from .client_build_gate import (
    PLATFORM_ANDROID,
    PLATFORM_IOS,
    minimum_builds,
    unmet_minimum_build,
)
from .config import Settings, get_settings
from .crypto import CursorCodec, DataCipher, base64url, sha256, token_hash
from .database import (
    create_database_engine,
    create_session_factory,
    initialize_schema,
    session_dependency,
)
from .discovery import (
    create_suggestion,
    list_suggestions,
    moderate_suggestion,
    public_feature_collection,
    record_road_rating,
    road_rating_report,
    suggestion_json,
)
from .eta import EtaProfileRequest, public_factors, remove_profile, save_profile
from .fuel import FUEL_PRICES_CAPABILITY, FuelPriceService, validate_fuel_viewport
from .heatmap import (
    accept_contribution,
    authenticate_contributor,
    public_cells,
    register_contributor,
    revoke_contributor,
)
from .observer import (
    create_observer_grant,
    get_managed_observer_grant,
    grant_json,
    observer_snapshot,
    publish_observer_snapshot,
    revoke_observer_grant,
)
from .passes import PassStatusRegistry
from .push import PushDispatcher, register_push, registration_json, revoke_push
from .rate_limit import SlidingWindowRateLimiter
from .schemas import (
    CompatibilityResponse,
    CreateObserverGrantRequest,
    CreateObserverGrantResponse,
    CreatePlanRequest,
    CreatePlanResponse,
    DiscoveryCategory,
    DiscoveryModerationRequest,
    DiscoverySuggestionRequest,
    GetPlanResponse,
    HeatmapContributionRequest,
    HeatmapContributorRegistrationRequest,
    JoinCodeResponse,
    ObserverGrantResponse,
    ObserverSnapshotResponse,
    PassStatusListResponse,
    PresenceSyncRequest,
    PresenceSyncResponse,
    PublishObserverSnapshotRequest,
    PushRegistrationRequest,
    PushRegistrationResponse,
    RegisterJoinCodeRequest,
    RoadRatingRequest,
    SyncRequest,
    TrafficRerouteRequest,
)
from .service import RelayService, RelayServiceError
from .traffic import (
    TomTomOrbisTrafficProvider,
    TrafficIncidentProvider,
    TrafficProviderError,
    validate_uk_incident_bounds,
    validate_uk_reroute,
)

OBSERVER_API_TOKEN = re.compile(r"^(?:om1|op1|ro1)_[A-Za-z0-9_-]{43}$")
RIDE_API_TOKEN = re.compile(r"^rr1_[A-Za-z0-9_-]{43}$")


def create_app(
    settings: Settings | None = None,
    *,
    traffic_provider: TrafficIncidentProvider | None = None,
    fuel_price_service: FuelPriceService | None = None,
) -> FastAPI:
    settings = settings or get_settings()
    engine = create_database_engine(settings)
    session_factory = create_session_factory(engine)
    cipher = DataCipher(settings.decoded_key("data_encryption_key"))
    service = RelayService(
        settings,
        cipher,
        CursorCodec(settings.decoded_key("cursor_signing_key")),
    )
    limiter = SlidingWindowRateLimiter(
        maximum_requests=settings.rate_limit_requests,
        window_seconds=settings.rate_limit_window_seconds,
    )
    join_code_limiter = SlidingWindowRateLimiter(
        maximum_requests=settings.join_code_lookup_rate_limit_requests,
        window_seconds=settings.join_code_lookup_rate_limit_window_seconds,
    )
    # A tighter, IP-independent cap on token-less lookups: the six-digit code
    # alone is brute-forceable across many source IPs, so the global window
    # bounds the whole keyspace's guess rate regardless of IP diversity.
    # Requests carrying a valid resolve token skip this cap entirely - they
    # are protected cryptographically rather than by rate.
    join_code_global_limiter = SlidingWindowRateLimiter(
        maximum_requests=settings.join_code_global_rate_limit_requests,
        window_seconds=settings.join_code_lookup_rate_limit_window_seconds,
        maximum_keys=1,
    )
    discovery_suggestion_limiter = SlidingWindowRateLimiter(
        maximum_requests=settings.discovery_suggestion_rate_limit_requests,
        window_seconds=settings.discovery_suggestion_rate_limit_window_seconds,
    )
    # In-memory and keyed by IP, like every other limiter here: it holds a
    # monotonic clock reading per key and never writes an address to the
    # database, so nothing about a rating is persisted alongside its source.
    discovery_rating_limiter = SlidingWindowRateLimiter(
        maximum_requests=settings.discovery_rating_rate_limit_requests,
        window_seconds=settings.discovery_rating_rate_limit_window_seconds,
    )
    plan_create_limiter = SlidingWindowRateLimiter(
        maximum_requests=settings.plan_create_rate_limit_requests,
        window_seconds=settings.plan_create_rate_limit_window_seconds,
    )
    plan_lookup_limiter = SlidingWindowRateLimiter(
        maximum_requests=settings.plan_lookup_rate_limit_requests,
        window_seconds=settings.plan_lookup_rate_limit_window_seconds,
    )
    observer_read_limiter = SlidingWindowRateLimiter(
        maximum_requests=settings.observer_read_rate_limit_requests,
        window_seconds=settings.observer_read_rate_limit_window_seconds,
    )
    observer_ip_abuse_limiter = SlidingWindowRateLimiter(
        maximum_requests=settings.observer_ip_abuse_rate_limit_requests,
        window_seconds=settings.observer_read_rate_limit_window_seconds,
    )
    observer_create_limiter = SlidingWindowRateLimiter(
        maximum_requests=settings.observer_create_rate_limit_requests,
        window_seconds=settings.observer_create_rate_limit_window_seconds,
    )
    observer_create_ip_abuse_limiter = SlidingWindowRateLimiter(
        maximum_requests=settings.observer_create_ip_abuse_rate_limit_requests,
        window_seconds=settings.observer_create_rate_limit_window_seconds,
    )
    traffic_incident_limiter = SlidingWindowRateLimiter(
        maximum_requests=settings.traffic_incident_rate_limit_requests,
        window_seconds=settings.traffic_incident_rate_limit_window_seconds,
    )
    traffic_reroute_limiter = SlidingWindowRateLimiter(
        maximum_requests=max(5, settings.traffic_incident_rate_limit_requests // 6),
        window_seconds=settings.traffic_incident_rate_limit_window_seconds,
    )
    fuel_price_limiter = SlidingWindowRateLimiter(
        maximum_requests=settings.fuel_price_rate_limit_requests,
        window_seconds=settings.fuel_price_rate_limit_window_seconds,
    )
    eta_write_limiter = SlidingWindowRateLimiter(maximum_requests=30, window_seconds=3600)
    eta_read_limiter = SlidingWindowRateLimiter(maximum_requests=120, window_seconds=3600)
    heatmap_registration_limiter = SlidingWindowRateLimiter(
        maximum_requests=settings.heatmap_registration_rate_limit_requests,
        window_seconds=settings.heatmap_rate_limit_window_seconds,
    )
    heatmap_contribution_limiter = SlidingWindowRateLimiter(
        maximum_requests=settings.heatmap_contribution_rate_limit_requests,
        window_seconds=settings.heatmap_rate_limit_window_seconds,
    )
    heatmap_public_limiter = SlidingWindowRateLimiter(
        maximum_requests=settings.heatmap_public_rate_limit_requests,
        window_seconds=settings.heatmap_rate_limit_window_seconds,
    )
    registry = CollectorRegistry()
    sync_requests = Counter(
        "ride_relay_sync_requests_total",
        "Internet relay synchronization requests",
        ("outcome",),
        registry=registry,
    )
    sync_duration = Histogram(
        "ride_relay_sync_duration_seconds",
        "Internet relay synchronization duration",
        registry=registry,
    )
    client_updates_required = Counter(
        "ride_relay_client_update_required_total",
        "Requests refused with update_required, by platform and reason, so a "
        "minimum-build or protocol raise can be watched before it is tightened",
        ("platform", "reason"),
        registry=registry,
    )
    join_code_requests = Counter(
        "ride_relay_join_code_requests_total",
        "Six-digit ride-code lookup requests",
        ("outcome",),
        registry=registry,
    )
    plan_requests = Counter(
        "ride_relay_plan_requests_total",
        "Pre-ride GPX plan requests",
        ("outcome",),
        registry=registry,
    )
    push_deliveries = Counter(
        "ride_relay_push_deliveries_total",
        "Best-effort push delivery outcomes without recipient or payload labels",
        ("outcome",),
        registry=registry,
    )
    heatmap_requests = Counter(
        "ride_relay_heatmap_requests_total",
        "Privacy-safe heatmap operations without geographic or contributor labels",
        ("operation", "outcome"),
        registry=registry,
    )
    heatmap_public_responses = Counter(
        "ride_relay_heatmap_public_responses_total",
        "Public heatmap response-size buckets without viewport labels",
        ("size",),
        registry=registry,
    )
    push_dispatcher = PushDispatcher.from_settings(settings, cipher)
    traffic_provider = traffic_provider or TomTomOrbisTrafficProvider(settings)
    fuel_price_service = fuel_price_service or FuelPriceService(settings)
    fuel_price_requests = Counter(
        "ride_relay_fuel_price_requests_total",
        "Fuel price viewport requests, without viewport labels",
        ("outcome",),
        registry=registry,
    )

    @asynccontextmanager
    async def lifespan(_: FastAPI):
        if settings.auto_create_schema:
            initialize_schema(engine)
        # One capability serves UK Fuel Finder, French prix-carburants,
        # Spanish MITECO and Italian MIMIT, each on its own schedule.
        fuel_price_service.start()
        yield
        push_dispatcher.close()
        await traffic_provider.close()
        await fuel_price_service.close()
        engine.dispose()

    app = FastAPI(
        title="Tail End Charlie Server",
        version="0.1.0",
        docs_url=None,
        redoc_url=None,
        openapi_url=None,
        lifespan=lifespan,
    )
    app.add_middleware(TrustedHostMiddleware, allowed_hosts=settings.trusted_hosts)
    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.discovery_allowed_origins,
        allow_methods=["GET", "POST", "DELETE", "OPTIONS"],
        allow_headers=["authorization", "content-type"],
    )
    app.state.settings = settings
    app.state.pass_registry = PassStatusRegistry()
    app.state.engine = engine
    app.state.session_factory = session_factory
    app.state.service = service
    app.state.push_dispatcher = push_dispatcher
    app.state.traffic_provider = traffic_provider
    app.state.fuel_price_service = fuel_price_service

    def database_session():
        yield from session_dependency(session_factory)

    @app.middleware("http")
    async def security_headers(request: Request, call_next: Callable):
        if request.method == "POST" and request.url.path == "/api/v1/eta/profile":
            body = bytearray()
            async for chunk in request.stream():
                if len(body) + len(chunk) > 1024:
                    return JSONResponse(
                        status_code=413, content={"error": "ETA profile is too large"}
                    )
                body.extend(chunk)
            request._body = bytes(body)
        if request.method == "POST" and request.url.path == "/api/v1/heatmap/contributions":
            content_length = request.headers.get("content-length")
            try:
                declared_length = int(content_length) if content_length is not None else None
            except ValueError:
                declared_length = settings.heatmap_maximum_payload_bytes + 1
            if (
                declared_length is not None
                and declared_length > settings.heatmap_maximum_payload_bytes
            ):
                return JSONResponse(
                    status_code=413,
                    content={"error": "Heatmap contribution is too large"},
                )
            body = bytearray()
            async for chunk in request.stream():
                if len(body) + len(chunk) > settings.heatmap_maximum_payload_bytes:
                    return JSONResponse(
                        status_code=413,
                        content={"error": "Heatmap contribution is too large"},
                    )
                body.extend(chunk)
            request._body = bytes(body)
        response = await call_next(request)
        response.headers["cache-control"] = (
            "public, max-age=86400, stale-while-revalidate=86400"
            if request.method == "GET" and request.url.path == "/api/v1/heatmap/cells"
            else "public, max-age=300, stale-while-revalidate=900"
            if request.method == "GET" and request.url.path == "/api/v1/discovery/features"
            else "no-store"
        )
        response.headers["x-content-type-options"] = "nosniff"
        response.headers["x-frame-options"] = "DENY"
        response.headers["referrer-policy"] = "no-referrer"
        return response

    @app.exception_handler(RelayServiceError)
    async def relay_error_handler(request: Request, error: RelayServiceError) -> JSONResponse:
        if request.url.path.startswith("/api/v1/heatmap/"):
            operation = (
                "view"
                if request.method == "GET"
                else "revoke"
                if request.method == "DELETE"
                else "contribute"
                if request.url.path.endswith("/contributions")
                else "register"
            )
            heatmap_requests.labels(
                operation=operation,
                outcome=f"http_{error.status_code}",
            ).inc()
        sync_requests.labels(outcome=f"http_{error.status_code}").inc()
        return JSONResponse(
            status_code=error.status_code,
            content={"error": error.message},
        )

    @app.exception_handler(RequestValidationError)
    async def request_validation_handler(_: Request, __: RequestValidationError) -> JSONResponse:
        return JSONResponse(status_code=400, content={"error": "Malformed request"})

    @app.get("/health/live", include_in_schema=False)
    def live() -> dict[str, str]:
        return {"status": "ok"}

    @app.get("/health/ready", include_in_schema=False)
    def ready(session: Session = Depends(database_session)) -> dict[str, str]:
        session.execute(text("SELECT 1"))
        return {"status": "ready"}

    @app.get("/metrics", include_in_schema=False)
    def metrics() -> Response:
        return Response(content=generate_latest(registry), media_type=CONTENT_TYPE_LATEST)

    @app.get("/api/v1/compatibility", include_in_schema=False)
    def compatibility() -> CompatibilityResponse:
        return CompatibilityResponse(
            serverBuildCommit=settings.build_commit,
            serverProtocol=settings.protocol_version,
            minimumClientProtocol=settings.minimum_client_protocol,
            maximumClientProtocol=settings.protocol_version,
            capabilities=sorted(
                set(settings.supported_capabilities)
                # Fuel prices are advertised only while a source is configured,
                # so the operator switches them on and off for every app from
                # the relay's environment alone (#951).
                | ({FUEL_PRICES_CAPABILITY} if fuel_price_service.configured else set())
                | ({CHARGING_CAPABILITY} if settings.charging_collector_url else set())
            ),
            requiredCapabilities=sorted(set(settings.required_capabilities)),
            cacheSeconds=settings.compatibility_cache_seconds,
            updateUrls={
                "default": settings.update_url,
                "iOS": settings.ios_update_url,
                "android": settings.android_update_url,
            },
            minimumClientBuilds=configured_minimum_builds(),
            serviceUrls=settings.service_urls,
        )

    def _heatmap_rate_limit(
        limiter: SlidingWindowRateLimiter,
        request: Request,
        prefix: str,
    ) -> None:
        client_ip = request.client.host if request.client is not None else "unknown"
        retry_after = limiter.check(f"{prefix}:{client_ip}")
        if retry_after is not None:
            raise RelayServiceError(429, "Heatmap request rate limit exceeded")

    def eta_rate_limit(request: Request, *, write: bool) -> None:
        limiter = eta_write_limiter if write else eta_read_limiter
        client_ip = request.client.host if request.client is not None else "unknown"
        if limiter.check(client_ip) is not None:
            raise RelayServiceError(429, "ETA request rate limit exceeded")

    @app.post("/api/v1/eta/profile")
    def update_eta_profile(
        payload: EtaProfileRequest, request: Request, session: Session = Depends(database_session)
    ) -> dict:
        eta_rate_limit(request, write=True)
        save_profile(session, request.headers.get("authorization", ""), payload)
        return {"schemaVersion": 1, "saved": True}

    @app.delete("/api/v1/eta/profile")
    def delete_eta_profile(request: Request, session: Session = Depends(database_session)) -> dict:
        eta_rate_limit(request, write=True)
        remove_profile(session, request.headers.get("authorization", ""))
        return {"schemaVersion": 1, "removed": True}

    @app.get("/api/v1/eta/factors")
    def get_eta_factors(request: Request, session: Session = Depends(database_session)) -> dict:
        eta_rate_limit(request, write=False)
        return public_factors(session)

    @app.post("/api/v1/heatmap/contributors", include_in_schema=False)
    def create_heatmap_contributor(
        payload: HeatmapContributorRegistrationRequest,
        request: Request,
        session: Session = Depends(database_session),
    ) -> JSONResponse:
        if not settings.heatmap_contributions_enabled:
            raise RelayServiceError(503, "Heatmap contributions are disabled")
        _heatmap_rate_limit(heatmap_registration_limiter, request, "heatmap-register")
        result = register_contributor(session, payload)
        heatmap_requests.labels(operation="register", outcome="accepted").inc()
        return JSONResponse(status_code=201, content=result)

    @app.post("/api/v1/heatmap/contributions", include_in_schema=False)
    def create_heatmap_contribution(
        payload: HeatmapContributionRequest,
        request: Request,
        session: Session = Depends(database_session),
    ) -> JSONResponse:
        if not settings.heatmap_contributions_enabled:
            raise RelayServiceError(503, "Heatmap contributions are disabled")
        if int(request.headers.get("content-length", "0") or 0) > (
            settings.heatmap_maximum_payload_bytes
        ):
            raise RelayServiceError(413, "Heatmap contribution is too large")
        _heatmap_rate_limit(heatmap_contribution_limiter, request, "heatmap-contribute")
        contributor = authenticate_contributor(
            session,
            request.headers.get("authorization", ""),
        )
        result = accept_contribution(
            session,
            contributor,
            payload,
            maximum_uploads_per_day=settings.heatmap_maximum_uploads_per_day,
        )
        heatmap_requests.labels(
            operation="contribute",
            outcome="duplicate" if result["duplicate"] else "accepted",
        ).inc()
        return JSONResponse(content=result)

    @app.delete("/api/v1/heatmap/contributors/current", include_in_schema=False)
    def delete_heatmap_contributor(
        request: Request,
        session: Session = Depends(database_session),
    ) -> JSONResponse:
        contributor = authenticate_contributor(
            session,
            request.headers.get("authorization", ""),
        )
        result = revoke_contributor(session, contributor)
        heatmap_requests.labels(operation="revoke", outcome="accepted").inc()
        return JSONResponse(content=result)

    @app.get("/api/v1/heatmap/cells", include_in_schema=False)
    def get_heatmap_cells(
        request: Request,
        west: float = Query(ge=-180, le=180),
        south: float = Query(ge=-90, le=90),
        east: float = Query(ge=-180, le=180),
        north: float = Query(ge=-90, le=90),
        zoom: int = Query(ge=0, le=24),
        session: Session = Depends(database_session),
    ) -> JSONResponse:
        if not settings.heatmap_public_enabled:
            raise RelayServiceError(503, "Global heatmap viewing is disabled")
        _heatmap_rate_limit(heatmap_public_limiter, request, "heatmap-view")
        result = public_cells(
            session,
            west=west,
            south=south,
            east=east,
            north=north,
            zoom=zoom,
        )
        feature_count = len(result["features"])
        size = "empty" if feature_count == 0 else "1-99" if feature_count < 100 else "100+"
        heatmap_requests.labels(operation="view", outcome="accepted").inc()
        heatmap_public_responses.labels(size=size).inc()
        return JSONResponse(content=result, media_type="application/geo+json")

    @app.get("/api/v1/traffic/incidents", include_in_schema=False)
    async def traffic_incidents(
        request: Request,
        west: float = Query(ge=-180, le=180),
        south: float = Query(ge=-90, le=90),
        east: float = Query(ge=-180, le=180),
        north: float = Query(ge=-90, le=90),
    ) -> Response:
        try:
            validate_uk_incident_bounds(west, south, east, north)
        except ValueError as error:
            raise RelayServiceError(400, str(error)) from error
        if not traffic_provider.configured:
            return JSONResponse(
                status_code=503,
                content={
                    "code": "traffic_provider_unconfigured",
                    "message": "Live UK traffic incidents are not configured.",
                },
            )
        client_ip = request.client.host if request.client is not None else "unknown"
        retry_after = traffic_incident_limiter.check(f"traffic:{client_ip}")
        if retry_after is not None:
            return JSONResponse(
                status_code=429,
                headers={"retry-after": str(min(retry_after, 300))},
                content={"error": "Traffic incident rate limit exceeded"},
            )
        try:
            result = await traffic_provider.incidents(
                west=west,
                south=south,
                east=east,
                north=north,
            )
        except TrafficProviderError as error:
            headers = (
                {"retry-after": str(error.retry_after)} if error.retry_after is not None else None
            )
            return JSONResponse(
                status_code=503,
                headers=headers,
                content={
                    "code": "traffic_provider_unavailable",
                    "message": str(error),
                },
            )
        return JSONResponse(content=result)

    charging_slots = asyncio.Semaphore(3)

    @app.get("/api/v1/passes/status")
    async def pass_status(
        min_lat: float | None = Query(None, ge=-90, le=90),
        max_lat: float | None = Query(None, ge=-90, le=90),
        min_lon: float | None = Query(None, ge=-180, le=180),
        max_lon: float | None = Query(None, ge=-180, le=180),
        country_code: str | None = Query(None, pattern="^[a-zA-Z]{2}$"),
    ) -> PassStatusListResponse:
        if (min_lat is not None and max_lat is not None and min_lat > max_lat) or (
            min_lon is not None and max_lon is not None and min_lon > max_lon
        ):
            raise RelayServiceError(400, "Invalid pass bounds")
        return PassStatusListResponse(
            passes=[
                item
                for item in app.state.pass_registry.statuses()
                if (country_code is None or item.country_code == country_code.upper())
                and (min_lat is None or item.latitude >= min_lat)
                and (max_lat is None or item.latitude <= max_lat)
                and (min_lon is None or item.longitude >= min_lon)
                and (max_lon is None or item.longitude <= max_lon)
            ]
        )

    @app.get("/api/v1/charging/locations", include_in_schema=False)
    async def charging_locations(
        request: Request,
        west: float = Query(ge=-180, le=180),
        south: float = Query(ge=-90, le=90),
        east: float = Query(ge=-180, le=180),
        north: float = Query(ge=-90, le=90),
    ) -> Response:
        try:
            validate_fuel_viewport(
                west, south, east, north, maximum_latitude_span=0.5, maximum_longitude_span=0.8
            )
        except ValueError as error:
            raise RelayServiceError(400, "Invalid charger viewport") from error
        if not settings.charging_collector_url:
            return JSONResponse(status_code=503, content={"code": "charging_unconfigured"})
        client_ip = request.client.host if request.client else "unknown"
        retry = fuel_price_limiter.check(f"charging:{client_ip}")
        if retry is not None or charging_slots.locked():
            return JSONResponse(
                status_code=429, headers={"Retry-After": "30"}, content={"code": "charging_busy"}
            )
        try:
            async with charging_slots:
                data = await charger_viewport(
                    settings.charging_collector_url,
                    dict(west=west, south=south, east=east, north=north),
                )
        except (httpx.HTTPError, ValueError, TimeoutError):
            return JSONResponse(status_code=503, content={"code": "charging_unavailable"})
        return JSONResponse(content=data, headers={"Cache-Control": "private, max-age=30"})

    @app.get("/api/v1/fuel/prices", include_in_schema=False)
    def fuel_prices(
        request: Request,
        west: float = Query(ge=-180, le=180),
        south: float = Query(ge=-90, le=90),
        east: float = Query(ge=-180, le=180),
        north: float = Query(ge=-90, le=90),
    ) -> Response:
        try:
            validate_fuel_viewport(
                west,
                south,
                east,
                north,
                maximum_latitude_span=settings.fuel_price_maximum_latitude_span,
                maximum_longitude_span=settings.fuel_price_maximum_longitude_span,
            )
        except ValueError as error:
            fuel_price_requests.labels(outcome="invalid").inc()
            raise RelayServiceError(400, str(error)) from error
        if not fuel_price_service.configured:
            fuel_price_requests.labels(outcome="unconfigured").inc()
            return JSONResponse(
                status_code=503,
                content={
                    "code": "fuel_prices_unconfigured",
                    "message": "Fuel prices are not configured on this relay.",
                },
            )
        client_ip = request.client.host if request.client is not None else "unknown"
        retry_after = fuel_price_limiter.check(f"fuel:{client_ip}")
        if retry_after is not None:
            fuel_price_requests.labels(outcome="rate_limited").inc()
            return JSONResponse(
                status_code=429,
                headers={"retry-after": str(min(retry_after, 300))},
                content={"error": "Fuel price rate limit exceeded"},
            )
        fuel_price_requests.labels(outcome="served").inc()
        return JSONResponse(
            content=fuel_price_service.viewport(west=west, south=south, east=east, north=north)
        )

    @app.post("/api/v1/traffic/reroutes", include_in_schema=False)
    async def traffic_reroute(
        request: Request,
        payload: TrafficRerouteRequest,
    ) -> Response:
        path = [(point.latitude, point.longitude) for point in payload.path]
        avoid_areas = [
            (area.west, area.south, area.east, area.north) for area in payload.avoidAreas
        ]
        try:
            validate_uk_reroute(path, avoid_areas)
        except ValueError as error:
            raise RelayServiceError(400, str(error)) from error
        if not traffic_provider.configured:
            return JSONResponse(
                status_code=503,
                content={
                    "code": "traffic_provider_unconfigured",
                    "message": "Live UK traffic rerouting is not configured.",
                },
            )
        client_ip = request.client.host if request.client is not None else "unknown"
        retry_after = traffic_reroute_limiter.check(f"traffic-reroute:{client_ip}")
        if retry_after is not None:
            return JSONResponse(
                status_code=429,
                headers={"retry-after": str(min(retry_after, 300))},
                content={"error": "Traffic reroute rate limit exceeded"},
            )
        try:
            result = await traffic_provider.reroute(
                path=path,
                avoid_areas=avoid_areas,
            )
        except TrafficProviderError as error:
            headers = (
                {"retry-after": str(error.retry_after)} if error.retry_after is not None else None
            )
            return JSONResponse(
                status_code=503,
                headers=headers,
                content={
                    "code": "traffic_provider_unavailable",
                    "message": str(error),
                },
            )
        return JSONResponse(
            content={
                **result,
                "incidentIds": payload.incidentIds,
            }
        )

    def configured_minimum_builds() -> dict[str, int]:
        return minimum_builds(
            ios=settings.minimum_client_build_ios,
            android=settings.minimum_client_build_android,
        )

    def client_compatibility_error(request: Request, protocol: int) -> Response | None:
        platform = request.headers.get("x-tailendcharlie-platform", "")
        capabilities = {
            value.strip()
            for value in request.headers.get("x-tailendcharlie-capabilities", "").split(",")
            if value.strip()
        }
        update_url = (
            settings.ios_update_url
            if platform == "iOS"
            else settings.android_update_url
            if platform == "android"
            else settings.update_url
        )
        metric_platform = platform if platform in (PLATFORM_IOS, PLATFORM_ANDROID) else "other"
        if protocol < settings.minimum_client_protocol:
            client_updates_required.labels(platform=metric_platform, reason="protocol").inc()
            return JSONResponse(
                status_code=426,
                content={
                    "code": "update_required",
                    "message": "Update Tail End Charlie before joining or synchronizing.",
                    "updateUrl": update_url,
                    "minimumClientProtocol": settings.minimum_client_protocol,
                },
            )
        if unmet := unmet_minimum_build(
            platform,
            request.headers.get("x-tailendcharlie-app-build"),
            configured_minimum_builds(),
        ):
            client_updates_required.labels(platform=metric_platform, reason="build").inc()
            return JSONResponse(
                status_code=426,
                content={
                    "code": "update_required",
                    "message": "This version of Tail End Charlie is no longer supported. "
                    "Update it to join or synchronize rides.",
                    "updateUrl": update_url,
                    "minimumClientBuild": unmet,
                },
            )
        if protocol > settings.protocol_version:
            return JSONResponse(
                status_code=409,
                content={
                    "code": "server_upgrade_required",
                    "message": "This app is newer than the configured ride service.",
                    "serverProtocol": settings.protocol_version,
                },
            )
        missing = sorted(set(settings.required_capabilities) - capabilities)
        if missing:
            client_updates_required.labels(platform=metric_platform, reason="capability").inc()
            return JSONResponse(
                status_code=426,
                content={
                    "code": "update_required",
                    "message": "Update Tail End Charlie to continue safely.",
                    "updateUrl": update_url,
                    "requiredCapabilities": missing,
                },
            )
        return None

    def client_protocol(request: Request, fallback: int = 1) -> int:
        raw = request.headers.get("x-tailendcharlie-protocol")
        if raw is None:
            return fallback
        try:
            return int(raw)
        except ValueError as error:
            raise RelayServiceError(400, "Client protocol header is invalid") from error

    def require_discovery_admin(request: Request) -> None:
        configured = settings.discovery_admin_token
        if configured is None:
            raise RelayServiceError(503, "Discovery moderation is not configured")
        authorization = request.headers.get("authorization", "")
        expected = configured.get_secret_value()
        supplied = authorization[7:] if authorization.startswith("Bearer ") else ""
        if not supplied or not hmac.compare_digest(supplied, expected):
            raise RelayServiceError(401, "Discovery administrator credential required")

    @app.get("/api/v1/discovery/features", include_in_schema=False)
    def discovery_features(
        west: float | None = Query(None, ge=-180, le=180),
        south: float | None = Query(None, ge=-90, le=90),
        east: float | None = Query(None, ge=-180, le=180),
        north: float | None = Query(None, ge=-90, le=90),
        min_lon: float | None = Query(None, ge=-180, le=180),
        min_lat: float | None = Query(None, ge=-90, le=90),
        max_lon: float | None = Query(None, ge=-180, le=180),
        max_lat: float | None = Query(None, ge=-90, le=90),
        categories: str | None = Query(None, max_length=200),
        include_removals: bool = False,
        session: Session = Depends(database_session),
    ) -> JSONResponse:
        bounds = (west, south, east, north)
        aliases = (min_lon, min_lat, max_lon, max_lat)
        if any(value is not None for value in aliases):
            if any(value is not None for value in bounds):
                raise RelayServiceError(400, "Use only one discovery viewport format")
            west, south, east, north = aliases
        if (
            west is None
            or east is None
            or south is None
            or north is None
            or not 0 < east - west <= 10
            or not 0 < north - south <= 10
        ):
            raise RelayServiceError(400, "A bounded discovery viewport is required")
        allowed = set(get_args(DiscoveryCategory))
        selected = allowed if categories is None else allowed.intersection(categories.split(","))
        if not selected:
            raise RelayServiceError(400, "At least one discovery category is required")
        return JSONResponse(
            content=public_feature_collection(
                session,
                west=west,
                south=south,
                east=east,
                north=north,
                categories=selected,
                include_removals=include_removals,
            ),
            media_type="application/geo+json",
        )

    @app.post("/api/v1/discovery/suggestions", include_in_schema=False)
    def submit_discovery_suggestion(
        payload: DiscoverySuggestionRequest,
        request: Request,
        session: Session = Depends(database_session),
    ) -> JSONResponse:
        client_ip = request.client.host if request.client is not None else "unknown"
        retry_after = discovery_suggestion_limiter.check(f"suggestion:{client_ip}")
        if retry_after is not None:
            return JSONResponse(
                status_code=429,
                headers={"retry-after": str(min(retry_after, 3600))},
                content={"error": "Suggestion rate limit exceeded"},
            )
        suggestion = create_suggestion(session, payload)
        return JSONResponse(
            status_code=202,
            content=suggestion_json(suggestion, include_private=False),
        )

    @app.post("/api/v1/discovery/road-ratings", include_in_schema=False)
    def submit_road_rating(
        payload: RoadRatingRequest,
        request: Request,
        session: Session = Depends(database_session),
    ) -> Response:
        """Count one anonymous verdict on a catalogued road (#159).

        Unauthenticated on purpose. A ride bearer would tell the relay which ride
        the rating came from, and the relay already knows which device IDs synced
        that ride - so authenticating the submission is precisely what would make
        it attributable. There is nothing here to authenticate: the payload has no
        subject, and the reply carries no body and no server-assigned identifier
        for a caller to be correlated by later.
        """
        client_ip = request.client.host if request.client is not None else "unknown"
        retry_after = discovery_rating_limiter.check(f"road-rating:{client_ip}")
        if retry_after is not None:
            return JSONResponse(
                status_code=429,
                headers={"retry-after": str(min(retry_after, 3600))},
                content={"error": "Road rating rate limit exceeded"},
            )
        record_road_rating(session, payload)
        return Response(status_code=204)

    @app.get("/api/v1/admin/discovery/road-ratings", include_in_schema=False)
    def discovery_admin_road_ratings(
        request: Request,
        session: Session = Depends(database_session),
    ) -> JSONResponse:
        """The aggregate the catalogue review process reads.

        Admin-only because the tallies are operational data, not something the
        app needs; the counts themselves are not personal data, and there is no
        per-submission record to expose even to an administrator.
        """
        require_discovery_admin(request)
        return JSONResponse(content=road_rating_report(session))

    @app.get("/api/v1/admin/discovery/suggestions", include_in_schema=False)
    def discovery_admin_queue(
        request: Request,
        status: str = Query(default="pending", pattern="^(pending|changes_requested)$"),
        session: Session = Depends(database_session),
    ) -> JSONResponse:
        require_discovery_admin(request)
        suggestions = list_suggestions(session, status=status)
        return JSONResponse(
            content={
                "suggestions": [
                    suggestion_json(suggestion, include_private=True) for suggestion in suggestions
                ]
            }
        )

    @app.post(
        "/api/v1/admin/discovery/suggestions/{suggestion_id}:moderate",
        include_in_schema=False,
    )
    def discovery_admin_moderate(
        suggestion_id: str,
        payload: DiscoveryModerationRequest,
        request: Request,
        session: Session = Depends(database_session),
    ) -> JSONResponse:
        require_discovery_admin(request)
        suggestion = moderate_suggestion(
            session,
            suggestion_id,
            payload,
            reviewer=settings.discovery_admin_name,
        )
        return JSONResponse(content=suggestion_json(suggestion, include_private=True))

    def _join_code_rate_limit_response(retry_after: int) -> Response:
        join_code_requests.labels(outcome="rate_limited").inc()
        return JSONResponse(
            status_code=429,
            headers={"retry-after": str(min(retry_after, 300))},
            content={"error": "Ride-code lookup rate limit exceeded"},
        )

    def join_code_rate_limit(request: Request) -> Response | None:
        client_ip = request.client.host if request.client is not None else "unknown"
        retry_after = join_code_limiter.check(f"join-code-ip:{client_ip}")
        if retry_after is None:
            return None
        return _join_code_rate_limit_response(retry_after)

    @app.put("/api/v1/join-codes/{ride_code}", include_in_schema=False)
    def register_join_code(
        ride_code: str,
        payload: RegisterJoinCodeRequest,
        request: Request,
        session: Session = Depends(database_session),
    ) -> Response:
        if compatibility_error := client_compatibility_error(request, client_protocol(request)):
            return compatibility_error
        authorization = request.headers.get("authorization", "")
        if not authorization.startswith("Bearer "):
            raise RelayServiceError(401, "Ride credential required")
        service.register_join_code(
            session,
            ride_code=ride_code,
            ride_id=payload.rideId,
            invite_secret=payload.inviteSecret,
            bearer_token=authorization[7:],
            resolve_token=payload.resolveToken,
        )
        join_code_requests.labels(outcome="registered").inc()
        return Response(status_code=204)

    @app.get(
        "/api/v1/join-codes/{ride_code}",
        include_in_schema=False,
        response_model=None,
    )
    def resolve_join_code(
        ride_code: str,
        request: Request,
        session: Session = Depends(database_session),
    ) -> Response:
        if compatibility_error := client_compatibility_error(request, client_protocol(request)):
            return compatibility_error
        if len(ride_code) != 6 or not ride_code.isascii() or not ride_code.isdecimal():
            raise RelayServiceError(400, "Ride code must be six digits")
        resolve_token = request.headers.get("x-ride-relay-join-token") or None
        if limited := join_code_rate_limit(request):
            return limited
        if resolve_token is None:
            retry_after = join_code_global_limiter.check("join-code-global")
            if retry_after is not None:
                return _join_code_rate_limit_response(retry_after)
        result = service.resolve_join_code(
            session,
            ride_code=ride_code,
            resolve_token=resolve_token,
        )
        join_code_requests.labels(outcome="resolved").inc()
        return JSONResponse(content=JoinCodeResponse.model_validate(result).model_dump())

    def _plan_rate_limit_response(retry_after: int) -> Response:
        return JSONResponse(
            status_code=429,
            headers={"retry-after": str(min(retry_after, 300))},
            content={"error": "Plan rate limit exceeded"},
        )

    @app.post("/api/v1/plans", include_in_schema=False)
    async def create_plan(
        request: Request,
        session: Session = Depends(database_session),
    ) -> Response:
        content_length = request.headers.get("content-length")
        if content_length is not None:
            try:
                if int(content_length) > settings.maximum_plan_bytes:
                    raise RelayServiceError(413, "Plan upload exceeds size limit")
            except ValueError as error:
                raise RelayServiceError(400, "Invalid content length") from error
        chunks = bytearray()
        async for chunk in request.stream():
            if len(chunks) + len(chunk) > settings.maximum_plan_bytes:
                raise RelayServiceError(413, "Plan upload exceeds size limit")
            chunks.extend(chunk)
        body = bytes(chunks)
        if "application/json" not in request.headers.get("content-type", "").lower():
            raise RelayServiceError(400, "Content type must be application/json")

        client_ip = request.client.host if request.client is not None else "unknown"
        retry_after = plan_create_limiter.check(f"ip:{client_ip}")
        if retry_after is not None:
            plan_requests.labels(outcome="rate_limited").inc()
            return _plan_rate_limit_response(retry_after)

        try:
            parsed = CreatePlanRequest.model_validate_json(body)
        except (ValidationError, json.JSONDecodeError, UnicodeDecodeError) as error:
            raise RelayServiceError(400, "Malformed plan request") from error

        result = service.create_plan(session, name=parsed.name, gpx=parsed.gpx)
        plan_requests.labels(outcome="created").inc()
        return JSONResponse(content=CreatePlanResponse.model_validate(result).model_dump())

    @app.get("/api/v1/plans/{code}", include_in_schema=False, response_model=None)
    def get_plan(
        code: str,
        request: Request,
        session: Session = Depends(database_session),
    ) -> Response:
        client_ip = request.client.host if request.client is not None else "unknown"
        retry_after = plan_lookup_limiter.check(f"ip:{client_ip}")
        if retry_after is not None:
            plan_requests.labels(outcome="rate_limited").inc()
            return _plan_rate_limit_response(retry_after)
        result = service.get_plan(session, code=code)
        plan_requests.labels(outcome="fetched").inc()
        return JSONResponse(content=GetPlanResponse.model_validate(result).model_dump())

    @app.post(
        "/api/v1/rides/{ride_id}/observer-grants",
        include_in_schema=False,
        response_model=CreateObserverGrantResponse,
        status_code=201,
    )
    def post_observer_grant(
        ride_id: str,
        payload: CreateObserverGrantRequest,
        request: Request,
        session: Session = Depends(database_session),
    ) -> dict[str, object]:
        bearer_token = _ride_bearer(request)
        if not RIDE_API_TOKEN.fullmatch(bearer_token):
            raise RelayServiceError(401, "Ride credential rejected")
        client_ip = request.client.host if request.client is not None else "unknown"
        # Carrier-grade NAT must not make a few active rides exhaust each
        # other's normal creation allowance. The IP ceiling only bounds
        # broad abuse; each well-shaped ride secret gets the tighter budget.
        retry_after = observer_create_ip_abuse_limiter.check(f"ip:{client_ip}")
        if retry_after is None:
            retry_after = observer_create_limiter.check(
                f"ride:{sha256(bearer_token.encode()).hex()}"
            )
        if retry_after is not None:
            return JSONResponse(
                status_code=429,
                headers={"retry-after": str(min(retry_after, 3600))},
                content={"error": "Observer creation rate limit exceeded"},
            )
        grant, management_token, publisher_token, observer_token = create_observer_grant(
            session,
            settings=settings,
            ride_id=ride_id,
            bearer_token=bearer_token,
            request=payload,
        )
        return {
            **grant_json(grant),
            "managementToken": management_token,
            "publisherToken": publisher_token,
            "observerToken": observer_token,
        }

    def observer_rate_limit(request: Request, supplied_token: str) -> Response | None:
        if not OBSERVER_API_TOKEN.fullmatch(supplied_token):
            raise RelayServiceError(404, "Observer access is unavailable")
        client_ip = request.client.host if request.client is not None else "unknown"
        digest = token_hash(supplied_token).hex()
        # Valid grants get a per-secret operational budget. The much higher
        # IP budget only bounds random-token abuse and must not make riders
        # sharing carrier-grade NAT exhaust each other's normal allowance.
        retry_after = observer_ip_abuse_limiter.check(f"ip:{client_ip}")
        if retry_after is None:
            retry_after = observer_read_limiter.check(f"token:{digest}")
        if retry_after is None:
            return None
        return JSONResponse(
            status_code=429,
            headers={"retry-after": str(min(retry_after, 300))},
            content={"error": "Observer request rate limit exceeded"},
        )

    @app.get(
        "/api/v1/observer-grants/{grant_id}/management",
        include_in_schema=False,
        response_model=ObserverGrantResponse,
    )
    def get_observer_grant_management(
        grant_id: str,
        request: Request,
        session: Session = Depends(database_session),
    ) -> dict[str, object]:
        management_token = _observer_bearer(request)
        if limited := observer_rate_limit(request, management_token):
            return limited
        return grant_json(
            get_managed_observer_grant(
                session,
                grant_id=grant_id,
                management_token=management_token,
            )
        )

    @app.delete(
        "/api/v1/observer-grants/{grant_id}/management",
        include_in_schema=False,
        status_code=204,
        response_model=None,
    )
    def delete_observer_grant(
        grant_id: str,
        request: Request,
        session: Session = Depends(database_session),
    ) -> Response:
        management_token = _observer_bearer(request)
        if limited := observer_rate_limit(request, management_token):
            return limited
        revoke_observer_grant(
            session,
            grant_id=grant_id,
            management_token=management_token,
        )
        return Response(status_code=204)

    @app.put(
        "/api/v1/observer-grants/{grant_id}/snapshot",
        include_in_schema=False,
        status_code=204,
        response_model=None,
    )
    def put_observer_snapshot(
        grant_id: str,
        payload: PublishObserverSnapshotRequest,
        request: Request,
        session: Session = Depends(database_session),
    ) -> Response:
        publisher_token = _observer_bearer(request)
        if limited := observer_rate_limit(request, publisher_token):
            return limited
        publish_observer_snapshot(
            session,
            cipher=cipher,
            grant_id=grant_id,
            publisher_token=publisher_token,
            request=payload,
        )
        return Response(status_code=204)

    @app.get(
        "/api/v1/observer-grants/{grant_id}",
        include_in_schema=False,
        response_model=ObserverSnapshotResponse,
    )
    def get_observer_snapshot(
        grant_id: str,
        request: Request,
        session: Session = Depends(database_session),
    ) -> dict[str, object]:
        observer_token = _observer_bearer(request)
        if limited := observer_rate_limit(request, observer_token):
            return limited
        return observer_snapshot(
            session,
            cipher=cipher,
            grant_id=grant_id,
            observer_token=observer_token,
        )

    @app.post("/api/v1/rides/{ride_id}/events:sync", include_in_schema=False)
    async def synchronize(
        ride_id: str,
        request: Request,
        background_tasks: BackgroundTasks,
        session: Session = Depends(database_session),
    ) -> Response:
        started = time.monotonic()
        content_length = request.headers.get("content-length")
        if content_length is not None:
            try:
                if int(content_length) > settings.maximum_request_bytes:
                    raise RelayServiceError(413, "Sync request exceeds size limit")
            except ValueError as error:
                raise RelayServiceError(400, "Invalid content length") from error
        chunks = bytearray()
        async for chunk in request.stream():
            if len(chunks) + len(chunk) > settings.maximum_request_bytes:
                raise RelayServiceError(413, "Sync request exceeds size limit")
            chunks.extend(chunk)
        body = bytes(chunks)
        if "application/json" not in request.headers.get("content-type", "").lower():
            raise RelayServiceError(400, "Content type must be application/json")

        authorization = request.headers.get("authorization", "")
        if not authorization.startswith("Bearer "):
            raise RelayServiceError(401, "Ride credential required")
        bearer_token = authorization[7:]
        idempotency_key = request.headers.get("idempotency-key", "")
        expected_key = f"rr1-{base64url(sha256(body))}"
        if not hmac.compare_digest(idempotency_key, expected_key):
            raise RelayServiceError(400, "Idempotency key does not match request")
        device_header = request.headers.get("x-ride-relay-device", "")

        client_ip = request.client.host if request.client is not None else "unknown"
        retry_after = limiter.check(f"ip:{client_ip}")
        if retry_after is None:
            retry_after = limiter.check(f"token:{token_hash(bearer_token).hex()}")
        if retry_after is not None:
            sync_requests.labels(outcome="rate_limited").inc()
            return JSONResponse(
                status_code=429,
                headers={"retry-after": str(min(retry_after, 300))},
                content={"error": "Rate limit exceeded"},
            )

        try:
            parsed = SyncRequest.model_validate_json(body)
        except (ValidationError, json.JSONDecodeError, UnicodeDecodeError) as error:
            raise RelayServiceError(400, "Malformed sync request") from error

        request_protocol = client_protocol(request, parsed.protocolVersion)
        if compatibility_error := client_compatibility_error(request, request_protocol):
            return compatibility_error

        try:
            result = service.synchronize(
                session,
                ride_id=ride_id,
                bearer_token=bearer_token,
                idempotency_key=idempotency_key,
                request_hash=sha256(body),
                device_header=device_header,
                request=parsed,
            )
        except RelayServiceError:
            raise
        except Exception as error:
            session.rollback()
            sync_requests.labels(outcome="internal_error").inc()
            if settings.environment == "test":
                raise
            raise RelayServiceError(500, "Internet relay temporarily unavailable") from error
        finally:
            sync_duration.observe(time.monotonic() - started)

        encoded = json.dumps(result, separators=(",", ":"), allow_nan=False).encode()
        if len(encoded) > settings.maximum_response_bytes:
            raise RelayServiceError(500, "Relay response exceeded its safety limit")
        sync_requests.labels(outcome="success").inc()
        if parsed.events:
            background_tasks.add_task(
                _dispatch_push_events,
                session_factory,
                push_dispatcher,
                push_deliveries,
                ride_id,
                parsed.events,
            )
        return Response(content=encoded, media_type="application/json")

    @app.put(
        "/api/v1/rides/{ride_id}/push-registrations/{installation_id}",
        response_model=PushRegistrationResponse,
    )
    def put_push_registration(
        ride_id: str,
        installation_id: str,
        payload: PushRegistrationRequest,
        request: Request,
        session: Session = Depends(database_session),
    ) -> dict[str, object]:
        registration = register_push(
            session,
            cipher=cipher,
            ride_id=ride_id,
            bearer_token=_ride_bearer(request),
            installation_id=installation_id,
            device_header=request.headers.get("x-ride-relay-device", ""),
            request=payload,
        )
        return registration_json(registration)

    @app.delete(
        "/api/v1/rides/{ride_id}/push-registrations/{installation_id}",
        status_code=204,
        response_model=None,
    )
    def delete_push_registration(
        ride_id: str,
        installation_id: str,
        request: Request,
        session: Session = Depends(database_session),
    ) -> Response:
        revoke_push(
            session,
            ride_id=ride_id,
            bearer_token=_ride_bearer(request),
            installation_id=installation_id,
            device_header=request.headers.get("x-ride-relay-device", ""),
        )
        return Response(status_code=204)

    @app.post(
        "/api/v1/rides/{ride_id}/presence:sync",
        include_in_schema=False,
        response_model=None,
    )
    async def synchronize_pre_start_presence(
        ride_id: str,
        request: Request,
        session: Session = Depends(database_session),
    ) -> Response:
        content_length = request.headers.get("content-length")
        if content_length is not None:
            try:
                if int(content_length) > settings.maximum_request_bytes:
                    raise RelayServiceError(413, "Presence request exceeds size limit")
            except ValueError as error:
                raise RelayServiceError(400, "Invalid content length") from error
        chunks = bytearray()
        async for chunk in request.stream():
            if len(chunks) + len(chunk) > settings.maximum_request_bytes:
                raise RelayServiceError(413, "Presence request exceeds size limit")
            chunks.extend(chunk)
        body = bytes(chunks)
        if "application/json" not in request.headers.get("content-type", "").lower():
            raise RelayServiceError(400, "Content type must be application/json")

        authorization = request.headers.get("authorization", "")
        if not authorization.startswith("Bearer "):
            raise RelayServiceError(401, "Ride credential required")
        bearer_token = authorization[7:]
        client_ip = request.client.host if request.client is not None else "unknown"
        retry_after = limiter.check(f"ip:{client_ip}")
        if retry_after is None:
            retry_after = limiter.check(f"token:{token_hash(bearer_token).hex()}")
        if retry_after is not None:
            return JSONResponse(
                status_code=429,
                headers={"retry-after": str(min(retry_after, 300))},
                content={"error": "Rate limit exceeded"},
            )

        try:
            payload = PresenceSyncRequest.model_validate_json(body)
        except (ValidationError, json.JSONDecodeError, UnicodeDecodeError) as error:
            raise RelayServiceError(400, "Malformed presence request") from error
        request_protocol = client_protocol(request, payload.protocolVersion)
        if compatibility_error := client_compatibility_error(request, request_protocol):
            return compatibility_error
        capabilities = {
            value.strip()
            for value in request.headers.get("x-tailendcharlie-capabilities", "").split(",")
            if value.strip()
        }
        # Unknown capability strings from a newer client are ignored, not
        # rejected. Either the legacy pre-start capability or the live-presence
        # capability is enough to use the channel.
        live_presence = "live-presence-v2" in capabilities
        if not live_presence and "pre-start-presence-v1" not in capabilities:
            raise RelayServiceError(400, "A live presence capability is required")
        result = service.synchronize_pre_start_presence(
            session,
            ride_id=ride_id,
            bearer_token=bearer_token,
            device_header=request.headers.get("x-ride-relay-device", ""),
            request=payload,
            live_presence=live_presence,
            client_protocol=request_protocol,
        )
        response = PresenceSyncResponse.model_validate(result).model_dump(mode="json")
        encoded = json.dumps(response, separators=(",", ":"), allow_nan=False).encode()
        if len(encoded) > settings.maximum_response_bytes:
            raise RelayServiceError(500, "Presence response exceeded its safety limit")
        return Response(content=encoded, media_type="application/json")

    return app


def _ride_bearer(request: Request) -> str:
    authorization = request.headers.get("authorization", "")
    if not authorization.startswith("Bearer "):
        raise RelayServiceError(401, "Ride credential required")
    return authorization[7:]


def _observer_bearer(request: Request) -> str:
    authorization = request.headers.get("authorization", "")
    if not authorization.startswith("Bearer "):
        raise RelayServiceError(404, "Observer access is unavailable")
    return authorization[7:]


def _dispatch_push_events(
    session_factory: sessionmaker[Session],
    dispatcher: PushDispatcher,
    delivery_counter: Counter,
    ride_id: str,
    events: list[dict[str, object]],
) -> None:
    with session_factory() as session:
        try:
            report = dispatcher.dispatch(session, ride_id=ride_id, events=events)
            for outcome, count in (
                ("delivered", report.delivered),
                ("failed", report.failed),
                ("not_configured", report.not_configured),
            ):
                if count:
                    delivery_counter.labels(outcome=outcome).inc(count)
        except Exception:
            # The durable event is already committed. Push is best-effort and
            # a provider failure must never turn a successful sync into data
            # loss or expose provider/token details in an API response.
            session.rollback()
            delivery_counter.labels(outcome="dispatch_error").inc()


def default_app() -> FastAPI:
    return create_app()
