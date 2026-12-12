package com.player.ui.controls

import android.content.Context
import android.content.res.ColorStateList
import android.graphics.BitmapFactory
import android.graphics.Color
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.ClipDrawable
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.LayerDrawable
import android.os.Bundle
import android.util.AttributeSet
import android.util.TypedValue
import android.view.Gravity
import android.widget.FrameLayout
import android.widget.SeekBar
import androidx.core.view.AccessibilityDelegateCompat
import androidx.core.view.ViewCompat
import androidx.core.view.accessibility.AccessibilityNodeInfoCompat
import com.player.ui.base.NativeBaseControl
import com.player.ui.base.NativeImmunityMode
import com.player.ui.base.NativeThemeSystem
import java.net.URL
import kotlin.concurrent.thread

/**
 * Universal timeline scrubber component extending NativeBaseControl.
 * Inherits universal touch target expansion, theme tokens, and auto-hide scrub immunity.
 */
class NativeScrubber @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0
) : NativeBaseControl(context, attrs, defStyleAttr) {

    val seekBar: SeekBar = SeekBar(context).apply {
        max = 1000
        progress = 0
        isFocusable = true
        contentDescription = "Video timeline scrubber"
    }

    var durationSeconds: Double = 0.0
    var trackHeightDp: Float = 3f
        set(value) {
            field = value
            applyTrackStyling()
        }
    var thumbDiameterDp: Float = 12f
        set(value) {
            field = value
            if (!hasCustomThumb) {
                applyDefaultThumb()
            }
        }
    private var hasCustomThumb: Boolean = false

    var isScrubbing: Boolean = false
        private set

    var onScrubStart: ((NativeScrubber) -> Unit)? = null
    var onScrubUpdate: ((NativeScrubber, Double) -> Unit)? = null
    var onScrubEnd: ((NativeScrubber, Double) -> Unit)? = null

    init {
        enablePressPhysics = false // Scrubbers do not scale on touch
        immunityMode = NativeImmunityMode.WHILE_ACTIVE // Freeze auto-hide during scrub

        val params = LayoutParams(
            LayoutParams.MATCH_PARENT,
            LayoutParams.WRAP_CONTENT,
            Gravity.CENTER_VERTICAL
        )
        addView(seekBar, params)

        setupSeekBarListeners()
        setupAccessibility()
        applyTrackStyling()
        applyDefaultThumb()
        applyThemeTokens(NativeThemeSystem)
    }

    private fun setupSeekBarListeners() {
        seekBar.setOnSeekBarChangeListener(object : SeekBar.OnSeekBarChangeListener {
            override fun onStartTrackingTouch(sb: SeekBar?) {
                isScrubbing = true
                notifyInteractionOccurred()
                onScrubStart?.invoke(this@NativeScrubber)
            }

            override fun onProgressChanged(sb: SeekBar?, progressVal: Int, fromUser: Boolean) {
                if (fromUser) {
                    notifyInteractionOccurred()
                    val targetSeconds = (progressVal.toDouble() / 1000.0) * durationSeconds
                    onScrubUpdate?.invoke(this@NativeScrubber, targetSeconds)
                }
            }

            override fun onStopTrackingTouch(sb: SeekBar?) {
                isScrubbing = false
                notifyInteractionOccurred()
                val targetSeconds = (seekBar.progress.toDouble() / 1000.0) * durationSeconds
                onScrubEnd?.invoke(this@NativeScrubber, targetSeconds)
            }
        })
    }

    private fun setupAccessibility() {
        ViewCompat.setAccessibilityDelegate(seekBar, object : AccessibilityDelegateCompat() {
            override fun onInitializeAccessibilityNodeInfo(host: android.view.View, info: AccessibilityNodeInfoCompat) {
                super.onInitializeAccessibilityNodeInfo(host, info)
                info.className = SeekBar::class.java.name
                info.addAction(AccessibilityNodeInfoCompat.AccessibilityActionCompat.ACTION_SCROLL_FORWARD)
                info.addAction(AccessibilityNodeInfoCompat.AccessibilityActionCompat.ACTION_SCROLL_BACKWARD)
            }

            override fun performAccessibilityAction(host: android.view.View, action: Int, args: Bundle?): Boolean {
                if (durationSeconds <= 0) return super.performAccessibilityAction(host, action, args)

                val stepRatio = 10.0 / durationSeconds
                val currentRatio = seekBar.progress.toDouble() / 1000.0

                return when (action) {
                    AccessibilityNodeInfoCompat.ACTION_SCROLL_FORWARD -> {
                        val newRatio = (currentRatio + stepRatio).coerceIn(0.0, 1.0)
                        setProgress(newRatio.toFloat())
                        onScrubEnd?.invoke(this@NativeScrubber, newRatio * durationSeconds)
                        true
                    }
                    AccessibilityNodeInfoCompat.ACTION_SCROLL_BACKWARD -> {
                        val newRatio = (currentRatio - stepRatio).coerceIn(0.0, 1.0)
                        setProgress(newRatio.toFloat())
                        onScrubEnd?.invoke(this@NativeScrubber, newRatio * durationSeconds)
                        true
                    }
                    else -> super.performAccessibilityAction(host, action, args)
                }
            }
        })
    }

    fun setProgress(ratio: Float) {
        if (isScrubbing) return // Do not overwrite while dragging
        val clamped = ratio.coerceIn(0.0f, 1.0f)
        seekBar.progress = (clamped * 1000).toInt()
    }

    fun setBufferProgress(ratio: Float) {
        val clamped = ratio.coerceIn(0.0f, 1.0f)
        seekBar.secondaryProgress = (clamped * 1000).toInt()
    }

    override fun applyThemeTokens(theme: NativeThemeSystem) {
        super.applyThemeTokens(theme)
        seekBar.progressTintList = ColorStateList.valueOf(theme.accentColor)
        if (!hasCustomThumb) {
            applyDefaultThumb()
            seekBar.thumbTintList = ColorStateList.valueOf(theme.accentColor)
        }
        seekBar.secondaryProgressTintList = ColorStateList.valueOf(theme.bufferColor)
        seekBar.progressBackgroundTintList = ColorStateList.valueOf(theme.trackColor)
    }

    private fun applyTrackStyling() {
        val heightPx = dpToPx(trackHeightDp.coerceAtLeast(1f)).coerceAtLeast(1)
        val radius = heightPx / 2f
        val bg = GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = radius
            setColor(activeTheme.trackColor)
        }
        val secondary = ClipDrawable(
            GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                cornerRadius = radius
                setColor(activeTheme.bufferColor)
            },
            Gravity.START,
            ClipDrawable.HORIZONTAL
        )
        val progress = ClipDrawable(
            GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                cornerRadius = radius
                setColor(activeTheme.accentColor)
            },
            Gravity.START,
            ClipDrawable.HORIZONTAL
        )
        val layer = LayerDrawable(arrayOf(bg, secondary, progress)).apply {
            setId(0, android.R.id.background)
            setId(1, android.R.id.secondaryProgress)
            setId(2, android.R.id.progress)
            for (i in 0..2) {
                setLayerHeight(i, heightPx)
                setLayerGravity(i, Gravity.CENTER_VERTICAL)
            }
        }
        seekBar.progressDrawable = layer
    }

    private fun applyDefaultThumb() {
        hasCustomThumb = false
        val diameterPx = dpToPx(thumbDiameterDp.coerceAtLeast(2f)).coerceAtLeast(2)
        val thumbDrawable = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            setSize(diameterPx, diameterPx)
            setColor(activeTheme.accentColor)
        }
        seekBar.thumb = thumbDrawable
        seekBar.thumbTintList = ColorStateList.valueOf(activeTheme.accentColor)
        seekBar.thumbOffset = diameterPx / 2
    }

    fun setCustomThumb(source: String?) {
        if (!source.isNullOrEmpty()) {
            if (source.startsWith("file://") || source.startsWith("/")) {
                val cleanPath = source.removePrefix("file://")
                val bmp = BitmapFactory.decodeFile(cleanPath)
                if (bmp != null) {
                    hasCustomThumb = true
                    seekBar.thumbTintList = null
                    seekBar.thumb = BitmapDrawable(resources, bmp)
                    return
                }
            } else if (source.startsWith("http://") || source.startsWith("https://")) {
                thread {
                    try {
                        val stream = URL(source).openStream()
                        val bmp = BitmapFactory.decodeStream(stream)
                        post {
                            if (bmp != null) {
                                hasCustomThumb = true
                                seekBar.thumbTintList = null
                                seekBar.thumb = BitmapDrawable(resources, bmp)
                            } else {
                                applyDefaultThumb()
                            }
                        }
                    } catch (_: Exception) {
                        post { applyDefaultThumb() }
                    }
                }
                return
            } else {
                val resId = context.resources.getIdentifier(source, "drawable", context.packageName)
                if (resId != 0) {
                    val drawable = androidx.core.content.ContextCompat.getDrawable(context, resId)
                    if (drawable != null) {
                        hasCustomThumb = true
                        seekBar.thumbTintList = null
                        seekBar.thumb = drawable
                        return
                    }
                }
            }
        }
        applyDefaultThumb()
    }

    private fun dpToPx(dp: Float): Int {
        return TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            dp,
            resources.displayMetrics
        ).toInt()
    }

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        val minHeightPx = (32 * resources.displayMetrics.density).toInt()
        val heightMode = MeasureSpec.getMode(heightMeasureSpec)
        val heightSize = MeasureSpec.getSize(heightMeasureSpec)

        val resolvedHeight = when (heightMode) {
            MeasureSpec.EXACTLY -> heightSize
            MeasureSpec.AT_MOST -> minHeightPx.coerceAtMost(heightSize)
            else -> minHeightPx
        }

        val exactHeightSpec = MeasureSpec.makeMeasureSpec(resolvedHeight, MeasureSpec.EXACTLY)
        super.onMeasure(widthMeasureSpec, exactHeightSpec)
    }
}
