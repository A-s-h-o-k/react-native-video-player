package com.player.ui.layout

import android.content.Context
import android.util.Log
import android.view.Gravity
import android.view.View
import android.widget.LinearLayout
import com.player.ui.base.NativeThemeSystem
import com.player.ui.controls.NativeButton
import com.player.ui.controls.NativeButtonSize
import com.player.ui.controls.NativeButtonStyle
import com.player.ui.controls.NativeCenterCluster
import com.player.ui.controls.NativeColumn
import com.player.ui.controls.NativeRow
import com.player.ui.controls.NativeScrubber
import com.player.ui.controls.NativeSpacer
import com.player.ui.controls.NativeTextLabel
import com.player.ui.controls.NativeTimeLabel
import com.player.ui.controls.NativeTimeLabelMode
import org.json.JSONObject

/**
 * Test-only declarative JSON layout inflater verifying schema inflation and theme isolation.
 * Production builds execute AOT-compiled `GeneratedPlayerLayout` backed by `NativeLayoutResult`.
 */
object NativeLayoutInflater {

    private const val TAG = "NativeLayoutInflater"

    private class InflationContext(
        val androidContext: Context,
        val actionHandler: ((action: String, params: Map<String, Any>?) -> Unit)?
    ) {
        val controlsById = mutableMapOf<String, View>()
        val buttons = mutableListOf<NativeButton>()
        val scrubbers = mutableListOf<NativeScrubber>()
        val timeLabels = mutableListOf<NativeTimeLabel>()
        val textLabels = mutableListOf<NativeTextLabel>()
    }

    fun groupButtonsByAction(buttons: List<NativeButton>): Map<String, List<NativeButton>> =
        NativeLayoutResult.groupButtonsByAction(buttons)

    fun inflate(
        context: Context,
        json: JSONObject,
        actionHandler: ((action: String, params: Map<String, Any>?) -> Unit)? = null
    ): NativeLayoutResult? {
        return try {
            val localTheme = NativeThemeSystem.copy()
            if (json.has("theme")) {
                localTheme.updateFromJsonObject(json.optJSONObject("theme"))
            }

            val rootNode = json.optJSONObject("root") ?: json
            val ctx = InflationContext(context, actionHandler)

            val rootView = inflateNode(ctx, rootNode) ?: run {
                Log.e(TAG, "Failed to inflate root view node")
                return null
            }

            ctx.buttons.forEach { it.applyThemeTokens(localTheme) }
            ctx.scrubbers.forEach { it.applyThemeTokens(localTheme) }
            ctx.timeLabels.forEach { it.applyThemeTokens(localTheme) }
            ctx.textLabels.forEach { it.applyThemeTokens(localTheme) }

            NativeLayoutResult(
                rootView = rootView,
                controlsById = ctx.controlsById,
                buttons = ctx.buttons,
                scrubbers = ctx.scrubbers,
                timeLabels = ctx.timeLabels,
                textLabels = ctx.textLabels,
                buttonsByAction = NativeLayoutResult.groupButtonsByAction(ctx.buttons),
                theme = localTheme
            )
        } catch (e: Exception) {
            Log.e(TAG, "Error inflating layout: ${e.message}", e)
            null
        }
    }

    fun inflateFromJSONString(
        context: Context,
        jsonString: String,
        actionHandler: ((action: String, params: Map<String, Any>?) -> Unit)? = null
    ): NativeLayoutResult? {
        return try {
            val json = JSONObject(jsonString)
            inflate(context, json, actionHandler)
        } catch (e: Exception) {
            Log.e(TAG, "Error parsing JSON string: ${e.message}", e)
            null
        }
    }

    fun inflateFromAsset(
        context: Context,
        assetPath: String,
        actionHandler: ((action: String, params: Map<String, Any>?) -> Unit)? = null
    ): NativeLayoutResult? {
        return try {
            val jsonString = context.assets.open(assetPath).bufferedReader().use { it.readText() }
            inflateFromJSONString(context, jsonString, actionHandler)
        } catch (e: Exception) {
            Log.e(TAG, "Error reading asset $assetPath: ${e.message}", e)
            null
        }
    }

    private fun inflateNode(ctx: InflationContext, node: JSONObject): View? {
        val context = ctx.androidContext
        val type = node.optString("type", "").lowercase()
        val nodeId = node.optString("id", "").takeIf { it.isNotEmpty() }
        val style = node.optJSONObject("style") ?: JSONObject()
        var createdView: View? = null

        when (type) {
            "column" -> {
                val column = NativeColumn(context)
                applyContainerPaddingAndStyle(column, style)
                val spacingDp = style.optInt("spacing", 0)
                if (spacingDp > 0) column.setSpacingDp(spacingDp)

                when (style.optString("alignment", "").lowercase()) {
                    "center" -> column.gravity = Gravity.CENTER_HORIZONTAL
                    "leading", "left" -> column.gravity = Gravity.START
                    "trailing", "right" -> column.gravity = Gravity.END
                }

                inflateChildren(ctx, node) { childView ->
                    val lp = when (childView) {
                        is NativeSpacer -> LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 0, 1.0f)
                        is NativeCenterCluster -> LinearLayout.LayoutParams(
                            LinearLayout.LayoutParams.WRAP_CONTENT,
                            LinearLayout.LayoutParams.WRAP_CONTENT
                        ).apply { gravity = Gravity.CENTER_HORIZONTAL }
                        else -> LinearLayout.LayoutParams(
                            LinearLayout.LayoutParams.MATCH_PARENT,
                            LinearLayout.LayoutParams.WRAP_CONTENT
                        )
                    }
                    column.addView(childView, lp)
                }
                createdView = column
            }

            "row" -> {
                val row = NativeRow(context)
                applyContainerPaddingAndStyle(row, style)
                val spacingDp = style.optInt("spacing", 0)
                if (spacingDp > 0) row.setSpacingDp(spacingDp)

                when (style.optString("alignment", "").lowercase()) {
                    "center" -> row.gravity = Gravity.CENTER_VERTICAL
                    "top" -> row.gravity = Gravity.TOP
                    "bottom" -> row.gravity = Gravity.BOTTOM
                }

                inflateChildren(ctx, node) { childView ->
                    val lp = when {
                        childView is NativeSpacer -> LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1.0f)
                        childView is NativeScrubber -> LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1.0f)
                        childView is NativeTextLabel && childView.isDynamicTitle -> LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1.0f)
                        else -> LinearLayout.LayoutParams(
                            LinearLayout.LayoutParams.WRAP_CONTENT,
                            LinearLayout.LayoutParams.WRAP_CONTENT
                        )
                    }
                    row.addView(childView, lp)
                }
                createdView = row
            }

            "center_cluster" -> {
                val cluster = NativeCenterCluster(context)
                applyContainerPaddingAndStyle(cluster, style)
                cluster.setSpacingDp(style.optInt("spacing", 24))
                inflateChildren(ctx, node) { childView ->
                    cluster.addView(
                        childView,
                        LinearLayout.LayoutParams(
                            LinearLayout.LayoutParams.WRAP_CONTENT,
                            LinearLayout.LayoutParams.WRAP_CONTENT
                        )
                    )
                }
                createdView = cluster
            }

            "spacer" -> createdView = NativeSpacer(context)

            "button" -> createdView = inflateButton(ctx, node, nodeId)

            "scrubber" -> {
                val scrubber = NativeScrubber(context)
                if (node.has("trackHeight")) {
                    scrubber.trackHeightDp = node.optDouble("trackHeight", 3.0).toFloat()
                }
                if (node.has("thumbDiameter")) {
                    scrubber.thumbDiameterDp = node.optDouble("thumbDiameter", 12.0).toFloat()
                }
                ctx.scrubbers.add(scrubber)
                createdView = scrubber
            }

            "time_label" -> {
                val timeLabel = NativeTimeLabel(context)
                timeLabel.mode = when (node.optString("mode", "").lowercase()) {
                    "duration" -> NativeTimeLabelMode.DURATION
                    "remaining" -> NativeTimeLabelMode.REMAINING
                    "combined" -> NativeTimeLabelMode.COMBINED
                    "live" -> NativeTimeLabelMode.LIVE
                    else -> NativeTimeLabelMode.ELAPSED
                }
                if (node.has("tapToToggle")) {
                    timeLabel.tapToToggle = node.optBoolean("tapToToggle", false)
                }
                if (node.has("fontSize")) {
                    timeLabel.fontSizeSp = node.optDouble("fontSize", 12.0).toFloat()
                }
                ctx.timeLabels.add(timeLabel)
                createdView = timeLabel
            }

            "title", "text" -> {
                val textLabel = NativeTextLabel(context)
                textLabel.isDynamicTitle = (type == "title")
                val initialText = node.optString("text", "").ifEmpty { node.optString("title", "") }
                if (initialText.isNotEmpty()) textLabel.text = initialText
                if (node.has("fontSize")) {
                    textLabel.fontSizeSp = node.optDouble("fontSize", 15.0).toFloat()
                }
                if (node.has("maxLines")) {
                    textLabel.maxLinesCount = node.optInt("maxLines", 1)
                }
                ctx.textLabels.add(textLabel)
                createdView = textLabel
            }
        }

        if (createdView != null && !nodeId.isNullOrEmpty()) {
            ctx.controlsById[nodeId] = createdView
        }
        return createdView
    }

    private fun inflateChildren(ctx: InflationContext, parentNode: JSONObject, onChild: (View) -> Unit) {
        val childrenArr = parentNode.optJSONArray("children") ?: return
        for (i in 0 until childrenArr.length()) {
            val childObj = childrenArr.optJSONObject(i)
            val childView = childObj?.let { inflateNode(ctx, it) }
            if (childView != null) {
                onChild(childView)
            }
        }
    }

    private fun applyContainerPaddingAndStyle(view: View, style: JSONObject) {
        val padArr = style.optJSONArray("padding")
        if (padArr != null && padArr.length() == 4) {
            val top = padArr.optInt(0, 0)
            val right = padArr.optInt(1, 0)
            val bottom = padArr.optInt(2, 0)
            val left = padArr.optInt(3, 0)
            applyPaddingValues(view, left, top, right, bottom)
        } else if (style.has("padding")) {
            val p = style.optInt("padding", 0)
            applyPaddingValues(view, p, p, p, p)
        }

        val bg = NativeThemeSystem.parseColorSafe(style.optString("backgroundColor", ""))
        val radius = if (style.has("cornerRadius")) style.optDouble("cornerRadius", 0.0).toFloat() else 0f
        val borderColor = NativeThemeSystem.parseColorSafe(style.optString("borderColor", ""))
        val borderWidth = if (style.has("borderWidth")) style.optDouble("borderWidth", 0.0).toFloat() else 0f
        if (bg != null || radius > 0f || (borderColor != null && borderWidth > 0f)) {
            when (view) {
                is NativeColumn -> view.setContainerStyle(bg, radius, borderColor, borderWidth)
                is NativeRow -> view.setContainerStyle(bg, radius, borderColor, borderWidth)
            }
        }
    }

    private fun applyPaddingValues(view: View, left: Int, top: Int, right: Int, bottom: Int) {
        when (view) {
            is NativeColumn -> view.setPaddingDp(left, top, right, bottom)
            is NativeRow -> view.setPaddingDp(left, top, right, bottom)
        }
    }

    private fun inflateButton(ctx: InflationContext, node: JSONObject, nodeId: String?): NativeButton {
        val context = ctx.androidContext
        val button = NativeButton(context)

        when (node.optString("size", "").lowercase()) {
            "small" -> button.buttonSize = NativeButtonSize.SMALL
            "large" -> button.buttonSize = NativeButtonSize.LARGE
            "custom" -> {
                button.buttonSize = NativeButtonSize.CUSTOM
                if (node.has("customDimension")) {
                    button.customDimensionDp = node.optInt("customDimension", 48)
                }
            }
            else -> button.buttonSize = NativeButtonSize.MEDIUM
        }

        button.buttonStyle = when (node.optString("style", "").lowercase()) {
            "clear" -> NativeButtonStyle.CLEAR
            "solid" -> NativeButtonStyle.SOLID
            else -> NativeButtonStyle.TRANSLUCENT_CIRCLE
        }

        val icon = node.optString("icon", "").takeIf { it.isNotEmpty() }
        val fallbackRes = node.optString("fallbackRes", "ic_replay")
        val resId = context.resources.getIdentifier(fallbackRes, "drawable", context.packageName).takeIf { it != 0 }
            ?: com.player.R.drawable.ic_replay
        button.setIconSource(icon, resId)

        if (node.has("badge")) {
            button.setBadgeText(node.optString("badge"))
        }

        node.optJSONObject("accessibility")?.let { a11y ->
            val label = a11y.optString("label", "")
            val hint = a11y.optString("hint", "").takeIf { it.isNotEmpty() }
            button.configureAccessibility(label, hint)
        }

        val action = node.optString("action", "").takeIf { it.isNotEmpty() }
        button.controlIdentifier = nodeId
        button.actionIdentifier = action
        val handler = ctx.actionHandler
        if (handler != null && action != null) {
            button.onTap = {
                handler(action, mapOf("id" to (nodeId ?: "")))
            }
        }

        ctx.buttons.add(button)
        return button
    }
}
