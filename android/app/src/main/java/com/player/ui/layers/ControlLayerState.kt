package com.player.ui.layers

import com.player.ui.base.NativeThemeSystem
import com.player.ui.generated.PlayerThemeGenerated

/**
 * Holds cached overlay configuration, playback flags, icons, explicit colors,
 * and last-known media timestamps across AOT template switches.
 */
class ControlLayerState {
    var isPlaying: Boolean = false
    var isEnded: Boolean = false
    var isMuted: Boolean = false
    var isFullscreen: Boolean = false
    var isCustomLayoutEnabled: Boolean = false
    var controlsVisible: Boolean = true
    var controlsAllowed: Boolean = true
    var autoHideTimeoutMs: Long = 5000L

    var lastCurrentTime: Double = 0.0
    var lastDuration: Double = 0.0
    var lastBufferedTime: Double = 0.0
    var lastBufferPct: Double = 0.0

    var titleText: String = ""
    var skipIntervalSeconds: Int = 15
    var showRewindButton: Boolean = true
    var showForwardButton: Boolean = true
    var showPlayPauseButton: Boolean = true
    var showSettingsButton: Boolean = true
    var showFullscreenButton: Boolean = false
    var captionsVisible: Boolean = true
    var captionsActive: Boolean = false

    var currentPlaybackRate: Float = 1.0f
    var currentResizeMode: String = "contain"

    val aotIcons: MutableMap<String, String> = mutableMapOf()
    val customIcons: MutableMap<String, String> = mutableMapOf()
    var aotAccentColor: Int? = null
    var aotTrackColor: Int? = null
    var aotBufferColor: Int? = null
    var explicitAccentColor: Int? = null
    var explicitTrackColor: Int? = null
    var explicitBufferColor: Int? = null
    var baseTheme: NativeThemeSystem = NativeThemeSystem.copy()
    var theme: NativeThemeSystem = baseTheme.copy()

    fun applyAotGeneratedThemeDefaults() {
        autoHideTimeoutMs = PlayerThemeGenerated.AUTO_HIDE_TIMEOUT.toLong()
        if (PlayerThemeGenerated.SKIP_INTERVAL > 0) {
            skipIntervalSeconds = PlayerThemeGenerated.SKIP_INTERVAL
        }
        showRewindButton = PlayerThemeGenerated.SHOW_REWIND_BUTTON
        showForwardButton = PlayerThemeGenerated.SHOW_FORWARD_BUTTON
        showPlayPauseButton = PlayerThemeGenerated.SHOW_PLAY_PAUSE_BUTTON
        showSettingsButton = PlayerThemeGenerated.SHOW_SETTINGS_BUTTON
        showFullscreenButton = PlayerThemeGenerated.SHOW_FULLSCREEN_BUTTON

        if (PlayerThemeGenerated.IS_CUSTOM_THEME) {
            aotAccentColor = NativeThemeSystem.parseColorSafe(PlayerThemeGenerated.ACCENT_COLOR)
            aotTrackColor = NativeThemeSystem.parseColorSafe(PlayerThemeGenerated.TRACK_COLOR)
            aotBufferColor = NativeThemeSystem.parseColorSafe(PlayerThemeGenerated.BUFFER_COLOR)
            explicitAccentColor = aotAccentColor
            explicitTrackColor = aotTrackColor
            explicitBufferColor = aotBufferColor

            val generatedIcons = mapOf(
                "play" to PlayerThemeGenerated.ICON_PLAY,
                "pause" to PlayerThemeGenerated.ICON_PAUSE,
                "replay" to PlayerThemeGenerated.ICON_REPLAY,
                "rewind" to PlayerThemeGenerated.ICON_REWIND,
                "forward" to PlayerThemeGenerated.ICON_FORWARD,
                "mute" to PlayerThemeGenerated.ICON_MUTE,
                "unmute" to PlayerThemeGenerated.ICON_UNMUTE,
                "fullscreenEnter" to PlayerThemeGenerated.ICON_FULLSCREEN_ENTER,
                "fullscreenExit" to PlayerThemeGenerated.ICON_FULLSCREEN_EXIT,
                "sliderThumb" to PlayerThemeGenerated.ICON_SLIDER_THUMB,
                "back" to PlayerThemeGenerated.ICON_BACK,
                "captions" to PlayerThemeGenerated.ICON_CAPTIONS,
                "settings" to PlayerThemeGenerated.ICON_SETTINGS
            )
            generatedIcons.forEach { (key, value) ->
                if (value.isNotEmpty()) {
                    aotIcons[key] = value
                    customIcons[key] = value
                }
            }
        }
    }
}
