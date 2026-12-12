package com.player.videoplayer

import android.content.Context
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.os.Looper
import android.util.AttributeSet
import android.util.TypedValue
import android.view.Gravity
import android.view.SurfaceView
import android.view.View
import android.widget.FrameLayout
import android.widget.TextView
import androidx.annotation.OptIn
import androidx.media3.common.VideoSize
import androidx.media3.common.text.CueGroup
import androidx.media3.common.util.UnstableApi
import kotlin.math.roundToInt

enum class VideoResizeMode {
    FIT,
    COVER,
    STRETCH
}

/**
 * Lightweight video rendering surface host replacing Media3 `PlayerView` (`media3-ui`).
 * Preserves exact outer bounds alignment with `ControlLayer` (Rule 5), handles fit/cover/stretch
 * aspect scaling, and renders text captions from `Player.Listener.onCues`.
 */
@OptIn(UnstableApi::class)
class VideoSurfaceContainer @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0
) : FrameLayout(context, attrs, defStyleAttr) {

    val surfaceView: SurfaceView = SurfaceView(context).apply {
        isClickable = false
        isFocusable = false
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
    }

    val subtitleTextView: TextView = TextView(context).apply {
        visibility = View.GONE
        setTextColor(Color.WHITE)
        setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
        gravity = Gravity.CENTER
        setPadding(dpToPx(10), dpToPx(4), dpToPx(10), dpToPx(4))
        background = GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = dpToPx(6).toFloat()
            setColor(Color.argb(180, 0, 0, 0))
        }
        isClickable = false
        isFocusable = false
    }

    var resizeMode: VideoResizeMode = VideoResizeMode.FIT
        private set

    var videoWidth: Int = 0
        private set

    var videoHeight: Int = 0
        private set

    var pixelWidthHeightRatio: Float = 1.0f
        private set

    init {
        setBackgroundColor(Color.BLACK)
        clipChildren = true
        clipToPadding = true
        isClickable = false
        isFocusable = false
        addView(surfaceView, LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT, Gravity.CENTER))
        addView(subtitleTextView, LayoutParams(LayoutParams.WRAP_CONTENT, LayoutParams.WRAP_CONTENT))
    }

    fun setResizeMode(mode: String?) {
        val next = when (mode?.lowercase()) {
            "cover" -> VideoResizeMode.COVER
            "stretch" -> VideoResizeMode.STRETCH
            else -> VideoResizeMode.FIT
        }
        if (resizeMode == next) return
        resizeMode = next
        triggerRelayout()
    }

    fun updateVideoSize(videoSize: VideoSize) {
        val ratio = if (videoSize.pixelWidthHeightRatio > 0f) videoSize.pixelWidthHeightRatio else 1.0f
        if (videoWidth == videoSize.width &&
            videoHeight == videoSize.height &&
            pixelWidthHeightRatio == ratio
        ) {
            return
        }
        videoWidth = videoSize.width
        videoHeight = videoSize.height
        pixelWidthHeightRatio = ratio
        triggerRelayout()
    }

    fun updateCues(cueGroup: CueGroup) {
        val text = cueGroup.cues
            .mapNotNull { it.text?.toString()?.trim()?.takeIf(String::isNotEmpty) }
            .joinToString("\n")
        applySubtitleText(text)
    }

    fun clearCues() {
        applySubtitleText("")
    }

    private fun applySubtitleText(text: String) {
        val apply = {
            if (text.isEmpty()) {
                if (subtitleTextView.visibility != View.GONE || !subtitleTextView.text.isNullOrEmpty()) {
                    subtitleTextView.text = ""
                    subtitleTextView.visibility = View.GONE
                    triggerRelayout()
                }
            } else {
                val changed = subtitleTextView.text?.toString() != text || subtitleTextView.visibility != View.VISIBLE
                subtitleTextView.text = text
                subtitleTextView.visibility = View.VISIBLE
                if (changed) {
                    triggerRelayout()
                }
            }
        }
        if (Looper.myLooper() == Looper.getMainLooper()) {
            apply()
        } else {
            post(apply)
        }
    }

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        val containerWidth = MeasureSpec.getSize(widthMeasureSpec).coerceAtLeast(0)
        val containerHeight = MeasureSpec.getSize(heightMeasureSpec).coerceAtLeast(0)
        setMeasuredDimension(containerWidth, containerHeight)

        val (surfaceWidth, surfaceHeight) = computeSurfaceDimensions(containerWidth, containerHeight)
        surfaceView.measure(
            MeasureSpec.makeMeasureSpec(surfaceWidth, MeasureSpec.EXACTLY),
            MeasureSpec.makeMeasureSpec(surfaceHeight, MeasureSpec.EXACTLY)
        )

        if (subtitleTextView.visibility != View.GONE) {
            val maxSubW = (containerWidth - dpToPx(32)).coerceAtLeast(0)
            val maxSubH = (containerHeight - dpToPx(24)).coerceAtLeast(0)
            subtitleTextView.measure(
                MeasureSpec.makeMeasureSpec(maxSubW, MeasureSpec.AT_MOST),
                MeasureSpec.makeMeasureSpec(maxSubH, MeasureSpec.AT_MOST)
            )
        }
    }

    override fun onLayout(changed: Boolean, left: Int, top: Int, right: Int, bottom: Int) {
        val width = right - left
        val height = bottom - top

        val sw = surfaceView.measuredWidth
        val sh = surfaceView.measuredHeight
        val sLeft = (width - sw) / 2
        val sTop = (height - sh) / 2
        surfaceView.layout(sLeft, sTop, sLeft + sw, sTop + sh)

        if (subtitleTextView.visibility != View.GONE) {
            val tw = subtitleTextView.measuredWidth
            val th = subtitleTextView.measuredHeight
            val tLeft = ((width - tw) / 2).coerceAtLeast(0)
            val tTop = (height - dpToPx(24) - th).coerceAtLeast(0)
            subtitleTextView.layout(tLeft, tTop, tLeft + tw, tTop + th)
        }
    }

    private fun computeSurfaceDimensions(containerWidth: Int, containerHeight: Int): Pair<Int, Int> {
        if (videoWidth <= 0 || videoHeight <= 0 ||
            containerWidth <= 0 || containerHeight <= 0 ||
            resizeMode == VideoResizeMode.STRETCH
        ) {
            return containerWidth to containerHeight
        }

        val videoAspect = (videoWidth * pixelWidthHeightRatio) / videoHeight.toFloat()
        val viewAspect = containerWidth.toFloat() / containerHeight.toFloat()

        return if (resizeMode == VideoResizeMode.COVER) {
            if (videoAspect > viewAspect) {
                (containerHeight * videoAspect).roundToInt().coerceAtLeast(1) to containerHeight
            } else {
                containerWidth to (containerWidth / videoAspect).roundToInt().coerceAtLeast(1)
            }
        } else {
            if (videoAspect > viewAspect) {
                containerWidth to (containerWidth / videoAspect).roundToInt().coerceAtLeast(1)
            } else {
                (containerHeight * videoAspect).roundToInt().coerceAtLeast(1) to containerHeight
            }
        }
    }

    private fun triggerRelayout() {
        requestLayout()
        if (width > 0 && height > 0) {
            measure(
                MeasureSpec.makeMeasureSpec(width, MeasureSpec.EXACTLY),
                MeasureSpec.makeMeasureSpec(height, MeasureSpec.EXACTLY)
            )
            layout(left, top, right, bottom)
        }
        invalidate()
    }

    private fun dpToPx(dp: Int): Int {
        return TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            dp.toFloat(),
            resources.displayMetrics
        ).toInt()
    }
}
