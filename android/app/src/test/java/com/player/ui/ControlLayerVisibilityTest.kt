package com.player.ui

import android.app.Activity
import android.app.Application
import android.os.Looper
import android.view.View
import com.player.ui.controls.NativeButton
import com.player.ui.controls.NativeTextLabel
import com.player.ui.controls.NativeTimeLabel
import com.player.ui.controls.NativeTimeLabelMode
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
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
        // Default Template must be mounted and visible by default on initial mount
        val root = controlLayer.activeLayoutResult?.rootView
        assertNotNull("Active layout root must exist on mount", root)
        assertEquals(View.VISIBLE, root?.visibility)
        assertEquals(1.0f, root?.alpha ?: 0f, 0.01f)
        assertEquals(View.VISIBLE, controlLayer.topGradientView.visibility)
        assertEquals(View.VISIBLE, controlLayer.bottomGradientView.visibility)
    }

    @Test
    fun testExplicitHideAndShowControls() {
        val root = controlLayer.activeLayoutResult?.rootView!!
        controlLayer.hideControls(animated = false)
        assertEquals(View.GONE, root.visibility)
        assertEquals(View.GONE, controlLayer.topGradientView.visibility)
        assertEquals(View.GONE, controlLayer.bottomGradientView.visibility)

        controlLayer.showControls(animated = false)
        assertEquals(View.VISIBLE, root.visibility)
        assertEquals(View.VISIBLE, controlLayer.topGradientView.visibility)
        assertEquals(View.VISIBLE, controlLayer.bottomGradientView.visibility)
    }

    @Test
    fun testTapToToggleControls() {
        val root = controlLayer.activeLayoutResult?.rootView!!
        controlLayer.toggleControls()
        shadowOf(Looper.getMainLooper()).idleFor(300, TimeUnit.MILLISECONDS)
        assertEquals(View.GONE, root.visibility)

        controlLayer.toggleControls()
        shadowOf(Looper.getMainLooper()).idleFor(300, TimeUnit.MILLISECONDS)
        assertEquals(View.VISIBLE, root.visibility)
    }

    @Test
    fun testAutoHideLifecycleWhilePlaying() {
        val root = controlLayer.activeLayoutResult?.rootView!!
        controlLayer.setPlaying(true)
        assertTrue(controlLayer.isPlaying)
        assertEquals(View.VISIBLE, root.visibility)

        // Halfway through auto-hide (2.5s) -> still visible
        shadowOf(Looper.getMainLooper()).idleFor(2500, TimeUnit.MILLISECONDS)
        assertEquals(View.VISIBLE, root.visibility)

        // After 5s + fade -> hidden
        shadowOf(Looper.getMainLooper()).idleFor(2800, TimeUnit.MILLISECONDS)
        assertEquals(View.GONE, root.visibility)
    }

    @Test
    fun testPauseImmunityControlsNeverAutoHideWhenPaused() {
        val root = controlLayer.activeLayoutResult?.rootView!!
        controlLayer.setPlaying(true)
        controlLayer.setPlaying(false)
        assertFalse(controlLayer.isPlaying)
        assertEquals(View.VISIBLE, root.visibility)

        shadowOf(Looper.getMainLooper()).idleFor(10000, TimeUnit.MILLISECONDS)
        assertEquals(View.VISIBLE, root.visibility)
    }

    @Test
    fun testScrubImmunityAndLiveTimeSync() {
        val root = controlLayer.activeLayoutResult?.rootView!!
        val timeLabel = controlLayer.activeLayoutResult?.getControl<NativeTimeLabel>("label_current_time")!!
        controlLayer.updateTime(10.0, 120.0)
        assertEquals("00:10", timeLabel.textView.text.toString())

        controlLayer.setPlaying(true)
        controlLayer.onScrubStarted()

        // Scrubbing while active updates time label and freezes auto-hide
        controlLayer.onScrubbing(45.0)
        assertEquals("00:45", timeLabel.textView.text.toString())

        shadowOf(Looper.getMainLooper()).idleFor(10000, TimeUnit.MILLISECONDS)
        assertEquals(View.VISIBLE, root.visibility)

        // Releasing thumb resumes auto-hide
        controlLayer.onScrubEnded(45.0)
        shadowOf(Looper.getMainLooper()).idleFor(5300, TimeUnit.MILLISECONDS)
        assertEquals(View.GONE, root.visibility)
    }

    @Test
    fun testTimeLabelTapToToggleResetsAutoHideTimer() {
        val root = controlLayer.activeLayoutResult?.rootView!!
        val timeLabel = controlLayer.activeLayoutResult?.getControl<NativeTimeLabel>("label_current_time")!!
        controlLayer.updateTime(30.0, 100.0)
        controlLayer.setPlaying(true)

        // Advance 4s (1s before auto-hide)
        shadowOf(Looper.getMainLooper()).idleFor(4000, TimeUnit.MILLISECONDS)
        assertEquals(View.VISIBLE, root.visibility)

        // Tap time label -> toggles mode AND resets 5s timer via onInteractionOccurred
        timeLabel.performClick()
        assertEquals(NativeTimeLabelMode.REMAINING, timeLabel.mode)

        // Advance 3s (would have hidden at +1s if timer hadn't reset)
        shadowOf(Looper.getMainLooper()).idleFor(3000, TimeUnit.MILLISECONDS)
        assertEquals(View.VISIBLE, root.visibility)

        // Advance past new 5s window -> hides cleanly
        shadowOf(Looper.getMainLooper()).idleFor(2500, TimeUnit.MILLISECONDS)
        assertEquals(View.GONE, root.visibility)
    }

    @Test
    fun testSettingsMenuImmunityControlsStayVisibleWhenMenuOpen() {
        val root = controlLayer.activeLayoutResult?.rootView!!
        controlLayer.setPlaying(true)

        controlLayer.onSettingsClicked()
        shadowOf(Looper.getMainLooper()).idleFor(300, TimeUnit.MILLISECONDS)
        assertTrue(controlLayer.settingsMenu.isPresented)

        shadowOf(Looper.getMainLooper()).idleFor(10000, TimeUnit.MILLISECONDS)
        assertEquals(View.VISIBLE, controlLayer.settingsMenu.visibility)
        assertEquals(View.VISIBLE, root.visibility)
    }

    @Test
    fun testBufferingSpinnerAndUnsupportedCardVisibility() {
        assertEquals(View.GONE, controlLayer.bufferingSpinner.visibility)
        controlLayer.setBuffering(true)
        assertEquals(View.VISIBLE, controlLayer.bufferingSpinner.visibility)
        controlLayer.setBuffering(false)
        assertEquals(View.GONE, controlLayer.bufferingSpinner.visibility)

        assertEquals(View.GONE, controlLayer.unsupportedVideoCard.visibility)
        controlLayer.setVideoTrackSupported(false)
        shadowOf(Looper.getMainLooper()).idleFor(100, TimeUnit.MILLISECONDS)
        assertEquals(View.VISIBLE, controlLayer.unsupportedVideoCard.visibility)
        controlLayer.setVideoTrackSupported(true)
        shadowOf(Looper.getMainLooper()).idleFor(100, TimeUnit.MILLISECONDS)
        assertEquals(View.GONE, controlLayer.unsupportedVideoCard.visibility)
    }

    @Test
    fun testRuntimePropParityAndTemplateSwitching() {
        // Set runtime props on Default Template
        controlLayer.setTitle("Big Buck Bunny")
        controlLayer.setShowFullscreenButton(true)
        controlLayer.setShowRewindButton(false)
        controlLayer.setCaptionsVisible(false)

        val defaultRes = controlLayer.defaultLayoutResult!!
        assertEquals("Big Buck Bunny", defaultRes.getControl<NativeTextLabel>("video_title")?.text)
        assertEquals(View.VISIBLE, defaultRes.getControl<NativeButton>("btn_fullscreen")?.visibility)
        assertEquals(View.GONE, defaultRes.getControl<NativeButton>("btn_rewind")?.visibility)
        assertEquals(View.GONE, defaultRes.getControl<NativeButton>("btn_captions")?.visibility)

        // Toggle fullscreen state -> flips accessibility label on fullscreen button
        controlLayer.setFullscreen(true)
        assertEquals("Exit fullscreen", defaultRes.getControl<NativeButton>("btn_fullscreen")?.contentDescription)

        // Switch to Custom Template -> Default hides, Custom mounts & inherits all state
        controlLayer.setEnableCustomLayout(true)
        assertTrue(controlLayer.isCustomLayoutEnabled)
        val customRes = controlLayer.customLayoutResult!!
        assertEquals(View.GONE, defaultRes.rootView.visibility)
        assertEquals(View.VISIBLE, customRes.rootView.visibility)
        assertEquals("Big Buck Bunny", customRes.getControl<NativeTextLabel>("video_title")?.text)
        assertEquals(View.VISIBLE, customRes.getControl<NativeButton>("btn_fullscreen")?.visibility)
        assertEquals(View.GONE, customRes.getControl<NativeButton>("btn_rewind")?.visibility)
        assertEquals("Exit fullscreen", customRes.getControl<NativeButton>("btn_fullscreen")?.contentDescription)

        // Update play state on Custom Template
        val customPlayBtn = customRes.buttons.find { it.actionIdentifier == "player:togglePlay" }
        assertNotNull(customPlayBtn)
        controlLayer.setPlaying(playing = true, isEnded = false)
        assertEquals("Pause", customPlayBtn?.contentDescription)
        controlLayer.setPlaying(playing = false, isEnded = true)
        assertEquals("Replay", customPlayBtn?.contentDescription)

        // Switch back to Default Template -> Custom hides, Default restores with latest state
        controlLayer.setEnableCustomLayout(false)
        assertFalse(controlLayer.isCustomLayoutEnabled)
        assertEquals(View.GONE, customRes.rootView.visibility)
        assertEquals(View.VISIBLE, defaultRes.rootView.visibility)
        val defaultPlayBtn = defaultRes.buttons.find { it.actionIdentifier == "player:togglePlay" }
        assertEquals("Replay", defaultPlayBtn?.contentDescription)
    }

    @Test
    fun testMuteToggleCustomActionAndDynamicTitleFiltering() {
        var capturedAction: String? = null
        var capturedControlId: String? = null
        controlLayer.onCustomActionRequested = { action, controlId ->
            capturedAction = action
            capturedControlId = controlId
        }

        // 1. Custom action routes cleanly up to JS listener
        controlLayer.handleAction("custom:next_episode", "btn_next")
        assertEquals("custom:next_episode", capturedAction)
        assertEquals("btn_next", capturedControlId)

        // 2. Mute toggle flips isMuted state
        assertFalse(controlLayer.isMuted)
        controlLayer.handleAction("player:toggleMute", "btn_mute")
        assertTrue(controlLayer.isMuted)
        controlLayer.setMuted(false)
        assertFalse(controlLayer.isMuted)

        // 3. Static text labels marked isDynamicTitle = false stay unaffected by setTitle
        val titleLabel = controlLayer.activeLayoutResult?.getControl<NativeTextLabel>("video_title")!!
        assertTrue(titleLabel.isDynamicTitle)
        controlLayer.setTitle("Episode 2")
        assertEquals("Episode 2", titleLabel.text)
    }

    @Test
    fun testControlsAllowedAndCaptionsAutoHideParity() {
        val root = controlLayer.activeLayoutResult?.rootView!!
        controlLayer.setPlaying(true)

        // Captions tap resets 5s auto-hide timer (does not hold controls visible forever like SettingsMenu)
        shadowOf(Looper.getMainLooper()).idleFor(4000, TimeUnit.MILLISECONDS)
        controlLayer.onCaptionsClicked()
        shadowOf(Looper.getMainLooper()).idleFor(2500, TimeUnit.MILLISECONDS)
        assertEquals(View.VISIBLE, root.visibility)
        shadowOf(Looper.getMainLooper()).idleFor(3000, TimeUnit.MILLISECONDS)
        assertEquals(View.GONE, root.visibility)

        // controlsAllowed=false hides overlay and blocks manual show/toggle
        controlLayer.setControlsVisible(false)
        assertEquals(View.GONE, controlLayer.visibility)
        controlLayer.showControls(animated = false)
        assertEquals(View.GONE, controlLayer.visibility)
        controlLayer.toggleControls()
        assertEquals(View.GONE, controlLayer.visibility)

        // Re-enabling controlsAllowed restores controls and tapping
        controlLayer.setControlsVisible(true)
        assertEquals(View.VISIBLE, controlLayer.visibility)
        assertEquals(View.VISIBLE, root.visibility)
    }
}
