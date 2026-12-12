package com.player.videoplayer

import android.app.Activity
import android.app.Application
import android.os.Looper
import android.view.View
import android.widget.FrameLayout
import androidx.media3.common.VideoSize
import androidx.media3.common.text.Cue
import androidx.media3.common.text.CueGroup
import com.player.R
import com.player.ui.ControlLayer
import com.player.ui.common.menu.MenuItem
import com.player.ui.common.menu.MenuOverlayView
import com.player.ui.controls.NativeButton
import com.player.ui.controls.NativeButtonSize
import com.player.ui.controls.NativeButtonStyle
import org.junit.Assert.assertEquals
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
class VideoSurfaceContainerTest {

    private lateinit var activity: Activity
    private lateinit var container: VideoSurfaceContainer

    @Before
    fun setUp() {
        activity = Robolectric.buildActivity(Activity::class.java).setup().get()
        container = VideoSurfaceContainer(activity)
    }

    @Test
    fun `fit cover and stretch resize modes position surfaceView accurately`() {
        container.updateVideoSize(VideoSize(1920, 1080))
        val wSpec = View.MeasureSpec.makeMeasureSpec(1000, View.MeasureSpec.EXACTLY)
        val hSpec = View.MeasureSpec.makeMeasureSpec(1000, View.MeasureSpec.EXACTLY)

        // 1. FIT (letterboxed 16:9 inside 1000x1000 -> 1000x563 centered vertically)
        container.setResizeMode("fit")
        container.measure(wSpec, hSpec)
        container.layout(0, 0, 1000, 1000)
        assertEquals(1000, container.surfaceView.measuredWidth)
        assertEquals(563, container.surfaceView.measuredHeight)
        assertEquals(0, container.surfaceView.left)
        assertEquals((1000 - 563) / 2, container.surfaceView.top)

        // 2. COVER (center-cropped 16:9 filling 1000x1000 -> 1778x1000 centered horizontally)
        container.setResizeMode("cover")
        container.measure(wSpec, hSpec)
        container.layout(0, 0, 1000, 1000)
        assertEquals(1778, container.surfaceView.measuredWidth)
        assertEquals(1000, container.surfaceView.measuredHeight)
        assertEquals((1000 - 1778) / 2, container.surfaceView.left)
        assertEquals(0, container.surfaceView.top)

        // 3. STRETCH (exact container fill)
        container.setResizeMode("stretch")
        container.measure(wSpec, hSpec)
        container.layout(0, 0, 1000, 1000)
        assertEquals(1000, container.surfaceView.width)
        assertEquals(1000, container.surfaceView.height)
    }

    @Test
    fun `Rule 5 VideoSurfaceContainer outer frame matches ControlLayer across resize modes`() {
        val host = FrameLayout(activity)
        val controlLayer = ControlLayer(activity)
        host.addView(container, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))
        host.addView(controlLayer, FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, FrameLayout.LayoutParams.MATCH_PARENT))
        activity.setContentView(host)

        container.updateVideoSize(VideoSize(1920, 1080))
        container.setResizeMode("cover")

        host.measure(
            View.MeasureSpec.makeMeasureSpec(1080, View.MeasureSpec.EXACTLY),
            View.MeasureSpec.makeMeasureSpec(720, View.MeasureSpec.EXACTLY)
        )
        host.layout(0, 0, 1080, 720)

        assertEquals(controlLayer.left, container.left)
        assertEquals(controlLayer.top, container.top)
        assertEquals(controlLayer.width, container.width)
        assertEquals(controlLayer.height, container.height)
    }

    @Test
    fun `updateCues shows multi-line subtitle text and clearCues hides overlay`() {
        container.measure(
            View.MeasureSpec.makeMeasureSpec(1080, View.MeasureSpec.EXACTLY),
            View.MeasureSpec.makeMeasureSpec(608, View.MeasureSpec.EXACTLY)
        )
        container.layout(0, 0, 1080, 608)
        assertEquals(View.GONE, container.subtitleTextView.visibility)

        val cue1 = Cue.Builder().setText("First cue line").build()
        val cue2 = Cue.Builder().setText("Second cue line").build()
        container.updateCues(CueGroup(listOf(cue1, cue2), 0L))
        shadowOf(Looper.getMainLooper()).idle()

        assertEquals(View.VISIBLE, container.subtitleTextView.visibility)
        assertEquals("First cue line\nSecond cue line", container.subtitleTextView.text.toString())
        assertTrue(container.subtitleTextView.width > 0)

        container.clearCues()
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(View.GONE, container.subtitleTextView.visibility)
        assertEquals("", container.subtitleTextView.text.toString())
    }

    @Test
    fun `NativeButton setImageResource hides badge and backs MenuOverlayView directly`() {
        val btn = NativeButton(activity).apply {
            buttonSize = NativeButtonSize.SMALL
            buttonStyle = NativeButtonStyle.CLEAR
            setBadgeText("HD")
        }
        assertEquals(View.VISIBLE, btn.badgeTextView.visibility)

        btn.setImageResource(R.drawable.ic_arrow_back)
        assertEquals(View.GONE, btn.badgeTextView.visibility)

        val menu = MenuOverlayView(activity)
        val host = FrameLayout(activity)
        host.addView(menu)
        activity.setContentView(host)
        menu.show(
            host,
            listOf(MenuItem(id = "speed", title = "Playback Speed", subtitle = "1x", iconRes = R.drawable.ic_speed)),
            title = "Settings"
        )
        shadowOf(Looper.getMainLooper()).idleFor(300, TimeUnit.MILLISECONDS)
        assertTrue(menu.isPresented)
    }
}
