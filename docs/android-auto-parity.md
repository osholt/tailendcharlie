# Android Auto parity audit

Engineering audit of the current Android Auto surface against the Dart
projection, the native host, and the Play Console gates that still sit in
front of **#703**. This is a wiring checklist, not a claim that Android Auto
is shipping.

Related: [carplay-compliance-implementation-plan.md](carplay-compliance-implementation-plan.md),
[android-internal-testing.md](android-internal-testing.md),
[open-beta-plan.md](open-beta-plan.md) G5.

## What exists today

### Dart projection

`apps/mobile/lib/services/android_auto_navigation_projection.dart` publishes a
versioned V2 snapshot via `projectAndroidAutoNavigationV2(...)`:

- schemaVersion 2, monotonic `sequence`, `sourceId`, `generatedAtMillis`
- ride lifecycle (`home` / `preRide` / `activeRide` / `endedRide`) kept
  separate from navigation lifecycle (`inactive` / `routeReady` /
  `navigating` / `ended`)
- `shouldOwnNavigation` is a desired host state, not ride recording
- current and following manoeuvres, journey estimates, progress, units,
  locale, camera follow, bounded actions, optional alert
- host events parsed by `AndroidAutoNavigationHostEvent.tryParse`:
  `started`, `stopped`, `externalDestination`, `autoDriveEnabled`,
  `rerouteRequested`, `arrived`, `restorationAcknowledged`,
  `skipNextStopRequested`, `rejoinRouteRequested`

`active_ride_shell.dart` is the current Dart owner of that projection.

### Native host (`apps/mobile/android/`)

| Piece | Location | Status |
| --- | --- | --- |
| `CarAppService` | `TailEndCharlieCarAppService.kt` | Starts Dart through `RideRelayEngine.ensure`, validates hosts in release, allows all hosts only on debug for the DHU |
| Session | same file, `TailEndCharlieCarSession` | Root `AndroidAutoNavigationScreen`; `NAVIGATE` / `geo` intents push `AndroidAutoDestinationScreen` |
| Projection decoder | `AndroidAutoNavigationProjection.kt` | Strict V2 decoder matching the Dart schema |
| Coordinator | `AndroidAutoNavigationCoordinator.kt` | Owns trip metadata, notifications, auto-drive, host stop |
| Map surface | `ProjectedMapRenderer.kt`, `ProjectedBasemapProvider.kt`, `ProjectedMapCamera.kt` | Off-screen MapLibre snapshot into the car `Surface` |
| Automotive descriptor | `res/xml/automotive_app_desc.xml` | `<uses name="template" />` |
| Manifest (car) | `src/androidAuto/AndroidManifest.xml` | `NAVIGATION_TEMPLATES`, `ACCESS_SURFACE`, `CarAppService` + `category.NAVIGATION`, `minCarApiLevel` 1 |
| Manifest (phone) | `src/main/AndroidManifest.xml` | No car declarations. Open-testing and default Play bundles stay phone-only |

### Gradle

`apps/mobile/android/app/build.gradle.kts`:

- Android Auto is **off** unless `-PandroidAuto=true` or
  `ORG_GRADLE_PROJECT_androidAuto=true`
- On: `implementation("androidx.car.app:app:1.7.0")` and
  `app-projected:1.7.0`; `src/androidAuto` merges into the **release**
  manifest only
- Off: those libraries are `compileOnly`; phone and Play builds package no
  Car App Library components
- Guava constrained to `32.0.0-android` because `androidx.car.app` otherwise
  pulls 31.1-android (GHSA-7g45-4rm6-3mm3, GHSA-5mg8-w23w-74h3)
- MapLibre `android-sdk-opengl:13.3.0` is an explicit app dependency so the
  car snapshotter shares the Flutter plugin runtime
- Unit tests always compile against `app`, `app-projected`, and `app-testing`
  1.7.0, plus Robolectric for surface pixels

## Play Console automotive review gates

These are blocking for any bundle that declares Android Auto. They are
independent of whether the Dart projection is complete.

1. **Form factor opt-in is per app, not per track.** Play Console → Advanced
   settings → Form factors → Android Auto. If it is opted in, every track
   including open testing (`beta`) enters the blocking Android for Cars
   review.
2. **Open testing must not carry Android Auto.** The release gate refuses
   `android_auto=true` with `promote_to=beta`. `assert-android-auto-disabled.py`
   fails a default bundle if any car declaration is present.
3. **Closed testing (`alpha`) may carry a car-capable bundle** only as a
   separate release decision, and still needs #703 head-unit evidence before
   anyone claims support.
4. **Do not advertise Android Auto** in the listing, tester notes, or About
   screen until #703 evidence exists. Current listing tests already forbid
   that claim.
5. **Car-app review can hold an unrelated phone release.** Keep car work
   behind the Gradle switch; ship urgent phone fixes as a phone-only bundle.

As of the open-beta plan, no Play track has carried Android Auto since build
88.

## Gaps against phone navigation

The V2 projection already covers manoeuvres, ETA, units, and navigation
ownership. Wave 2 still has to prove the host, not invent a second planner.

| Area | Phone today | Android Auto gap |
| --- | --- | --- |
| Turn-by-turn | Typed guidance on the ride HUD | Native `Step` / `Maneuver` mapping exists; compact / ultrawide DHU evidence is #703 |
| Road map | MapLibre phone map | Projected renderer exists; day/night contrast and thermal limits need DHU + device evidence |
| Group / TEC | Phone HUD and Ride status | Must stay inside host templates or map markers; no phone chrome on the car surface |
| Search / `NAVIGATE` | In-app planner | Intent parsing exists; in-car confirmation and parked wording need #703 |
| Voice | Spoken guidance + audio focus | Must keep navigation audio only, and yield to the host |
| Offline maps | Corridor downloads | Car surface must keep working from already-downloaded tiles after network loss |
| Rider Experience Suite | New Dart services in this wave | None of tank range, readiness, catch-up, border brief, or regional packs belong on the car surface in Wave 2 |

## Wave 2 wiring checklist for #703

Do these in order. Stop if a Play or DHU gate fails; do not merge car
declarations into `src/main`.

1. Build a release-equivalent bundle with `ORG_GRADLE_PROJECT_androidAuto=true`
   and confirm `src/androidAuto/AndroidManifest.xml` is the only source of car
   permissions, `TailEndCharlieCarAppService`, and the `NAVIGATION` category.
2. Run the existing Kotlin contract tests:
   `AndroidAutoNavigationProjectionTest`, `AndroidAutoNavigationCoordinatorTest`,
   `AndroidAutoManeuverFactoryTest`, `AndroidAutoNavigationIntentTest`,
   `AndroidAutoChannelContractTest`, `AndroidAutoCockpitActionTest`,
   `ProjectedMapRendererTest`.
3. Run the Dart fixture test
   `apps/mobile/test/services/android_auto_navigation_projection_test.dart`
   against `test/fixtures/android_auto_navigation_v2.json`.
4. Confirm `projectAndroidAutoNavigationV2` is still the only navigation
   payload the snapshot store publishes to Android, and that host events
   round-trip through `AndroidAutoNavigationHostEvent.tryParse`.
5. On the Desktop Head Unit, exercise compact, standard, and ultrawide
   configurations, day/night, touch and rotary, parked and driving, cluster
   emulation, process recreation, and reconnect. With an intermediate stop
   ahead, go off route and check that Rejoin and Skip stop fit in the
   four-action strip. Verify that a personal skip leaves the shared route
   unchanged and that returning to the route removes Rejoin.
6. Repeat on a physical Android Auto phone and head unit: phone locked,
   another navigation app, radio / music / calls, network loss, UK and France
   routes, solo / group / free-roam recording.
7. Measure button response under two seconds and launch / content readiness
   under ten seconds.
8. Keep Play Console Android Auto **opted out** until the closed-track
   evidence pack for #703 is dated and complete. Never attach a car-capable
   bundle to `beta`.
9. After evidence, decide separately whether `alpha` may carry
   `-PandroidAuto=true`. Listing copy still must not claim Android Auto until
   that decision is recorded.
10. Rider Experience Suite Wave 2 UI stays on the phone. If a later wave
    wants a car glance (for example TEC gap), add it as host template text
    fed by the existing V2 `alert` field rather than a new canvas widget.

## Exit for this audit

The implementation is present and gated. Parity with the phone is a #703
evidence problem: DHU, physical head unit, Play form-factor state, and
listing claims. Nothing in this document authorises merging the car manifest
into default Play builds.
