package com.player.ui.controls

import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.util.AttributeSet
import android.view.Gravity
import android.widget.TextView
import androidx.core.view.ViewCompat
import com.player.ui.base.NativeBaseControl
import com.player.ui.base.NativeThemeSystem
import kotlin.math.abs

enum class NativeTimeLabelMode {
    ELAPSED,   // "01:23"
    DURATION,  // "12:45"
    REMAINING, // "-04:15"
    COMBINED,  // "01:23 / 12:45"
    LIVE       // "● LIVE"
}

/**
 * Universal zero-jitter timecode label extending NativeBaseControl.
 * Enforces tabular monospaced numerals ('tnum') to guarantee 0px width variance.
 */
class NativeTimeLabel @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0
) : NativeBaseControl(context, attrs, defStyleAttr) {

    val textView: TextView = TextView(context).apply {
        setTextColor(Color.WHITE)
        textSize = 12f
        typeface = Typeface.MONOSPACE
        paint.fontFeatureSettings = "tnum"
        gravity = Gravity.CENTER
        maxLines = 1
        isSingleLine = true
    }

    var mode: NativeTimeLabelMode = NativeTimeLabelMode.ELAPSED
        set(value) {
            if (field != value) {
                field = value
                updateLabelText()
            }
        }

    var currentTimeSeconds: Double = 0.0
        set(value) {
            field = value
            if (!suppressLabelUpdate) updateLabelText()
        }

    var durationSeconds: Double = 0.0
        set(value) {
            field = value
            if (!suppressLabelUpdate) updateLabelText()
        }

    var tapToToggle: Boolean = false

    var fontSizeSp: Float = 12f
        set(value) {
            if (field != value && value > 0f) {
                field = value
                textView.textSize = value
                requestLayout()
            }
        }

    private var cachedText: String = ""
    private var suppressLabelUpdate: Boolean = false

    init {
        enablePressPhysics = false // Labels do not scale on touch

        val params = LayoutParams(
            LayoutParams.WRAP_CONTENT,
            LayoutParams.WRAP_CONTENT,
            Gravity.CENTER
        )
        addView(textView, params)

        setOnClickListener {
            notifyInteractionOccurred()
            if (tapToToggle) {
                mode = when (mode) {
                    NativeTimeLabelMode.ELAPSED -> NativeTimeLabelMode.REMAINING
                    NativeTimeLabelMode.REMAINING -> NativeTimeLabelMode.ELAPSED
                    else -> mode
                }
            }
            onTap?.invoke(this)
        }

        updateLabelText()
        applyThemeTokens(NativeThemeSystem)
    }

    fun updateTime(current: Double, duration: Double) {
        suppressLabelUpdate = true
        currentTimeSeconds = current
        durationSeconds = duration
        suppressLabelUpdate = false
        updateLabelText()
    }

    private fun updateLabelText() {
        val forceHours = (durationSeconds >= 3600.0) || (currentTimeSeconds >= 3600.0)
        var newText = "00:00"
        var spokenValue = ""

        when (mode) {
            NativeTimeLabelMode.ELAPSED -> {
                newText = formatTimecode(currentTimeSeconds, forceHours)
                spokenValue = "${spokenTimeString(currentTimeSeconds)} elapsed"
                contentDescription = "Elapsed playback time"
            }
            NativeTimeLabelMode.DURATION -> {
                if (durationSeconds <= 0.0) {
                    newText = "--:--"
                    spokenValue = "Indefinite duration"
                } else {
                    newText = formatTimecode(durationSeconds, forceHours)
                    spokenValue = "Total duration ${spokenTimeString(durationSeconds)}"
                }
                contentDescription = "Total media duration"
            }
            NativeTimeLabelMode.REMAINING -> {
                if (durationSeconds <= 0.0) {
                    newText = "--:--"
                    spokenValue = "Live stream"
                } else {
                    val remaining = (durationSeconds - currentTimeSeconds).coerceAtLeast(0.0)
                    newText = "-${formatTimecode(remaining, forceHours)}"
                    spokenValue = "${spokenTimeString(remaining)} remaining"
                }
                contentDescription = "Remaining playback time"
            }
            NativeTimeLabelMode.COMBINED -> {
                val curStr = formatTimecode(currentTimeSeconds, forceHours)
                val durStr = if (durationSeconds > 0.0) formatTimecode(durationSeconds, forceHours) else "--:--"
                newText = "$curStr / $durStr"
                spokenValue = "${spokenTimeString(currentTimeSeconds)} of ${spokenTimeString(durationSeconds)}"
                contentDescription = "Playback time"
            }
            NativeTimeLabelMode.LIVE -> {
                if (currentTimeSeconds < 0.0) {
                    val offset = abs(currentTimeSeconds)
                    newText = "● LIVE -${formatTimecode(offset, false)}"
                    spokenValue = "Live broadcast, ${spokenTimeString(offset)} behind live edge"
                } else {
                    newText = "● LIVE"
                    spokenValue = "Live broadcast"
                }
                contentDescription = "Live stream status"
            }
        }

        // Fast string equality check before requesting layout remeasurement
        if (newText != cachedText) {
            val oldLen = cachedText.length
            cachedText = newText
            textView.text = newText
            ViewCompat.setStateDescription(this, spokenValue)

            if (newText.length != oldLen) {
                requestLayout()
            }
        }
    }

    override fun applyThemeTokens(theme: NativeThemeSystem) {
        super.applyThemeTokens(theme)
        when (mode) {
            NativeTimeLabelMode.DURATION -> {
                val r = Color.red(theme.textColor)
                val g = Color.green(theme.textColor)
                val b = Color.blue(theme.textColor)
                textView.setTextColor(Color.argb((255 * 0.7f).toInt(), r, g, b))
            }
            NativeTimeLabelMode.LIVE -> {
                textView.setTextColor(theme.accentColor)
            }
            else -> {
                textView.setTextColor(theme.textColor)
            }
        }
    }

    companion object {
        fun formatTimecode(seconds: Double, forceHours: Boolean): String {
            if (seconds.isNaN() || seconds < 0) return "00:00"
            val totalSec = seconds.toLong()
            val hours = totalSec / 3600
            val minutes = (totalSec % 3600) / 60
            val secs = totalSec % 60

            return if (hours > 0 || forceHours) {
                String.format("%d:%02d:%02d", hours, minutes, secs)
            } else {
                String.format("%02d:%02d", minutes, secs)
            }
        }

        fun spokenTimeString(seconds: Double): String {
            if (seconds.isNaN() || seconds < 0) return "0 seconds"
            val totalSec = seconds.toLong()
            val hours = totalSec / 3600
            val minutes = (totalSec % 3600) / 60
            val secs = totalSec % 60

            return if (hours > 0) {
                "$hours hours $minutes minutes $secs seconds"
            } else {
                "$minutes minutes $secs seconds"
            }
        }
    }
}
