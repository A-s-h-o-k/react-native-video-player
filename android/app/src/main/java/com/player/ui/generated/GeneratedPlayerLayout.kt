package com.player.ui.generated

import android.content.Context
import android.graphics.Color
import android.view.Gravity
import android.view.View
import android.widget.LinearLayout
import com.player.ui.base.NativeThemeSystem
import com.player.ui.controls.NativeButton
import com.player.ui.controls.NativeButtonSize
import com.player.ui.controls.NativeButtonStyle
import com.player.ui.controls.NativeCenterCluster
import com.player.ui.controls.NativeColumn
import com.player.ui.controls.NativeRow
import com.player.ui.controls.NativeScrubber
import com.player.ui.controls.NativeSpacer
import com.player.ui.controls.NativeTextLabel
import com.player.ui.controls.NativeTimeLabel
import com.player.ui.controls.NativeTimeLabelMode
import com.player.ui.layout.NativeLayoutResult

/**
 * AUTO-GENERATED AT BUILD TIME BY scripts/build-layout.js
 * DO NOT EDIT DIRECTLY.
 * Ingests default and custom layout JSON at build time to produce 100% native compiled views (0ms parse time).
 */
object GeneratedPlayerLayout {

    const val HAS_CUSTOM_LAYOUT_OVERRIDE: Boolean = false

    fun build(context: Context): NativeLayoutResult = buildCustom(context)

    fun buildDefault(context: Context): NativeLayoutResult {
        applyDefaultThemeTokens()

        val controlsById = mutableMapOf<String, View>()
        val buttons = mutableListOf<NativeButton>()
        val scrubbers = mutableListOf<NativeScrubber>()
        val timeLabels = mutableListOf<NativeTimeLabel>()
        val textLabels = mutableListOf<NativeTextLabel>()

        val node_1_root_column = NativeColumn(context).apply {
            setSpacingDp(8)
            setPaddingDp(16, 8, 16, 8)
        }
        controlsById["root_column"] = node_1_root_column
        val node_2_top_bar = NativeRow(context).apply {
            setSpacingDp(12)
            gravity = Gravity.CENTER_VERTICAL
        }
        controlsById["top_bar"] = node_2_top_bar
        node_1_root_column.addView(node_2_top_bar, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))
        val node_3_btn_back = NativeButton(context).apply {
            buttonSize = NativeButtonSize.SMALL
            buttonStyle = NativeButtonStyle.TRANSLUCENT_CIRCLE
            controlIdentifier = "btn_back"
            actionIdentifier = "player:back"
            setIconSource("chevron.backward", com.player.R.drawable.ic_arrow_back)
            configureAccessibility("Back", "Navigates back or exits fullscreen")
        }
        controlsById["btn_back"] = node_3_btn_back
        buttons.add(node_3_btn_back)
        node_2_top_bar.addView(node_3_btn_back, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
        val node_4_video_title = NativeTextLabel(context).apply {
            isDynamicTitle = true
            fontSizeSp = 15.0f
            maxLinesCount = 1
        }
        controlsById["video_title"] = node_4_video_title
        textLabels.add(node_4_video_title)
        node_2_top_bar.addView(node_4_video_title, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1.0f))
        val node_5_btn_captions = NativeButton(context).apply {
            buttonSize = NativeButtonSize.SMALL
            buttonStyle = NativeButtonStyle.TRANSLUCENT_CIRCLE
            controlIdentifier = "btn_captions"
            actionIdentifier = "player:captions"
            setIconSource("captions.bubble", android.R.drawable.ic_menu_info_details)
            configureAccessibility("Audio and subtitles", "Selects audio tracks and subtitles")
        }
        controlsById["btn_captions"] = node_5_btn_captions
        buttons.add(node_5_btn_captions)
        node_2_top_bar.addView(node_5_btn_captions, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
        val node_6_btn_settings = NativeButton(context).apply {
            buttonSize = NativeButtonSize.SMALL
            buttonStyle = NativeButtonStyle.TRANSLUCENT_CIRCLE
            controlIdentifier = "btn_settings"
            actionIdentifier = "player:settings"
            setIconSource("gearshape", com.player.R.drawable.ic_settings)
            configureAccessibility("Settings", "Adjusts playback speed and video quality")
        }
        controlsById["btn_settings"] = node_6_btn_settings
        buttons.add(node_6_btn_settings)
        node_2_top_bar.addView(node_6_btn_settings, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
        val node_7_center_spacer_top = NativeSpacer(context)
        controlsById["center_spacer_top"] = node_7_center_spacer_top
        node_1_root_column.addView(node_7_center_spacer_top, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1.0f))
        val node_8_center_controls = NativeCenterCluster(context).apply {
            setSpacingDp(32)
        }
        controlsById["center_controls"] = node_8_center_controls
        node_1_root_column.addView(node_8_center_controls, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply { gravity = Gravity.CENTER_HORIZONTAL })
        val node_9_btn_rewind = NativeButton(context).apply {
            buttonSize = NativeButtonSize.MEDIUM
            buttonStyle = NativeButtonStyle.TRANSLUCENT_CIRCLE
            controlIdentifier = "btn_rewind"
            actionIdentifier = "player:rewind15"
            setIconSource("gobackward.15", android.R.drawable.ic_media_rew)
            configureAccessibility("Rewind 15 seconds", "Seeks backward")
        }
        controlsById["btn_rewind"] = node_9_btn_rewind
        buttons.add(node_9_btn_rewind)
        node_8_center_controls.addView(node_9_btn_rewind, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
        val node_10_btn_play_pause = NativeButton(context).apply {
            buttonSize = NativeButtonSize.LARGE
            buttonStyle = NativeButtonStyle.TRANSLUCENT_CIRCLE
            controlIdentifier = "btn_play_pause"
            actionIdentifier = "player:togglePlay"
            setIconSource("play.fill", android.R.drawable.ic_media_play)
            configureAccessibility("Play", "Starts video playback")
        }
        controlsById["btn_play_pause"] = node_10_btn_play_pause
        buttons.add(node_10_btn_play_pause)
        node_8_center_controls.addView(node_10_btn_play_pause, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
        val node_11_btn_forward = NativeButton(context).apply {
            buttonSize = NativeButtonSize.MEDIUM
            buttonStyle = NativeButtonStyle.TRANSLUCENT_CIRCLE
            controlIdentifier = "btn_forward"
            actionIdentifier = "player:forward15"
            setIconSource("goforward.15", android.R.drawable.ic_media_ff)
            configureAccessibility("Fast forward 15 seconds", "Seeks forward")
        }
        controlsById["btn_forward"] = node_11_btn_forward
        buttons.add(node_11_btn_forward)
        node_8_center_controls.addView(node_11_btn_forward, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
        val node_12_center_spacer_bottom = NativeSpacer(context)
        controlsById["center_spacer_bottom"] = node_12_center_spacer_bottom
        node_1_root_column.addView(node_12_center_spacer_bottom, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1.0f))
        val node_13_bottom_bar = NativeRow(context).apply {
            setSpacingDp(12)
            gravity = Gravity.CENTER_VERTICAL
        }
        controlsById["bottom_bar"] = node_13_bottom_bar
        node_1_root_column.addView(node_13_bottom_bar, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))
        val node_14_label_current_time = NativeTimeLabel(context).apply {
            mode = NativeTimeLabelMode.ELAPSED
            tapToToggle = true
        }
        controlsById["label_current_time"] = node_14_label_current_time
        timeLabels.add(node_14_label_current_time)
        node_13_bottom_bar.addView(node_14_label_current_time, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
        val node_15_timeline_scrubber = NativeScrubber(context).apply {
        }
        controlsById["timeline_scrubber"] = node_15_timeline_scrubber
        scrubbers.add(node_15_timeline_scrubber)
        node_13_bottom_bar.addView(node_15_timeline_scrubber, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1.0f))
        val node_16_label_duration = NativeTimeLabel(context).apply {
            mode = NativeTimeLabelMode.DURATION
            tapToToggle = false
        }
        controlsById["label_duration"] = node_16_label_duration
        timeLabels.add(node_16_label_duration)
        node_13_bottom_bar.addView(node_16_label_duration, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
        val node_17_btn_fullscreen = NativeButton(context).apply {
            buttonSize = NativeButtonSize.SMALL
            buttonStyle = NativeButtonStyle.TRANSLUCENT_CIRCLE
            controlIdentifier = "btn_fullscreen"
            actionIdentifier = "player:fullscreen"
            setIconSource("arrow.up.left.and.arrow.down.right", com.player.R.drawable.ic_aspect_ratio)
            configureAccessibility("Fullscreen", "Toggles fullscreen display")
        }
        controlsById["btn_fullscreen"] = node_17_btn_fullscreen
        buttons.add(node_17_btn_fullscreen)
        node_13_bottom_bar.addView(node_17_btn_fullscreen, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))

        return NativeLayoutResult(
            rootView = node_1_root_column,
            controlsById = controlsById,
            buttons = buttons,
            scrubbers = scrubbers,
            timeLabels = timeLabels,
            textLabels = textLabels
        )
    }

    fun buildCustom(context: Context): NativeLayoutResult {
        applyCustomThemeTokens()

        val controlsById = mutableMapOf<String, View>()
        val buttons = mutableListOf<NativeButton>()
        val scrubbers = mutableListOf<NativeScrubber>()
        val timeLabels = mutableListOf<NativeTimeLabel>()
        val textLabels = mutableListOf<NativeTextLabel>()

        val node_1_root_column = NativeColumn(context).apply {
            setSpacingDp(8)
            setPaddingDp(16, 8, 16, 8)
        }
        controlsById["root_column"] = node_1_root_column
        val node_2_top_bar = NativeRow(context).apply {
            setSpacingDp(12)
            gravity = Gravity.CENTER_VERTICAL
        }
        controlsById["top_bar"] = node_2_top_bar
        node_1_root_column.addView(node_2_top_bar, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))
        val node_3_btn_back = NativeButton(context).apply {
            buttonSize = NativeButtonSize.SMALL
            buttonStyle = NativeButtonStyle.TRANSLUCENT_CIRCLE
            controlIdentifier = "btn_back"
            actionIdentifier = "player:back"
            setIconSource("chevron.backward", com.player.R.drawable.ic_arrow_back)
            configureAccessibility("Back", "Navigates back or exits fullscreen")
        }
        controlsById["btn_back"] = node_3_btn_back
        buttons.add(node_3_btn_back)
        node_2_top_bar.addView(node_3_btn_back, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
        val node_4_video_title = NativeTextLabel(context).apply {
            isDynamicTitle = true
            fontSizeSp = 15.0f
            maxLinesCount = 1
        }
        controlsById["video_title"] = node_4_video_title
        textLabels.add(node_4_video_title)
        node_2_top_bar.addView(node_4_video_title, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1.0f))
        val node_5_btn_captions = NativeButton(context).apply {
            buttonSize = NativeButtonSize.SMALL
            buttonStyle = NativeButtonStyle.TRANSLUCENT_CIRCLE
            controlIdentifier = "btn_captions"
            actionIdentifier = "player:captions"
            setIconSource("captions.bubble", android.R.drawable.ic_menu_info_details)
            configureAccessibility("Audio and subtitles", "Selects audio tracks and subtitles")
        }
        controlsById["btn_captions"] = node_5_btn_captions
        buttons.add(node_5_btn_captions)
        node_2_top_bar.addView(node_5_btn_captions, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
        val node_6_btn_settings = NativeButton(context).apply {
            buttonSize = NativeButtonSize.SMALL
            buttonStyle = NativeButtonStyle.TRANSLUCENT_CIRCLE
            controlIdentifier = "btn_settings"
            actionIdentifier = "player:settings"
            setIconSource("gearshape", com.player.R.drawable.ic_settings)
            configureAccessibility("Settings", "Adjusts playback speed and video quality")
        }
        controlsById["btn_settings"] = node_6_btn_settings
        buttons.add(node_6_btn_settings)
        node_2_top_bar.addView(node_6_btn_settings, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
        val node_7_center_spacer_top = NativeSpacer(context)
        controlsById["center_spacer_top"] = node_7_center_spacer_top
        node_1_root_column.addView(node_7_center_spacer_top, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1.0f))
        val node_8_center_controls = NativeCenterCluster(context).apply {
            setSpacingDp(32)
        }
        controlsById["center_controls"] = node_8_center_controls
        node_1_root_column.addView(node_8_center_controls, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT).apply { gravity = Gravity.CENTER_HORIZONTAL })
        val node_9_btn_rewind = NativeButton(context).apply {
            buttonSize = NativeButtonSize.MEDIUM
            buttonStyle = NativeButtonStyle.TRANSLUCENT_CIRCLE
            controlIdentifier = "btn_rewind"
            actionIdentifier = "player:rewind15"
            setIconSource("gobackward.15", android.R.drawable.ic_media_rew)
            configureAccessibility("Rewind 15 seconds", "Seeks backward")
        }
        controlsById["btn_rewind"] = node_9_btn_rewind
        buttons.add(node_9_btn_rewind)
        node_8_center_controls.addView(node_9_btn_rewind, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
        val node_10_btn_play_pause = NativeButton(context).apply {
            buttonSize = NativeButtonSize.LARGE
            buttonStyle = NativeButtonStyle.TRANSLUCENT_CIRCLE
            controlIdentifier = "btn_play_pause"
            actionIdentifier = "player:togglePlay"
            setIconSource("play.fill", android.R.drawable.ic_media_play)
            configureAccessibility("Play", "Starts video playback")
        }
        controlsById["btn_play_pause"] = node_10_btn_play_pause
        buttons.add(node_10_btn_play_pause)
        node_8_center_controls.addView(node_10_btn_play_pause, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
        val node_11_btn_forward = NativeButton(context).apply {
            buttonSize = NativeButtonSize.MEDIUM
            buttonStyle = NativeButtonStyle.TRANSLUCENT_CIRCLE
            controlIdentifier = "btn_forward"
            actionIdentifier = "player:forward15"
            setIconSource("goforward.15", android.R.drawable.ic_media_ff)
            configureAccessibility("Fast forward 15 seconds", "Seeks forward")
        }
        controlsById["btn_forward"] = node_11_btn_forward
        buttons.add(node_11_btn_forward)
        node_8_center_controls.addView(node_11_btn_forward, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
        val node_12_center_spacer_bottom = NativeSpacer(context)
        controlsById["center_spacer_bottom"] = node_12_center_spacer_bottom
        node_1_root_column.addView(node_12_center_spacer_bottom, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1.0f))
        val node_13_bottom_bar = NativeRow(context).apply {
            setSpacingDp(12)
            gravity = Gravity.CENTER_VERTICAL
        }
        controlsById["bottom_bar"] = node_13_bottom_bar
        node_1_root_column.addView(node_13_bottom_bar, LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT))
        val node_14_label_current_time = NativeTimeLabel(context).apply {
            mode = NativeTimeLabelMode.ELAPSED
            tapToToggle = true
        }
        controlsById["label_current_time"] = node_14_label_current_time
        timeLabels.add(node_14_label_current_time)
        node_13_bottom_bar.addView(node_14_label_current_time, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
        val node_15_timeline_scrubber = NativeScrubber(context).apply {
        }
        controlsById["timeline_scrubber"] = node_15_timeline_scrubber
        scrubbers.add(node_15_timeline_scrubber)
        node_13_bottom_bar.addView(node_15_timeline_scrubber, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1.0f))
        val node_16_label_duration = NativeTimeLabel(context).apply {
            mode = NativeTimeLabelMode.DURATION
            tapToToggle = false
        }
        controlsById["label_duration"] = node_16_label_duration
        timeLabels.add(node_16_label_duration)
        node_13_bottom_bar.addView(node_16_label_duration, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))
        val node_17_btn_fullscreen = NativeButton(context).apply {
            buttonSize = NativeButtonSize.SMALL
            buttonStyle = NativeButtonStyle.TRANSLUCENT_CIRCLE
            controlIdentifier = "btn_fullscreen"
            actionIdentifier = "player:fullscreen"
            setIconSource("arrow.up.left.and.arrow.down.right", com.player.R.drawable.ic_aspect_ratio)
            configureAccessibility("Fullscreen", "Toggles fullscreen display")
        }
        controlsById["btn_fullscreen"] = node_17_btn_fullscreen
        buttons.add(node_17_btn_fullscreen)
        node_13_bottom_bar.addView(node_17_btn_fullscreen, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))

        return NativeLayoutResult(
            rootView = node_1_root_column,
            controlsById = controlsById,
            buttons = buttons,
            scrubbers = scrubbers,
            timeLabels = timeLabels,
            textLabels = textLabels
        )
    }

    fun applyDefaultThemeTokens() {
        NativeThemeSystem.accentColor = Color.argb(255, 229, 9, 20)
        NativeThemeSystem.trackColor = Color.argb(64, 255, 255, 255)
        NativeThemeSystem.bufferColor = Color.argb(115, 255, 255, 255)
        NativeThemeSystem.controlBackgroundColor = Color.argb(140, 0, 0, 0)
        NativeThemeSystem.textColor = Color.argb(255, 255, 255, 255)
        NativeThemeSystem.cornerRadiusDp = 8.0f
        NativeThemeSystem.pressScale = 0.92f
        NativeThemeSystem.focusScale = 1.15f
    }

    fun applyCustomThemeTokens() {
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
