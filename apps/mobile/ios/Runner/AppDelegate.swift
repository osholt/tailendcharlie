import CarPlay
import Flutter
import NearbyConnections
import UIKit
import UserNotifications

/// Resolves a vehicle action exactly once on the main thread. The timeout keeps
/// a CarPlay confirmation from hanging when Flutter is being restored after a
/// lock, suspension, or process replacement.
final class CarPlayCommandCompletion {
  private var resolved = false
  private let completion: (Bool, String?) -> Void

  init(_ completion: @escaping (Bool, String?) -> Void) {
    self.completion = completion
  }

  func resolve(success: Bool, error: String?) {
    // The timeout can be the last owner. Keep the command alive until delivery.
    DispatchQueue.main.async { [self] in
      guard !resolved else { return }
      resolved = true
      completion(success, error)
    }
  }
}

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var nearbyChannel: FlutterMethodChannel?
  private var nearbyEventChannel: FlutterEventChannel?
  private var nearbyEventSink: FlutterEventSink?
  private var connectionManager: ConnectionManager?
  private var advertiser: Advertiser?
  private var discoverer: Discoverer?
  private var connectedPeers = Set<EndpointID>()
  private var pendingPeers = Set<EndpointID>()
  private var gpxImportChannel: FlutterMethodChannel?
  private var pendingGpxImport: (data: Data, fileName: String)?
  private var plannerLinkChannel: FlutterMethodChannel?
  private var pendingPlannerLink: String?
  private var pendingRideInvitationLink: String?
  private var carPlayChannel: FlutterMethodChannel?
  private var latestCarPlaySnapshot: [String: Any]?
  private var latestCarPlayViewport: [String: Any]?
  private var latestCarPlayMapStyle: [String: Any]?
  private var pushChannel: FlutterMethodChannel?
  private var sharingReminderChannel: FlutterMethodChannel?
  private var apnsToken: String?
  private var pendingPushTokenResult: FlutterResult?
  private var pendingOpenedPush: [String: String]?
  private var pushTokenTimeout: DispatchWorkItem?
  private var backgroundLocationPermissionBridge: BackgroundLocationPermissionBridge?
  weak var carPlaySceneDelegate: CarPlaySceneDelegate?
  weak var carPlayDashboardSceneDelegate: CarPlayDashboardSceneDelegate?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    let launched = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    UNUserNotificationCenter.current().delegate = self
    return launched
  }

  override func applicationProtectedDataDidBecomeAvailable(_ application: UIApplication) {
    // This UIApplicationDelegate callback is optional. FlutterAppDelegate does
    // not implement it; calling super sends an unrecognised Objective-C selector
    // and aborts the process, even without a Flutter engine or CarPlay (#732).
    // Keep the native cached trip visible while protected data is unavailable,
    // then ask the restored Dart owner for one authoritative refresh. This does
    // not create or start a ride and is safe to repeat after every unlock.
    carPlayChannel?.invokeMethod("requestState", arguments: nil)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    backgroundLocationPermissionBridge = BackgroundLocationPermissionBridge(
      messenger: engineBridge.applicationRegistrar.messenger()
    )
    let channel = FlutterMethodChannel(
      name: "me.osholt.ride_relay/nearby",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "getCapabilities":
        result([
          "platform": "ios",
          "nativeBridgeReady": true,
          "nearbyApiLinked": true,
          "status": "hardwareValidationRequired",
        ])
      case "requestPermissions":
        // iOS presents Bluetooth/local-network consent when discovery starts.
        result(true)
      case "start":
        guard
          let arguments = call.arguments as? [String: Any],
          let serviceID = arguments["serviceId"] as? String,
          let endpointName = arguments["endpointName"] as? String
        else {
          result(FlutterError(code: "invalid_arguments", message: "Missing nearby configuration", details: nil))
          return
        }
        self.startNearby(serviceID: serviceID, endpointName: String(endpointName.prefix(32)), result: result)
      case "send":
        guard
          let arguments = call.arguments as? [String: Any],
          let typedData = arguments["bytes"] as? FlutterStandardTypedData,
          let peerIDs = arguments["peerIds"] as? [String],
          !peerIDs.isEmpty,
          let manager = self.connectionManager
        else {
          result(FlutterError(code: "invalid_arguments", message: "Bytes and peer IDs are required", details: nil))
          return
        }
        _ = manager.send(typedData.data, to: peerIDs) { error in
          if let error {
            result(FlutterError(code: "send_failed", message: error.localizedDescription, details: nil))
          } else {
            result(nil)
          }
        }
      case "stop":
        self.stopNearby()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    nearbyChannel = channel

    let eventChannel = FlutterEventChannel(
      name: "me.osholt.ride_relay/nearby_events",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    eventChannel.setStreamHandler(self)
    nearbyEventChannel = eventChannel

    let gpxChannel = FlutterMethodChannel(
      name: "me.osholt.ride_relay/gpx_import",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    gpxChannel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "consumePendingGpxImport" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let pending = self?.pendingGpxImport else {
        result(nil)
        return
      }
      self?.pendingGpxImport = nil
      result([
        "bytes": FlutterStandardTypedData(bytes: pending.data),
        "fileName": pending.fileName,
      ])
    }
    gpxImportChannel = gpxChannel

    let plannerChannel = FlutterMethodChannel(
      name: "me.osholt.ride_relay/planner_link",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    plannerChannel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "consumePendingPlannerLink":
        let pending = self?.pendingPlannerLink
        self?.pendingPlannerLink = nil
        result(pending)
      case "consumePendingRideInvitationLink":
        let pending = self?.pendingRideInvitationLink
        self?.pendingRideInvitationLink = nil
        result(pending)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    plannerLinkChannel = plannerChannel

    let pushChannel = FlutterMethodChannel(
      name: "me.osholt.ride_relay/push",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    pushChannel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "configureAndRequest":
        self?.requestPushPermission(result: result)
      case "currentStatus":
        self?.currentPushStatus(result: result)
      case "consumeInitialNotification":
        let pending = self?.pendingOpenedPush
        self?.pendingOpenedPush = nil
        result(pending)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.pushChannel = pushChannel

    // The "are you still riding?" reminder (#859). Posts and removes one local
    // notification and decides nothing: whether to ask is all in Dart. It needs
    // the notification permission the push flow asks for at the start of a group
    // ride, and without it simply reports false, because the question is still in
    // the app. `willPresent` above keeps it out of the way while the app is open.
    let sharingReminderChannel = FlutterMethodChannel(
      name: "me.osholt.ride_relay/sharing_reminder",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    sharingReminderChannel.setMethodCallHandler { call, result in
      let identifier = "location-sharing-reminder"
      switch call.method {
      case "show":
        guard
          let arguments = call.arguments as? [String: Any],
          let title = arguments["title"] as? String,
          let body = arguments["body"] as? String,
          !title.isEmpty,
          !body.isEmpty
        else {
          result(FlutterError(code: "invalid_arguments", message: "A title and a body are required", details: nil))
          return
        }
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
          switch settings.authorizationStatus {
          case .authorized, .provisional, .ephemeral:
            break
          default:
            DispatchQueue.main.async { result(false) }
            return
          }
          let content = UNMutableNotificationContent()
          content.title = title
          content.body = body
          content.sound = .default
          content.threadIdentifier = "location-sharing"
          // The same identifier replaces the earlier notification, so a question
          // that becomes "sharing stopped" is one entry, not two.
          let request = UNNotificationRequest(identifier: identifier, content: content, trigger: nil)
          center.add(request) { error in
            DispatchQueue.main.async { result(error == nil) }
          }
        }
      case "clear":
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        center.removeDeliveredNotifications(withIdentifiers: [identifier])
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.sharingReminderChannel = sharingReminderChannel

    let carPlayChannel = FlutterMethodChannel(
      name: "me.osholt.ride_relay/carplay",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    carPlayChannel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "updateSnapshot":
        guard let value = call.arguments as? [String: Any] else {
          result(FlutterError(code: "invalid_arguments", message: "Snapshot must be a map", details: nil))
          return
        }
        self?.latestCarPlaySnapshot = value
        if value["surfaceMode"] as? String != "activeRide" {
          self?.latestCarPlayViewport = nil
        }
        self?.carPlaySceneDelegate?.apply(snapshot: value)
        self?.carPlayDashboardSceneDelegate?.apply(snapshot: value)
        result(nil)
      case "updateViewport":
        guard let value = call.arguments as? [String: Any] else {
          result(FlutterError(code: "invalid_arguments", message: "Viewport must be a map", details: nil))
          return
        }
        self?.latestCarPlayViewport = value
        self?.carPlaySceneDelegate?.apply(viewport: value)
        self?.carPlayDashboardSceneDelegate?.apply(viewport: value)
        result(nil)
      case "updateMapStyle":
        guard let value = call.arguments as? [String: Any] else {
          result(FlutterError(code: "invalid_arguments", message: "Map style must be a map", details: nil))
          return
        }
        self?.latestCarPlayMapStyle = value
        self?.carPlaySceneDelegate?.apply(mapStyle: value)
        self?.carPlayDashboardSceneDelegate?.apply(mapStyle: value)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.carPlayChannel = carPlayChannel
  }

  private func requestPushPermission(result: @escaping FlutterResult) {
    UNUserNotificationCenter.current().requestAuthorization(
      options: [.alert, .badge, .sound]
    ) { [weak self] _, _ in
      DispatchQueue.main.async {
        self?.currentPushStatus(result: result)
      }
    }
  }

  private func currentPushStatus(result: @escaping FlutterResult) {
    UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
      DispatchQueue.main.async {
        guard let self else {
          result([
            "permission": "unavailable",
            "platform": "ios",
            "provider": "apns",
          ])
          return
        }
        let permission = self.pushPermission(settings.authorizationStatus)
        guard permission == "granted" else {
          result(self.pushStatus(permission: permission))
          return
        }
        if self.apnsToken != nil {
          result(self.pushStatus(permission: permission))
          UIApplication.shared.registerForRemoteNotifications()
          return
        }
        guard self.pendingPushTokenResult == nil else {
          result(
            FlutterError(
              code: "push_registration_pending",
              message: "Push registration is already in progress",
              details: nil
            )
          )
          return
        }
        self.pendingPushTokenResult = result
        UIApplication.shared.registerForRemoteNotifications()
        let timeout = DispatchWorkItem { [weak self] in
          guard let self, let pending = self.pendingPushTokenResult else { return }
          self.pendingPushTokenResult = nil
          pending(self.pushStatus(permission: "granted"))
        }
        self.pushTokenTimeout?.cancel()
        self.pushTokenTimeout = timeout
        DispatchQueue.main.asyncAfter(deadline: .now() + 5, execute: timeout)
      }
    }
  }

  private func pushPermission(_ status: UNAuthorizationStatus) -> String {
    switch status {
    case .authorized, .provisional, .ephemeral:
      return "granted"
    case .denied:
      return "denied"
    case .notDetermined:
      return "unknown"
    @unknown default:
      return "unavailable"
    }
  }

  private func pushStatus(permission: String) -> [String: String] {
    var status = [
      "permission": permission,
      "platform": "ios",
      "provider": "apns",
    ]
    if let apnsToken {
      status["token"] = apnsToken
    }
    return status
  }

  override func application(
    _ application: UIApplication,
    didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
  ) {
    super.application(
      application,
      didRegisterForRemoteNotificationsWithDeviceToken: deviceToken
    )
    let token = deviceToken.map { String(format: "%02x", $0) }.joined()
    let changed = apnsToken != nil && apnsToken != token
    apnsToken = token
    pushTokenTimeout?.cancel()
    pushTokenTimeout = nil
    if let pending = pendingPushTokenResult {
      pendingPushTokenResult = nil
      pending(pushStatus(permission: "granted"))
    } else if changed {
      pushChannel?.invokeMethod(
        "tokenRotated",
        arguments: pushStatus(permission: "granted")
      )
    }
  }

  override func application(
    _ application: UIApplication,
    didFailToRegisterForRemoteNotificationsWithError error: Error
  ) {
    super.application(
      application,
      didFailToRegisterForRemoteNotificationsWithError: error
    )
    pushTokenTimeout?.cancel()
    pushTokenTimeout = nil
    if let pending = pendingPushTokenResult {
      pendingPushTokenResult = nil
      pending(pushStatus(permission: "granted"))
    }
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    // The durable in-app alert is already visible while the app is active.
    completionHandler([])
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    handlePushNotification(userInfo: response.notification.request.content.userInfo)
    completionHandler()
  }

  func handlePushNotification(userInfo: [AnyHashable: Any]) {
    guard
      let rideID = userInfo["rideId"] as? String,
      let eventID = userInfo["eventId"] as? String,
      let category = userInfo["category"] as? String,
      !rideID.isEmpty,
      !eventID.isEmpty
    else { return }
    let value = [
      "rideId": rideID,
      "eventId": eventID,
      "category": category,
    ]
    pendingOpenedPush = value
    pushChannel?.invokeMethod("notificationOpened", arguments: value)
  }

  private func invokeCarPlayCommand(
    _ method: String,
    arguments: Any? = nil,
    timeout: TimeInterval = 8,
    timeoutMessage: String? = nil,
    unavailableMessage: String,
    completion: @escaping (Bool, String?) -> Void
  ) {
    guard let carPlayChannel else {
      completion(false, unavailableMessage)
      return
    }
    let command = CarPlayCommandCompletion(completion)
    DispatchQueue.main.asyncAfter(deadline: .now() + timeout) {
      command.resolve(success: false, error: timeoutMessage ?? unavailableMessage)
    }
    carPlayChannel.invokeMethod(method, arguments: arguments) { value in
      guard let response = value as? [String: Any] else {
        command.resolve(success: false, error: unavailableMessage)
        return
      }
      command.resolve(
        success: (response["ok"] as? NSNumber)?.boolValue ?? false,
        error: response["error"] as? String
      )
    }
  }

  func performCarPlayCockpitCommand(
    _ command: CarPlayCockpitCommand,
    completion: @escaping (Bool, String?) -> Void
  ) {
    // Rejoining can require an online route calculation.
    invokeCarPlayCommand(
      command.rawValue,
      timeout: command == .rejoinRoute ? 20 : 8,
      timeoutMessage: "That took too long. Try again.",
      unavailableMessage: "Open Tail End Charlie on your phone when safely parked.",
      completion: completion
    )
  }

  /// Called by CarPlaySceneDelegate once the CarPlay navigation scene is
  /// ready. Applies whatever snapshot Dart already published - the CarPlay
  /// scene can connect well after the ride screen's first publish.
  func carPlayDidConnect(_ sceneDelegate: CarPlaySceneDelegate) {
    carPlaySceneDelegate = sceneDelegate
    if let mapStyle = latestCarPlayMapStyle {
      sceneDelegate.apply(mapStyle: mapStyle)
    }
    if let snapshot = latestCarPlaySnapshot {
      sceneDelegate.apply(snapshot: snapshot)
    }
    if let viewport = latestCarPlayViewport {
      sceneDelegate.apply(viewport: viewport)
    }
    // A projected scene can open after a quiet/restored ride. Ask Dart for a
    // current self-contained snapshot instead of relying on whichever native
    // cache entry happened to be published first during app restoration.
    carPlayChannel?.invokeMethod("requestState", arguments: nil)
  }

  func carPlayDidDisconnect(_ sceneDelegate: CarPlaySceneDelegate) {
    if carPlaySceneDelegate === sceneDelegate {
      carPlaySceneDelegate = nil
    }
  }

  func carPlayDashboardDidConnect(_ sceneDelegate: CarPlayDashboardSceneDelegate) {
    carPlayDashboardSceneDelegate = sceneDelegate
    if let mapStyle = latestCarPlayMapStyle {
      sceneDelegate.apply(mapStyle: mapStyle)
    }
    if let snapshot = latestCarPlaySnapshot {
      sceneDelegate.apply(snapshot: snapshot)
    }
    if let viewport = latestCarPlayViewport {
      sceneDelegate.apply(viewport: viewport)
    }
    carPlayChannel?.invokeMethod("requestState", arguments: nil)
  }

  func carPlayDashboardDidDisconnect(_ sceneDelegate: CarPlayDashboardSceneDelegate) {
    if carPlayDashboardSceneDelegate === sceneDelegate {
      carPlayDashboardSceneDelegate = nil
    }
  }

  func triggerCarPlayEmergency(
    completion: @escaping (Bool, String?) -> Void = { _, _ in }
  ) {
    invokeCarPlayCommand(
      "triggerEmergency",
      unavailableMessage: "SOS is temporarily unavailable.",
      completion: completion
    )
  }

  /// The head unit owns the confirmation sheet; Dart owns the actual departure
  /// so journal, relay and restored-state handling remain identical to phone.
  func leaveRideFromCarPlay(
    completion: @escaping (Bool, String?) -> Void = { _, _ in }
  ) {
    invokeCarPlayCommand(
      "leaveRide",
      unavailableMessage: "The ride could not be left. Try again.",
      completion: completion
    )
  }

  /// Requests the final lifecycle transition for a ride already configured on
  /// the phone. Dart revalidates leadership, location readiness and lifecycle
  /// state because the native snapshot may have become stale before the tap.
  func startPreparedRideFromCarPlay(
    completion: @escaping (Bool, String?) -> Void = { _, _ in }
  ) {
    invokeCarPlayCommand(
      "startPreparedRide",
      unavailableMessage: "The ride could not be started. Try again.",
      completion: completion
    )
  }

  func searchCarPlayDestinations(
    query: String,
    completion: @escaping ([String: Any]) -> Void
  ) {
    guard let carPlayChannel else {
      completion([
        "results": [],
        "error": "Destination search is temporarily unavailable.",
      ])
      return
    }
    carPlayChannel.invokeMethod(
      "searchDestinations",
      arguments: ["query": query]
    ) { value in
      guard let response = value as? [String: Any] else {
        completion([
          "results": [],
          "error": "Destination search is temporarily unavailable.",
        ])
        return
      }
      completion(response)
    }
  }

  func planCarPlayDestination(
    label: String,
    latitude: Double,
    longitude: Double,
    groupRide: Bool?,
    completion: @escaping (Bool, String?) -> Void
  ) {
    var arguments: [String: Any] = [
      "label": label,
      "latitude": latitude,
      "longitude": longitude,
    ]
    if let groupRide { arguments["groupRide"] = groupRide }
    guard let carPlayChannel else {
      completion(false, "Route planning is temporarily unavailable.")
      return
    }
    carPlayChannel.invokeMethod("planDestination", arguments: arguments) { value in
      guard let response = value as? [String: Any] else {
        completion(false, "Route planning is temporarily unavailable.")
        return
      }
      completion(
        (response["ok"] as? NSNumber)?.boolValue ?? false,
        response["error"] as? String
      )
    }
  }

  /// Calculates route choices without creating or mutating a ride. CarPlay
  /// owns the native preview and asks Dart to commit only after the rider taps
  /// the system Go button.
  func previewCarPlayDestination(
    label: String,
    latitude: Double,
    longitude: Double,
    completion: @escaping ([String: Any]) -> Void
  ) {
    guard let carPlayChannel else {
      completion([
        "preview": NSNull(),
        "error": "Route previews are unavailable. Try again later.",
      ])
      return
    }
    carPlayChannel.invokeMethod(
      "previewDestination",
      arguments: [
        "label": label,
        "latitude": latitude,
        "longitude": longitude,
      ]
    ) { value in
      guard let response = value as? [String: Any] else {
        completion([
          "preview": NSNull(),
          "error": "Route previews are unavailable. Try again later.",
        ])
        return
      }
      completion(response)
    }
  }

  func commitCarPlayDestinationPreview(
    previewID: String,
    routeChoiceID: String,
    completion: @escaping (Bool, String?) -> Void
  ) {
    guard let carPlayChannel else {
      completion(false, "Route confirmation is unavailable. Try again later.")
      return
    }
    carPlayChannel.invokeMethod(
      "commitDestinationPreview",
      arguments: [
        "previewId": previewID,
        "routeChoiceId": routeChoiceID,
      ]
    ) { value in
      guard let response = value as? [String: Any] else {
        completion(false, "Route confirmation is unavailable. Try again later.")
        return
      }
      completion(
        (response["ok"] as? NSNumber)?.boolValue ?? false,
        response["error"] as? String
      )
    }
  }

  func cancelCarPlayDestinationPreview(previewID: String) {
    carPlayChannel?.invokeMethod(
      "cancelDestinationPreview",
      arguments: ["previewId": previewID]
    )
  }

  /// Ends projected turn-by-turn guidance only. Dart deliberately keeps the
  /// ride session, location recording, and group membership alive.
  func cancelCarPlayNavigation() {
    invokeCarPlayCommand(
      "cancelNavigation",
      unavailableMessage: "Directions could not be ended. Try again."
    ) { success, error in
      if !success {
        NSLog("CarPlay navigation cancellation failed: %@", error ?? "unknown error")
      }
    }
  }

  func startFreeRoamFromCarPlay(
    completion: @escaping (Bool, String?) -> Void
  ) {
    invokeCarPlayCommand(
      "startFreeRoam",
      unavailableMessage: "Free roam is temporarily unavailable."
    ) { success, error in
      completion(success, error)
    }
  }

  /// Reports one of the same first-hand hazards available on the phone map.
  /// Dart validates the value against its rider-reportable allow-list before
  /// adding the rider's location and publishing it to the group.
  func reportCarPlayHazard(
    type: String,
    completion: @escaping (Bool, String?) -> Void = { _, _ in }
  ) {
    invokeCarPlayCommand(
      "reportHazard",
      arguments: ["type": type],
      unavailableMessage: "That report could not be sent. Try again.",
      completion: completion
    )
  }

  /// Relays the rider's answer to a leader's Tail End Charlie request (#128).
  /// Dart owns whether the answer is admissible - the reducer accepts one only
  /// from the rider the request named, and rejects an expired or superseded
  /// request - so this passes the id through untouched rather than deciding.
  func answerCarPlayTecRoleRequest(
    requestID: String,
    accepted: Bool,
    completion: @escaping (Bool, String?) -> Void = { _, _ in }
  ) {
    invokeCarPlayCommand(
      "answerTecRoleRequest",
      arguments: ["requestId": requestID, "accepted": accepted],
      unavailableMessage: "That request could not be answered. Try again.",
      completion: completion
    )
  }

  /// Called from SceneDelegate when the OS hands this app a file URL (Open
  /// in..., a share sheet, or a cold launch from one of those). Dart pulls
  /// this on its own schedule via consumePendingGpxImport rather than being
  /// pushed to live, since a cold-start URL arrives before Dart's engine -
  /// and therefore any method call handler - is guaranteed to exist yet.
  func handleIncomingGpx(url: URL) {
    let isSecurityScoped = url.startAccessingSecurityScopedResource()
    defer {
      if isSecurityScoped { url.stopAccessingSecurityScopedResource() }
    }
    guard let data = try? Data(contentsOf: url) else { return }
    pendingGpxImport = (data: data, fileName: url.lastPathComponent)
  }

  func handleIncomingAppLink(url: URL) {
    guard
      url.scheme == "https",
      url.host?.lowercased() == "tailendcharlie.app",
      url.absoluteString.count <= 2048
    else { return }
    switch url.path {
    case "/planner.html": pendingPlannerLink = url.absoluteString
    case "/join.html": pendingRideInvitationLink = url.absoluteString
    default: return
    }
  }

  private func startNearby(serviceID: String, endpointName: String, result: @escaping FlutterResult) {
    stopNearby()
    emitStatus("starting")
    let manager = ConnectionManager(serviceID: serviceID, strategy: .cluster)
    manager.delegate = self
    manager.enableBLEV2()
    let advertiser = Advertiser(connectionManager: manager)
    advertiser.delegate = self
    let discoverer = Discoverer(connectionManager: manager)
    discoverer.delegate = self
    connectionManager = manager
    self.advertiser = advertiser
    self.discoverer = discoverer

    let group = DispatchGroup()
    var startError: Error?
    group.enter()
    advertiser.startAdvertising(using: Data(endpointName.utf8)) { error in
      startError = startError ?? error
      group.leave()
    }
    group.enter()
    discoverer.startDiscovery { error in
      startError = startError ?? error
      group.leave()
    }
    group.notify(queue: .main) { [weak self] in
      if let startError {
        self?.stopNearby()
        self?.emitStatus("failed", message: startError.localizedDescription)
        result(FlutterError(code: "start_failed", message: startError.localizedDescription, details: nil))
      } else {
        self?.emitStatus("searching")
        result(nil)
      }
    }
  }

  private func stopNearby() {
    advertiser?.stopAdvertising()
    discoverer?.stopDiscovery()
    for peerID in connectedPeers {
      connectionManager?.disconnect(from: peerID)
    }
    advertiser = nil
    discoverer = nil
    connectionManager = nil
    connectedPeers.removeAll()
    pendingPeers.removeAll()
    emitStatus("stopped")
  }

  private func emitStatus(_ state: String, message: String? = nil) {
    nearbyEventSink?([
      "kind": "status",
      "state": state,
      "peerIds": Array(connectedPeers),
      "message": message as Any,
    ])
  }
}

extension AppDelegate: FlutterStreamHandler {
  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    nearbyEventSink = events
    emitStatus(connectedPeers.isEmpty ? "stopped" : "connected")
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    nearbyEventSink = nil
    return nil
  }
}

extension AppDelegate: DiscovererDelegate {
  func discoverer(_ discoverer: Discoverer, didFind endpointID: EndpointID, with context: Data) {
    guard !connectedPeers.contains(endpointID), pendingPeers.insert(endpointID).inserted else { return }
    discoverer.requestConnection(to: endpointID, using: Data("Tail End Charlie".utf8)) { [weak self] error in
      if let error {
        self?.pendingPeers.remove(endpointID)
        self?.emitStatus("searching", message: "Connection request failed: \(error.localizedDescription)")
      }
    }
  }

  func discoverer(_ discoverer: Discoverer, didLose endpointID: EndpointID) {
    pendingPeers.remove(endpointID)
  }
}

extension AppDelegate: AdvertiserDelegate {
  func advertiser(
    _ advertiser: Advertiser,
    didReceiveConnectionRequestFrom endpointID: EndpointID,
    with context: Data,
    connectionRequestHandler: @escaping (Bool) -> Void
  ) {
    pendingPeers.insert(endpointID)
    connectionRequestHandler(true)
  }
}

extension AppDelegate: ConnectionManagerDelegate {
  func connectionManager(
    _ connectionManager: ConnectionManager,
    didReceive verificationCode: String,
    from endpointID: EndpointID,
    verificationHandler: @escaping (Bool) -> Void
  ) {
    // Development alpha: app-layer ride-secret HMAC authenticates every frame.
    // Hardware validation must revisit user-visible Nearby token verification.
    verificationHandler(true)
  }

  func connectionManager(
    _ connectionManager: ConnectionManager,
    didReceive data: Data,
    withID payloadID: PayloadID,
    from endpointID: EndpointID
  ) {
    nearbyEventSink?([
      "kind": "packet",
      "peerId": endpointID,
      "bytes": FlutterStandardTypedData(bytes: data),
    ])
  }

  func connectionManager(
    _ connectionManager: ConnectionManager,
    didReceive stream: InputStream,
    withID payloadID: PayloadID,
    from endpointID: EndpointID,
    cancellationToken token: CancellationToken
  ) {}

  func connectionManager(
    _ connectionManager: ConnectionManager,
    didStartReceivingResourceWithID payloadID: PayloadID,
    from endpointID: EndpointID,
    at localURL: URL,
    withName name: String,
    cancellationToken token: CancellationToken
  ) {}

  func connectionManager(
    _ connectionManager: ConnectionManager,
    didReceiveTransferUpdate update: TransferUpdate,
    from endpointID: EndpointID,
    forPayload payloadID: PayloadID
  ) {}

  func connectionManager(
    _ connectionManager: ConnectionManager,
    didChangeTo state: ConnectionState,
    for endpointID: EndpointID
  ) {
    switch state {
    case .connected:
      pendingPeers.remove(endpointID)
      connectedPeers.insert(endpointID)
      emitStatus("connected")
    case .disconnected:
      pendingPeers.remove(endpointID)
      connectedPeers.remove(endpointID)
      emitStatus(connectedPeers.isEmpty ? "searching" : "connected")
    case .rejected:
      pendingPeers.remove(endpointID)
      emitStatus("searching", message: "Nearby connection rejected")
    case .connecting:
      break
    }
  }
}
