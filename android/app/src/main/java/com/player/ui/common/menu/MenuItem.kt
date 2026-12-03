package com.player.ui.common.menu

/**
 * Data model for a single item in the reusable MenuOverlayView.
 */
data class MenuItem(
    val id: String,
    val title: String,
    val subtitle: String? = null,
    val iconRes: Int? = null,
    val isSelected: Boolean = false,
    val subItems: List<MenuItem>? = null,
    val onSelect: ((MenuItem) -> Unit)? = null
)

