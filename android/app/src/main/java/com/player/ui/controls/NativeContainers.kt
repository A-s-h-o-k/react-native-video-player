package com.player.ui.controls

import android.content.Context
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.util.AttributeSet
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.LinearLayout

private fun applyContainerCardStyle(
    view: ViewGroup,
    backgroundColor: Int?,
    cornerRadiusDp: Float,
    borderColor: Int?,
    borderWidthDp: Float
) {
    if (backgroundColor == null && cornerRadiusDp <= 0f && (borderColor == null || borderWidthDp <= 0f)) {
        return
    }
    val density = view.resources.displayMetrics.density
    val drawable = GradientDrawable().apply {
        shape = GradientDrawable.RECTANGLE
        setColor(backgroundColor ?: Color.TRANSPARENT)
        if (cornerRadiusDp > 0f) {
            cornerRadius = cornerRadiusDp * density
        }
        if (borderWidthDp > 0f && borderColor != null) {
            setStroke((borderWidthDp * density).toInt().coerceAtLeast(1), borderColor)
        }
    }
    view.background = drawable
    view.clipToOutline = cornerRadiusDp > 0f
}

/**
 * Flexible expanding spacer view that pushes adjacent items apart along the LinearLayout axis.
 */
class NativeSpacer @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0
) : View(context, attrs, defStyleAttr) {

    init {
        isClickable = false
        isFocusable = false
        importantForAccessibility = IMPORTANT_FOR_ACCESSIBILITY_NO
        layoutParams = LinearLayout.LayoutParams(0, 0, 1.0f)
    }
}

/**
 * Horizontal layout stack with configurable spacing, padding, and touch pass-through.
 */
open class NativeRow @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0
) : LinearLayout(context, attrs, defStyleAttr) {

    var touchPassThrough: Boolean = true
    var spacingDp: Int = 0
        private set

    init {
        orientation = HORIZONTAL
        gravity = Gravity.CENTER_VERTICAL
        isClickable = false
        isFocusable = false
    }

    fun setSpacingDp(spacingDp: Int) {
        this.spacingDp = spacingDp
        if (spacingDp > 0) {
            val px = dpToPx(spacingDp)
            dividerDrawable = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                setColor(Color.TRANSPARENT)
                setSize(px, 0)
            }
            showDividers = SHOW_DIVIDER_MIDDLE
        } else {
            dividerDrawable = null
            showDividers = SHOW_DIVIDER_NONE
        }
        requestLayout()
    }

    fun setPaddingDp(leftDp: Int, topDp: Int, rightDp: Int, bottomDp: Int) {
        setPadding(dpToPx(leftDp), dpToPx(topDp), dpToPx(rightDp), dpToPx(bottomDp))
    }

    fun setContainerStyle(
        backgroundColor: Int?,
        cornerRadiusDp: Float = 0f,
        borderColor: Int? = null,
        borderWidthDp: Float = 0f
    ) {
        applyContainerCardStyle(this, backgroundColor, cornerRadiusDp, borderColor, borderWidthDp)
    }

    override fun onTouchEvent(event: MotionEvent?): Boolean {
        if (touchPassThrough) {
            return false // Empty transparent regions pass through to video surface
        }
        return super.onTouchEvent(event)
    }

    protected fun dpToPx(dp: Int): Int {
        return TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            dp.toFloat(),
            resources.displayMetrics
        ).toInt()
    }
}

/**
 * Vertical layout stack with configurable spacing, padding, and touch pass-through.
 */
open class NativeColumn @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0
) : LinearLayout(context, attrs, defStyleAttr) {

    var touchPassThrough: Boolean = true
    var spacingDp: Int = 0
        private set

    init {
        orientation = VERTICAL
        gravity = Gravity.START
        isClickable = false
        isFocusable = false
    }

    fun setSpacingDp(spacingDp: Int) {
        this.spacingDp = spacingDp
        if (spacingDp > 0) {
            val px = dpToPx(spacingDp)
            dividerDrawable = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                setColor(Color.TRANSPARENT)
                setSize(0, px)
            }
            showDividers = SHOW_DIVIDER_MIDDLE
        } else {
            dividerDrawable = null
            showDividers = SHOW_DIVIDER_NONE
        }
        requestLayout()
    }

    fun setPaddingDp(leftDp: Int, topDp: Int, rightDp: Int, bottomDp: Int) {
        setPadding(dpToPx(leftDp), dpToPx(topDp), dpToPx(rightDp), dpToPx(bottomDp))
    }

    fun setContainerStyle(
        backgroundColor: Int?,
        cornerRadiusDp: Float = 0f,
        borderColor: Int? = null,
        borderWidthDp: Float = 0f
    ) {
        applyContainerCardStyle(this, backgroundColor, cornerRadiusDp, borderColor, borderWidthDp)
    }

    override fun onTouchEvent(event: MotionEvent?): Boolean {
        if (touchPassThrough) {
            return false // Empty transparent regions pass through to video surface
        }
        return super.onTouchEvent(event)
    }

    protected fun dpToPx(dp: Int): Int {
        return TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            dp.toFloat(),
            resources.displayMetrics
        ).toInt()
    }
}

/**
 * Centered horizontal cluster container tuned for hero center controls (Rewind, Play/Pause, Forward).
 */
class NativeCenterCluster @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0
) : NativeRow(context, attrs, defStyleAttr) {

    init {
        gravity = Gravity.CENTER
        setSpacingDp(24)
    }
}
