package com.player.ui.layers

import android.view.View
import com.player.R
import com.player.ui.base.NativeThemeSystem
import com.player.ui.common.menu.MenuOverlayView
import com.player.ui.layout.NativeLayoutResult

/**
 * Binds and synchronizes timeline scrubbers, time labels, buffer bars,
 * theme tokens, slider thumb images, and fullscreen toggle buttons.
 */
class TimelineBinder {

    fun syncThemeTokens(
        state: ControlLayerState,
        layout: NativeLayoutResult?,
        settingsMenu: MenuOverlayView
    ) {
        val theme = (layout?.theme ?: state.baseTheme).copy()
        state.explicitAccentColor?.let { theme.accentColor = it }
        state.explicitTrackColor?.let { theme.trackColor = it }
        state.explicitBufferColor?.let { theme.bufferColor = it }
        state.theme = theme

        settingsMenu.accentColor = theme.accentColor

        val res = layout ?: return
        res.buttons.forEach { it.applyThemeTokens(theme) }
        res.scrubbers.forEach { it.applyThemeTokens(theme) }
        res.timeLabels.forEach { it.applyThemeTokens(theme) }
        res.textLabels.forEach { it.applyThemeTokens(theme) }
    }

    fun syncSliderThumb(state: ControlLayerState, layout: NativeLayoutResult?) {
        val res = layout ?: return
        val thumb = state.customIcons["sliderThumb"]
        res.scrubbers.forEach { it.setCustomThumb(thumb) }
    }

    fun syncFullscreenControls(state: ControlLayerState, layout: NativeLayoutResult?) {
        layout?.buttonsForAction("player:fullscreen").orEmpty().forEach { btn ->
            if (state.isFullscreen) {
                btn.setIconSource(state.customIcons["fullscreenExit"], android.R.drawable.ic_menu_close_clear_cancel)
                btn.configureAccessibility("Exit fullscreen", "Exits fullscreen display")
            } else {
                btn.setIconSource(state.customIcons["fullscreenEnter"], R.drawable.ic_aspect_ratio)
                btn.configureAccessibility("Fullscreen", "Toggles fullscreen display")
            }
        }
    }

    fun syncVisibility(state: ControlLayerState, layout: NativeLayoutResult?) {
        layout?.buttonsForAction("player:fullscreen").orEmpty().forEach {
            it.visibility = if (state.showFullscreenButton) View.VISIBLE else View.GONE
        }
    }

    fun updateTimeLabelsOnly(currentTime: Double, duration: Double, layout: NativeLayoutResult?) {
        layout?.timeLabels.orEmpty().forEach { label ->
            label.updateTime(currentTime, duration)
        }
    }

    fun updateTime(
        currentTime: Double,
        duration: Double,
        state: ControlLayerState,
        layout: NativeLayoutResult?
    ) {
        state.lastCurrentTime = currentTime
        state.lastDuration = duration
        val res = layout ?: return
        res.timeLabels.forEach { label ->
            label.updateTime(currentTime, duration)
        }
        res.scrubbers.forEach { scrubber ->
            scrubber.durationSeconds = duration
            if (!scrubber.isScrubbing) {
                val prog = if (duration > 0.0) (currentTime / duration).toFloat() else 0f
                scrubber.setProgress(prog)
            }
        }
    }

    fun updateBuffer(
        bufferedTime: Double,
        percentage: Double,
        state: ControlLayerState,
        layout: NativeLayoutResult?
    ) {
        state.lastBufferedTime = bufferedTime
        state.lastBufferPct = percentage
        val res = layout ?: return
        val bufProg = when {
            state.lastDuration > 0.0 -> (bufferedTime / state.lastDuration).toFloat().coerceIn(0f, 1f)
            percentage in 0.0..100.0 -> (percentage / 100.0).toFloat().coerceIn(0f, 1f)
            else -> 0f
        }
        res.scrubbers.forEach { scrubber ->
            scrubber.setBufferProgress(bufProg)
        }
    }
}
