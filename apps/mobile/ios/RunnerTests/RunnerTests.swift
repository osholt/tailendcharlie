import CarPlay
import Flutter
import MapLibre
import UIKit
import XCTest
@testable import Runner

class RunnerTests: XCTestCase {

  @MainActor
  func testProtectedDataAvailableWithoutCarPlayOrFlutterEngine() {
    let delegate = AppDelegate()
    // Exercise the callback iOS delivers when protected data becomes available.
    // The old super call raises an Objective-C exception and kills this host.
    for _ in 0..<3 {
      delegate.applicationProtectedDataDidBecomeAvailable(UIApplication.shared)
    }
    XCTAssertNil(delegate.carPlaySceneDelegate)
  }

  func testExample() {
    // If you add code to the Runner application, consider adding tests here.
    // See https://developer.apple.com/documentation/xctest for more information about using XCTest.
  }

  // #912: the leader and the resolved Tail End Charlie are stars on the CarPlay
  // map, in their own colour. The phone decides who; this side draws it.
  func testCarPlayRiderMarkerShapeFollowsThePhonesDecision() {
    XCTAssertEqual(CarPlayRiderMarkerShape(snapshotValue: "star"), .star)
    XCTAssertEqual(CarPlayRiderMarkerShape(snapshotValue: "circle"), .circle)
    // A snapshot from before the field existed, and values this build does not
    // know, are circles. Neither a role nor `isTec` is re-read here.
    XCTAssertEqual(CarPlayRiderMarkerShape(snapshotValue: nil), .circle)
    XCTAssertEqual(CarPlayRiderMarkerShape(snapshotValue: "STAR"), .circle)
    XCTAssertEqual(CarPlayRiderMarkerShape(snapshotValue: "pentagon"), .circle)
    XCTAssertEqual(CarPlayRiderMarkerShape(snapshotValue: 1), .circle)
    XCTAssertEqual(CarPlayRiderMarkerShape(snapshotValue: NSNull()), .circle)
  }

  func testCarPlayStarHasThePhonesProportions() {
    let centre = CGPoint(x: 100, y: 200)
    let vertices = CarPlayStarGeometry.vertices(center: centre, circleRadius: 19)
    XCTAssertEqual(vertices.count, 10)
    // One point straight up, like the phone's resting star.
    XCTAssertEqual(vertices[0].x, centre.x, accuracy: 0.001)
    XCTAssertEqual(vertices[0].y, centre.y - 19 * 1.06 / 0.8, accuracy: 0.001)
    // Points and valleys alternate at the phone's shares of the circle's size,
    // and five equal points are 72 degrees apart.
    for (index, vertex) in vertices.enumerated() {
      let reach = hypot(vertex.x - centre.x, vertex.y - centre.y)
      let share: CGFloat = index % 2 == 0 ? 1.06 : 0.66
      XCTAssertEqual(reach, 19 * share / 0.8, accuracy: 0.001, "vertex \(index)")
      // atan2 answers in (-pi, pi], so compare the direction, not the number.
      let expected = -CGFloat.pi / 2 + CGFloat(index) * CGFloat.pi / 5
      XCTAssertEqual(
        (vertex.x - centre.x) / reach, cos(expected), accuracy: 0.0001, "vertex \(index)")
      XCTAssertEqual(
        (vertex.y - centre.y) / reach, sin(expected), accuracy: 0.0001, "vertex \(index)")
    }
    // The points reach past the circle they replace and the valleys stay inside
    // it: a star no bigger than the circle would be the less conspicuous marker.
    XCTAssertGreaterThan(19 * 1.06 / 0.8, 19)
    XCTAssertLessThan(19 * 0.66 / 0.8, 19)
  }

  func testCarPlayMarkerStyleDrawsAStarOnlyForAStar() {
    let circle = CarPlayRiderMarkerStyle(shape: .circle, badgeDiameter: 38)
    XCTAssertFalse(circle.drawsStar)
    XCTAssertNil(circle.starPath)
    // Unchanged from before: a rounded, bordered badge with the glyph at full size.
    XCTAssertEqual(circle.cornerRadius, 19)
    XCTAssertEqual(circle.borderWidth, 2)
    XCTAssertEqual(circle.glyphInset, 0)

    let star = CarPlayRiderMarkerStyle(shape: .star, badgeDiameter: 38)
    XCTAssertTrue(star.drawsStar)
    // The view itself is not rounded or bordered: the star is the body.
    XCTAssertEqual(star.cornerRadius, 0)
    XCTAssertEqual(star.borderWidth, 0)
    // The glyph is pulled in to the valleys, so it stays on the star's body.
    XCTAssertEqual(star.glyphInset, 19 * (1 - 0.66 / 0.8), accuracy: 0.001)
    let bounds = star.starPath?.bounds ?? .zero
    // Centred on the badge, and its points reach past the badge's edge.
    XCTAssertEqual(bounds.midX, 19, accuracy: 0.6)
    XCTAssertGreaterThan(bounds.height, 38)
  }

  func testCarPlayRootBecomesReadyOnlyForCurrentSuccessfulConnection() {
    var lifecycle = CarPlaySceneLifecycle()
    let first = lifecycle.beginConnection()
    let second = lifecycle.beginConnection()

    XCTAssertFalse(
      lifecycle.completeRootPresentation(generation: first, succeeded: true),
      "a stale root completion must not activate the replacement scene"
    )
    XCTAssertFalse(lifecycle.rootReady)
    XCTAssertFalse(
      lifecycle.completeRootPresentation(generation: second, succeeded: false),
      "a failed presentation must remain inert instead of driving templates"
    )
    XCTAssertFalse(lifecycle.rootReady)
    XCTAssertTrue(
      lifecycle.completeRootPresentation(generation: second, succeeded: true)
    )
    XCTAssertTrue(lifecycle.rootReady)
  }

  func testCarPlayDisconnectInvalidatesDelayedRootCompletion() {
    var lifecycle = CarPlaySceneLifecycle()
    let generation = lifecycle.beginConnection()
    lifecycle.disconnect()

    XCTAssertFalse(
      lifecycle.completeRootPresentation(generation: generation, succeeded: true)
    )
    XCTAssertFalse(lifecycle.rootReady)
  }

  func testCarPlayDrivingRestrictionsHideOnlyUnsafeDetail() {
    let unrestricted = CarPlayInteractionPolicy(limitedUserInterfaces: [])
    XCTAssertTrue(unrestricted.allowsDestinationSearch)
    XCTAssertTrue(unrestricted.allowsRiderRows)

    let keyboardLimited = CarPlayInteractionPolicy(
      limitedUserInterfaces: [.keyboard]
    )
    XCTAssertFalse(keyboardLimited.allowsDestinationSearch)
    XCTAssertTrue(keyboardLimited.allowsRiderRows)

    let listsLimited = CarPlayInteractionPolicy(
      limitedUserInterfaces: [.lists]
    )
    XCTAssertFalse(listsLimited.allowsDestinationSearch)
    XCTAssertFalse(listsLimited.allowsRiderRows)
  }

  func testCarPlaySafeAreaUsesEveryHostInset() {
    let safeArea = CarPlayMapSafeArea(
      viewBounds: CGRect(x: 0, y: 0, width: 800, height: 480),
      safeFrame: CGRect(x: 80, y: 30, width: 640, height: 400)
    )

    XCTAssertEqual(safeArea.contentInsets.top, 30)
    XCTAssertEqual(safeArea.contentInsets.left, 80)
    XCTAssertEqual(safeArea.contentInsets.bottom, 50)
    XCTAssertEqual(safeArea.contentInsets.right, 80)
  }

  func testCarPlayUnitsPreferExplicitChoiceThenLocale() {
    let france = CarPlayUnitPolicy(
      distanceUnit: nil,
      localeIdentifier: "fr-FR"
    )
    XCTAssertFalse(france.usesMiles)
    XCTAssertEqual(france.speedValue(metersPerSecond: 10), 36)
    XCTAssertEqual(france.spokenSpeedUnit, "kilometres per hour")

    let explicitUKMetric = CarPlayUnitPolicy(
      distanceUnit: "kilometres",
      localeIdentifier: "en-GB"
    )
    XCTAssertFalse(explicitUKMetric.usesMiles)

    let explicitFrenchMiles = CarPlayUnitPolicy(
      distanceUnit: "miles",
      localeIdentifier: "fr-FR"
    )
    XCTAssertTrue(explicitFrenchMiles.usesMiles)
    XCTAssertEqual(explicitFrenchMiles.speedValue(metersPerSecond: 10), 22)
    XCTAssertEqual(france.distanceLabel(meters: 13_700), "14 km")
    XCTAssertEqual(explicitFrenchMiles.distanceLabel(meters: 150), "164 yd")
  }

  func testCarPlayDashboardAcceptsOnlyActiveGuidance() {
    var state = CarPlayDashboardProjectionState()

    XCTAssertTrue(
      state.accepts(
        snapshot: carPlayNavigationSnapshot(sourceID: "dart-1", sequence: 1)
      )
    )
    XCTAssertEqual(state.activeRouteID, "france-route")

    XCTAssertFalse(
      state.accepts(
        snapshot: carPlayNavigationSnapshot(
          sourceID: "dart-1",
          sequence: 2,
          navigationPhase: "routeReady"
        )
      )
    )
    XCTAssertNil(state.activeRouteID)
  }

  func testCarPlayListRestrictionKeepsOnlyEssentialRideRows() {
    let snapshot: [String: Any] = [
      "routeName": "D 980 to Salers",
      "rideState": "activeRide",
      "rideStart": ["enabled": true],
      "guidanceTitle": "At the fork, keep right",
      "alert": ["message": "Debris", "severity": "warning"],
      "tec": ["detail": "Charlie · 250 m behind"],
      "markerStatus": "Next marker in 2 km",
      "groupStatus": "5 riders connected",
      "surfaceMode": "activeRide",
      "riders": [["label": "Alice", "role": "leader"]],
    ]
    let template = CarPlayStatusTemplate.makeTemplate()

    CarPlayStatusTemplate.apply(
      snapshot: snapshot,
      to: template,
      listsLimited: true
    )

    let titles = template.sections.first?.items.compactMap {
      ($0 as? CPListItem)?.text
    }
    XCTAssertEqual(
      titles,
      [
        "D 980 to Salers", "Tail End Charlie", "Show all riders on map",
        "Leave ride",
      ]
    )
  }

  func testCarPlayStatusRetainsJourneyDirectionsAndSpeed() {
    let snapshot: [String: Any] = [
      "routeName": "D 980 to Salers",
      "rideState": "Ride in progress",
      "surfaceMode": "activeRide",
      "distanceUnit": "kilometres",
      "localeIdentifier": "fr-FR",
      "journeyProgress": [
        "remainingDistanceMeters": 13_700.0,
        "remainingSeconds": 1_620,
        "arrivalTimeMillis": 1_788_214_580_000 as Int64,
        "nextWaypointName": "Saint-Privat",
        "nextWaypointDistanceMeters": 13_900.0,
        "nextWaypointArrivalTimeMillis": 1_788_214_520_000 as Int64,
      ],
      "carplayNavigation": [
        "currentManeuver": [
          "instructionVariants": ["At the fork, keep right"],
          "roadNameVariants": ["260 m · D 980"],
        ],
        "followingManeuver": [
          "instructionVariants": ["At the roundabout take the 3rd exit"],
          "roadNameVariants": ["Rue de Bellevue · D 980"],
        ]
      ],
      "tec": ["detail": "Charlie · 1.3 km · about 3 min"],
      "groupStatus": "5 riders visible",
      "speed": [
        "metresPerSecond": 10.6,
        "isAgeing": false,
        "limitStatus": "known",
        "limitValue": 90,
        "limitUnit": "km/h",
        "limitUnlimited": false,
      ],
      "riders": [],
    ]
    let template = CarPlayStatusTemplate.makeTemplate()

    CarPlayStatusTemplate.apply(snapshot: snapshot, to: template)

    let items = template.sections.first?.items.compactMap { $0 as? CPListItem }
      ?? []
    XCTAssertEqual(
      items.compactMap(\.text),
      [
        "D 980 to Salers",
        "Journey",
        "Saint-Privat",
        "Now · At the fork, keep right",
        "Then · At the roundabout take the 3rd exit",
        "Tail End Charlie",
        "Show all riders on map",
        "Speed",
        "Leave ride",
      ]
    )
    XCTAssertTrue(items[1].detailText?.hasPrefix("14 km left · 27 min · ETA ") == true)
    XCTAssertTrue(items[2].detailText?.hasPrefix("14 km · ETA ") == true)
    XCTAssertEqual(items[7].detailText, "38 km/h · mapped limit 90 km/h")
  }

  func testCarPlayBaseViewContainsOnlyTheMap() {
    let controller = CarPlayNavigationViewController()
    controller.loadViewIfNeeded()
    controller.viewWillAppear(false)

    XCTAssertEqual(controller.view.subviews.count, 1)
    XCTAssertTrue(controller.view.subviews.first is MLNMapView)
  }

  func testCarPlayGroupOverviewDeduplicatesTheLocalRider() {
    let local = CLLocationCoordinate2D(latitude: 51.462, longitude: -2.508)
    let positions = CarPlayGroupOverviewGeometry.uniqueCoordinates([local, local])

    XCTAssertEqual(positions.count, 1)
    guard let center = CarPlayGroupOverviewGeometry.clusterCenter(positions) else {
      XCTFail("Expected a centre for a co-located group")
      return
    }
    XCTAssertEqual(
      center.latitude,
      local.latitude,
      accuracy: 0.000_001
    )
  }

  func testCarPlayTecBarPrioritisesTheDistance() {
    let metric: [String: Any] = [
      "distanceUnit": "kilometres",
      "localeIdentifier": "fr-FR",
      "tec": [
        "state": "tracking",
        "distanceMeters": 1_931.0,
        "headline": "TEC · 1.9 km · ~3 min ↓",
      ],
    ]
    XCTAssertEqual(
      CarPlayTecBarPresentation.title(snapshot: metric),
      "TEC 1.9 km"
    )

    var miles = metric
    miles["distanceUnit"] = "miles"
    XCTAssertEqual(
      CarPlayTecBarPresentation.title(snapshot: miles),
      "TEC 1.2 mi"
    )
  }

  func testCarPlayGroupOverviewUsesThePostedRoadUnit() {
    let snapshot: [String: Any] = [
      "distanceUnit": "miles",
      "localeIdentifier": "en-GB",
      "riders": [["id": "one"], ["id": "two"]],
      "speed": [
        "metresPerSecond": 10.6,
        "isAgeing": false,
        "limitStatus": "known",
        "limitValue": 90,
        "limitUnit": "km/h",
        "limitUnlimited": false,
      ],
    ]

    XCTAssertEqual(
      CarPlayGroupOverviewBarPresentation.title(snapshot: snapshot),
      "2 riders · 38/90 km/h"
    )
  }

  func testCarPlayAutomaticGroupOverviewWaitsForAStableQuietStretch() {
    var policy = CarPlayAutomaticGroupOverviewPolicy()
    let start = Date(timeIntervalSince1970: 1_000)

    XCTAssertEqual(
      policy.update(
        navigationPhase: "navigating",
        maneuverID: "turn-2",
        distanceMeters: 6_000,
        secondsRemaining: 360,
        riderCount: 4,
        hasPriorityEvent: false,
        now: start
      ),
      .none
    )
    XCTAssertEqual(
      policy.update(
        navigationPhase: "navigating",
        maneuverID: "turn-2",
        distanceMeters: 5_900,
        secondsRemaining: 350,
        riderCount: 4,
        hasPriorityEvent: false,
        now: start.addingTimeInterval(14)
      ),
      .none
    )
    XCTAssertEqual(
      policy.update(
        navigationPhase: "navigating",
        maneuverID: "turn-2",
        distanceMeters: 5_850,
        secondsRemaining: 345,
        riderCount: 4,
        hasPriorityEvent: false,
        now: start.addingTimeInterval(15)
      ),
      .showGroupOverview
    )
    XCTAssertTrue(policy.isShowingOverview)
  }

  func testCarPlayAutomaticGroupOverviewReturnsBeforeTheTurn() {
    var policy = CarPlayAutomaticGroupOverviewPolicy()
    let start = Date(timeIntervalSince1970: 2_000)
    _ = policy.update(
      navigationPhase: "navigating",
      maneuverID: "turn-2",
      distanceMeters: 6_000,
      secondsRemaining: 360,
      riderCount: 4,
      hasPriorityEvent: false,
      now: start
    )
    _ = policy.update(
      navigationPhase: "navigating",
      maneuverID: "turn-2",
      distanceMeters: 5_800,
      secondsRemaining: 340,
      riderCount: 4,
      hasPriorityEvent: false,
      now: start.addingTimeInterval(15)
    )

    XCTAssertEqual(
      policy.update(
        navigationPhase: "navigating",
        maneuverID: "turn-2",
        distanceMeters: 2_400,
        secondsRemaining: 100,
        riderCount: 4,
        hasPriorityEvent: false,
        now: start.addingTimeInterval(120)
      ),
      .returnToFollow
    )
    XCTAssertFalse(policy.isShowingOverview)
  }

  func testCarPlayAutomaticGroupOverviewYieldsToPriorityEvents() {
    var policy = CarPlayAutomaticGroupOverviewPolicy()
    let start = Date(timeIntervalSince1970: 3_000)
    _ = policy.update(
      navigationPhase: "navigating",
      maneuverID: "turn-2",
      distanceMeters: 6_000,
      secondsRemaining: 360,
      riderCount: 4,
      hasPriorityEvent: false,
      now: start
    )
    _ = policy.update(
      navigationPhase: "navigating",
      maneuverID: "turn-2",
      distanceMeters: 5_800,
      secondsRemaining: 340,
      riderCount: 4,
      hasPriorityEvent: false,
      now: start.addingTimeInterval(15)
    )

    XCTAssertEqual(
      policy.update(
        navigationPhase: "navigating",
        maneuverID: "turn-2",
        distanceMeters: 5_700,
        secondsRemaining: 330,
        riderCount: 4,
        hasPriorityEvent: true,
        now: start.addingTimeInterval(20)
      ),
      .returnToFollow
    )
    XCTAssertEqual(
      policy.update(
        navigationPhase: "navigating",
        maneuverID: "turn-2",
        distanceMeters: 5_600,
        secondsRemaining: 320,
        riderCount: 4,
        hasPriorityEvent: false,
        now: start.addingTimeInterval(40)
      ),
      .none,
      "a cleared alert must not restart the overview on the same road"
    )
  }

  func testCarPlayAutomaticGroupOverviewRequiresARealGroupAndCountsLocalOnce() {
    let snapshot: [String: Any] = [
      "localRider": ["riderId": "leader"],
      "riders": [
        ["riderId": "leader"],
        ["riderId": "tec"],
      ],
    ]
    XCTAssertEqual(
      CarPlayAutomaticGroupOverviewPolicy.distinctRiderCount(snapshot: snapshot),
      2
    )

    var policy = CarPlayAutomaticGroupOverviewPolicy()
    let start = Date(timeIntervalSince1970: 4_000)
    _ = policy.update(
      navigationPhase: "navigating",
      maneuverID: "turn-2",
      distanceMeters: 6_000,
      secondsRemaining: 360,
      riderCount: 1,
      hasPriorityEvent: false,
      now: start
    )
    XCTAssertEqual(
      policy.update(
        navigationPhase: "navigating",
        maneuverID: "turn-2",
        distanceMeters: 5_800,
        secondsRemaining: 340,
        riderCount: 1,
        hasPriorityEvent: false,
        now: start.addingTimeInterval(30)
      ),
      .none
    )
  }

  @MainActor
  func testCarPlayTimeoutSurvivesReleaseOfLastCaller() {
    let completed = expectation(description: "timeout delivered")
    completed.assertForOverFulfill = true
    CarPlayCommandCompletion { success, error in
      XCTAssertTrue(Thread.isMainThread)
      XCTAssertFalse(success)
      XCTAssertEqual(error, "timed out")
      completed.fulfill()
    }.resolve(success: false, error: "timed out")
    wait(for: [completed], timeout: 1)
  }

  @MainActor
  func testCarPlayCommandCompletionResolvesExactlyOnce() async {
    let completed = expectation(description: "command completed")
    completed.assertForOverFulfill = true
    let drained = expectation(description: "both resolution attempts processed")
    var results: [(Bool, String?)] = []
    let command = CarPlayCommandCompletion { success, error in
      XCTAssertTrue(Thread.isMainThread)
      results.append((success, error))
      completed.fulfill()
    }

    command.resolve(success: true, error: nil)
    command.resolve(success: false, error: "late timeout")
    // Both resolve calls enqueue on main. Wait for a marker behind them.
    DispatchQueue.main.async { drained.fulfill() }

    await fulfillment(of: [completed, drained], timeout: 5, enforceOrder: true)
    XCTAssertEqual(results.count, 1)
    XCTAssertEqual(results.first?.0, true)
    XCTAssertNil(results.first?.1)
  }

  func testCarPlayV2ProjectionDecodesTypedFrenchRoundabout() throws {
    let projection = try XCTUnwrap(
      CarPlayNavigationProjectionV2(
        snapshot: carPlayNavigationSnapshot(sourceID: "dart-1", sequence: 4)
      )
    )

    XCTAssertEqual(projection.ridePhase, "activeRide")
    XCTAssertEqual(projection.navigationPhase, "navigating")
    XCTAssertEqual(projection.trip?.routeChoiceID, "france-route:primary")
    XCTAssertEqual(projection.trip?.trafficSide, "right")
    XCTAssertEqual(projection.units.distance, "kilometres")
    XCTAssertEqual(projection.units.speed, "kilometresPerHour")
    XCTAssertEqual(projection.localeIdentifier, "fr-FR")
    XCTAssertEqual(projection.currentManeuver?.kind, "roundabout")
    XCTAssertEqual(projection.currentManeuver?.direction, "right")
    XCTAssertEqual(projection.currentManeuver?.exitNumber, 3)
    XCTAssertEqual(projection.currentManeuver?.lanes.first?.isValid, true)
  }

  func testCarPlayV2ProjectionRejectsMissingAndMalformedMessages() {
    XCTAssertNil(CarPlayNavigationProjectionV2(snapshot: [:]))

    var snapshot = carPlayNavigationSnapshot(sourceID: "dart-1", sequence: 1)
    var navigation = snapshot["carplayNavigation"] as! [String: Any]
    var maneuver = navigation["currentManeuver"] as! [String: Any]
    maneuver["position"] = ["latitude": 145.0, "longitude": 2.7]
    navigation["currentManeuver"] = maneuver
    snapshot["carplayNavigation"] = navigation

    XCTAssertNil(CarPlayNavigationProjectionV2(snapshot: snapshot))
  }

  func testCarPlayV2ProjectionStoreRejectsReplayAndOutOfOrderMessages() {
    var store = CarPlayNavigationProjectionStore()

    XCTAssertTrue(
      store.accept(
        snapshot: carPlayNavigationSnapshot(sourceID: "dart-1", sequence: 2)
      )
    )
    XCTAssertFalse(
      store.accept(
        snapshot: carPlayNavigationSnapshot(sourceID: "dart-1", sequence: 2)
      )
    )
    XCTAssertFalse(
      store.accept(
        snapshot: carPlayNavigationSnapshot(sourceID: "dart-1", sequence: 1)
      )
    )
    XCTAssertEqual(store.latest?.sequence, 2)
  }

  func testCarPlayV2ProjectionStoreRejectsStalePreviousSource() {
    var store = CarPlayNavigationProjectionStore()

    XCTAssertTrue(
      store.accept(
        snapshot: carPlayNavigationSnapshot(
          sourceID: "dart-new",
          sequence: 1,
          generatedAtMillis: 2_000
        )
      )
    )
    XCTAssertFalse(
      store.accept(
        snapshot: carPlayNavigationSnapshot(
          sourceID: "dart-old",
          sequence: 99,
          generatedAtMillis: 1_999
        )
      )
    )
    XCTAssertEqual(store.latest?.sourceID, "dart-new")
  }

  func testCarPlayNavigationLifecycleIsIdempotent() throws {
    var coordinator = CarPlayNavigationCoordinator()
    let navigating = try XCTUnwrap(
      CarPlayNavigationProjectionV2(
        snapshot: carPlayNavigationSnapshot(sourceID: "dart-1", sequence: 1)
      )
    )

    XCTAssertEqual(
      coordinator.apply(navigating),
      .start(routeID: "france-route", paused: false)
    )
    XCTAssertEqual(coordinator.apply(navigating), .update)

    let paused = try XCTUnwrap(
      CarPlayNavigationProjectionV2(
        snapshot: carPlayNavigationSnapshot(
          sourceID: "dart-1",
          sequence: 2,
          navigationPhase: "paused"
        )
      )
    )
    XCTAssertEqual(coordinator.apply(paused), .pause)
    XCTAssertEqual(coordinator.apply(paused), .none)
    XCTAssertEqual(coordinator.apply(navigating), .resume)
  }

  func testCarPlayNavigationLifecycleReroutesArrivesAndCancelsOnce() throws {
    var coordinator = CarPlayNavigationCoordinator()
    let first = try XCTUnwrap(
      CarPlayNavigationProjectionV2(
        snapshot: carPlayNavigationSnapshot(sourceID: "dart-1", sequence: 1)
      )
    )
    _ = coordinator.apply(first)
    let reroute = try XCTUnwrap(
      CarPlayNavigationProjectionV2(
        snapshot: carPlayNavigationSnapshot(
          sourceID: "dart-1",
          sequence: 2,
          routeID: "rerouted-france-route"
        )
      )
    )
    XCTAssertEqual(
      coordinator.apply(reroute),
      .reroute(from: "france-route", to: "rerouted-france-route")
    )
    coordinator.completeReroute(routeID: "rerouted-france-route")

    let ended = try XCTUnwrap(
      CarPlayNavigationProjectionV2(
        snapshot: carPlayNavigationSnapshot(
          sourceID: "dart-1",
          sequence: 3,
          navigationPhase: "ended",
          routeID: "rerouted-france-route"
        )
      )
    )
    XCTAssertEqual(coordinator.apply(ended), .finish)
    XCTAssertEqual(coordinator.apply(ended), .none)
    XCTAssertEqual(coordinator.cancel(), .cancel)
    XCTAssertEqual(coordinator.cancel(), .none)
  }

  func testCarPlayVehicleCancellationSuppressesSameRouteReplay() throws {
    var coordinator = CarPlayNavigationCoordinator()
    let navigating = try XCTUnwrap(
      CarPlayNavigationProjectionV2(
        snapshot: carPlayNavigationSnapshot(sourceID: "dart-1", sequence: 1)
      )
    )
    _ = coordinator.apply(navigating)

    XCTAssertEqual(coordinator.cancel(), .cancel)
    XCTAssertEqual(coordinator.apply(navigating), .none)
    XCTAssertEqual(coordinator.phase, .cancelled("france-route"))
  }

  func testCarPlayRoutePreviewRejectsNoRoute() {
    XCTAssertNil(
      CarPlayRoutePreviewPayload(
        response: carPlayRoutePreviewResponse(choiceCount: 0)
      )
    )
  }

  func testCarPlayRoutePreviewAcceptsOneRouteAndCommitsItOnce() throws {
    let preview = try XCTUnwrap(
      CarPlayRoutePreviewPayload(
        response: carPlayRoutePreviewResponse(choiceCount: 1)
      )
    )
    var coordinator = CarPlayRoutePreviewCoordinator()
    let request = coordinator.beginRequest()

    XCTAssertTrue(coordinator.accept(preview, generation: request.generation))
    XCTAssertEqual(coordinator.selectedChoiceID, "route-choice-1")
    XCTAssertEqual(
      coordinator.beginCommit(
        previewID: "preview-1",
        choiceID: "route-choice-1"
      )?.choice.routeID,
      "route-1"
    )
    XCTAssertNil(
      coordinator.beginCommit(
        previewID: "preview-1",
        choiceID: "route-choice-1"
      ),
      "a repeated CarPlay start callback must not reach Dart twice"
    )
    coordinator.completeCommit(succeeded: true)
    XCTAssertEqual(coordinator.phase, .committed)
    XCTAssertNil(
      coordinator.preview,
      "committed preview state must not intercept End Directions"
    )
  }

  func testCarPlayRoutePreviewAcceptsAndSelectsThreeRoutes() throws {
    let preview = try XCTUnwrap(
      CarPlayRoutePreviewPayload(
        response: carPlayRoutePreviewResponse(choiceCount: 3)
      )
    )
    var coordinator = CarPlayRoutePreviewCoordinator()
    let request = coordinator.beginRequest()

    XCTAssertEqual(preview.choices.count, 3)
    XCTAssertTrue(coordinator.accept(preview, generation: request.generation))
    XCTAssertEqual(
      coordinator.select(choiceID: "route-choice-3")?.distanceMeters,
      30_000
    )
    XCTAssertEqual(coordinator.selectedChoiceID, "route-choice-3")
  }

  func testCarPlayRoutePreviewRejectsStalePlanningResult() throws {
    let preview = try XCTUnwrap(
      CarPlayRoutePreviewPayload(
        response: carPlayRoutePreviewResponse(choiceCount: 1)
      )
    )
    var coordinator = CarPlayRoutePreviewCoordinator()
    let staleRequest = coordinator.beginRequest()
    let currentRequest = coordinator.beginRequest()

    XCTAssertFalse(
      coordinator.accept(preview, generation: staleRequest.generation)
    )
    XCTAssertTrue(
      coordinator.accept(preview, generation: currentRequest.generation)
    )
  }

  func testCarPlayRoutePreviewCancellationDoesNotLeaveASelection() throws {
    let preview = try XCTUnwrap(
      CarPlayRoutePreviewPayload(
        response: carPlayRoutePreviewResponse(choiceCount: 1)
      )
    )
    var coordinator = CarPlayRoutePreviewCoordinator()
    let request = coordinator.beginRequest()
    XCTAssertTrue(coordinator.accept(preview, generation: request.generation))

    XCTAssertEqual(coordinator.cancel(), "preview-1")
    XCTAssertEqual(coordinator.phase, .idle)
    XCTAssertNil(coordinator.preview)
    XCTAssertNil(
      coordinator.beginCommit(
        previewID: "preview-1",
        choiceID: "route-choice-1"
      )
    )
  }

  private func carPlayRoutePreviewResponse(choiceCount: Int) -> [String: Any] {
    [
      "preview": [
        "schemaVersion": 1,
        "id": "preview-1",
        "destinationLabel": "Puy Mary, France",
        "origin": ["latitude": 45.05, "longitude": 2.70],
        "destination": ["latitude": 45.06, "longitude": 2.72],
        "choices": (1 ... max(1, choiceCount)).prefix(choiceCount).map { index in
          [
            "id": "route-choice-\(index)",
            "routeId": "route-\(index)",
            "summaryVariants": ["Route \(index)"],
            "additionalInformationVariants": ["Motorcycle route"],
            "selectionSummaryVariants": ["Use route \(index)"],
            "distanceMeters": Double(index) * 10_000,
            "durationSeconds": Double(index) * 900,
            "routePoints": [
              ["latitude": 45.05, "longitude": 2.70],
              ["latitude": 45.06, "longitude": 2.72],
            ],
          ] as [String: Any]
        },
      ] as [String: Any],
      "error": NSNull(),
    ]
  }

  private func carPlayNavigationSnapshot(
    sourceID: String,
    sequence: Int,
    generatedAtMillis: Int64 = 1_000,
    navigationPhase: String = "navigating",
    routeID: String = "france-route"
  ) -> [String: Any] {
    [
      "carplayNavigation": [
        "schemaVersion": 2,
        "sourceId": sourceID,
        "sequence": sequence,
        "generatedAtMillis": generatedAtMillis,
        "rideLifecycle": ["phase": "activeRide"],
        "navigationLifecycle": ["phase": navigationPhase],
        "trip": [
          "id": routeID,
          "routeChoiceId": "\(routeID):primary",
          "name": "To Puy Mary",
          "trafficSide": "right",
        ],
        "currentManeuver": [
          "id": "roundabout|45.05200,2.71100|right|3",
          "kind": "roundabout",
          "direction": "right",
          "engineType": "roundabout",
          "engineModifier": "right",
          "instructionVariants": [
            "3rd exit, right", "At the roundabout take the 3rd exit, right",
          ],
          "roadNameVariants": ["Route de Salers · D 680", "D 680"],
          "position": ["latitude": 45.052, "longitude": 2.711],
          "exitNumber": 3,
          "trafficSide": "right",
          "distanceMeters": 400.0,
          "secondsRemaining": 20.0,
          "bearingBeforeDegrees": 12.0,
          "bearingAfterDegrees": 112.0,
          "departureBearingDegrees": 112.0,
          "stepCount": 2,
          "lanes": [
            ["indications": ["right"], "valid": true],
          ],
        ],
        "followingManeuver": NSNull(),
        "journey": NSNull(),
        "units": [
          "distance": "kilometres", "speed": "kilometresPerHour",
        ],
        "localeIdentifier": "fr-FR",
      ],
    ]
  }

}
