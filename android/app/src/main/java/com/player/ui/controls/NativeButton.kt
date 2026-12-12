package com.player.ui.controls

import android.content.Context
import android.content.res.ColorStateList
import android.graphics.BitmapFactory
import android.graphics.Color
import android.graphics.drawable.Drawable
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.RippleDrawable
import android.util.AttributeSet
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.TextView
import androidx.core.view.ViewCompat
import com.player.ui.base.NativeBaseControl
import com.player.ui.base.NativeThemeSystem
import java.net.URL
import kotlin.concurrent.thread

enum class NativeButtonSize(val dp: Int) {
    SMALL(36),
    MEDIUM(48),
    LARGE(72),
    CUSTOM(-1)
}

enum class NativeButtonStyle {
    TRANSLUCENT_CIRCLE, // Dark semi-transparent circle/rounded shape
    CLEAR,              // Icon/text only, transparent background
    SOLID               // Opaque dark background
}

/**
 * Universal native button component extending NativeBaseControl.
 * Inherits universal touch target expansion, micro-press physics, TV focus scaling,
 * theme tokens, and auto-hide hooks with zero duplicated styling code.
 */
open class NativeButton @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0
) : NativeBaseControl(context, attrs, defStyleAttr) {

    var buttonSize: NativeButtonSize = NativeButtonSize.MEDIUM
        set(value) {
            field = value
            applyStyleAndSize()
            requestLayout()
        }

    var buttonStyle: NativeButtonStyle = NativeButtonStyle.TRANSLUCENT_CIRCLE
        set(value) {
            field = value
            applyStyleAndSize()
        }

    var customDimensionDp: Int = 48
        set(value) {
            field = value
            if (buttonSize == NativeButtonSize.CUSTOM) {
                applyStyleAndSize()
                requestLayout()
            }
        }

    /** Action identifier for coordinator action dispatch (e.g. "player:togglePlay") */
    var actionIdentifier: String? = null

    /** Node identifier from layout JSON (e.g. "btn_next") */
    var controlIdentifier: String? = null

    val iconImageView: ImageView = ImageView(context).apply {
        scaleType = ImageView.ScaleType.FIT_CENTER
        adjustViewBounds = true
        setColorFilter(Color.WHITE)
        importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
    }

    val badgeTextView: TextView = TextView(context).apply {
        gravity = Gravity.CENTER
        setTextColor(Color.WHITE)
        textSize = 11f
        typeface = android.graphics.Typeface.DEFAULT_BOLD
        visibility = View.GONE
        importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
    }

    init {
        // Center icon
        val iconParams = FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.WRAP_CONTENT,
            FrameLayout.LayoutParams.WRAP_CONTENT,
            Gravity.CENTER
        )
        addView(iconImageView, iconParams)

        // Center badge
        val badgeParams = FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.WRAP_CONTENT,
            FrameLayout.LayoutParams.WRAP_CONTENT,
            Gravity.CENTER
        )
        addView(badgeTextView, badgeParams)

        applyStyleAndSize()
        applyThemeTokens(NativeThemeSystem)
    }

    override fun applyThemeTokens(theme: NativeThemeSystem) {
        super.applyThemeTokens(theme)
        @Suppress("UNNECESSARY_SAFE_CALL")
        iconImageView?.setColorFilter(theme.textColor)
        @Suppress("UNNECESSARY_SAFE_CALL")
        badgeTextView?.setTextColor(theme.textColor)
        @Suppress("SENSELESS_COMPARISON")
        if (buttonSize != null) {
            applyStyleAndSize()
        }
    }

    private fun applyStyleAndSize() {
        val resolvedDp = when (buttonSize) {
            NativeButtonSize.SMALL -> NativeButtonSize.SMALL.dp
            NativeButtonSize.MEDIUM -> NativeButtonSize.MEDIUM.dp
            NativeButtonSize.LARGE -> NativeButtonSize.LARGE.dp
            NativeButtonSize.CUSTOM -> if (customDimensionDp > 0) customDimensionDp else 48
        }
        val resolvedPx = dpToPx(resolvedDp)
        val maxIconPx = (resolvedPx * 0.65f).toInt()
        iconImageView.maxWidth = maxIconPx
        iconImageView.maxHeight = maxIconPx

        // Background shape & color
        val shapeDrawable = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            when (buttonStyle) {
                NativeButtonStyle.TRANSLUCENT_CIRCLE -> {
                    setColor(activeTheme.controlBackgroundColor)
                }
                NativeButtonStyle.SOLID -> {
                    setColor(Color.parseColor("#FF262626"))
                }
                NativeButtonStyle.CLEAR -> {
                    setColor(Color.TRANSPARENT)
                }
            }
        }

        if (buttonStyle == NativeButtonStyle.CLEAR) {
            background = null
        } else {
            val rippleColor = ColorStateList.valueOf(Color.parseColor("#4DFFFFFF"))
            background = RippleDrawable(rippleColor, shapeDrawable, shapeDrawable)
        }

        val minTargetPx = dpToPx(minimumTouchTargetDp)
        minimumWidth = maxOf(resolvedPx, minTargetPx)
        minimumHeight = maxOf(resolvedPx, minTargetPx)
    }

    override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
        val resolvedDp = when (buttonSize) {
            NativeButtonSize.SMALL -> NativeButtonSize.SMALL.dp
            NativeButtonSize.MEDIUM -> NativeButtonSize.MEDIUM.dp
            NativeButtonSize.LARGE -> NativeButtonSize.LARGE.dp
            NativeButtonSize.CUSTOM -> if (customDimensionDp > 0) customDimensionDp else 48
        }
        val resolvedPx = dpToPx(resolvedDp)

        val exactWidthSpec = MeasureSpec.makeMeasureSpec(resolvedPx, MeasureSpec.EXACTLY)
        val exactHeightSpec = MeasureSpec.makeMeasureSpec(resolvedPx, MeasureSpec.EXACTLY)
        super.onMeasure(exactWidthSpec, exactHeightSpec)
    }

    /** Sets icon from local file, remote URL, drawable resource name, or system fallback */
    fun setIconSource(iconSource: String?, fallbackResId: Int) {
        if (!iconSource.isNullOrEmpty()) {
            // 1. Local file path
            if (iconSource.startsWith("file://") || iconSource.startsWith("/")) {
                val cleanPath = iconSource.removePrefix("file://")
                val bmp = BitmapFactory.decodeFile(cleanPath)
                if (bmp != null) {
                    iconImageView.setImageBitmap(bmp)
                    badgeTextView.visibility = View.GONE
                    return
                }
            }
            // 2. Remote HTTP/HTTPS URL
            else if (iconSource.startsWith("http://") || iconSource.startsWith("https://")) {
                thread {
                    try {
                        val stream = URL(iconSource).openStream()
                        val bmp = BitmapFactory.decodeStream(stream)
                        if (bmp != null) {
                            post {
                                iconImageView.setImageBitmap(bmp)
                                badgeTextView.visibility = View.GONE
                            }
                        }
                    } catch (_: Exception) {
                        post { iconImageView.setImageResource(fallbackResId) }
                    }
                }
                return
            }
            // 3. Drawable resource name
            else {
                val resId = context.resources.getIdentifier(iconSource, "drawable", context.packageName)
                if (resId != 0) {
                    iconImageView.setImageResource(resId)
                    badgeTextView.visibility = View.GONE
                    return
                }
            }
        }
        iconImageView.setImageResource(fallbackResId)
    }

    fun setImageResource(resId: Int) {
        iconImageView.setImageResource(resId)
        badgeTextView.visibility = View.GONE
    }

    fun setImageDrawable(drawable: Drawable?) {
        iconImageView.setImageDrawable(drawable)
        if (drawable != null) {
            badgeTextView.visibility = View.GONE
        }
    }

    fun setBadgeText(text: String?) {
        if (!text.isNullOrEmpty()) {
            badgeTextView.text = text
            badgeTextView.visibility = View.VISIBLE
        } else {
            badgeTextView.text = null
            badgeTextView.visibility = View.GONE
        }
    }

    fun configureAccessibility(label: String, hint: String? = null) {
        contentDescription = label
        hint?.let {
            ViewCompat.setStateDescription(this, it)
        }
    }

    private fun dpToPx(dp: Int): Int {
        return TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            dp.toFloat(),
            resources.displayMetrics
        ).toInt()
    }
}
