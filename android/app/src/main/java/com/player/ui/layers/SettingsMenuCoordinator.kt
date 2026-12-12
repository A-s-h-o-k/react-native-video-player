package com.player.ui.layers

import android.view.ViewGroup
import com.player.R
import com.player.core.PlayerStateCoordinator
import com.player.ui.common.menu.MenuItem
import com.player.ui.common.menu.MenuOverlayView

/**
 * Constructs playback speed and video aspect ratio option trees for MenuOverlayView.
 */
class SettingsMenuCoordinator(
    private val hostView: ViewGroup,
    private val settingsMenu: MenuOverlayView
) {

    fun present(
        state: ControlLayerState,
        coordinator: PlayerStateCoordinator?,
        onPlaybackRateSelected: ((Float) -> Unit)?,
        onResizeModeSelected: ((String) -> Unit)?
    ) {
        val speeds = listOf(0.5f, 0.75f, 1.0f, 1.25f, 1.5f, 2.0f)
        val speedItems = speeds.map { s ->
            val title = if (Math.abs(s - 1.0f) < 0.01f) "1.0x (Normal)" else "${s}x"
            val isSel = Math.abs(state.currentPlaybackRate - s) < 0.01f
            MenuItem(
                id = "speed_$s",
                title = title,
                isSelected = isSel,
                onSelect = {
                    state.currentPlaybackRate = s
                    coordinator?.requestPlaybackRate(s)
                    onPlaybackRateSelected?.invoke(s)
                }
            )
        }

        val aspectOptions = listOf(
            Pair("contain", "Fit to Screen (Letterbox)"),
            Pair("cover", "Zoom / Fill (Crop)"),
            Pair("stretch", "Stretch to Fill")
        )
        val videoItems = aspectOptions.map { (mode, title) ->
            MenuItem(
                id = mode,
                title = title,
                isSelected = state.currentResizeMode == mode,
                onSelect = {
                    state.currentResizeMode = mode
                    onResizeModeSelected?.invoke(mode)
                }
            )
        }

        val speedSubtitle = if (Math.abs(state.currentPlaybackRate - 1.0f) < 0.01f) {
            "Normal"
        } else {
            "${state.currentPlaybackRate}x"
        }
        val videoSubtitle = when (state.currentResizeMode) {
            "cover" -> "Fill"
            "stretch" -> "Stretch"
            else -> "Fit"
        }

        val rootItems = listOf(
            MenuItem(
                id = "playback_speed",
                title = "Playback Speed",
                subtitle = speedSubtitle,
                iconRes = R.drawable.ic_speed,
                subItems = speedItems
            ),
            MenuItem(
                id = "video_options",
                title = "Video Options",
                subtitle = videoSubtitle,
                iconRes = R.drawable.ic_aspect_ratio,
                subItems = videoItems
            )
        )

        settingsMenu.show(hostView, rootItems, "Settings")
    }
}
