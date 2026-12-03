package com.player.ui

import android.app.Application
import android.content.Context
import android.view.Gravity
import android.widget.FrameLayout
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(application = Application::class, sdk = [34])
class ControlLayerAlignmentTest {

    private lateinit var context: Context
    private lateinit var controlLayer: ControlLayer

    @Before
    fun setUp() {
        context = RuntimeEnvironment.getApplication()
        controlLayer = ControlLayer(context)
    }

    @Test
    fun testRule5ControlLayerMatchesParentBounds() {
        // Rule 5: ControlLayer must match full bounds of the host container / video surface
        val lp = controlLayer.layoutParams as? FrameLayout.LayoutParams
        assertNotNull("ControlLayer must have FrameLayout.LayoutParams", lp)
        assertEquals("ControlLayer width must be MATCH_PARENT", FrameLayout.LayoutParams.MATCH_PARENT, lp?.width)
        assertEquals("ControlLayer height must be MATCH_PARENT", FrameLayout.LayoutParams.MATCH_PARENT, lp?.height)
    }

    @Test
    fun testRule4SectionLayoutPositioningInvariance() {
        // Rule 4: TopSection, CenterSection, and BottomSection must have strictly invariant positioning
        val topLp = controlLayer.topSection.layoutParams as? FrameLayout.LayoutParams
        assertNotNull("TopSection layoutParams must not be null", topLp)
        assertEquals("TopSection must be MATCH_PARENT width", FrameLayout.LayoutParams.MATCH_PARENT, topLp?.width)
        assertEquals("TopSection gravity must be TOP", Gravity.TOP, topLp?.gravity)

        val centerLp = controlLayer.centerSection.layoutParams as? FrameLayout.LayoutParams
        assertNotNull("CenterSection layoutParams must not be null", centerLp)
        assertEquals("CenterSection gravity must be CENTER", Gravity.CENTER, centerLp?.gravity)

        val bottomLp = controlLayer.bottomSection.layoutParams as? FrameLayout.LayoutParams
        assertNotNull("BottomSection layoutParams must not be null", bottomLp)
        assertEquals("BottomSection must be MATCH_PARENT width", FrameLayout.LayoutParams.MATCH_PARENT, bottomLp?.width)
        assertEquals("BottomSection gravity must be BOTTOM", Gravity.BOTTOM, bottomLp?.gravity)
    }

    @Test
    fun testTouchTargetStandardsAndroidMaterial48dp() {
        // Accessibility Standard: All interactive control buttons must satisfy minimum 48dp hit targets
        val density = context.resources.displayMetrics.density
        val minTargetPx = (48 * density).toInt()

        val playPauseBtn = controlLayer.centerSection.playButton
        val rewindBtn = controlLayer.centerSection.backwardButton
        val forwardBtn = controlLayer.centerSection.forwardButton
        val fullscreenBtn = controlLayer.bottomSection.fullscreenButton
        val backBtn = controlLayer.topSection.backButton

        assertTrue(
            "PlayPause button minimum width must be >= 48dp (was ${playPauseBtn.minimumWidth})",
            playPauseBtn.minimumWidth >= minTargetPx - 1
        )
        assertTrue(
            "PlayPause button minimum height must be >= 48dp (was ${playPauseBtn.minimumHeight})",
            playPauseBtn.minimumHeight >= minTargetPx - 1
        )

        assertTrue(
            "Rewind button minimum width must be >= 48dp (was ${rewindBtn.minimumWidth})",
            rewindBtn.minimumWidth >= minTargetPx - 1
        )
        assertTrue(
            "Forward button minimum height must be >= 48dp (was ${forwardBtn.minimumHeight})",
            forwardBtn.minimumHeight >= minTargetPx - 1
        )
        assertTrue(
            "Fullscreen button minimum width must be >= 48dp (was ${fullscreenBtn.minimumWidth})",
            fullscreenBtn.minimumWidth >= minTargetPx - 1
        )
        assertTrue(
            "Back button minimum width must be >= 48dp (was ${backBtn.minimumWidth})",
            backBtn.minimumWidth >= minTargetPx - 1
        )
    }

    @Test
    fun testUnsupportedVideoCardCenteredAlignment() {
        val cardLp = controlLayer.unsupportedVideoCard.layoutParams as? FrameLayout.LayoutParams
        assertNotNull("UnsupportedVideoCard layoutParams must not be null", cardLp)
        assertEquals("UnsupportedVideoCard must be centered", Gravity.CENTER, cardLp?.gravity)
    }
}
