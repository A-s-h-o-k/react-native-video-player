package com.player.core

/**
 * Pure Kotlin state tracker that deduplicates lifecycle events (`onLoad`, `onBuffer`, `onEnd`,
 * and `onProgress`) across source changes, buffering transitions, looping, and replay.
 */
class PlaybackEventTracker {
    var hasEmittedLoad: Boolean = false
        private set
    private var lastEmittedBuffering: Boolean = false
    private var hasEmittedEnd: Boolean = false

    /** Resets per-source event tracking when loading a new media URL. */
    fun resetForNewSource() {
        hasEmittedLoad = false
        lastEmittedBuffering = false
        hasEmittedEnd = false
    }

    /** Marks the current source loaded and returns true only on the first ready notification. */
    fun consumeLoadReady(): Boolean {
        if (hasEmittedLoad) return false
        hasEmittedLoad = true
        return true
    }

    /**
     * Evaluates [newState] and returns the updated `isBuffering` flag only on state change,
     * or null when buffering status has not changed.
     */
    fun consumeBufferTransition(newState: PlaybackState): Boolean? {
        val isNowBuffering = (newState == PlaybackState.Buffering)
        if (isNowBuffering == lastEmittedBuffering) return null
        lastEmittedBuffering = isNowBuffering
        return isNowBuffering
    }

    /**
     * Evaluates [newState] and returns true once when playback reaches [PlaybackState.Ended]
     * without looping; automatically re-arms after seeking or replaying.
     */
    fun consumeEndTransition(newState: PlaybackState, isLooping: Boolean): Boolean {
        if (newState != PlaybackState.Ended) {
            hasEmittedEnd = false
            return false
        }
        if (isLooping || hasEmittedEnd) {
            return false
        }
        hasEmittedEnd = true
        return true
    }

    /** Filters initial `(0.0, 0.0)` reset ticks while permitting live streams and seek-to-zero. */
    fun shouldEmitProgress(currentTime: Double, duration: Double): Boolean =
        currentTime > 0.0 || duration > 0.0
}
