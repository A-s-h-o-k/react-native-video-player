package com.player.ui.controls

import android.content.Context
import android.util.AttributeSet
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.widget.LinearLayout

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

    init {
        orientation = HORIZONTAL
        gravity = Gravity.CENTER_VERTICAL
        isClickable = false
        isFocusable = false
    }

    fun setSpacingDp(spacingDp: Int) {
        val px = dpToPx(spacingDp)
        dividerDrawable = null
        showDividers = SHOW_DIVIDER_NONE
        // Optional spacing can also be applied via margin on children
    }

    fun setPaddingDp(leftDp: Int, topDp: Int, rightDp: Int, bottomDp: Int) {
        setPadding(dpToPx(leftDp), dpToPx(topDp), dpToPx(rightDp), dpToPx(bottomDp))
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

    init {
        orientation = VERTICAL
        gravity = Gravity.START
        isClickable = false
        isFocusable = false
    }

    fun setSpacingDp(spacingDp: Int) {
        // Optional spacing can be configured via dividers or layout margins
    }

    fun setPaddingDp(leftDp: Int, topDp: Int, rightDp: Int, bottomDp: Int) {
        setPadding(dpToPx(leftDp), dpToPx(topDp), dpToPx(rightDp), dpToPx(bottomDp))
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
    }
}
