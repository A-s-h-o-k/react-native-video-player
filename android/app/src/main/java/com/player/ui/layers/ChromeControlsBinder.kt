package com.player.ui.layers

import android.view.View
import com.player.R
import com.player.ui.layout.NativeLayoutResult

/**
 * Binds and synchronizes navigation/chrome AOT controls (dynamic video title,
 * back button, captions button, and settings button).
 */
class ChromeControlsBinder {

    fun syncTitle(state: ControlLayerState, layout: NativeLayoutResult?) {
        layout?.textLabels.orEmpty().forEach { label ->
            if (label.isDynamicTitle) {
                label.text = state.titleText
            }
        }
    }

    fun syncCustomIcons(state: ControlLayerState, layout: NativeLayoutResult?) {
        val res = layout ?: return
        val backIcon = state.customIcons["back"]
        res.buttonsForAction("player:back").forEach { it.setIconSource(backIcon, R.drawable.ic_arrow_back) }
        val captionsIcon = state.customIcons["captions"]
        res.buttonsForAction("player:captions").forEach {
            it.setIconSource(captionsIcon, android.R.drawable.ic_menu_info_details)
        }
        val settingsIcon = state.customIcons["settings"]
        res.buttonsForAction("player:settings").forEach { it.setIconSource(settingsIcon, R.drawable.ic_settings) }
    }

    fun syncVisibility(state: ControlLayerState, layout: NativeLayoutResult?) {
        val res = layout ?: return
        res.buttonsForAction("player:settings").forEach {
            it.visibility = if (state.showSettingsButton) View.VISIBLE else View.GONE
        }
        res.buttonsForAction("player:captions").forEach {
            it.visibility = if (state.captionsVisible) View.VISIBLE else View.GONE
            it.alpha = if (state.captionsActive) 1.0f else 0.5f
        }
    }
}
