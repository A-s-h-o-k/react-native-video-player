package com.player.ui.common.menu

import android.animation.Animator
import android.animation.AnimatorListenerAdapter
import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.StateListDrawable
import android.util.AttributeSet
import android.util.TypedValue
import android.view.Gravity
import android.view.KeyEvent
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import com.player.R
import com.player.ui.controls.NativeButton
import com.player.ui.controls.NativeButtonSize
import com.player.ui.controls.NativeButtonStyle
import java.util.ArrayDeque

/**
 * Reusable, data-driven Menu Overlay Component for React Native Video Player.
 * Renders hierarchical menus, bottom sheets, and settings drawers with full D-pad TV focus support.
 */
class MenuOverlayView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0
) : FrameLayout(context, attrs, defStyleAttr) {

    var accentColor: Int = Color.parseColor("#E50914")
    var onDismissListener: (() -> Unit)? = null
    var onItemSelectedListener: ((MenuItem) -> Unit)? = null

    val isPresented: Boolean
        get() = visibility == View.VISIBLE && alpha > 0.0f

    private val scrimView: View
    private val cardContainer: LinearLayout
    private val headerView: LinearLayout
    private val backButton: NativeButton
    private val titleView: TextView
    private val closeButton: NativeButton
    private val scrollView: ScrollView
    private val rowsContainer: LinearLayout

    private data class StackEntry(val title: String, val items: List<MenuItem>)
    private val navigationStack = ArrayDeque<StackEntry>()

    init {
        layoutParams = LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT)
        visibility = View.GONE
        alpha = 0.0f

        // 1. Scrim Background (55% black)
        scrimView = View(context).apply {
            layoutParams = LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.MATCH_PARENT)
            setBackgroundColor(Color.argb(140, 0, 0, 0))
            setOnClickListener { dismiss() }
        }
        addView(scrimView)

        // 2. Floating Dark Card Container
        val cardBg = GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = dpToPx(16).toFloat()
            setColor(Color.parseColor("#1C1C1E"))
            setStroke(dpToPx(1), Color.argb(45, 255, 255, 255))
        }

        cardContainer = object : LinearLayout(context) {
            override fun onMeasure(widthSpec: Int, heightSpec: Int) {
                val parentH = (this@MenuOverlayView.height).let {
                    if (it > 0) it else resources.displayMetrics.heightPixels
                }
                val maxAllowed = (parentH - dpToPx(32)).coerceAtLeast(dpToPx(140))
                val cappedHeightSpec = MeasureSpec.makeMeasureSpec(maxAllowed, MeasureSpec.AT_MOST)
                super.onMeasure(widthSpec, cappedHeightSpec)
            }
        }.apply {
            orientation = LinearLayout.VERTICAL
            background = cardBg
            elevation = dpToPx(12).toFloat()
            clipToOutline = true
            isClickable = true
        }

        val cardWidth = dpToPx(300)
        val cardParams = LayoutParams(cardWidth, LayoutParams.WRAP_CONTENT).apply {
            gravity = Gravity.END or Gravity.CENTER_VERTICAL
            setMargins(dpToPx(16), dpToPx(16), dpToPx(16), dpToPx(16))
        }
        addView(cardContainer, cardParams)

        // 3. Header View
        headerView = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setBackgroundColor(Color.argb(12, 255, 255, 255))
            setPadding(dpToPx(8), dpToPx(4), dpToPx(8), dpToPx(4))
        }

        backButton = NativeButton(context).apply {
            buttonSize = NativeButtonSize.SMALL
            buttonStyle = NativeButtonStyle.CLEAR
            setImageResource(R.drawable.ic_arrow_back)
            configureAccessibility("Back", "Navigates to previous menu")
            visibility = View.GONE
            onTap = { popNavigation() }
        }

        titleView = TextView(context).apply {
            setTextColor(Color.WHITE)
            textSize = 15f
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dpToPx(8), 0, dpToPx(8), 0)
        }

        closeButton = NativeButton(context).apply {
            buttonSize = NativeButtonSize.SMALL
            buttonStyle = NativeButtonStyle.CLEAR
            setImageResource(android.R.drawable.ic_menu_close_clear_cancel)
            configureAccessibility("Close", "Dismisses menu")
            onTap = { dismiss() }
        }

        val navBtnParams = LinearLayout.LayoutParams(dpToPx(36), dpToPx(36))
        val titleParams = LinearLayout.LayoutParams(0, dpToPx(48), 1.0f)
        headerView.addView(backButton, navBtnParams)
        headerView.addView(titleView, titleParams)
        headerView.addView(closeButton, navBtnParams)
        cardContainer.addView(headerView)

        // 4. ScrollView with Rows
        scrollView = ScrollView(context).apply {
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply {
                weight = 1.0f
            }
            isVerticalScrollBarEnabled = true
        }

        rowsContainer = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dpToPx(6), dpToPx(6), dpToPx(6), dpToPx(6))
        }
        scrollView.addView(rowsContainer)
        cardContainer.addView(scrollView)
    }

    fun show(parent: ViewGroup, items: List<MenuItem>, title: String = "Settings") {
        if (this.parent != parent) {
            (this.parent as? ViewGroup)?.removeView(this)
            parent.addView(this)
        }

        navigationStack.clear()
        navigationStack.push(StackEntry(title, items))

        renderCurrentStack()

        visibility = View.VISIBLE
        cardContainer.scaleX = 0.94f
        cardContainer.scaleY = 0.94f
        animate()
            .alpha(1.0f)
            .setDuration(220)
            .setListener(null)
            .start()

        cardContainer.animate()
            .scaleX(1.0f)
            .scaleY(1.0f)
            .setDuration(220)
            .start()

        post {
            if (rowsContainer.childCount > 0) {
                rowsContainer.getChildAt(0)?.requestFocus()
            }
        }
    }

    fun dismiss() {
        if (!isPresented) return

        animate()
            .alpha(0.0f)
            .setDuration(180)
            .setListener(object : AnimatorListenerAdapter() {
                override fun onAnimationEnd(animation: Animator) {
                    visibility = View.GONE
                    navigationStack.clear()
                    onDismissListener?.invoke()
                }
            })
            .start()

        cardContainer.animate()
            .scaleX(0.94f)
            .scaleY(0.94f)
            .setDuration(180)
            .start()
    }

    private fun renderCurrentStack() {
        if (navigationStack.isEmpty()) return

        val current = navigationStack.peek() ?: return
        titleView.text = current.title
        backButton.visibility = if (navigationStack.size > 1) View.VISIBLE else View.GONE

        rowsContainer.removeAllViews()

        for (item in current.items) {
            val rowView = createRowView(item)
            rowsContainer.addView(rowView)
        }

        post {
            if (rowsContainer.childCount > 0) {
                rowsContainer.getChildAt(0)?.requestFocus()
            }
        }
    }

    private fun createRowView(item: MenuItem): View {
        val row = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            minimumHeight = dpToPx(48)
            setPadding(dpToPx(12), dpToPx(8), dpToPx(12), dpToPx(8))
            isFocusable = true
            isClickable = true

            // Focus & press selector
            val normalBg = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                cornerRadius = dpToPx(8).toFloat()
                setColor(Color.TRANSPARENT)
            }
            val focusedBg = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                cornerRadius = dpToPx(8).toFloat()
                setColor(Color.argb(50, 255, 255, 255))
                setStroke(dpToPx(1), Color.WHITE)
            }
            val pressedBg = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                cornerRadius = dpToPx(8).toFloat()
                setColor(Color.argb(35, 255, 255, 255))
            }

            val stateList = StateListDrawable().apply {
                addState(intArrayOf(android.R.attr.state_pressed), pressedBg)
                addState(intArrayOf(android.R.attr.state_focused), focusedBg)
                addState(intArrayOf(), normalBg)
            }
            background = stateList

            // TV focus scaling
            setOnFocusChangeListener { _, hasFocus ->
                if (hasFocus) {
                    scaleX = 1.02f
                    scaleY = 1.02f
                } else {
                    scaleX = 1.0f
                    scaleY = 1.0f
                }
            }

            // Keyboard / D-pad enter click
            setOnKeyListener { _, keyCode, event ->
                if (event.action == KeyEvent.ACTION_UP &&
                    (keyCode == KeyEvent.KEYCODE_DPAD_CENTER || keyCode == KeyEvent.KEYCODE_ENTER)
                ) {
                    handleItemClick(item)
                    true
                } else {
                    false
                }
            }

            setOnClickListener {
                handleItemClick(item)
            }
        }

        // 1. Icon (if provided)
        if (item.iconRes != null) {
            val iconView = ImageView(context).apply {
                layoutParams = LinearLayout.LayoutParams(dpToPx(20), dpToPx(20)).apply {
                    setMargins(0, 0, dpToPx(12), 0)
                }
                setImageResource(item.iconRes)
                setColorFilter(Color.WHITE)
            }
            row.addView(iconView)
        }

        // 2. Titles Stack
        val textContainer = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1.0f)
        }

        val titleTv = TextView(context).apply {
            text = item.title
            setTextColor(Color.WHITE)
            textSize = 14f
            typeface = Typeface.DEFAULT_BOLD
        }
        textContainer.addView(titleTv)

        if (item.subtitle != null) {
            val subTv = TextView(context).apply {
                text = item.subtitle
                setTextColor(Color.argb(170, 255, 255, 255))
                textSize = 12f
            }
            textContainer.addView(subTv)
        }
        row.addView(textContainer)

        // 3. Accessory Icon (Submenu Chevron or Checkmark)
        if (!item.subItems.isNullOrEmpty()) {
            val chevron = TextView(context).apply {
                text = "›"
                textSize = 18f
                setTextColor(Color.argb(120, 255, 255, 255))
                typeface = Typeface.DEFAULT_BOLD
                setPadding(dpToPx(4), 0, dpToPx(2), 0)
            }
            row.addView(chevron)
        } else if (item.isSelected) {
            val checkmark = TextView(context).apply {
                text = "✓"
                textSize = 16f
                setTextColor(accentColor)
                typeface = Typeface.DEFAULT_BOLD
                setPadding(dpToPx(4), 0, dpToPx(2), 0)
            }
            row.addView(checkmark)
        }

        return row
    }

    private fun handleItemClick(item: MenuItem) {
        if (!item.subItems.isNullOrEmpty()) {
            // Navigate to submenu
            navigationStack.push(StackEntry(item.title, item.subItems))
            renderCurrentStack()
        } else {
            // Leaf action
            item.onSelect?.invoke(item)
            onItemSelectedListener?.invoke(item)
            postDelayed({ dismiss() }, 150L)
        }
    }

    private fun popNavigation() {
        if (navigationStack.size > 1) {
            navigationStack.pop()
            renderCurrentStack()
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

