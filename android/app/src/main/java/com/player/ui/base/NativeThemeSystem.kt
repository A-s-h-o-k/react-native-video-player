package com.player.ui.base

import android.graphics.Color
import org.json.JSONObject

/**
 * Centralized design tokens and theme engine for native video player components on Android.
 */
open class NativeThemeSystem {

    /** Brand accent highlight color (thumb, progress, focus rings) */
    open var accentColor: Int = Color.parseColor("#E50914") // Netflix Red

    /** Background timeline track color */
    open var trackColor: Int = Color.parseColor("#40FFFFFF") // 25% white

    /** Buffered network chunks color */
    open var bufferColor: Int = Color.parseColor("#73FFFFFF") // 45% white

    /** Semi-transparent control button background */
    open var controlBackgroundColor: Int = Color.parseColor("#8C000000") // 55% black

    /** Primary text and icon tint */
    open var textColor: Int = Color.WHITE

    /** Secondary / muted text color */
    open var secondaryTextColor: Int = Color.parseColor("#B3FFFFFF") // 70% white

    /** Base corner radius in dp */
    open var cornerRadiusDp: Float = 8f

    /** Scale factor on user press (default: 0.92) */
    open var pressScale: Float = 0.92f

    /** Scale factor when focused on Android TV (default: 1.15) */
    open var focusScale: Float = 1.15f

    /** Minimum Material touch target in dp (default: 48dp) */
    open var minimumTouchTargetDp: Int = 48

    fun copy(): NativeThemeSystem {
        return NativeThemeSystem().also { clone ->
            clone.accentColor = accentColor
            clone.trackColor = trackColor
            clone.bufferColor = bufferColor
            clone.controlBackgroundColor = controlBackgroundColor
            clone.textColor = textColor
            clone.secondaryTextColor = secondaryTextColor
            clone.cornerRadiusDp = cornerRadiusDp
            clone.pressScale = pressScale
            clone.focusScale = focusScale
            clone.minimumTouchTargetDp = minimumTouchTargetDp
        }
    }

    /** Updates tokens from a JSON object (from Fabric props or player-theme.json) */
    open fun updateFromJsonObject(json: JSONObject?) {
        if (json == null) return
        val themeObj = if (json.has("theme")) json.optJSONObject("theme") ?: json else json

        if (themeObj.has("accentColor")) parseColorSafe(themeObj.optString("accentColor"))?.let { accentColor = it }
        if (themeObj.has("trackColor")) parseColorSafe(themeObj.optString("trackColor"))?.let { trackColor = it }
        if (themeObj.has("bufferColor")) parseColorSafe(themeObj.optString("bufferColor"))?.let { bufferColor = it }
        if (themeObj.has("controlBackgroundColor")) parseColorSafe(themeObj.optString("controlBackgroundColor"))?.let { controlBackgroundColor = it }
        if (themeObj.has("textColor")) parseColorSafe(themeObj.optString("textColor"))?.let { textColor = it }
        if (themeObj.has("secondaryTextColor")) parseColorSafe(themeObj.optString("secondaryTextColor"))?.let { secondaryTextColor = it }

        if (themeObj.has("cornerRadius")) cornerRadiusDp = themeObj.optDouble("cornerRadius", 8.0).toFloat()
        if (themeObj.has("pressScale")) pressScale = themeObj.optDouble("pressScale", 0.92).toFloat()
        if (themeObj.has("focusScale")) focusScale = themeObj.optDouble("focusScale", 1.15).toFloat()
    }

    open fun resetToDefaults() {
        accentColor = Color.parseColor("#E50914")
        trackColor = Color.parseColor("#40FFFFFF")
        bufferColor = Color.parseColor("#73FFFFFF")
        controlBackgroundColor = Color.parseColor("#8C000000")
        textColor = Color.WHITE
        secondaryTextColor = Color.parseColor("#B3FFFFFF")
        cornerRadiusDp = 8f
        pressScale = 0.92f
        focusScale = 1.15f
        minimumTouchTargetDp = 48
    }

    companion object : NativeThemeSystem() {
        fun parseColorSafe(colorStr: String?): Int? {
        if (colorStr.isNullOrBlank()) return null
        val trimmed = colorStr.trim()
        val lower = trimmed.lowercase()
        if (lower.startsWith("rgba(") || lower.startsWith("rgb(")) {
            val start = lower.indexOf('(')
            val end = lower.lastIndexOf(')')
            if (start != -1 && end > start) {
                val parts = lower.substring(start + 1, end).split(',').map { it.trim() }
                if (parts.size >= 3) {
                    val r = (parts[0].toFloatOrNull() ?: 0f).toInt().coerceIn(0, 255)
                    val g = (parts[1].toFloatOrNull() ?: 0f).toInt().coerceIn(0, 255)
                    val b = (parts[2].toFloatOrNull() ?: 0f).toInt().coerceIn(0, 255)
                    val a = if (parts.size >= 4) {
                        ((parts[3].toFloatOrNull() ?: 1f) * 255f).toInt().coerceIn(0, 255)
                    } else 255
                    return Color.argb(a, r, g, b)
                }
            }
            return null
        }
        if (trimmed.startsWith("#")) {
            val hex = trimmed.substring(1)
            if (hex.length == 3) {
                val expanded = buildString {
                    hex.forEach { ch -> append(ch).append(ch) }
                }
                return try { Color.parseColor("#$expanded") } catch (_: Exception) { null }
            }
            // Standardize #RRGGBBAA (matching CSS / iOS / build-layout.js) to Android ARGB
            if (hex.length == 8) {
                val num = hex.toLongOrNull(16) ?: return null
                val r = ((num shr 24) and 0xFF).toInt()
                val g = ((num shr 16) and 0xFF).toInt()
                val b = ((num shr 8) and 0xFF).toInt()
                val a = (num and 0xFF).toInt()
                return Color.argb(a, r, g, b)
            }
        }
        return try {
            Color.parseColor(trimmed)
        } catch (_: Exception) {
            null
        }
    }
    }
}
