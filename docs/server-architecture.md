# Server architecture

## Scope and requirements

The server is an ephemeral coordination relay, not the source of truth for a
ride. It must accept signed mobile event envelopes, return missing envelopes to
other members, tolerate retries and reordering, minimize precise-location
retention, and recover without user intervention. It must not receive the
ride invitation secret or claim that server acceptance proves rider delivery.

```mermaid
flowchart LR
    A["iOS / Android event journal"] -->|"HTTPS sync + derived ride bearer"| C["Caddy TLS edge"]
    C --> S["FastAPI relay"]
    S --> P[("PostgreSQL encrypted bodies")]
    S --> M["Internal metrics"]
    J["Hourly cleanup"] --> P
    A <-->|"Nearby encrypted links"| B["Other riders"]
    A -->|"MapLibre style and tiles"| T["Optional Martin map service"]
```

## Components

- **Caddy:** automatic TLS, public API routing, map routing, and denial of the
  internal metrics endpoint.
- **FastAPI relay:** validates protocol bounds, authenticates a ride, applies
  idempotency, stores events, and builds bounded cursor pages.
- **PostgreSQL:** durable rides, encrypted event envelopes, encrypted exact
  idempotency replays, and replace-only encrypted presence snapshots. Alembic
  owns the schema.
- **Cleanup worker:** removes expired events/replays/presence snapshots and
  cascades expired rides.
- **Martin (optional):** serves operator-supplied MBTiles/PMTiles over ordinary
  vector-tile URLs for MapLibre display and native offline-region downloads.

## API and consistency

There is one mutation/query endpoint: `POST
/api/v1/rides/{ride_id}/events:sync`. An idempotency key is the SHA-256 of the
exact request bytes. A successful result is stored and replayed byte-for-byte.
Event identity is unique within a ride; repeating the same body is safe and
reusing the ID for a different body is a conflict.

The first credential for an unclaimed, high-entropy ride ID wins atomically.
This keeps the mobile protocol account-free. It assumes ride IDs and private
invitations are unguessable and makes private invitation handling part of the
security boundary.

`POST /api/v1/rides/{ride_id}/presence:sync` is deliberately separate from
event sync. It upserts one encrypted snapshot under `(ride_id, rider_id)`,
deletes expired rows before every read, and clears positions at ride end.
Clients advertising `live-presence-v2` can read the roster and continue
receiving positions after the ride starts. Older clients receive an empty
position list after the start. Their reads leave other riders' rows intact.

When a rider shares a position, the phone can include the typical tank range
in kilometres (`fuelRangeKm`) and the rider's check-in (`readyToRoll`).
The fuel reserve stays on the phone. An absent check-in means unknown.
If an older relay rejects these fields, the phone retries without them and
keeps the check-in local.

Opaque cursors contain a monotonically increasing database sequence and a
ride-bound HMAC. Expired records can create gaps without invalidating cursor
ordering. Responses stop at 100 events or 128 KiB, whichever comes first.

## Storage and privacy

The database stores a token hash and AES-256-GCM ciphertext. Event ride/type,
device ID, timestamps, expiry, and hashes remain queryable metadata so the
relay can enforce retention and cursor order. Associated data binds each
ciphertext to its ride/event or ride/idempotency identity.

Maximum retention is based on server receipt: 30 minutes for positions, two
hours for status/deviation acknowledgements, 24 hours for hazards, 72 hours for
other events, and the shorter configured grace after `rideEnded`.

Presence snapshots expire after 45 seconds by default. Publishing a new fix
overwrites the rider's encrypted row, including any range and check-in.
The relay keeps no history of these snapshots.

`discovery_road_ratings` is the one table deliberately outside this scheme.
Anonymous rider verdicts on catalogued roads (#159) outlive the ride they came
from, so cleanup never touches them. They are safe to keep because they are a
tally rather than a log: the primary key is `(feature_id, catalogue_version,
verdict)` with a counter, receipt is a date rather than a timestamp, and no row
represents a single submission, so nothing here can be attributed to a rider even
with the whole database in hand. The trade is that the signal is not
sybil-resistant; the aggregation rule may promote a candidate but never removes
one.

Default capacity bounds are 100 active rides, 5,000 retained events and 25 MiB
of encrypted event bodies per ride, a rolling cache of 5,000 replay records and
25 MiB of encrypted replay bodies per ride, 100,000 in-memory limiter identities,
and 64 KiB per request. The replay bounds evict the oldest cached response rather
than refusing a new upload: event identity and its stored body hash remain the
durable idempotency boundary after eviction. Operators can lower the persistent
quotas to match the host volume and expected field group size. Per-ride writes
lock their ride row so concurrent phones cannot race the storage checks.

## Reliability and scale

The mobile journal handles outages; the API is deliberately stateless between
requests. PostgreSQL is the only required durable dependency. Liveness does not
touch the database; readiness does. Deployments should back up PostgreSQL and
alert on readiness, 5xx rate, sync latency, storage growth, and cleanup failure.

The included in-process limiter is correct for one API replica. Before scaling
horizontally, replace it with a shared Redis/edge limit and add a load test.
Database constraints preserve event/idempotency and latest pre-start presence
correctness across replicas. The active-ride capacity check is a single-host
admission guard, not a billing or multi-tenant quota system.

## Security boundaries and trade-offs

- The server cannot verify the event HMAC because it intentionally lacks the
  invitation secret; clients verify every download.
- A group bearer has no member revocation or individual device accountability.
- Payloads are encrypted at rest, not end-to-end encrypted from other database
  metadata or from the server process while relaying.
- First-use claiming avoids an account/provisioning API but requires strong,
  private ride IDs and rate-limited TLS access.
- Four-second polling is simple and resilient but less efficient than a future
  push/long-poll channel; the journal remains the fallback either way.

The decisions for per-device keys, revocation, shared rate limiting,
encryption-key rotation, privacy impact assessment and deployment regions are
recorded in [security-threat-model.md](security-threat-model.md). They are not
implemented yet; protocol 1 remains private-test-only and public release stays
blocked on the protocol-2 implementation and validation gates.
