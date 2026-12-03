package com.player.ui.common

import android.content.Context
import android.graphics.Bitmap
import android.graphics.drawable.Drawable
import android.util.AttributeSet
import com.player.ui.controls.NativeButton
import com.player.ui.controls.NativeButtonSize
import com.player.ui.controls.NativeButtonStyle

typealias CommonButtonSize = NativeButtonSize
typealias CommonButtonStyle = NativeButtonStyle

/**
 * Universal button component extending NativeButton.
 * Inherits NativeBaseControl touch expansion, micro-press physics, TV focus scaling,
 * and NativeThemeSystem design tokens with zero code duplication.
 */
open class CommonButton @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0
) : NativeButton(context, attrs, defStyleAttr) {

    fun setImageResource(resId: Int) {
        iconImageView.setImageResource(resId)
    }

    fun setImageDrawable(drawable: Drawable?) {
        iconImageView.setImageDrawable(drawable)
    }

    fun setImageBitmap(bitmap: Bitmap?) {
        iconImageView.setImageBitmap(bitmap)
    }

    fun setColorFilter(color: Int) {
        iconImageView.setColorFilter(color)
    }
}
