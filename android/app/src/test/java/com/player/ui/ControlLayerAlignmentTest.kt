package com.player.ui

import android.app.Activity
import android.app.Application
import android.content.Context
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.LayerDrawable
import android.os.Looper
import com.player.ui.base.NativeThemeSystem
import com.player.ui.layout.NativeLayoutInflater
import org.json.JSONObject
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.widget.FrameLayout
import android.widget.LinearLayout
import com.player.ui.controls.NativeButton
import com.player.ui.controls.NativeCenterCluster
import com.player.ui.controls.NativeColumn
import com.player.ui.controls.NativeRow
import com.player.ui.controls.NativeScrubber
import com.player.ui.controls.NativeSpacer
import com.player.ui.controls.NativeTextLabel
import com.player.ui.controls.NativeTimeLabel
import com.player.ui.controls.NativeTimeLabelMode
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(application = Application::class, sdk = [34])
class ControlLayerAlignmentTest {

    private lateinit var context: Context
    private lateinit var controlLayer: ControlLayer

    @Before
    fun setUp() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        context = activity
        controlLayer = ControlLayer(activity)
        activity.setContentView(controlLayer)
    }

    @Test
    fun testRule5ControlLayerMatchesParentBounds() {
        // Rule 5: ControlLayer must match full bounds of the host container / video surface
        val lp = controlLayer.layoutParams as? FrameLayout.LayoutParams
        assertNotNull("ControlLayer must have FrameLayout.LayoutParams", lp)
        assertEquals("ControlLayer width must be MATCH_PARENT", FrameLayout.LayoutParams.MATCH_PARENT, lp?.width)
        assertEquals("ControlLayer height must be MATCH_PARENT", FrameLayout.LayoutParams.MATCH_PARENT, lp?.height)

        val defaultRootLp = controlLayer.defaultLayoutResult?.rootView?.layoutParams as? FrameLayout.LayoutParams
        assertNotNull("Unified Default Template root must have FrameLayout.LayoutParams", defaultRootLp)
        assertEquals(FrameLayout.LayoutParams.MATCH_PARENT, defaultRootLp?.width)
        assertEquals(FrameLayout.LayoutParams.MATCH_PARENT, defaultRootLp?.height)
    }

    @Test
    fun testRule4UnifiedTemplateStructureAndPositioningInvariance() {
        val result = controlLayer.defaultLayoutResult
        assertNotNull("Default template must be mounted on init", result)
        val rootCol = result!!.getControl<NativeColumn>("root_column")
        assertNotNull("root_column must exist", rootCol)
        assertEquals(8, rootCol!!.spacingDp)

        // 1. Top bar
        val topBar = result.getControl<NativeRow>("top_bar")
        assertNotNull("top_bar must exist", topBar)
        assertEquals(12, topBar!!.spacingDp)

        val titleLabel = result.getControl<NativeTextLabel>("video_title")
        assertNotNull("video_title must exist", titleLabel)
        val titleLp = titleLabel!!.layoutParams as? LinearLayout.LayoutParams
        assertEquals("video_title must flex-expand inside top_bar", 1.0f, titleLp?.weight ?: 0f, 0.01f)

        assertNotNull(result.getControl<NativeButton>("btn_back"))
        assertNotNull(result.getControl<NativeButton>("btn_captions"))
        assertNotNull(result.getControl<NativeButton>("btn_settings"))

        // 2. Center cluster bounded by symmetrical flex spacers
        val topSpacer = result.getControl<NativeSpacer>("center_spacer_top")
        val bottomSpacer = result.getControl<NativeSpacer>("center_spacer_bottom")
        assertEquals(1.0f, (topSpacer?.layoutParams as? LinearLayout.LayoutParams)?.weight ?: 0f, 0.01f)
        assertEquals(1.0f, (bottomSpacer?.layoutParams as? LinearLayout.LayoutParams)?.weight ?: 0f, 0.01f)

        val centerCluster = result.getControl<NativeCenterCluster>("center_controls")
        assertNotNull("center_controls must exist", centerCluster)
        assertEquals(32, centerCluster!!.spacingDp)
        assertNotNull(result.getControl<NativeButton>("btn_rewind"))
        assertNotNull(result.getControl<NativeButton>("btn_play_pause"))
        assertNotNull(result.getControl<NativeButton>("btn_forward"))

        // 3. Bottom bar with stretched scrubber
        val bottomBar = result.getControl<NativeRow>("bottom_bar")
        assertNotNull("bottom_bar must exist", bottomBar)
        assertEquals(12, bottomBar!!.spacingDp)

        val scrubber = result.getControl<NativeScrubber>("timeline_scrubber")
        assertNotNull("timeline_scrubber must exist", scrubber)
        val scrubberLp = scrubber!!.layoutParams as? LinearLayout.LayoutParams
        assertEquals("timeline_scrubber must expand via weight=1.0", 1.0f, scrubberLp?.weight ?: 0f, 0.01f)

        assertNotNull(result.getControl<NativeTimeLabel>("label_current_time"))
        assertNotNull(result.getControl<NativeTimeLabel>("label_duration"))
        assertNotNull(result.getControl<NativeButton>("btn_fullscreen"))

        // 4. Gradient scrims preserved
        val topGradLp = controlLayer.topGradientView.layoutParams as? FrameLayout.LayoutParams
        val bottomGradLp = controlLayer.bottomGradientView.layoutParams as? FrameLayout.LayoutParams
        assertEquals(Gravity.TOP, topGradLp?.gravity)
        assertEquals(Gravity.BOTTOM, bottomGradLp?.gravity)
    }

    @Test
    fun testTouchTargetStandardsAndCompositeTouchDelegate() {
        // Accessibility Standard: All interactive control buttons must satisfy minimum 48dp hit targets
        val density = context.resources.displayMetrics.density
        val minTargetPx = (48 * density).toInt()
        val result = controlLayer.defaultLayoutResult!!

        val requiredButtons = listOf(
            "btn_back",
            "btn_captions",
            "btn_settings",
            "btn_rewind",
            "btn_play_pause",
            "btn_forward",
            "btn_fullscreen"
        )
        requiredButtons.forEach { id ->
            val btn = result.getControl<NativeButton>(id)
            assertNotNull("Button $id must exist", btn)
            assertTrue(
                "$id minimum width must be >= 48dp (was ${btn!!.minimumWidth})",
                btn.minimumWidth >= minTargetPx - 1
            )
            assertTrue(
                "$id minimum height must be >= 48dp (was ${btn.minimumHeight})",
                btn.minimumHeight >= minTargetPx - 1
            )
        }

        // Composite TouchDelegate: expanding multiple small buttons in top_bar must NOT overwrite earlier siblings
        controlLayer.measure(
            View.MeasureSpec.makeMeasureSpec(1080, View.MeasureSpec.EXACTLY),
            View.MeasureSpec.makeMeasureSpec(720, View.MeasureSpec.EXACTLY)
        )
        controlLayer.layout(0, 0, 1080, 720)

        val topBar = result.getControl<NativeRow>("top_bar")!!
        val captionsBtn = result.getControl<NativeButton>("btn_captions")!!
        val settingsBtn = result.getControl<NativeButton>("btn_settings")!!
        assertNotNull("top_bar must have a TouchDelegate installed", topBar.touchDelegate)
        assertTrue("settingsBtn must be laid out after captionsBtn", settingsBtn.left > captionsBtn.right)

        var captionsClicked = false
        var settingsClicked = false
        captionsBtn.onTap = { captionsClicked = true }
        settingsBtn.onTap = { settingsClicked = true }

        // Dispatch touch just below captionsBtn (within 48dp expanded bounds, outside 36dp bounds)
        val cx = (captionsBtn.left + captionsBtn.right) / 2f
        val justBelowCaptions = (captionsBtn.bottom + 2).toFloat()
        val down = MotionEvent.obtain(0, 0, MotionEvent.ACTION_DOWN, cx, justBelowCaptions, 0)
        val up = MotionEvent.obtain(0, 10, MotionEvent.ACTION_UP, cx, justBelowCaptions, 0)
        assertTrue("TouchDelegate must accept expanded hit bounds on captionsBtn", topBar.touchDelegate.onTouchEvent(down))
        assertTrue("TouchDelegate must accept UP on captionsBtn", topBar.touchDelegate.onTouchEvent(up))
        down.recycle()
        up.recycle()
        shadowOf(Looper.getMainLooper()).idle()
        assertTrue("Earlier sibling captionsBtn must retain expanded touch delegate", captionsClicked)

        // Verify settingsBtn also retains its expanded touch delegate
        val sx = (settingsBtn.left + settingsBtn.right) / 2f
        val justBelowSettings = (settingsBtn.bottom + 2).toFloat()
        val sDown = MotionEvent.obtain(0, 0, MotionEvent.ACTION_DOWN, sx, justBelowSettings, 0)
        val sUp = MotionEvent.obtain(0, 10, MotionEvent.ACTION_UP, sx, justBelowSettings, 0)
        assertTrue("TouchDelegate must accept expanded hit bounds on settingsBtn", topBar.touchDelegate.onTouchEvent(sDown))
        assertTrue("TouchDelegate must accept UP on settingsBtn", topBar.touchDelegate.onTouchEvent(sUp))
        sDown.recycle()
        sUp.recycle()
        shadowOf(Looper.getMainLooper()).idle()
        assertTrue("Last sibling settingsBtn must retain expanded touch delegate", settingsClicked)
    }

    @Test
    fun testUnsupportedVideoCardCenteredAlignment() {
        val cardLp = controlLayer.unsupportedVideoCard.layoutParams as? FrameLayout.LayoutParams
        assertNotNull("UnsupportedVideoCard layoutParams must not be null", cardLp)
        assertEquals("UnsupportedVideoCard must be centered", Gravity.CENTER, cardLp?.gravity)
    }

    @Test
    fun testButtonsByActionContainerPillStylingAndStaticTextWrapping() {
        val result = controlLayer.defaultLayoutResult!!
        val playButtons = result.buttonsForAction("player:togglePlay")
        assertEquals(1, playButtons.size)
        assertEquals("btn_play_pause", playButtons[0].controlIdentifier)

        val schema = JSONObject(
            """
            {
              "root": {
                "type": "row",
                "id": "pill_bar",
                "style": {
                  "backgroundColor": "#00000099",
                  "cornerRadius": 16,
                  "borderColor": "#FFFFFF",
                  "borderWidth": 1
                },
                "children": [
                  { "type": "title", "id": "dyn_title", "text": "Initial" },
                  { "type": "text", "id": "static_badge", "text": "LIVE" },
                  { "type": "button", "id": "btn_next", "action": "custom:next" }
                ]
              }
            }
            """.trimIndent()
        )
        val inflated = NativeLayoutInflater.inflate(context, schema)!!
        val pillBar = inflated.getControl<NativeRow>("pill_bar")!!
        assertTrue(pillBar.background is GradientDrawable)
        assertTrue(pillBar.clipToOutline)

        val dynTitle = inflated.getControl<NativeTextLabel>("dyn_title")!!
        val staticBadge = inflated.getControl<NativeTextLabel>("static_badge")!!
        assertTrue(dynTitle.isDynamicTitle)
        assertEquals(false, staticBadge.isDynamicTitle)
        assertEquals(1.0f, (dynTitle.layoutParams as LinearLayout.LayoutParams).weight, 0.01f)
        assertEquals(0.0f, (staticBadge.layoutParams as LinearLayout.LayoutParams).weight, 0.01f)

        val nextButtons = inflated.buttonsForAction("custom:next")
        assertEquals(1, nextButtons.size)
        assertEquals("btn_next", nextButtons[0].controlIdentifier)
    }

    @Test
    fun testThemeIsolationColorResetAndScrubberDimensions() {
        val defaultAccentBefore = NativeThemeSystem.accentColor

        val customJson = JSONObject(
            """
            {
              "theme": { "accentColor": "#00FFAA" },
              "root": {
                "type": "row",
                "children": [
                  { "type": "scrubber", "id": "custom_scrubber", "trackHeight": 6, "thumbDiameter": 20 }
                ]
              }
            }
            """.trimIndent()
        )
        val isolated = NativeLayoutInflater.inflate(context, customJson)!!
        assertEquals("Inflating custom theme must not mutate global NativeThemeSystem", defaultAccentBefore, NativeThemeSystem.accentColor)
        assertEquals(Color.parseColor("#00FFAA"), isolated.theme.accentColor)

        val customScrubber = isolated.getControl<NativeScrubber>("custom_scrubber")!!
        assertTrue(customScrubber.seekBar.progressDrawable is LayerDrawable)
        assertEquals(6f, customScrubber.trackHeightDp, 0.01f)
        assertEquals(20f, customScrubber.thumbDiameterDp, 0.01f)
        assertNotNull(customScrubber.seekBar.thumb)

        // Setting then clearing explicit accent/icons on a ControlLayer must not affect other layers and must revert cleanly
        val secondLayer = ControlLayer(context)
        val initialTint = secondLayer.activeLayoutResult!!.scrubbers.first().seekBar.progressTintList?.defaultColor
        controlLayer.setAccentColor("#112233")
        assertEquals(Color.parseColor("#112233"), controlLayer.activeLayoutResult!!.scrubbers.first().seekBar.progressTintList?.defaultColor)
        assertEquals("Second player instance must remain isolated", initialTint, secondLayer.activeLayoutResult!!.scrubbers.first().seekBar.progressTintList?.defaultColor)

        controlLayer.setAccentColor(null)
        assertEquals(initialTint, controlLayer.activeLayoutResult!!.scrubbers.first().seekBar.progressTintList?.defaultColor)

        customScrubber.setCustomThumb(null)
        assertNotNull(customScrubber.seekBar.thumb)
    }

    @Test
    fun testTimeLabelExpandsWithoutSecondsClippingWhenParentSuppressesRequestLayout() {
        val activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        // Simulates ReactViewGroup.requestLayout() no-op behavior in React Native Fabric/Paper
        val suppressingParent = object : FrameLayout(activity) {
            override fun requestLayout() {
                // Intentional no-op matching ReactViewGroup
            }
        }
        val layer = ControlLayer(activity)
        layer.setShowFullscreenButton(true)
        suppressingParent.addView(
            layer,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT
            )
        )
        activity.setContentView(suppressingParent)

        // Initial layout pass before video metadata loads ("00:00" and "--:--", 5 characters)
        suppressingParent.measure(
            View.MeasureSpec.makeMeasureSpec(1080, View.MeasureSpec.EXACTLY),
            View.MeasureSpec.makeMeasureSpec(608, View.MeasureSpec.EXACTLY)
        )
        suppressingParent.layout(0, 0, 1080, 608)
        shadowOf(Looper.getMainLooper()).idle()

        val result = layer.activeLayoutResult!!
        val bottomBar = result.getControl<NativeRow>("bottom_bar")!!
        val currentLabel = result.getControl<NativeTimeLabel>("label_current_time")!!
        val scrubber = result.getControl<NativeScrubber>("timeline_scrubber")!!
        val durationLabel = result.getControl<NativeTimeLabel>("label_duration")!!
        val fullscreenBtn = result.getControl<NativeButton>("btn_fullscreen")!!

        assertEquals("00:00", currentLabel.textView.text.toString())
        assertEquals("--:--", durationLabel.textView.text.toString())
        val initialElapsedWidth = currentLabel.width
        val initialDurationWidth = durationLabel.width
        val initialScrubberWidth = scrubber.width
        assertTrue(initialElapsedWidth > 0)
        assertTrue(initialDurationWidth > 0)
        assertTrue(initialScrubberWidth > 0)

        // Media prepares >= 1 hour duration (e.g. 0:11:15 / 1:01:05 -> 7 characters)
        layer.updateTime(675.0, 3665.0)
        shadowOf(Looper.getMainLooper()).idle()

        assertEquals("0:11:15", currentLabel.textView.text.toString())
        assertEquals("1:01:05", durationLabel.textView.text.toString())
        assertTrue(
            "Elapsed label must widen beyond initial 5-char width ($initialElapsedWidth -> ${currentLabel.width})",
            currentLabel.width > initialElapsedWidth
        )
        assertTrue(
            "Duration label must widen beyond initial 5-char width ($initialDurationWidth -> ${durationLabel.width})",
            durationLabel.width > initialDurationWidth
        )
        assertTrue(
            "Elapsed TextView width (${currentLabel.textView.width}) must fit full 0:11:15 string",
            currentLabel.textView.width >= currentLabel.textView.paint.measureText("0:11:15").toInt()
        )
        assertTrue(
            "Duration TextView width (${durationLabel.textView.width}) must fit full 1:01:05 string",
            durationLabel.textView.width >= durationLabel.textView.paint.measureText("1:01:05").toInt()
        )
        assertTrue("Scrubber must shrink to accommodate wider time labels", scrubber.width < initialScrubberWidth)
        assertTrue("Elapsed label must not overlap scrubber", currentLabel.right <= scrubber.left)
        assertTrue("Scrubber must not overlap duration label", scrubber.right <= durationLabel.left)
        assertTrue("Duration label must not overlap fullscreen button", durationLabel.right <= fullscreenBtn.left)
        assertTrue("Fullscreen button must stay within bottom_bar bounds", fullscreenBtn.right <= bottomBar.width)

        // Tap-to-toggle to REMAINING ("-0:49:50", 8 characters) expands cleanly without clipping
        val widthAt7Chars = currentLabel.width
        currentLabel.performClick()
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(NativeTimeLabelMode.REMAINING, currentLabel.mode)
        assertEquals("-0:49:50", currentLabel.textView.text.toString())
        assertTrue(
            "Remaining label must widen beyond 7-char width ($widthAt7Chars -> ${currentLabel.width})",
            currentLabel.width >= widthAt7Chars
        )
        assertTrue(
            "Remaining TextView width (${currentLabel.textView.width}) must fit full -0:49:50 string",
            currentLabel.textView.width >= currentLabel.textView.paint.measureText("-0:49:50").toInt()
        )
        assertTrue("Remaining label must not overlap scrubber", currentLabel.right <= scrubber.left)

        // Toggle back to ELAPSED ("0:11:15", 7 chars) and verify scrubber reclaims space cleanly
        val widthAt8Chars = currentLabel.width
        currentLabel.performClick()
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(NativeTimeLabelMode.ELAPSED, currentLabel.mode)
        assertEquals("0:11:15", currentLabel.textView.text.toString())
        assertTrue(
            "Elapsed label width (${currentLabel.width}) should shrink or remain <= 8-char width ($widthAt8Chars)",
            currentLabel.width <= widthAt8Chars
        )
        assertTrue("Elapsed label must not overlap scrubber after shrink", currentLabel.right <= scrubber.left)
    }
}
