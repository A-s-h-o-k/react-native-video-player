package com.player.ui.layout

import android.view.View
import com.player.ui.base.NativeThemeSystem
import com.player.ui.controls.NativeButton
import com.player.ui.controls.NativeScrubber
import com.player.ui.controls.NativeTextLabel
import com.player.ui.controls.NativeTimeLabel

/**
 * Lightweight layout result container produced by build-time AOT `GeneratedPlayerLayout`.
 * Contains the root view tree and indexed O(1) control lookups.
 */
data class NativeLayoutResult(
    val rootView: View,
    val controlsById: Map<String, View>,
    val buttons: List<NativeButton>,
    val scrubbers: List<NativeScrubber>,
    val timeLabels: List<NativeTimeLabel>,
    val textLabels: List<NativeTextLabel> = emptyList(),
    val buttonsByAction: Map<String, List<NativeButton>> = groupButtonsByAction(buttons),
    val theme: NativeThemeSystem = NativeThemeSystem.copy()
) {
    @Suppress("UNCHECKED_CAST")
    fun <T : View> getControl(id: String): T? = controlsById[id] as? T

    fun buttonsForAction(action: String): List<NativeButton> = buttonsByAction[action].orEmpty()

    companion object {
        fun groupButtonsByAction(buttons: List<NativeButton>): Map<String, List<NativeButton>> {
            val grouped = LinkedHashMap<String, MutableList<NativeButton>>()
            buttons.forEach { btn ->
                val action = btn.actionIdentifier
                if (!action.isNullOrEmpty()) {
                    grouped.getOrPut(action) { mutableListOf() }.add(btn)
                }
            }
            return grouped
        }
    }
}
