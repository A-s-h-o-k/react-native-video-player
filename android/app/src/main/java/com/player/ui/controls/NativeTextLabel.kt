package com.player.ui.controls

import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.text.TextUtils
import android.util.AttributeSet
import android.view.Gravity
import android.widget.FrameLayout
import android.widget.TextView
import com.player.ui.base.NativeThemeSystem

/**
 * Universal text / video title label component for declarative layouts.
 * Non-interactive so taps pass through to ControlLayer background toggle.
 */
class NativeTextLabel @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0
) : FrameLayout(context, attrs, defStyleAttr) {

    val textView: TextView = TextView(context).apply {
        setTextColor(NativeThemeSystem.textColor)
        textSize = 15f
        typeface = Typeface.DEFAULT_BOLD
        maxLines = 1
        ellipsize = TextUtils.TruncateAt.END
        setShadowLayer(4f, 0f, 2f, Color.argb(128, 0, 0, 0))
        gravity = Gravity.CENTER_VERTICAL or Gravity.START
        text = ""
    }

    var text: String
        get() = textView.text?.toString() ?: ""
        set(value) {
            textView.text = value
            contentDescription = value.ifEmpty { null }
        }

    var fontSizeSp: Float = 15f
        set(value) {
            field = value
            textView.textSize = value
        }

    var maxLinesCount: Int = 1
        set(value) {
            field = value
            textView.maxLines = value
        }

    /** Whether ControlLayer should bind this label to the dynamic video title prop */
    var isDynamicTitle: Boolean = false

    init {
        isClickable = false
        isFocusable = false

        val params = LayoutParams(
            LayoutParams.MATCH_PARENT,
            LayoutParams.WRAP_CONTENT,
            Gravity.CENTER_VERTICAL
        )
        addView(textView, params)
        applyThemeTokens(NativeThemeSystem)
    }

    fun applyThemeTokens(theme: NativeThemeSystem) {
        textView.setTextColor(theme.textColor)
    }
}
