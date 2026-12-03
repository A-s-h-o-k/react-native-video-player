package com.player.core

import android.app.Application
import com.facebook.react.bridge.BridgeReactContext
import com.player.ReactVideoPlayerManager
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(application = Application::class, sdk = [34])
class PlaybackEventTrackerAndManagerTest {

    @Test
    fun `ReactVideoPlayerManager registers all lifecycle bubbling and direct events`() {
        val reactContext = BridgeReactContext(RuntimeEnvironment.getApplication())
        val manager = ReactVideoPlayerManager(reactContext)
        val bubbling = manager.exportedCustomBubblingEventTypeConstants
        val direct = manager.exportedCustomDirectEventTypeConstants

        val requiredEvents = listOf(
            "onFullscreenChange",
            "onVideoError",
            "onProgress",
            "onLoad",
            "onBuffer",
            "onEnd",
            "onPlaybackRateChange",
            "onUnsupportedVideo"
        )
        requiredEvents.forEach { eventName ->
            assertTrue("Missing bubbling event registration: $eventName", bubbling.containsKey(eventName))
        }

        val requiredDirectEvents = listOf(
            "onVideoError",
            "onProgress",
            "onLoad",
            "onBuffer",
            "onEnd",
            "onPlaybackRateChange",
            "onUnsupportedVideo"
        )
        requiredDirectEvents.forEach { eventName ->
            assertTrue("Missing direct event registration: $eventName", direct.containsKey(eventName))
        }

        @Suppress("UNCHECKED_CAST")
        val endConfig = bubbling["onEnd"] as? Map<String, Map<String, String>>
        assertNotNull(endConfig)
        assertEquals("onEnd", endConfig?.get("phasedRegistrationNames")?.get("bubbled"))
    }

    @Test
    fun `consumeLoadReady fires once per source and resets cleanly`() {
        val tracker = PlaybackEventTracker()
        assertTrue(tracker.consumeLoadReady())
        assertFalse(tracker.consumeLoadReady())

        tracker.resetForNewSource()
        assertTrue(tracker.consumeLoadReady())
    }

    @Test
    fun `consumeBufferTransition deduplicates state changes`() {
        val tracker = PlaybackEventTracker()
        assertNull(tracker.consumeBufferTransition(PlaybackState.Loading))
        assertNull(tracker.consumeBufferTransition(PlaybackState.Playing))

        assertEquals(true, tracker.consumeBufferTransition(PlaybackState.Buffering))
        assertNull(tracker.consumeBufferTransition(PlaybackState.Buffering))
        assertEquals(false, tracker.consumeBufferTransition(PlaybackState.Playing))
        assertNull(tracker.consumeBufferTransition(PlaybackState.Paused))

        assertEquals(true, tracker.consumeBufferTransition(PlaybackState.Buffering))
        tracker.resetForNewSource()
        assertEquals(true, tracker.consumeBufferTransition(PlaybackState.Buffering))
    }

    @Test
    fun `consumeEndTransition guards loop and replay transitions`() {
        val tracker = PlaybackEventTracker()

        // Suppress onEnd while looping
        assertFalse(tracker.consumeEndTransition(PlaybackState.Ended, isLooping = true))

        // Emit once when not looping
        assertTrue(tracker.consumeEndTransition(PlaybackState.Ended, isLooping = false))
        assertFalse(tracker.consumeEndTransition(PlaybackState.Ended, isLooping = false))

        // Re-arm when playback leaves Ended (seek/replay)
        assertFalse(tracker.consumeEndTransition(PlaybackState.Playing, isLooping = false))
        assertTrue(tracker.consumeEndTransition(PlaybackState.Ended, isLooping = false))
    }

    @Test
    fun `shouldEmitProgress ignores initial zero ticks while allowing live and seek zero`() {
        val tracker = PlaybackEventTracker()
        assertFalse(tracker.shouldEmitProgress(0.0, 0.0))
        assertFalse(tracker.shouldEmitProgress(Double.NaN, 0.0))
        assertTrue(tracker.shouldEmitProgress(0.0, 120.0))
        assertTrue(tracker.shouldEmitProgress(12.5, 0.0))
        assertTrue(tracker.shouldEmitProgress(5.0, 120.0))
    }
}
