package me.osholt.ride_relay

import androidx.car.app.model.Action
import androidx.car.app.navigation.model.NavigationTemplate
import androidx.car.app.testing.TestCarContext
import org.json.JSONArray
import org.json.JSONObject
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config

/** Skip stop and Rejoin on the car's own action strip. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class AndroidAutoCockpitActionTest {
    @After
    fun tearDown() = AndroidAutoSnapshotStore.clearForTesting()

    @Test
    fun `offers only what the phone offers`() {
        assertEquals(listOf("Group"), stripTitles())
        assertEquals(listOf("Skip stop", "Group"), stripTitles(skip = true))
        assertEquals(listOf("Rejoin", "Group"), stripTitles(rejoin = true))
    }

    @Test
    fun `a full strip stays inside the host's budget and keeps the group`() {
        assertEquals(
            listOf("Rejoin", "Skip stop", "Where to?", "Group"),
            stripTitles(skip = true, rejoin = true, plan = true),
        )
        // The host throws at a fifth action, so Where to? gives way.
        assertEquals(
            listOf("Rejoin", "Skip stop", "Ride", "Group"),
            stripTitles(skip = true, rejoin = true, plan = true, freeRoam = true),
        )
    }

    @Test
    fun `nothing is offered once the car no longer owns navigation`() {
        val ended = snapshot(skip = true, rejoin = true)
        @Suppress("UNCHECKED_CAST")
        val navigation = ended["androidAutoNavigation"] as MutableMap<String, Any?>
        navigation["navigationLifecycle"] =
            mapOf("phase" to "ended", "shouldOwnNavigation" to false)
        @Suppress("UNCHECKED_CAST")
        (navigation["actions"] as MutableMap<String, Any?>)["canCancelNavigation"] = false
        val projection = AndroidAutoNavigationProjectionV2.fromSnapshot(ended)!!

        assertTrue(AndroidAutoCockpitAction.offered(projection).isEmpty())
    }

    @Test
    fun `a skip offered for one stop is not the skip offered for the next`() {
        fun skipFor(name: String) = AndroidAutoCockpitAction.offered(
            AndroidAutoNavigationProjectionV2.fromSnapshot(snapshot(skip = true, stop = name)),
        ).single()

        assertTrue(skipFor("Cafe") != skipFor("Fuel"))
        assertEquals("Skipped stop: Cafe", skipFor("Cafe").confirmation)
    }

    @Test
    fun `the event names the session it was pressed in`() {
        val projection =
            AndroidAutoNavigationProjectionV2.fromSnapshot(snapshot(rejoin = true))
        val event = AndroidAutoCockpitChannel.arguments(
            AndroidAutoCockpitAction.offered(projection).single(),
            projection,
        )

        assertEquals("rejoinRouteRequested", event["type"])
        assertEquals("france-route", event["routeId"])
        assertEquals("france-route:android-navigation", event["navigationSessionId"])
        assertEquals(7L, event["projectionSequence"])
    }

    private fun stripTitles(
        skip: Boolean = false,
        rejoin: Boolean = false,
        plan: Boolean = false,
        freeRoam: Boolean = false,
    ): List<String> {
        AndroidAutoSnapshotStore.clearForTesting()
        assertTrue(
            AndroidAutoSnapshotStore.update(
                snapshot(skip, rejoin) + mapOf("canPlanRoute" to plan, "canFreeRoam" to freeRoam),
            ),
        )
        val context = TestCarContext.createCarContext(RuntimeEnvironment.getApplication())
        val template = AndroidAutoNavigationScreen(context).onGetTemplate() as NavigationTemplate
        return template.actionStrip!!.actions.map { (it as Action).title.toString() }
    }

    private fun snapshot(
        skip: Boolean = false,
        rejoin: Boolean = false,
        stop: String = "Cafe",
    ): MutableMap<String, Any?> {
        val navigation = toMap(
            JSONObject(
                javaClass.classLoader!!.getResourceAsStream("android_auto_navigation_v2.json")!!
                    .bufferedReader().use { it.readText() },
            ),
        )
        @Suppress("UNCHECKED_CAST")
        val actions = navigation["actions"] as MutableMap<String, Any?>
        if (skip) {
            actions["canSkipNextStop"] = true
            actions["nextStopName"] = stop
        }
        if (rejoin) {
            actions["offRoute"] = true
            actions["canRejoinRoute"] = true
        }
        return mutableMapOf("androidAutoNavigation" to navigation)
    }

    private fun toMap(json: JSONObject): MutableMap<String, Any?> =
        json.keys().asSequence().associateWithTo(mutableMapOf()) { value(json.get(it)) }

    private fun value(raw: Any?): Any? = when (raw) {
        JSONObject.NULL -> null
        is JSONObject -> toMap(raw)
        is JSONArray -> (0 until raw.length()).map { value(raw.get(it)) }
        else -> raw
    }
}
