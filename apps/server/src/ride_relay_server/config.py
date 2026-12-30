from __future__ import annotations

import base64
from functools import lru_cache
from urllib.parse import urlsplit

from pydantic import Field, SecretStr, field_validator, model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_prefix="RIDE_RELAY_",
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    environment: str = "production"
    database_url: str = "postgresql+psycopg://ride_relay@db/ride_relay"
    data_encryption_key: SecretStr
    cursor_signing_key: SecretStr
    trusted_hosts: list[str] = Field(default_factory=lambda: ["*"])
    forwarded_allow_ips: str = "127.0.0.1"
    auto_create_schema: bool = False
    ride_retention_hours: int = Field(default=72, ge=24, le=24 * 30)
    ended_ride_grace_hours: int = Field(default=24, ge=1, le=72)
    idempotency_retention_hours: int = Field(default=24, ge=1, le=72)
    rate_limit_requests: int = Field(default=600, ge=10, le=100_000)
    rate_limit_window_seconds: int = Field(default=60, ge=1, le=3600)
    join_code_lookup_rate_limit_requests: int = Field(default=30, ge=1, le=1000)
    join_code_lookup_rate_limit_window_seconds: int = Field(default=60, ge=1, le=3600)
    join_code_global_rate_limit_requests: int = Field(default=20, ge=1, le=1000)
    discovery_suggestion_rate_limit_requests: int = Field(default=10, ge=1, le=1000)
    discovery_suggestion_rate_limit_window_seconds: int = Field(
        default=3600,
        ge=60,
        le=24 * 3600,
    )
    # Road ratings are one small request each, deliberately unauthenticated and
    # spread over hours by the client, so a genuine rider needs a handful an hour
    # at most. The cap is what stands between the tally and ballot stuffing from
    # one source, since there is no submitter identity to deduplicate on.
    discovery_rating_rate_limit_requests: int = Field(default=30, ge=1, le=1000)
    discovery_rating_rate_limit_window_seconds: int = Field(
        default=3600,
        ge=60,
        le=24 * 3600,
    )
    discovery_admin_token: SecretStr | None = None
    discovery_admin_name: str = Field(default="discovery-admin", min_length=1, max_length=120)
    discovery_rejected_retention_days: int = Field(default=90, ge=7, le=365)
    discovery_allowed_origins: list[str] = Field(
        default_factory=lambda: [
            "https://tailendcharlie.app",
            "https://www.tailendcharlie.app",
        ]
    )
    maximum_request_bytes: int = Field(default=64 * 1024, ge=1024, le=1024 * 1024)
    maximum_response_bytes: int = Field(default=128 * 1024, ge=4096, le=2 * 1024 * 1024)
    maximum_event_bytes: int = Field(default=8 * 1024, ge=1024, le=64 * 1024)
    maximum_upload_events: int = Field(default=20, ge=1, le=100)
    maximum_download_events: int = Field(default=100, ge=1, le=500)
    maximum_active_rides: int = Field(default=100, ge=1, le=100_000)
    maximum_events_per_ride: int = Field(default=5_000, ge=100, le=100_000)
    maximum_stored_bytes_per_ride: int = Field(
        default=25 * 1024 * 1024,
        ge=1024 * 1024,
        le=1024 * 1024 * 1024,
    )
    maximum_replays_per_ride: int = Field(default=5_000, ge=1, le=100_000)
    maximum_replay_bytes_per_ride: int = Field(
        default=25 * 1024 * 1024,
        ge=1024 * 1024,
        le=1024 * 1024 * 1024,
    )
    build_commit: str = Field(
        default="unknown",
        pattern=r"^(unknown|[0-9a-f]{7,40})$",
    )
    protocol_version: int = Field(default=1, ge=1, le=1000)
    minimum_client_protocol: int = Field(default=1, ge=1, le=1000)
    # Per-platform minimum app build (#37). 0 turns the gate off, which is the
    # default: raising either is an operator decision documented in
    # docs/internet-relay.md. A client below its platform's minimum receives the
    # same structured 426 `update_required` as a protocol cutoff.
    minimum_client_build_ios: int = Field(default=0, ge=0, le=2_100_000_000)
    minimum_client_build_android: int = Field(default=0, ge=0, le=2_100_000_000)
    supported_capabilities: list[str] = Field(
        default_factory=lambda: [
            "ride-start-v1",
            "membership-v1",
            "pre-start-presence-v1",
            # Presence that spans the pre-start and started phases and reports a
            # cursor-independent ride roster. Advertised alongside the legacy
            # pre-start capability so an older client keeps working unchanged.
            "live-presence-v2",
            "route-revisions-v1",
            "push-notifications-v1",
            "observer-access-v1",
            "traffic-incidents-v1",
            "traffic-reroutes-v1",
            # A leader asking a named rider to be Tail End Charlie, and that
            # rider's answer. Both are ordinary journal events; the capability
            # exists so a client can name the limitation instead of appearing to
            # have asked somebody who was never asked.
            "tec-role-assignment-v1",
            # A separated rider's advisory rejoin route, addressed to the ride
            # leader only.
            "rejoin-route-sharing-v1",
            # A rider's own phone number, addressed to the ride's coordination
            # roles. Optional throughout and never inferred: a ride in which
            # nobody shares one carries no numbers at all. Named so a client can
            # report the limitation instead of appearing to have shared.
            "rider-contact-sharing-v1",
            # Anonymous rider verdicts on catalogued roads. Not an event type:
            # a standalone unauthenticated endpoint, negotiated here so a client
            # facing an older relay names the limitation and keeps the rider's
            # answer on the phone instead of losing it.
            "road-ratings-v1",
            # The leader un-ending a ride that ended by mistake. Named so a
            # client facing an older relay hides the action rather than putting
            # its leader back on the map while every other rider still sees a
            # finished ride.
            "ride-reopen-v1",
            # Public, thresholded ride coverage plus a separate post-ride
            # contribution credential. This is intentionally unrelated to a
            # live ride bearer or installation identifier.
            "global-ride-heatmap-v1",
        ]
    )
    required_capabilities: list[str] = Field(default_factory=list)
    compatibility_cache_seconds: int = Field(default=300, ge=30, le=3600)
    update_url: str = "https://tailendcharlie.app"
    ios_update_url: str = "https://tailendcharlie.app"
    android_update_url: str = "https://tailendcharlie.app"
    plan_retention_days: int = Field(default=30, ge=1, le=365)
    maximum_plan_bytes: int = Field(
        default=11 * 1024 * 1024,
        ge=1024 * 1024,
        le=32 * 1024 * 1024,
    )
    maximum_plan_points: int = Field(default=200_000, ge=100, le=1_000_000)
    plan_create_rate_limit_requests: int = Field(default=10, ge=1, le=1000)
    plan_create_rate_limit_window_seconds: int = Field(default=3600, ge=1, le=86400)
    plan_lookup_rate_limit_requests: int = Field(default=30, ge=1, le=1000)
    plan_lookup_rate_limit_window_seconds: int = Field(default=60, ge=1, le=3600)
    pre_start_presence_ttl_seconds: int = Field(default=45, ge=15, le=300)
    maximum_pre_start_presence_riders: int = Field(default=200, ge=2, le=1000)
    observer_read_rate_limit_requests: int = Field(default=120, ge=10, le=10_000)
    observer_read_rate_limit_window_seconds: int = Field(default=60, ge=1, le=3600)
    observer_ip_abuse_rate_limit_requests: int = Field(default=5000, ge=100, le=100_000)
    observer_create_rate_limit_requests: int = Field(default=10, ge=1, le=1000)
    observer_create_ip_abuse_rate_limit_requests: int = Field(
        default=500,
        ge=100,
        le=100_000,
    )
    observer_create_rate_limit_window_seconds: int = Field(default=3600, ge=60, le=86400)
    maximum_observer_grants_per_ride: int = Field(default=50, ge=1, le=500)
    tomtom_traffic_api_key: SecretStr | None = None
    traffic_provider_timeout_seconds: int = Field(default=8, ge=2, le=30)
    traffic_incident_cache_seconds: int = Field(default=60, ge=30, le=300)
    traffic_incident_rate_limit_requests: int = Field(default=60, ge=10, le=1000)
    traffic_incident_rate_limit_window_seconds: int = Field(default=60, ge=1, le=3600)
    traffic_incident_maximum_response_bytes: int = Field(
        default=512 * 1024,
        ge=64 * 1024,
        le=2 * 1024 * 1024,
    )
    # Fuel prices (#951, docs/fuel-and-charging-data-decision.md). The UK source
    # is the statutory Fuel Finder API, which needs registered client
    # credentials; without both it is off. France, Spain and Italy use open feeds, each
    # off until enabled. The app shows prices only while `fuel-prices-v1` is
    # advertised, which follows these settings.
    # Fixed HTTPS endpoint or the exact co-hosted Docker service; empty disables capability.
    charging_collector_url: str = ""

    @field_validator("charging_collector_url")
    @classmethod
    def validate_charging_collector_url(cls, value: str) -> str:
        from urllib.parse import urlsplit

        if not value or value == "http://charging:8090/v1/chargers":
            return value
        parts = urlsplit(value)
        if (
            parts.scheme != "https"
            or not parts.hostname
            or parts.username
            or parts.password
            or parts.query
            or parts.fragment
        ):
            raise ValueError(
                "Charger collector must use HTTPS or the fixed internal charging service"
            )
        return value

    fuel_finder_client_id: str = Field(default="", max_length=255)
    fuel_finder_client_secret: SecretStr | None = None
    fuel_finder_base_url: str = "https://www.fuel-finder.service.gov.uk"
    fuel_prices_france_enabled: bool = False
    fuel_prices_france_url: str = "https://donnees.roulez-eco.fr/opendata/instantane"
    fuel_es_enabled: bool = False
    fuel_es_url: str = (
        "https://sedeaplicaciones.minetur.gob.es/ServiciosRESTCarburantes/"
        "PreciosCarburantes/EstacionesTerrestres/"
    )
    fuel_es_refresh_seconds: int = Field(default=1800, ge=60, le=86400)
    # MITECO returns the whole national inventory as uncompressed JSON after
    # HTTP decoding. Give it a separate ceiling from the French ZIP and UK pages.
    fuel_es_maximum_source_bytes: int = Field(
        default=24 * 1024 * 1024, ge=256 * 1024, le=32 * 1024 * 1024
    )
    fuel_it_enabled: bool = False
    fuel_it_stations_url: str = (
        "https://www.mimit.gov.it/images/exportCSV/anagrafica_impianti_attivi.csv"
    )
    fuel_it_prices_url: str = "https://www.mimit.gov.it/images/exportCSV/prezzo_alle_8.csv"
    fuel_it_refresh_seconds: int = Field(default=3600, ge=60, le=86400)
    # MIMIT lists about 24,000 active stations, above the other feeds' ceiling.
    fuel_it_maximum_stations: int = Field(default=30_000, ge=100, le=50_000)
    # Fuel Finder's Fair Use policy: a service showing prices to the public calls
    # the API on average at least every five minutes, so riders never see prices
    # that differ materially from the source. Four leaves room for a slow pass;
    # anything slower than five is refused rather than quietly breaking it.
    fuel_price_refresh_seconds: int = Field(default=240, ge=60, le=300)
    # Between Fuel Finder requests. It allows one at a time and 100 a minute.
    fuel_price_request_interval_seconds: float = Field(default=3.0, ge=0.6, le=60)
    fuel_price_timeout_seconds: int = Field(default=30, ge=5, le=120)
    fuel_price_maximum_source_bytes: int = Field(
        default=8 * 1024 * 1024,
        ge=256 * 1024,
        le=32 * 1024 * 1024,
    )
    fuel_price_maximum_stations_per_source: int = Field(default=20_000, ge=100, le=50_000)
    fuel_price_maximum_stations_per_response: int = Field(default=600, ge=10, le=2000)
    fuel_price_maximum_latitude_span: float = Field(default=0.5, gt=0, le=2)
    fuel_price_maximum_longitude_span: float = Field(default=0.8, gt=0, le=3)
    fuel_price_rate_limit_requests: int = Field(default=120, ge=10, le=1000)
    fuel_price_rate_limit_window_seconds: int = Field(default=60, ge=1, le=3600)
    heatmap_contributions_enabled: bool = True
    heatmap_public_enabled: bool = True
    heatmap_registration_rate_limit_requests: int = Field(default=10, ge=1, le=1000)
    heatmap_contribution_rate_limit_requests: int = Field(default=30, ge=1, le=1000)
    heatmap_public_rate_limit_requests: int = Field(default=120, ge=10, le=10_000)
    heatmap_rate_limit_window_seconds: int = Field(default=3600, ge=60, le=86_400)
    heatmap_maximum_uploads_per_day: int = Field(default=20, ge=1, le=100)
    heatmap_maximum_payload_bytes: int = Field(
        default=256 * 1024,
        ge=16 * 1024,
        le=1024 * 1024,
    )
    apns_team_id: str = Field(default="", max_length=32)
    apns_key_id: str = Field(default="", max_length=32)
    apns_bundle_id: str = Field(default="", max_length=255)
    apns_private_key_base64: SecretStr | None = None
    apns_sandbox: bool = False
    fcm_project_id: str = Field(default="", max_length=255)
    fcm_client_email: str = Field(default="", max_length=320)
    fcm_private_key_base64: SecretStr | None = None
    push_delivery_timeout_seconds: int = Field(default=8, ge=2, le=30)
    # Self-hosted routing and geocoding (#917, docs/routing-service.md). Each is
    # the base URL of one service, advertised to the app and the web planner in
    # the compatibility document so the services can move without an app
    # release. Empty advertises nothing, and clients keep their built-in public
    # endpoints.
    service_valhalla_url: str = ""
    service_photon_url: str = ""
    service_nominatim_url: str = ""
    service_osrm_url: str = ""

    @field_validator("data_encryption_key", "cursor_signing_key")
    @classmethod
    def validate_key(cls, value: SecretStr) -> SecretStr:
        raw = value.get_secret_value()
        try:
            decoded = base64.urlsafe_b64decode(raw + "=" * (-len(raw) % 4))
        except (ValueError, TypeError) as error:
            raise ValueError("must be a base64url-encoded 32-byte key") from error
        if len(decoded) != 32:
            raise ValueError("must decode to exactly 32 bytes")
        return value

    @field_validator("discovery_admin_token", mode="before")
    @classmethod
    def validate_discovery_admin_token(
        cls,
        value: object,
    ) -> object:
        if value is None or value == "":
            return None
        raw_value = value.get_secret_value() if isinstance(value, SecretStr) else str(value)
        if len(raw_value) < 32:
            raise ValueError("must contain at least 32 characters when configured")
        return value

    @field_validator(
        "tomtom_traffic_api_key",
        "fuel_finder_client_secret",
        "apns_private_key_base64",
        "fcm_private_key_base64",
        mode="before",
    )
    @classmethod
    def empty_optional_secrets_are_none(cls, value: object) -> object:
        if value is None or value == "":
            return None
        return value

    @field_validator(
        "fuel_finder_base_url",
        "fuel_prices_france_url",
        "fuel_es_url",
        "fuel_it_stations_url",
        "fuel_it_prices_url",
    )
    @classmethod
    def validate_fuel_source_url(cls, value: str) -> str:
        """Fuel price sources are fetched with credentials or trusted as data: HTTPS only."""
        value = value.strip()
        parsed = urlsplit(value)
        if (
            parsed.scheme != "https"
            or not parsed.hostname
            or parsed.username is not None
            or parsed.password is not None
            or parsed.fragment
        ):
            raise ValueError("must be an https URL without credentials or a fragment")
        return value

    @field_validator(
        "service_valhalla_url",
        "service_photon_url",
        "service_nominatim_url",
        "service_osrm_url",
    )
    @classmethod
    def validate_service_url(cls, value: str) -> str:
        """An advertised URL is followed by every phone, so only a plain HTTPS base."""
        value = value.strip()
        if not value:
            return ""
        parsed = urlsplit(value)
        if (
            parsed.scheme != "https"
            or not parsed.hostname
            or parsed.username is not None
            or parsed.password is not None
            or parsed.query
            or parsed.fragment
        ):
            raise ValueError("must be an https URL without credentials, a query or a fragment")
        return value.rstrip("/")

    @model_validator(mode="after")
    def push_provider_settings_are_complete(self) -> Settings:
        apns_values = (
            self.apns_team_id,
            self.apns_key_id,
            self.apns_bundle_id,
            self.apns_private_key_base64,
        )
        if any(apns_values) and not all(apns_values):
            raise ValueError("APNs requires team ID, key ID, bundle ID and private key")
        fcm_values = (
            self.fcm_project_id,
            self.fcm_client_email,
            self.fcm_private_key_base64,
        )
        if any(fcm_values) and not all(fcm_values):
            raise ValueError("FCM requires project ID, client email and private key")
        return self

    @property
    def service_urls(self) -> dict[str, str]:
        """The configured routing and geocoding services, by API, for clients."""
        configured = {
            "valhalla": self.service_valhalla_url,
            "photon": self.service_photon_url,
            "nominatim": self.service_nominatim_url,
            "osrm": self.service_osrm_url,
        }
        return {api: url for api, url in configured.items() if url}

    @property
    def apns_configured(self) -> bool:
        return bool(
            self.apns_team_id
            and self.apns_key_id
            and self.apns_bundle_id
            and self.apns_private_key_base64
        )

    @property
    def fcm_configured(self) -> bool:
        return bool(self.fcm_project_id and self.fcm_client_email and self.fcm_private_key_base64)

    def decoded_key(self, field: str) -> bytes:
        value = getattr(self, field).get_secret_value()
        return base64.urlsafe_b64decode(value + "=" * (-len(value) % 4))


@lru_cache
def get_settings() -> Settings:
    return Settings()  # type: ignore[call-arg]
