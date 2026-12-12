package com.player.ui.layers

import android.view.View
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import com.player.R
import com.player.core.PlayerStateCoordinator
import com.player.ui.layout.NativeLayoutResult

/**
 * Binds and synchronizes playback-related AOT controls (play/pause/replay, rewind,
 * fast-forward, skip intervals, and mute toggle).
 */
class PlaybackControlsBinder {

    fun syncPlayState(state: ControlLayerState, layout: NativeLayoutResult?) {
        val buttons = layout?.buttonsForAction("player:togglePlay").orEmpty()
        buttons.forEach { btn ->
            when {
                state.isEnded -> {
                    btn.setIconSource(state.customIcons["replay"], R.drawable.ic_replay)
                    btn.configureAccessibility("Replay", "Replays video from the beginning")
                }
                state.isPlaying -> {
                    btn.setIconSource(state.customIcons["pause"], android.R.drawable.ic_media_pause)
                    btn.configureAccessibility("Pause", "Pauses video playback")
                }
                else -> {
                    btn.setIconSource(state.customIcons["play"], android.R.drawable.ic_media_play)
                    btn.configureAccessibility("Play", "Resumes video playback")
                }
            }
        }
    }

    fun syncSkipControls(state: ControlLayerState, layout: NativeLayoutResult?) {
        val sec = if (state.skipIntervalSeconds > 0) state.skipIntervalSeconds else 15
        layout?.buttonsForAction("player:rewind15").orEmpty().forEach { btn ->
            btn.setIconSource(state.customIcons["rewind"], android.R.drawable.ic_media_rew)
            btn.configureAccessibility("Rewind $sec seconds", "Seeks backward by $sec seconds")
        }
        layout?.buttonsForAction("player:forward15").orEmpty().forEach { btn ->
            btn.setIconSource(state.customIcons["forward"], android.R.drawable.ic_media_ff)
            btn.configureAccessibility("Fast forward $sec seconds", "Seeks forward by $sec seconds")
        }
    }

    fun syncMuteControls(state: ControlLayerState, layout: NativeLayoutResult?) {
        layout?.buttonsForAction("player:toggleMute").orEmpty().forEach { btn ->
            if (state.isMuted) {
                btn.setIconSource(state.customIcons["mute"], R.drawable.ic_volume_off)
                btn.configureAccessibility("Unmute", "Restores audio playback")
            } else {
                btn.setIconSource(state.customIcons["unmute"], R.drawable.ic_volume_up)
                btn.configureAccessibility("Mute", "Mutes audio playback")
            }
        }
    }

    fun syncVisibility(state: ControlLayerState, layout: NativeLayoutResult?) {
        layout?.buttonsForAction("player:rewind15").orEmpty().forEach {
            it.visibility = if (state.showRewindButton) View.VISIBLE else View.GONE
        }
        layout?.buttonsForAction("player:forward15").orEmpty().forEach {
            it.visibility = if (state.showForwardButton) View.VISIBLE else View.GONE
        }
        layout?.buttonsForAction("player:togglePlay").orEmpty().forEach {
            it.visibility = if (state.showPlayPauseButton) View.VISIBLE else View.GONE
        }
    }

    fun triggerTogglePlayPause(
        state: ControlLayerState,
        coordinator: PlayerStateCoordinator?,
        player: ExoPlayer?
    ) {
        coordinator?.let {
            it.requestTogglePlayPause()
        } ?: togglePlayPauseFallback(player)
        if (state.isEnded && coordinator == null) {
            state.isEnded = false
        }
    }

    fun triggerStepSeek(
        deltaSeconds: Int,
        state: ControlLayerState,
        coordinator: PlayerStateCoordinator?,
        player: ExoPlayer?
    ) {
        val absDelta = if (deltaSeconds < 0) -deltaSeconds else deltaSeconds
        val effective = if (absDelta > 0) absDelta else state.skipIntervalSeconds
        val signedDelta = if (deltaSeconds < 0) -effective else effective
        coordinator?.let {
            it.requestStepSeek(signedDelta.toDouble())
        } ?: player?.let { p ->
            val maxDur = p.duration.coerceAtLeast(0L)
            val target = (p.currentPosition + signedDelta * 1000L).coerceIn(0L, maxDur)
            p.seekTo(target)
        }
    }

    fun triggerToggleMute(
        state: ControlLayerState,
        layout: NativeLayoutResult?,
        coordinator: PlayerStateCoordinator?,
        player: ExoPlayer?
    ) {
        val targetMuted = !state.isMuted
        state.isMuted = targetMuted
        coordinator?.let {
            it.requestMute(targetMuted)
        } ?: player?.let { p ->
            p.volume = if (targetMuted) 0f else 1f
        }
        syncMuteControls(state, layout)
    }

    private fun togglePlayPauseFallback(player: ExoPlayer?) {
        val p = player ?: return
        if (p.isPlaying) {
            p.pause()
        } else {
            if (p.playbackState == Player.STATE_ENDED || (p.duration > 0 && p.currentPosition >= p.duration)) {
                p.seekTo(0L)
            }
            p.play()
        }
    }
}
