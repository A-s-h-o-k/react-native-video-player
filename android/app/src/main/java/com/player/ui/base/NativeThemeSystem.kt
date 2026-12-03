package com.player.ui.base

import android.graphics.Color
import org.json.JSONObject

/**
 * Centralized design tokens and theme engine for native video player components on Android.
 */
object NativeThemeSystem {

    /** Brand accent highlight color (thumb, progress, focus rings) */
    var accentColor: Int = Color.parseColor("#E50914") // Netflix Red

    /** Background timeline track color */
    var trackColor: Int = Color.parseColor("#40FFFFFF") // 25% white

    /** Buffered network chunks color */
    var bufferColor: Int = Color.parseColor("#73FFFFFF") // 45% white

    /** Semi-transparent control button background */
    var controlBackgroundColor: Int = Color.parseColor("#8C000000") // 55% black

    /** Primary text and icon tint */
    var textColor: Int = Color.WHITE

    /** Secondary / muted text color */
    var secondaryTextColor: Int = Color.parseColor("#B3FFFFFF") // 70% white

    /** Base corner radius in dp */
    var cornerRadiusDp: Float = 8f

    /** Scale factor on user press (default: 0.92) */
    var pressScale: Float = 0.92f

    /** Scale factor when focused on Android TV (default: 1.15) */
    var focusScale: Float = 1.15f

    /** Minimum Material touch target in dp (default: 48dp) */
    var minimumTouchTargetDp: Int = 48

    /** Updates tokens from a JSON object (from Fabric props or player-theme.json) */
    fun updateFromJsonObject(json: JSONObject?) {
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

    fun resetToDefaults() {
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

    private fun parseColorSafe(colorStr: String?): Int? {
        if (colorStr.isNullOrBlank()) return null
        return try {
            Color.parseColor(colorStr.trim())
        } catch (_: Exception) {
            null
        }
    }
}
