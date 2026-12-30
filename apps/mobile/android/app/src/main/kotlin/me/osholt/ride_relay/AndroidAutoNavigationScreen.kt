package me.osholt.ride_relay

import android.graphics.Rect
import androidx.car.app.CarContext
import androidx.car.app.CarToast
import androidx.car.app.Screen
import androidx.car.app.SurfaceCallback
import androidx.car.app.SurfaceContainer
import androidx.car.app.model.Action
import androidx.car.app.model.ActionStrip
import androidx.car.app.model.Distance
import androidx.car.app.model.Template
import androidx.car.app.navigation.model.Maneuver
import androidx.car.app.navigation.model.NavigationTemplate
import androidx.car.app.navigation.model.RoutingInfo
import androidx.car.app.navigation.model.Step
import androidx.car.app.navigation.model.TravelEstimate
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.plugin.common.MethodChannel
import java.time.Instant
import java.time.ZoneId
import java.time.ZonedDateTime
import kotlin.math.roundToLong

/**
 * The head unit's ride screen: a map, a turn card, and an arrival estimate.
 *
 * Replaces the `ListTemplate` of text rows that stood here since #94. That list
 * was also a category error — the manifest declares this app under
 * `androidx.car.app.category.NAVIGATION` and requests `NAVIGATION_TEMPLATES`,
 * and then never drew a navigation template, which is a car-app-quality failure
 * as well as a disappointing screen (#602).
 *
 * The layout is `NavigationTemplate`'s, not ours: the host places the map
 * surface, the routing card and the estimate strip to suit the car it is running
 * on. All this decides is what goes in them.
 */
internal class AndroidAutoNavigationScreen(
    carContext: CarContext,
    private val renderer: ProjectedMapRenderer = ProjectedMapRenderer(),
    private val basemapProvider: ProjectedBasemapProvider =
        MapLibreProjectedBasemapProvider(carContext.applicationContext),
    private val now: () -> Long = System::currentTimeMillis,
) : Screen(carContext) {

    private var surface: SurfaceContainer? = null
    private var visibleArea: ProjectedMapBounds? = null
    private var stableArea: ProjectedMapBounds? = null
    private var hostDarkMode = carContext.isDarkMode

    private val snapshotListener = AndroidAutoSnapshotStore.Listener {
        // Both, and for different reasons: the card is host-drawn and only
        // changes when the template is rebuilt, while the map is ours and only
        // changes when we draw it.
        invalidate()
        drawMap()
    }

    private val surfaceCallback = object : SurfaceCallback {
        override fun onSurfaceAvailable(surfaceContainer: SurfaceContainer) {
            surface = surfaceContainer
            visibleArea = null
            stableArea = null
            drawMap()
        }

        override fun onSurfaceDestroyed(surfaceContainer: SurfaceContainer) {
            surface = null
            visibleArea = null
            stableArea = null
            basemapProvider.cancel()
        }

        override fun onVisibleAreaChanged(visibleArea: Rect) {
            this@AndroidAutoNavigationScreen.visibleArea = visibleArea.toProjectedBounds()
            drawMap()
        }

        override fun onStableAreaChanged(stableArea: Rect) {
            this@AndroidAutoNavigationScreen.stableArea = stableArea.toProjectedBounds()
            drawMap()
        }
    }

    init {
        lifecycle.addObserver(
            object : DefaultLifecycleObserver {
                override fun onCreate(owner: LifecycleOwner) {
                    carContext.getCarService(androidx.car.app.AppManager::class.java)
                        .setSurfaceCallback(surfaceCallback)
                }

                override fun onStart(owner: LifecycleOwner) {
                    AndroidAutoSnapshotStore.addListener(snapshotListener)
                    drawMap()
                }

                override fun onStop(owner: LifecycleOwner) {
                    AndroidAutoSnapshotStore.removeListener(snapshotListener)
                }

                override fun onDestroy(owner: LifecycleOwner) {
                    basemapProvider.close()
                }
            },
        )
    }

    override fun onGetTemplate(): Template {
        val snapshot = AndroidAutoSnapshotStore.latest
        val builder = NavigationTemplate.Builder()
            .setActionStrip(actionStrip(snapshot))
        val routing = routingInfo(snapshot)
        if (routing != null) {
            builder.setNavigationInfo(routing)
        }
        travelEstimate(snapshot)?.let(builder::setDestinationTravelEstimate)
        return builder.build()
    }

    /** Called by the Session whenever Android Auto changes its host configuration. */
    fun applyHostDarkMode(darkMode: Boolean) {
        if (hostDarkMode == darkMode) return
        hostDarkMode = darkMode
        invalidate()
        drawMap()
    }

    /**
     * The turn card.
     *
     * Absent rather than empty when there is no guidance: a routing card that
     * says nothing still occupies the top third of a head unit, and free roam
     * with no route is a first-class mode here as it is on the phone (#124).
     */
    private fun routingInfo(snapshot: ProjectedRideSnapshot?): RoutingInfo? {
        if (snapshot == null) {
            return RoutingInfo.Builder()
                .setLoading(true)
                .build()
        }
        val typed = snapshot.androidAutoNavigation?.currentManeuver
        if (typed != null) {
            return RoutingInfo.Builder()
                .setCurrentStep(
                    AndroidAutoManeuverFactory.step(typed),
                    distance(typed.distanceMeters),
                )
                .apply {
                    snapshot.androidAutoNavigation.followingManeuver?.let {
                        setNextStep(AndroidAutoManeuverFactory.step(it))
                    }
                }
                .build()
        }
        val guidance = snapshot.guidance ?: return null
        val step = Step.Builder()
            .setCue(guidance.title)
            .setManeuver(
                // A V1 phone has text but no classified turn. Unknown is honest;
                // claiming straight here used to contradict the spoken instruction.
                Maneuver.Builder(Maneuver.TYPE_UNKNOWN).build(),
            )
            .apply { guidance.roadName?.let { setRoad(it) } }
            .build()
        val builder = RoutingInfo.Builder().setCurrentStep(step, distance(guidance))
        return builder.build()
    }

    private fun distance(guidance: ProjectedGuidance): Distance =
        distance(guidance.distanceMeters)

    private fun distance(distanceMeters: Double?): Distance {
        val metres = distanceMeters ?: 0.0
        return Distance.create(metres.coerceAtLeast(0.0), Distance.UNIT_METERS)
    }

    /**
     * The arrival strip.
     *
     * Built from the phone's own estimate rather than recomputed here, so the
     * head unit and the phone never disagree about when the ride gets there.
     */
    private fun travelEstimate(snapshot: ProjectedRideSnapshot?): TravelEstimate? {
        val journey = snapshot?.journey ?: return null
        val arrivalMillis = journey.arrivalAtMillis ?: return null
        val remainingMetres = journey.remainingMeters ?: return null
        val arrival = ZonedDateTime.ofInstant(
            Instant.ofEpochMilli(arrivalMillis),
            ZoneId.systemDefault(),
        )
        val builder = TravelEstimate.Builder(
            Distance.create(remainingMetres.coerceAtLeast(0.0), Distance.UNIT_METERS),
            arrival,
        )
        journey.remainingSeconds?.let { seconds ->
            builder.setRemainingTimeSeconds(seconds.roundToLong().coerceAtLeast(0))
        }
        return builder.build()
    }

    /**
     * What the rider can press.
     *
     * Deliberately thin. A head unit is not the place to administer a ride, and
     * the safety case for a motorcycle is worse than for a car: these are things
     * a rider might reasonably do at a standstill and nothing that needs
     * attention while moving.
     */
    private fun actionStrip(snapshot: ProjectedRideSnapshot?): ActionStrip {
        val builder = ActionStrip.Builder()
        val cockpitActions = AndroidAutoCockpitAction.offered(snapshot?.androidAutoNavigation)
        cockpitActions.forEach { builder.addAction(cockpitAction(it)) }
        // Where to? leads otherwise, because going somewhere is what a rider
        // reaches for. It gives way when the strip is full: the host refuses a
        // fifth action, and refuses it by throwing.
        val others = cockpitActions.size + GROUP_ACTIONS +
            (if (snapshot?.rideStart != null || snapshot?.canFreeRoam == true) 1 else 0)
        if (snapshot?.canPlanRoute == true && others < MAX_STRIP_ACTIONS) {
            builder.addAction(
                Action.Builder()
                    .setTitle("Where to?")
                    .setOnClickListener {
                        screenManager.push(AndroidAutoDestinationScreen(carContext))
                    }
                    .build(),
            )
        }
        // Starting the prepared ride, only while the phone says it may be
        // started, and carrying the phone's own refusal when it may not.
        val rideStart = snapshot?.rideStart
        if (rideStart != null) {
            builder.addAction(
                Action.Builder()
                    .setTitle("Start ride")
                    .setOnClickListener {
                        val refusal = rideStart.unavailableReason
                        if (!rideStart.enabled && refusal != null) {
                            CarToast.makeText(carContext, refusal, CarToast.LENGTH_LONG).show()
                        } else {
                            ProjectedRideChannel.startPreparedRide { error ->
                                if (error != null) {
                                    CarToast.makeText(
                                        carContext,
                                        error,
                                        CarToast.LENGTH_LONG,
                                    ).show()
                                }
                            }
                        }
                    }
                    .build(),
            )
        } else if (snapshot?.canFreeRoam == true) {
            // No ride to start, so the way onto the map is free roam. Offered
            // only when the phone says it is available — location has to be
            // granted on the handset first and the phone knows whether it was.
            builder.addAction(
                Action.Builder()
                    .setTitle("Ride")
                    .setOnClickListener {
                        ProjectedRideChannel.startFreeRoam { error ->
                            if (error != null) {
                                CarToast.makeText(
                                    carContext,
                                    error,
                                    CarToast.LENGTH_LONG,
                                ).show()
                            }
                        }
                    }
                    .build(),
            )
        }
        builder.addAction(
            Action.Builder()
                .setTitle(groupSummary(snapshot))
                .setOnClickListener { screenManager.push(AndroidAutoGroupScreen(carContext)) }
                .build(),
        )
        return builder.build()
    }

    private fun cockpitAction(action: AndroidAutoCockpitAction): Action =
        Action.Builder()
            .setTitle(action.title)
            .setOnClickListener {
                // The strip can be a moment behind the phone. A press meant for
                // one stop must not skip the one after it.
                val current = AndroidAutoSnapshotStore.latest?.androidAutoNavigation
                if (action !in AndroidAutoCockpitAction.offered(current)) {
                    toast("The route has changed. Check it and try again.")
                } else {
                    AndroidAutoCockpitChannel.send(action, current) { error ->
                        toast(error ?: action.confirmation)
                    }
                }
            }
            .build()

    private fun toast(message: String) =
        CarToast.makeText(carContext, message, CarToast.LENGTH_LONG).show()

    private fun groupSummary(snapshot: ProjectedRideSnapshot?): String {
        if (snapshot == null) return "Group"
        val attention = snapshot.riders.count(ProjectedRider::needsAttention)
        return if (attention > 0) "Group ($attention)" else "Group"
    }

    private fun drawMap() {
        val container = surface ?: return
        val snapshot = AndroidAutoSnapshotStore.latest?.takeIf { it.isFresh(now()) }
        val viewport = ProjectedMapBounds.resolve(
            container.width.toFloat(),
            container.height.toFloat(),
            visibleArea,
            stableArea,
        )
        val camera = snapshot?.let { renderer.camera(it, viewport) }
        val basemap = basemapProvider.frame(
            snapshot = snapshot,
            camera = camera,
            density = carContext.resources.displayMetrics.density,
            hostDarkMode = hostDarkMode,
            onChanged = ::drawMap,
        )
        val canvas = container.surface?.lockCanvas(null) ?: return
        try {
            renderer.draw(
                canvas = canvas,
                snapshot = snapshot,
                widthPx = container.width.toFloat(),
                heightPx = container.height.toFloat(),
                visibleArea = visibleArea,
                stableArea = stableArea,
                hostDarkMode = hostDarkMode,
                basemapFrame = basemap,
                resolvedCamera = camera,
            )
        } finally {
            container.surface?.unlockCanvasAndPost(canvas)
        }
    }

    private fun Rect.toProjectedBounds() = ProjectedMapBounds(
        left = left.toFloat(),
        top = top.toFloat(),
        right = right.toFloat(),
        bottom = bottom.toFloat(),
    )

    private companion object {
        /** `ActionsConstraints.ACTIONS_CONSTRAINTS_NAVIGATION`. */
        const val MAX_STRIP_ACTIONS = 4
        const val GROUP_ACTIONS = 1
    }
}

/** What the rider can do about the route in one press while it is guiding. */
internal data class AndroidAutoCockpitAction(
    val eventType: String,
    val title: String,
    val confirmation: String,
    /** The stop a skip was offered for, so a stale press can be told apart. */
    val stopName: String? = null,
) {
    companion object {
        /** `AndroidAutoNavigationHostEventType` names, checked by a contract test. */
        const val SKIP_NEXT_STOP = "skipNextStopRequested"
        const val REJOIN_ROUTE = "rejoinRouteRequested"

        fun offered(
            projection: AndroidAutoNavigationProjectionV2?,
        ): List<AndroidAutoCockpitAction> {
            if (projection?.shouldOwnNavigation != true) return emptyList()
            val actions = projection.actions
            return buildList {
                if (actions.canRejoinRoute) {
                    add(
                        AndroidAutoCockpitAction(
                            eventType = REJOIN_ROUTE,
                            title = "Rejoin",
                            confirmation = "Directions back to the route are ready.",
                        ),
                    )
                }
                if (actions.canSkipNextStop) {
                    add(
                        AndroidAutoCockpitAction(
                            eventType = SKIP_NEXT_STOP,
                            title = "Skip stop",
                            confirmation = actions.nextStopName
                                ?.let { "Skipped stop: $it" } ?: "Stop skipped",
                            stopName = actions.nextStopName,
                        ),
                    )
                }
            }
        }
    }
}

/**
 * Sends a cockpit action to Dart as an `AndroidAutoNavigationHostEvent`.
 *
 * A `MethodChannel` is only a name on the engine's messenger, so this one sends
 * on the channel [ProjectedRideChannel] listens on without touching its handler.
 */
internal object AndroidAutoCockpitChannel {
    const val CHANNEL = "me.osholt.ride_relay/carplay"

    fun send(
        action: AndroidAutoCockpitAction,
        projection: AndroidAutoNavigationProjectionV2?,
        onDone: (String?) -> Unit,
    ) {
        val messenger = FlutterEngineCache.getInstance()
            .get(RideRelayEngine.ENGINE_ID)?.dartExecutor?.binaryMessenger
        if (messenger == null) {
            onDone("When safely parked, open Tail End Charlie on your phone.")
            return
        }
        MethodChannel(messenger, CHANNEL).invokeMethod(
            ProjectedRideChannel.METHOD_NAVIGATION_EVENT,
            arguments(action, projection),
            object : MethodChannel.Result {
                // A reply that is not the phone's own answer is not a yes.
                override fun success(result: Any?) =
                    onDone(ProjectedRideChannel.okError(result ?: emptyMap<String, Any?>()))

                override fun error(code: String, message: String?, details: Any?) =
                    onDone(message ?: code)

                override fun notImplemented() =
                    onDone("When safely parked, update Tail End Charlie on your phone.")
            },
        )
    }

    internal fun arguments(
        action: AndroidAutoCockpitAction,
        projection: AndroidAutoNavigationProjectionV2?,
    ): Map<String, Any?> = buildMap {
        put("type", action.eventType)
        projection?.route?.let {
            put("navigationSessionId", it.navigationSessionId)
            put("routeId", it.id)
        }
        projection?.let { put("projectionSequence", it.sequence) }
    }
}

/**
 * The group, in words, behind one press.
 *
 * The map shows where everyone is; this says who they are and who needs
 * looking at. Kept off the navigation screen because #133 settled that the
 * riding surface stays quiet.
 */
internal class AndroidAutoGroupScreen(carContext: CarContext) : Screen(carContext) {
    private val listener = AndroidAutoSnapshotStore.Listener { invalidate() }

    init {
        lifecycle.addObserver(
            object : DefaultLifecycleObserver {
                override fun onStart(owner: LifecycleOwner) {
                    AndroidAutoSnapshotStore.addListener(listener)
                }

                override fun onStop(owner: LifecycleOwner) {
                    AndroidAutoSnapshotStore.removeListener(listener)
                }
            },
        )
    }

    override fun onGetTemplate(): Template {
        val snapshot = AndroidAutoSnapshotStore.latest
        val rows = androidx.car.app.model.ItemList.Builder()
        if (snapshot == null || snapshot.riders.isEmpty()) {
            rows.addItem(
                androidx.car.app.model.Row.Builder()
                    .setTitle(snapshot?.groupStatus ?: "Waiting for the phone")
                    .build(),
            )
        } else {
            snapshot.alert?.let { alert ->
                rows.addItem(
                    androidx.car.app.model.Row.Builder()
                        .setTitle(alert.message)
                        .addText(alert.severity)
                        .build(),
                )
            }
            // Whoever needs attention first: on a head unit the rider scans the
            // top of the list and stops.
            snapshot.riders
                .sortedByDescending(ProjectedRider::needsAttention)
                .take(MAX_ROWS)
                .forEach { rider ->
                    rows.addItem(
                        androidx.car.app.model.Row.Builder()
                            .setTitle(rider.label)
                            .addText(
                                if (rider.needsAttention) {
                                    "${rider.role} · needs attention"
                                } else {
                                    rider.role
                                },
                            )
                            .build(),
                    )
                }
        }
        return androidx.car.app.model.ListTemplate.Builder()
            .setSingleList(rows.build())
            .setHeader(
                androidx.car.app.model.Header.Builder()
                    .setTitle("Group")
                    .setStartHeaderAction(Action.BACK)
                    .build(),
            )
            .build()
    }

    private companion object {
        /** The host refuses a longer list, and refuses it by throwing. */
        const val MAX_ROWS = 6
    }
}
