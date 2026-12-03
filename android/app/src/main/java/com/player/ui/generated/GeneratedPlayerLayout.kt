package com.player.ui.generated

import android.content.Context
import android.graphics.Color
import android.view.View
import com.player.ui.base.NativeThemeSystem
import com.player.ui.controls.*
import com.player.ui.layout.NativeLayoutResult

/**
 * AUTO-GENERATED AT BUILD TIME BY scripts/build-layout.js
 * DO NOT EDIT DIRECTLY.
 * Ingests layout JSON at build time to produce 100% native compiled views (0ms parse time).
 */
object GeneratedPlayerLayout {

    fun build(context: Context): NativeLayoutResult {
        // 1. Ingest Theme Tokens into NativeThemeSystem
        applyThemeTokens()

        val controlsById = mutableMapOf<String, View>()
        val buttons = mutableListOf<NativeButton>()
        val scrubbers = mutableListOf<NativeScrubber>()
        val timeLabels = mutableListOf<NativeTimeLabel>()

        // 2. Instantiate View Tree directly in machine code
        val root_column = NativeColumn(context).apply {
            setSpacingDp(8)
            setPaddingDp(16, 16, 16, 16)
        }
        controlsById["root_column"] = root_column
        val top_bar = NativeRow(context).apply {
            setSpacingDp(12)
        }
        controlsById["top_bar"] = top_bar
        root_column.addView(top_bar)
        val top_spacer = NativeSpacer(context)
        controlsById["top_spacer"] = top_spacer
        top_bar.addView(top_spacer)
        val btn_captions = NativeButton(context).apply {
            buttonSize = NativeButtonSize.SMALL
            buttonStyle = NativeButtonStyle.TRANSLUCENT_CIRCLE
            actionIdentifier = "player:captions"
            setIconSource("captions.bubble", com.player.R.drawable.ic_settings)
            contentDescription = "Subtitles and audio"
        }
        controlsById["btn_captions"] = btn_captions
        buttons.add(btn_captions)
        top_bar.addView(btn_captions)
        val btn_settings = NativeButton(context).apply {
            buttonSize = NativeButtonSize.SMALL
            buttonStyle = NativeButtonStyle.TRANSLUCENT_CIRCLE
            actionIdentifier = "player:settings"
            setIconSource("gearshape", com.player.R.drawable.ic_settings)
            contentDescription = "Playback settings"
        }
        controlsById["btn_settings"] = btn_settings
        buttons.add(btn_settings)
        top_bar.addView(btn_settings)
        val center_spacer_top = NativeSpacer(context)
        controlsById["center_spacer_top"] = center_spacer_top
        root_column.addView(center_spacer_top)
        val center_controls = NativeCenterCluster(context).apply {
            setSpacingDp(32)
        }
        controlsById["center_controls"] = center_controls
        root_column.addView(center_controls)
        val btn_rewind = NativeButton(context).apply {
            buttonSize = NativeButtonSize.MEDIUM
            buttonStyle = NativeButtonStyle.TRANSLUCENT_CIRCLE
            actionIdentifier = "player:rewind15"
            setIconSource("gobackward.15", android.R.drawable.ic_menu_rotate)
            contentDescription = "Rewind 15 seconds"
        }
        controlsById["btn_rewind"] = btn_rewind
        buttons.add(btn_rewind)
        center_controls.addView(btn_rewind)
        val btn_play_pause = NativeButton(context).apply {
            buttonSize = NativeButtonSize.LARGE
            buttonStyle = NativeButtonStyle.TRANSLUCENT_CIRCLE
            actionIdentifier = "player:togglePlay"
            setIconSource("play.fill", android.R.drawable.ic_menu_rotate)
            contentDescription = "Play or pause video"
        }
        controlsById["btn_play_pause"] = btn_play_pause
        buttons.add(btn_play_pause)
        center_controls.addView(btn_play_pause)
        val btn_forward = NativeButton(context).apply {
            buttonSize = NativeButtonSize.MEDIUM
            buttonStyle = NativeButtonStyle.TRANSLUCENT_CIRCLE
            actionIdentifier = "player:forward15"
            setIconSource("goforward.15", android.R.drawable.ic_menu_rotate)
            contentDescription = "Forward 15 seconds"
        }
        controlsById["btn_forward"] = btn_forward
        buttons.add(btn_forward)
        center_controls.addView(btn_forward)
        val center_spacer_bottom = NativeSpacer(context)
        controlsById["center_spacer_bottom"] = center_spacer_bottom
        root_column.addView(center_spacer_bottom)
        val bottom_bar = NativeRow(context).apply {
            setSpacingDp(12)
        }
        controlsById["bottom_bar"] = bottom_bar
        root_column.addView(bottom_bar)
        val label_current_time = NativeTimeLabel(context).apply {
            mode = NativeTimeLabelMode.ELAPSED
            tapToToggle = true
        }
        controlsById["label_current_time"] = label_current_time
        timeLabels.add(label_current_time)
        bottom_bar.addView(label_current_time)
        val timeline_scrubber = NativeScrubber(context)
        controlsById["timeline_scrubber"] = timeline_scrubber
        scrubbers.add(timeline_scrubber)
        bottom_bar.addView(timeline_scrubber)
        val label_duration = NativeTimeLabel(context).apply {
            mode = NativeTimeLabelMode.DURATION
            tapToToggle = false
        }
        controlsById["label_duration"] = label_duration
        timeLabels.add(label_duration)
        bottom_bar.addView(label_duration)
        val btn_fullscreen = NativeButton(context).apply {
            buttonSize = NativeButtonSize.SMALL
            buttonStyle = NativeButtonStyle.CLEAR
            actionIdentifier = "player:fullscreen"
            setIconSource("arrow.up.left.and.arrow.down.right", com.player.R.drawable.ic_aspect_ratio)
            contentDescription = "Toggle fullscreen"
        }
        controlsById["btn_fullscreen"] = btn_fullscreen
        buttons.add(btn_fullscreen)
        bottom_bar.addView(btn_fullscreen)

        return NativeLayoutResult(
            rootView = root_column,
            controlsById = controlsById,
            buttons = buttons,
            scrubbers = scrubbers,
            timeLabels = timeLabels
        )
    }

    private fun applyThemeTokens() {
        NativeThemeSystem.accentColor = Color.argb(255, 229, 9, 20)
        NativeThemeSystem.trackColor = Color.argb(64, 255, 255, 255)
        NativeThemeSystem.bufferColor = Color.argb(115, 255, 255, 255)
        NativeThemeSystem.controlBackgroundColor = Color.argb(140, 0, 0, 0)
        NativeThemeSystem.textColor = Color.argb(255, 255, 255, 255)
        NativeThemeSystem.cornerRadiusDp = 8.0f
        NativeThemeSystem.pressScale = 0.92f
        NativeThemeSystem.focusScale = 1.15f
    }
}
