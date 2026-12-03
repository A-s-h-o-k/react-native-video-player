package com.player.ui

import android.app.Activity
import android.app.Application
import android.os.Looper
import android.view.View
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.util.concurrent.TimeUnit

@RunWith(RobolectricTestRunner::class)
@Config(application = Application::class, sdk = [34])
class ControlLayerVisibilityTest {

    private lateinit var activity: Activity
    private lateinit var controlLayer: ControlLayer

    @Before
    fun setUp() {
        activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        controlLayer = ControlLayer(activity)
        activity.setContentView(controlLayer)
    }

    @Test
    fun testInitialVisibilityState() {
        // Controls must be visible by default on initial mount
        assertEquals(View.VISIBLE, controlLayer.topSection.visibility)
        assertEquals(View.VISIBLE, controlLayer.centerSection.visibility)
        assertEquals(View.VISIBLE, controlLayer.bottomSection.visibility)
        assertEquals(1.0f, controlLayer.topSection.alpha, 0.01f)
        assertEquals(1.0f, controlLayer.centerSection.alpha, 0.01f)
        assertEquals(1.0f, controlLayer.bottomSection.alpha, 0.01f)
    }

    @Test
    fun testExplicitHideAndShowControls() {
        // Hide controls non-animated
        controlLayer.hideControls(animated = false)
        assertEquals(View.GONE, controlLayer.topSection.visibility)
        assertEquals(View.GONE, controlLayer.centerSection.visibility)
        assertEquals(View.GONE, controlLayer.bottomSection.visibility)

        // Show controls non-animated
        controlLayer.showControls(animated = false)
        assertEquals(View.VISIBLE, controlLayer.topSection.visibility)
        assertEquals(View.VISIBLE, controlLayer.centerSection.visibility)
        assertEquals(View.VISIBLE, controlLayer.bottomSection.visibility)
    }

    @Test
    fun testTapToToggleControls() {
        // Initially visible -> toggle should hide
        controlLayer.toggleControls()
        shadowOf(Looper.getMainLooper()).idleFor(300, TimeUnit.MILLISECONDS)
        assertEquals(View.GONE, controlLayer.topSection.visibility)
        assertEquals(View.GONE, controlLayer.centerSection.visibility)
        assertEquals(View.GONE, controlLayer.bottomSection.visibility)

        // Currently hidden -> toggle should show
        controlLayer.toggleControls()
        shadowOf(Looper.getMainLooper()).idleFor(300, TimeUnit.MILLISECONDS)
        assertEquals(View.VISIBLE, controlLayer.topSection.visibility)
        assertEquals(View.VISIBLE, controlLayer.centerSection.visibility)
        assertEquals(View.VISIBLE, controlLayer.bottomSection.visibility)
    }

    @Test
    fun testAutoHideLifecycleWhilePlaying() {
        controlLayer.setPlaying(true)
        assertTrue(controlLayer.isPlaying)

        // Ensure controls are visible initially
        assertEquals(View.VISIBLE, controlLayer.topSection.visibility)

        // Fast forward 2.5 seconds (half of 5s timeout) -> must still be visible
        shadowOf(Looper.getMainLooper()).idleFor(2500, TimeUnit.MILLISECONDS)
        assertEquals(View.VISIBLE, controlLayer.topSection.visibility)

        // Fast forward remaining 2.5s + 300ms fade animation -> controls must be GONE
        shadowOf(Looper.getMainLooper()).idleFor(2800, TimeUnit.MILLISECONDS)
        assertEquals(View.GONE, controlLayer.topSection.visibility)
        assertEquals(View.GONE, controlLayer.centerSection.visibility)
        assertEquals(View.GONE, controlLayer.bottomSection.visibility)
    }

    @Test
    fun testPauseImmunityControlsNeverAutoHideWhenPaused() {
        // Start playing then pause
        controlLayer.setPlaying(true)
        controlLayer.setPlaying(false)
        assertFalse(controlLayer.isPlaying)

        // Controls must be forced visible on pause
        assertEquals(View.VISIBLE, controlLayer.topSection.visibility)

        // Fast-forward 10,000ms (twice the auto-hide timeout)
        shadowOf(Looper.getMainLooper()).idleFor(10000, TimeUnit.MILLISECONDS)

        // PAUSE IMMUNITY: Controls MUST remain visible
        assertEquals(View.VISIBLE, controlLayer.topSection.visibility)
        assertEquals(View.VISIBLE, controlLayer.centerSection.visibility)
        assertEquals(View.VISIBLE, controlLayer.bottomSection.visibility)
    }

    @Test
    fun testScrubImmunityControlsNeverAutoHideDuringScrubbing() {
        controlLayer.setPlaying(true)

        // User touches seek bar to begin scrubbing
        controlLayer.onScrubStarted()

        // Fast-forward 10,000ms while user is scrubbing
        shadowOf(Looper.getMainLooper()).idleFor(10000, TimeUnit.MILLISECONDS)

        // SCRUB IMMUNITY: Controls MUST remain visible during scrub
        assertEquals(View.VISIBLE, controlLayer.topSection.visibility)
        assertEquals(View.VISIBLE, controlLayer.centerSection.visibility)
        assertEquals(View.VISIBLE, controlLayer.bottomSection.visibility)

        // User releases thumb -> auto-hide should resume
        controlLayer.onScrubEnded(45.0)
        shadowOf(Looper.getMainLooper()).idleFor(5300, TimeUnit.MILLISECONDS)
        assertEquals(View.GONE, controlLayer.topSection.visibility)
    }

    @Test
    fun testSettingsMenuImmunityControlsStayVisibleWhenMenuOpen() {
        controlLayer.setPlaying(true)

        // Open settings menu and let presentation animation settle
        controlLayer.onSettingsClicked()
        shadowOf(Looper.getMainLooper()).idleFor(300, TimeUnit.MILLISECONDS)
        assertTrue(controlLayer.settingsMenu.isPresented)

        // Fast-forward 10,000ms with menu open
        shadowOf(Looper.getMainLooper()).idleFor(10000, TimeUnit.MILLISECONDS)

        // Menu card and sections must remain visible
        assertEquals(View.VISIBLE, controlLayer.settingsMenu.visibility)
        assertEquals(View.VISIBLE, controlLayer.topSection.visibility)
    }

    @Test
    fun testBufferingSpinnerVisibility() {
        assertEquals(View.GONE, controlLayer.bufferingSpinner.visibility)

        controlLayer.setBuffering(true)
        assertEquals(View.VISIBLE, controlLayer.bufferingSpinner.visibility)

        controlLayer.setBuffering(false)
        assertEquals(View.GONE, controlLayer.bufferingSpinner.visibility)
    }

    @Test
    fun testUnsupportedVideoCardVisibility() {
        assertEquals(View.GONE, controlLayer.unsupportedVideoCard.visibility)

        controlLayer.setVideoTrackSupported(false)
        shadowOf(Looper.getMainLooper()).idleFor(100, TimeUnit.MILLISECONDS)
        assertEquals(View.VISIBLE, controlLayer.unsupportedVideoCard.visibility)

        controlLayer.setVideoTrackSupported(true)
        shadowOf(Looper.getMainLooper()).idleFor(100, TimeUnit.MILLISECONDS)
        assertEquals(View.GONE, controlLayer.unsupportedVideoCard.visibility)
    }

    @Test
    fun testCustomLayoutToggleVisibility() {
        // By default, custom layout is disabled
        assertFalse(controlLayer.isCustomLayoutEnabled)
        assertEquals(View.VISIBLE, controlLayer.topSection.visibility)
        assertEquals(View.VISIBLE, controlLayer.centerSection.visibility)
        assertEquals(View.VISIBLE, controlLayer.bottomSection.visibility)

        // Enable custom layout
        controlLayer.setEnableCustomLayout(true)
        assertTrue(controlLayer.isCustomLayoutEnabled)
        val customRoot = controlLayer.customLayoutResult?.rootView
        org.junit.Assert.assertNotNull("Custom layout root must be inflated", customRoot)
        assertEquals(View.VISIBLE, customRoot?.visibility)

        // Default turnkey sections must be GONE
        assertEquals(View.GONE, controlLayer.topSection.visibility)
        assertEquals(View.GONE, controlLayer.centerSection.visibility)
        assertEquals(View.GONE, controlLayer.bottomSection.visibility)

        // Disable custom layout: default sections restored, custom layout hidden
        controlLayer.setEnableCustomLayout(false)
        assertFalse(controlLayer.isCustomLayoutEnabled)
        assertEquals(View.GONE, customRoot?.visibility)
        assertEquals(View.VISIBLE, controlLayer.topSection.visibility)
        assertEquals(View.VISIBLE, controlLayer.centerSection.visibility)
        assertEquals(View.VISIBLE, controlLayer.bottomSection.visibility)
    }

    @Test
    fun testCustomLayoutAutoHideLifecycle() {
        controlLayer.setEnableCustomLayout(true)
        val customRoot = controlLayer.customLayoutResult?.rootView
        org.junit.Assert.assertNotNull(customRoot)
        assertEquals(View.VISIBLE, customRoot?.visibility)

        controlLayer.setPlaying(true)
        assertTrue(controlLayer.isPlaying)

        // Halfway through auto-hide (2.5s) -> still visible
        shadowOf(Looper.getMainLooper()).idleFor(2500, TimeUnit.MILLISECONDS)
        assertEquals(View.VISIBLE, customRoot?.visibility)

        // After 5s + 300ms fade -> custom layout must be GONE
        shadowOf(Looper.getMainLooper()).idleFor(2800, TimeUnit.MILLISECONDS)
        assertEquals(View.GONE, customRoot?.visibility)

        // Tap to toggle -> custom layout must be VISIBLE again
        controlLayer.toggleControls()
        assertEquals(View.VISIBLE, customRoot?.visibility)
    }

    @Test
    fun testCustomLayoutPlayStateUpdates() {
        controlLayer.setEnableCustomLayout(true)
        val playBtn = controlLayer.customLayoutResult?.buttons?.find { it.actionIdentifier == "player:togglePlay" }
        org.junit.Assert.assertNotNull("Play button must be present in custom layout", playBtn)

        // When paused initially
        assertEquals("Play", playBtn?.contentDescription)

        // When playing
        controlLayer.setPlaying(playing = true, isEnded = false)
        assertEquals("Pause", playBtn?.contentDescription)

        // When ended
        controlLayer.setPlaying(playing = false, isEnded = true)
        assertEquals("Replay", playBtn?.contentDescription)
    }
}
