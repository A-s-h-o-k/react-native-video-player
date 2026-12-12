package com.player.ui.base

import android.content.Context
import android.graphics.Rect
import android.util.AttributeSet
import android.view.MotionEvent
import android.view.TouchDelegate
import android.view.View
import android.widget.FrameLayout

enum class NativeImmunityMode {
    NONE,           // Standard button: tap resets 5s timer
    WHILE_ACTIVE,   // Scrubber: drag suspends timer until release
    INDEFINITE      // Menu: remains visible until explicitly dismissed
}

/**
 * Shared base control implementing universal hit-box expansion, micro-press physics,
 * Android TV Leanback focus scaling, auto-hide bus hooks, and theme token observation.
 */
abstract class NativeBaseControl @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0
) : FrameLayout(context, attrs, defStyleAttr) {

    /** Minimum touch target size in dp (defaults to Material 48x48dp) */
    var minimumTouchTargetDp: Int = NativeThemeSystem.minimumTouchTargetDp

    /** Whether to animate down-scale to pressScale on user touch (default: true) */
    var enablePressPhysics: Boolean = true

    /** Custom press scale factor (default: 0.92) */
    var pressScale: Float = NativeThemeSystem.pressScale

    /** Whether to support TV remote focus scaling (default: true) */
    var enableTVFocusEngine: Boolean = true

    /** Scale factor when focused on TV (default: 1.15) */
    var focusScale: Float = NativeThemeSystem.focusScale

    /** Auto-hide immunity mode (default: NONE) */
    var immunityMode: NativeImmunityMode = NativeImmunityMode.NONE

    /** Callback executed when user interaction occurs (used to reset auto-hide timer) */
    var onInteractionOccurred: ((NativeBaseControl) -> Unit)? = null

    /** Block-based tap handler convenience */
    var onTap: ((NativeBaseControl) -> Unit)? = null

    private var isFocusedState: Boolean = false
    protected var activeTheme: NativeThemeSystem = NativeThemeSystem

    init {
        isClickable = true
        isFocusable = true
        clipChildren = false
        clipToPadding = false

        setupTouchAndFocusListeners()
    }

    private fun setupTouchAndFocusListeners() {
        // TV Remote Focus handling
        setOnFocusChangeListener { _, hasFocus ->
            isFocusedState = hasFocus
            if (enableTVFocusEngine) {
                val targetScale = if (hasFocus) focusScale else 1.0f
                animate()
                    .scaleX(targetScale)
                    .scaleY(targetScale)
                    .setDuration(150)
                    .start()
            }
        }

        // Tap listener
        setOnClickListener {
            notifyInteractionOccurred()
            onTap?.invoke(this)
        }
    }

    // --- Universal Hit-Target Expansion ---

    private class CompositeTouchDelegate(view: View) : TouchDelegate(Rect(), view) {
        private val delegates = LinkedHashMap<View, TouchDelegate>()

        fun put(child: View, bounds: Rect) {
            delegates[child] = TouchDelegate(bounds, child)
        }

        override fun onTouchEvent(event: MotionEvent): Boolean {
            val x = event.x
            val y = event.y
            var handled = false
            for (delegate in delegates.values) {
                event.setLocation(x, y)
                if (delegate.onTouchEvent(event)) {
                    handled = true
                    break
                }
            }
            return handled
        }
    }

    override fun onLayout(changed: Boolean, left: Int, top: Int, right: Int, bottom: Int) {
        super.onLayout(changed, left, top, right, bottom)
        if (changed) {
            expandTouchTargetIfNeeded()
        }
    }

    private fun expandTouchTargetIfNeeded() {
        val minTargetPx = (minimumTouchTargetDp * resources.displayMetrics.density).toInt()
        val currentWidth = width
        val currentHeight = height

        if (currentWidth < minTargetPx || currentHeight < minTargetPx) {
            val parentView = parent as? View ?: return
            val dx = if (currentWidth < minTargetPx) (minTargetPx - currentWidth) / 2 else 0
            val dy = if (currentHeight < minTargetPx) (minTargetPx - currentHeight) / 2 else 0

            val rect = Rect()
            getHitRect(rect)
            rect.left -= dx
            rect.top -= dy
            rect.right += dx
            rect.bottom += dy

            val existing = parentView.touchDelegate
            val composite = if (existing is CompositeTouchDelegate) {
                existing
            } else {
                CompositeTouchDelegate(parentView).also { parentView.touchDelegate = it }
            }
            composite.put(this, rect)
        }
    }

    // --- Micro-Press Spring Physics ---

    override fun onTouchEvent(event: MotionEvent): Boolean {
        if (!isEnabled) return super.onTouchEvent(event)

        when (event.action) {
            MotionEvent.ACTION_DOWN -> {
                notifyInteractionOccurred()
                if (enablePressPhysics) {
                    animate()
                        .scaleX(pressScale)
                        .scaleY(pressScale)
                        .setDuration(100)
                        .start()
                }
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                if (enablePressPhysics) {
                    val targetScale = if (isFocusedState) focusScale else 1.0f
                    animate()
                        .scaleX(targetScale)
                        .scaleY(targetScale)
                        .setDuration(250)
                        .start()
                }
            }
        }
        return super.onTouchEvent(event)
    }

    fun notifyInteractionOccurred() {
        onInteractionOccurred?.invoke(this)
    }

    /** Applies design tokens from the theme system. Subclasses override to update specific child views. */
    open fun applyThemeTokens(theme: NativeThemeSystem) {
        activeTheme = theme
        pressScale = theme.pressScale
        focusScale = theme.focusScale
        minimumTouchTargetDp = theme.minimumTouchTargetDp
    }
}
